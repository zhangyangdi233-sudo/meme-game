class_name MotionBlur
extends CompositorEffect
## The blur a moving camera leaves while its shutter is open (planner, 2026-12-16): the view turning, and the player's own
## steps. It goes on the camera's `Compositor` and needs nothing else: each frame it compares the camera with the last one.
## A camera that rests costs nothing and stays sharp, and one that is put somewhere else (a level changed round the
## elevator, a round begun again) does not smear.

const SHADER_PATH := "res://shaders/motion_blur.glsl"
## How long the shutter stays open (seconds): a camcorder in a dim room holds it open long, 1/36. The streak is as long at any frame rate.
const SHUTTER_SECONDS := 1.0 / 36.0
## The longest streak, as a share of the picture's height.
const LONGEST := 0.085
## A camera that moves or turns further than this in one frame was put there.
const FARTHEST_STEP := 0.6
const FARTHEST_TURN := deg_to_rad(40.0)
## Below these it counts as resting.
const STILL_STEP := 0.00005
const STILL_TURN := 0.00003

## How long the frame being drawn took (seconds), said by whoever moves the camera: its step is measured against it.
static var frame_seconds := 1.0 / 60.0
## Counted up by whoever puts the view somewhere else in one cut, however near that is: the frame after a cut is sharp.
static var cuts := 0
## Nobody holds the camera: it goes faster than any hand moves it, and its shutter smears so many times more. 1: as ever.
static var thrown := 1.0

## Long streaks get more samples: for a picture full of small bright things (the lamps in the tiles of floor two).
var fine := false

var _device: RenderingDevice
var _shader: RID
var _pipeline: RID
var _sampler: RID
var _picture: RID
var _picture_size := Vector2i.ZERO
var _last := Transform3D.IDENTITY
var _has_last := false
var _cuts := 0
var _frame := 0


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	RenderingServer.call_on_render_thread(_prepare)


## A camera wearing the blur; null where the renderer has no device for it (a headless run, the compatibility renderer).
static func compositor() -> Compositor:
	if RenderingServer.get_rendering_device() == null:
		return null
	var worn := Compositor.new()
	worn.compositor_effects = [MotionBlur.new()]
	return worn


## The share of one frame's movement that is smeared, from how long the frame took.
static func shutter_share(frame_seconds: float) -> float:
	return SHUTTER_SECONDS * thrown / clampf(frame_seconds, 1.0 / 240.0, 1.0 / 12.0)


## Whether the camera moved as a camera does from `before` to `now`: not resting, and not put somewhere else.
static func is_carried(before: Transform3D, now: Transform3D) -> bool:
	var step := before.origin.distance_to(now.origin)
	var turned := before.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion())
	if step > FARTHEST_STEP * thrown or turned > FARTHEST_TURN * thrown:
		return false
	return step > STILL_STEP or turned > STILL_TURN


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _device != null:
		for made: RID in [_picture, _sampler, _shader]:
			if made.is_valid():
				_device.free_rid(made)


func _prepare() -> void:
	_device = RenderingServer.get_rendering_device()
	if _device == null:
		return
	var file := load(SHADER_PATH) as RDShaderFile
	if file == null:
		return
	_shader = _device.shader_create_from_spirv(file.get_spirv())
	if not _shader.is_valid():
		return
	_pipeline = _device.compute_pipeline_create(_shader)
	var state := RDSamplerState.new()
	state.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	state.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_sampler = _device.sampler_create(state)


func _render_callback(_type: int, data: RenderData) -> void:
	if _device == null or not _pipeline.is_valid():
		return
	var scene := data.get_render_scene_data()
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if scene == null or buffers == null:
		return
	var now := scene.get_cam_transform()
	var before := _last
	var first := not _has_last or _cuts != cuts
	_last = now
	_has_last = true
	_cuts = cuts
	_frame = (_frame + 1) % 64
	if first or not is_carried(before, now):
		return
	var size := buffers.get_internal_size()
	if size.x <= 0 or size.y <= 0:
		return
	_fit_picture(size)
	var projection := scene.get_cam_projection()
	var moved := before.affine_inverse() * now
	var numbers := PackedFloat32Array([
		moved.basis.x.x, moved.basis.y.x, moved.basis.z.x, moved.origin.x,
		moved.basis.x.y, moved.basis.y.y, moved.basis.z.y, moved.origin.y,
		moved.basis.x.z, moved.basis.y.z, moved.basis.z.z, moved.origin.z,
		1.0 / absf(projection.x.x), 1.0 / absf(projection.y.y), projection.z.z, projection.w.z,
		shutter_share(frame_seconds), LONGEST * thrown, float(_frame), 0.0,
	])
	var groups := Vector2i(ceili(size.x / 8.0), ceili(size.y / 8.0))
	for view in buffers.get_view_count():
		var light := buffers.get_color_layer(view)
		var depth := buffers.get_depth_layer(view)
		numbers[19] = -1.0 if fine or thrown > 1.0 else 0.0
		_pass(light, depth, _picture, numbers, groups)
		numbers[19] = 1.0
		_pass(_picture, depth, light, numbers, groups)


func _pass(source: RID, depth: RID, target: RID, numbers: PackedFloat32Array, groups: Vector2i) -> void:
	var bound := UniformSetCacheRD.get_cache(_shader, 0, [_sampled(0, source), _sampled(1, depth), _stored(2, target)])
	var bytes := numbers.to_byte_array()
	var list := _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipeline)
	_device.compute_list_bind_uniform_set(list, bound, 0)
	_device.compute_list_set_push_constant(list, bytes, bytes.size())
	_device.compute_list_dispatch(list, groups.x, groups.y, 1)
	_device.compute_list_end()


func _sampled(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = binding
	uniform.add_id(_sampler)
	uniform.add_id(texture)
	return uniform


func _stored(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = binding
	uniform.add_id(texture)
	return uniform


## The picture being blurred, kept from frame to frame at the view's size.
func _fit_picture(size: Vector2i) -> void:
	if size == _picture_size and _picture.is_valid():
		return
	if _picture.is_valid():
		_device.free_rid(_picture)
	var format := RDTextureFormat.new()
	format.width = size.x
	format.height = size.y
	format.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	_picture = _device.texture_create(format, RDTextureView.new())
	_picture_size = size
