extends CompositorEffect
## Lays the other world's picture into the player's: through the openings that lead there, and in the X-ray's frame; and gives each its own film's colours.
## It stands between the motion blur and the lens (`BodyCamera.wear`), so that the lens takes both worlds as one picture. `source_assets/film_floors/film_mix.glsl`
## says how; whoever owns it tells it every frame what there is (`tell`). (No class_name: whoever wants it preloads it.)

const Looks = preload("res://scripts/world/film_floors/film_looks.gd")
const SHADER_PATH := "res://assets/film_floors/film_mix.res"
const GATES := 2
const SET_PICTURE := 0
const SET_OTHER := 1
const SET_DEPTH := 2
const SET_NUMBERS := 3
const HEAD := 16
const GRADE := 8
const GATE := 52 + GRADE
const NUMBERS := HEAD + 2 * GRADE + GATES * GATE


## An opening in the picture: its place in the world's axes (x across, y up, z through it), its corners there (upper left, upper right, lower right, lower
## left), how far open, the look of what lies behind it.
class Opening extends RefCounted:
	var place: Transform3D
	var corners: PackedVector2Array
	var share := 1.0
	var ragged := 0.0
	var look: Looks.Look
	## The X-ray's frame that made it: all that was seen in it belongs to the world behind, the corridor before the wall too.
	## Its eye, seen from the opening (x to its right, y up, z back), and how far it reaches a metre ahead of that. Nothing of the kind while `sees` is empty.
	var to_frame := Transform3D.IDENTITY
	var sees := Rect2()
	## Where that corridor is open to its left and right (from and to, so far before the wall): through there one still sees this world.
	var open_left := Vector2.ZERO
	var open_right := Vector2.ZERO
	## The camera stands in the world behind and looks back.
	var from_behind := false


## The picture of the other world; without one nothing of it is shown.
var other: Texture2D

var _numbers := PackedFloat32Array()
var _device: RenderingDevice
var _shader: RID
var _pipeline: RID
var _smooth: RID
var _nearest: RID
var _buffer: RID
var _nothing: RID


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	RenderingServer.call_on_render_thread(_prepare)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _device != null:
		for made: RID in [_smooth, _nearest, _buffer, _nothing, _shader]:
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
	var smooth := RDSamplerState.new()
	smooth.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	smooth.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_smooth = _device.sampler_create(smooth)
	_nearest = _device.sampler_create(RDSamplerState.new())
	_buffer = _device.storage_buffer_create(NUMBERS * 4)
	var format := RDTextureFormat.new()
	format.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.width = 1
	format.height = 1
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	var black := PackedByteArray()
	black.resize(8)
	_nothing = _device.texture_create(format, RDTextureView.new(), [black])


## What this frame shows. `camera` is where the picture is taken from; `frame` the X-ray's in that picture (0 to 1), empty when there is none; `through` whether
## it shows the other world, or this one as `in_frame` would have filmed it.
func tell(camera: Camera3D, aspect: float, seconds: float, here: Looks.Look, openings: Array[Opening], frame: Rect2, in_frame: Looks.Look, through: bool, torn: float, tear: float) -> void:
	var high := tan(deg_to_rad(camera.fov) * 0.5)
	var numbers := PackedFloat32Array([0.0, 0.0, seconds, torn, high * aspect, high, camera.near, camera.far])
	numbers.append_array([frame.position.x, frame.position.y, frame.end.x, frame.end.y])
	numbers.append_array([1.0 if frame.has_area() else 0.0, 1.0 if through else 0.0, tear, float(mini(openings.size(), GATES))])
	numbers.append_array(_grade(here))
	numbers.append_array(_grade(in_frame))
	for index in mini(openings.size(), GATES):
		var opening := openings[index]
		numbers.append_array(_placed(opening.place.affine_inverse() * camera.global_transform))
		for corner in opening.corners:
			numbers.append_array([corner.x, corner.y])
		numbers.append_array([opening.share, opening.ragged, 0.0 if not opening.sees.has_area() else -1.0 if opening.from_behind else 1.0, 0.0])
		numbers.append_array(_placed(opening.to_frame))
		numbers.append_array([opening.sees.position.x, opening.sees.position.y, opening.sees.end.x, opening.sees.end.y])
		numbers.append_array([opening.open_left.x, opening.open_left.y, opening.open_right.x, opening.open_right.y])
		numbers.append_array(_grade(opening.look))
	numbers.resize(NUMBERS)
	_numbers = numbers


static func _placed(at: Transform3D) -> PackedFloat32Array:
	return PackedFloat32Array([
		at.basis.x.x, at.basis.x.y, at.basis.x.z, 0.0, at.basis.y.x, at.basis.y.y, at.basis.y.z, 0.0,
		at.basis.z.x, at.basis.z.y, at.basis.z.z, 0.0, at.origin.x, at.origin.y, at.origin.z, 1.0,
	])


static func _grade(look: Looks.Look) -> PackedFloat32Array:
	var light := look.balance * pow(2.0, look.stops)
	return PackedFloat32Array([light.x, light.y, light.z, look.colour, look.haze.x, look.haze.y, look.haze.z, look.contrast])


func _render_callback(_type: int, data: RenderData) -> void:
	var told := _numbers
	if _device == null or not _pipeline.is_valid() or told.is_empty():
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var size := buffers.get_internal_size()
	if size.x <= 0 or size.y <= 0:
		return
	told[0] = size.x
	told[1] = size.y
	var bytes := told.to_byte_array()
	_device.buffer_update(_buffer, 0, bytes.size(), bytes)
	var there := RenderingServer.texture_get_rd_texture(other.get_rid()) if other != null else RID()
	var numbers := RDUniform.new()
	numbers.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	numbers.binding = SET_NUMBERS
	numbers.add_id(_buffer)
	var drawn := RDUniform.new()
	drawn.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	drawn.binding = SET_PICTURE
	drawn.add_id(buffers.get_color_layer(0))
	var bound := UniformSetCacheRD.get_cache(_shader, 0, [
		drawn, _seen(SET_OTHER, _smooth, there if there.is_valid() else _nothing), _seen(SET_DEPTH, _nearest, buffers.get_depth_layer(0)), numbers,
	])
	var list := _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipeline)
	_device.compute_list_bind_uniform_set(list, bound, 0)
	_device.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_device.compute_list_end()


func _seen(binding: int, sampler: RID, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = binding
	uniform.add_id(sampler)
	uniform.add_id(texture)
	return uniform
