extends Node
## A second camera under the water that looks up: what it sees is what the water mirrors. It follows whatever camera draws the picture, at the last moment
## before each frame is drawn.

## Only what is on this drawing layer is mirrored: what lies under the water is not.
const LAYER := 18
## Share of the picture's lines: the water's own waves hide the rest.
const FINENESS := 1.0
## It sees this much more than the picture on every side, because a wave may show what lies beyond.
const WIDE := 1.18

## The water's level, in the parent's space.
var level := 0.0
## What is mirrored: the drawing layers, as a camera has them.
var layers := 1 << (LAYER - 1):
	set(value):
		layers = value
		_eye.cull_mask = value

var _view := SubViewport.new()
var _eye := Camera3D.new()


func _init() -> void:
	_view.own_world_3d = false
	_view.use_hdr_2d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.size = Vector2i(1200, 675)
	add_child(_view)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	plain.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_eye.environment = plain
	_eye.cull_mask = 1 << (LAYER - 1)
	_eye.keep_aspect = Camera3D.KEEP_HEIGHT
	_view.add_child(_eye)


func picture() -> ViewportTexture:
	return _view.get_texture()


## Whoever's water is not to be seen need not have it mirror anything.
func set_running(on: bool) -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _ready() -> void:
	_eye.make_current()
	RenderingServer.frame_pre_draw.connect(_follow)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow)


func _follow() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var home := get_parent() as Node3D
	var water := home.to_global(Vector3(0.0, level, 0.0)).y
	var from := camera.get_camera_transform()
	var over := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	# turned over, left would be right: so the picture is drawn standing on its head, and the water reads it that way
	var basis := Basis(over.call(from.basis.x), -over.call(from.basis.y), over.call(from.basis.z))
	_eye.global_transform = Transform3D(basis, Vector3(from.origin.x, 2.0 * water - from.origin.y, from.origin.z))
	_eye.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov) * 0.5) * WIDE))
	# a node hands its place on only with the next frame: then the mirror would lag behind whoever turns the head
	RenderingServer.camera_set_transform(_eye.get_camera_rid(), _eye.get_camera_transform())
	_eye.near = camera.near
	_eye.far = camera.far
	var main := get_viewport()
	# what is really drawn: in a stretched window the texture claims to be larger than it is, and the mirror would be drawn finer than the picture itself
	var drawn := main.get_visible_rect().size * main.get_stretch_transform().get_scale()
	var size := Vector2i(drawn * main.scaling_3d_scale * FINENESS)
	if size != _view.size and size.x > 1 and size.y > 1:
		_view.size = size
