class_name FloorTwoXray
extends CompositorEffect
## Gives the X-ray's frame and what is round it their colours in the picture of a filmed floor. It stands on the camera's
## `Compositor` between the motion blur and the lens (`FloorTwoFilm`), so that the lens, its glow and the exposure take both
## as one picture. What it does is decided by `FloorTwoPicture`, which tells it here instead of drawing on the screen: the
## names are the uniforms of `shaders/floor_two_picture.gdshader`.

const SHADER_PATH := "res://assets/body_camera/floor_two_xray.res"
const SET_PICTURE := 0

var shown := false
var tint_outside := Vector2(0.0, 1.0)
var tint_inside := Vector2(0.0, 1.0)
var frame := Vector4.ZERO

var _device: RenderingDevice
var _shader: RID
var _pipeline: RID


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	RenderingServer.call_on_render_thread(_prepare)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _device != null and _shader.is_valid():
		_device.free_rid(_shader)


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


func _render_callback(_type: int, data: RenderData) -> void:
	if not shown or _device == null or not _pipeline.is_valid():
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var size := buffers.get_internal_size()
	if size.x <= 0 or size.y <= 0:
		return
	var numbers := PackedFloat32Array([
		size.x, size.y, 0.0, 0.0,
		tint_outside.x, tint_outside.y, tint_inside.x, tint_inside.y,
		frame.x, frame.y, frame.z, frame.w,
	]).to_byte_array()
	var bound := UniformSetCacheRD.get_cache(_shader, 0, [_drawn(buffers.get_color_layer(0))])
	var list := _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipeline)
	_device.compute_list_bind_uniform_set(list, bound, 0)
	_device.compute_list_set_push_constant(list, numbers, numbers.size())
	_device.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_device.compute_list_end()


func _drawn(texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = SET_PICTURE
	uniform.add_id(texture)
	return uniform
