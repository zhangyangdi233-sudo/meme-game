class_name SmoothEdges
extends CompositorEffect
## Smooth edges for a camera that looks from the dark at lamps (BodyCamera): takes the mean of each pixel's samples again, the way BodyLens will show them.
## It comes before every other effect of the camera's `Compositor`. Without several samples a pixel (`msaa_3d`) it does nothing.

const SHADER_PATH := "res://shaders/smooth_edges.glsl"
## In BodyLens's curve light has lost half of its way to white by a quarter of the exposed white.
const SHOULDER := 4.0

var _lens: BodyLens
var _device: RenderingDevice
var _shader: RID
var _pipeline: RID
var _sampler: RID


func _init(lens: BodyLens) -> void:
	_lens = lens
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	RenderingServer.call_on_render_thread(_prepare)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _device != null:
		for made: RID in [_sampler, _shader]:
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
	_sampler = _device.sampler_create(RDSamplerState.new())


func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not _pipeline.is_valid() or buffers == null or not _lens.sensor().is_valid():
		return
	var many := buffers.get_msaa_3d()
	if many == RenderingServer.VIEWPORT_MSAA_DISABLED:
		return
	var size := buffers.get_internal_size()
	var numbers := PackedFloat32Array([float(1 << many), SHOULDER, 0.0, 0.0]).to_byte_array()
	for view in buffers.get_view_count():
		var samples := RDUniform.new()
		samples.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		samples.binding = 0
		samples.add_id(_sampler)
		samples.add_id(buffers.get_color_layer(view, true))
		var target := RDUniform.new()
		target.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		target.binding = 1
		target.add_id(buffers.get_color_layer(view))
		var meter := RDUniform.new()
		meter.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		meter.binding = 2
		meter.add_id(_lens.sensor())
		var bound := UniformSetCacheRD.get_cache(_shader, 0, [samples, target, meter])
		var list := _device.compute_list_begin()
		_device.compute_list_bind_compute_pipeline(list, _pipeline)
		_device.compute_list_bind_uniform_set(list, bound, 0)
		_device.compute_list_set_push_constant(list, numbers, numbers.size())
		_device.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
		_device.compute_list_end()
