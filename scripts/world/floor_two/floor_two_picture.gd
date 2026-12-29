class_name FloorTwoPicture
extends ColorRect
## The moment after a grown room is gone: the whole picture is a little bright (`shaders/floor_two_picture.gdshader`). It covers the screen under
## everything else that is drawn on it, and is hidden otherwise.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Xray = preload("res://scripts/world/floor_two/floor_two_xray.gd")
const PICTURE := preload("res://shaders/floor_two_picture.gdshader")

const PLAIN := Vector2(0.0, 1.0)

## On a filmed floor this does it instead, before the lens: nothing is drawn on the screen then.
var film: Xray

var _picture := ShaderMaterial.new()


func _init() -> void:
	name = "FloorTwoPicture"
	_picture.shader = PICTURE
	material = _picture
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func show_rules(rules: Rules) -> void:
	var shown := rules.glow > 0.0
	visible = shown and film == null
	if film != null:
		film.shown = shown
	if not shown:
		return
	_tell("frame", Vector4())
	_tell("tint_outside", Vector2(0.08 * rules.glow, 1.0 + 0.12 * rules.glow))
	_tell("tint_inside", PLAIN)


## Both ways of drawing it take the same numbers by the same names.
func _tell(what: StringName, value: Variant) -> void:
	if film != null:
		film.set(what, value)
	else:
		_picture.set_shader_parameter(what, value)
