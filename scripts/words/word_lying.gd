extends Node3D
## Something small that lies or stands in a level and can be taken along (`takes` of `word_thing.gd`), for whatever level has no place of its own
## for it. Where a level's light is baked into its walls nothing falls on what is put there: it brings a small lamp then that shines on it alone.

## The layer of the picture that only these things and their lamps are on. (The hotel's rooms and the films of floor two have 2 and 10 to 16
## for themselves, the basement and the lift 18, 21, 24 and 25: a camera that shows only some of those would not see it.)
const LAYER := 1 << 6
const SHADE := preload("res://shaders/words_shade.gdshader")
const Holding = preload("res://scripts/words/word_holding.gd")
## How far the shadow under it runs out, for its thickness (metres: at least, at most).
const RUNS_OUT := Vector2(0.008, 0.030)
## What is no thicker than this (metres) is a sheet.
const SHEET := 0.003

var _lamp: OmniLight3D
var _bright := 0.0


## `white`: how bright white paper is in that place (linear); black where real light falls. `ground`: the way from it to what it touches, where a
## soft shadow belongs under it.
func lay(what: Node3D, white := Color.BLACK, ground := Vector3.ZERO) -> void:
	add_child(what)
	if ground != Vector3.ZERO:
		_lay_shade(Holding.box_of(what), ground)
	_bright = maxf(white.r, maxf(white.g, white.b))
	if _bright <= 0.0:
		return
	for part: Node in [what] + what.find_children("*", "GeometryInstance3D", true, false):
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).layers = LAYER
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp = OmniLight3D.new()
	_lamp.light_cull_mask = LAYER
	_lamp.light_color = Color(white.r / _bright, white.g / _bright, white.b / _bright).linear_to_srgb()
	_lamp.light_specular = 0.5
	_lamp.omni_range = 4.0
	_lamp.omni_attenuation = 0.0
	add_child(_lamp)
	shine(1.0)


func _lay_shade(box: AABB, ground: Vector3) -> void:
	var stands := Basis(Quaternion(Vector3.BACK, -ground))
	var about := Transform3D(stands.inverse(), Vector3.ZERO) * box
	var soft := clampf(about.size.z * 0.7, RUNS_OUT.x, RUNS_OUT.y)
	var quad := MeshInstance3D.new()
	quad.name = "Shade"
	var plane := QuadMesh.new()
	plane.size = Vector2(about.size.x, about.size.y) + Vector2.ONE * soft * 2.2
	quad.mesh = plane
	var ink := ShaderMaterial.new()
	ink.shader = SHADE
	ink.set_shader_parameter(&"half_size", Vector2(about.size.x, about.size.y) * 0.5)
	ink.set_shader_parameter(&"soft", soft)
	quad.material_override = ink
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.layers = LAYER
	add_child(quad)
	var middle := about.get_center()
	# A body stands on its shadow, a sheet lies a little over it.
	quad.transform = Transform3D(stands, stands * Vector3(middle.x, middle.y, about.position.z + (0.0004 if about.size.z > SHEET else -SHEET)))


## It is in the same light as all else there: this much of what it was laid down in.
func shine(share: float) -> void:
	if _lamp != null:
		_lamp.light_energy = _bright * share


func _process(_delta: float) -> void:
	# The lamp hangs over it, however it was laid.
	if _lamp != null:
		_lamp.global_position = global_position + Vector3(0.25, 1.1, 0.30)
