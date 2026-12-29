class_name ElevatorRideGlass
extends CanvasLayer
## The print of his hand is still before the player's eyes when they see for themselves again on floor two: out of focus for
## a moment, as the camera had it, then sharp, and then it dries from its edges, the fingertips last.
## It lies over the view and under everything the game lays over that (its picture filter first of all).

const PRINT_SHADER := preload("res://shaders/elevator_ride_print.gdshader")
const FILM_PATH := "res://assets/elevator_ride/print_film.png"
const FILM_SOFT_PATH := "res://assets/elevator_ride/print_soft.png"
const LAYER := 0
const DRY_SECONDS := 2.3
const FOCUS_SECONDS := 0.42
## Dried to 1 nothing is left of it; its last spots go a little after that.
const DRIED := 1.34

var _material: ShaderMaterial
var _since := -1.0


## What `build` loads.
static func files() -> PackedStringArray:
	return PackedStringArray([FILM_PATH, FILM_SOFT_PATH])


func build() -> void:
	layer = LAYER
	visible = false
	_material = ShaderMaterial.new()
	_material.shader = PRINT_SHADER
	_material.set_shader_parameter("film", load(FILM_PATH) as Texture2D)
	_material.set_shader_parameter("film_soft", load(FILM_SOFT_PATH) as Texture2D)
	_material.set_shader_parameter("print_place", ElevatorRideView.print_place())
	_material.set_shader_parameter("print_reach", ElevatorRideView.print_reach())
	_material.set_shader_parameter("print_strength", 1.0)
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var sheet := ColorRect.new()
	sheet.material = _material
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)


## The hand has just gone from the glass.
func lay() -> void:
	_since = 0.0
	visible = true
	_show()


## How far the picture filter that lies over this bows the view: 0 not at all, 1 fully.
func look_through(bow: float) -> void:
	_material.set_shader_parameter("lens_bow", bow)


## Answers whether any of the print is left.
func advance(delta: float) -> bool:
	if _since < 0.0:
		return false
	_since += delta
	if _since >= DRY_SECONDS:
		_since = -1.0
		visible = false
		return false
	_show()
	return true


func _show() -> void:
	var share := _since / DRY_SECONDS
	_material.set_shader_parameter("print_dried", DRIED * share * (0.35 + 0.65 * share))
	_material.set_shader_parameter("print_soft", smoothstep(0.0, 1.0, 1.0 - _since / FOCUS_SECONDS))
