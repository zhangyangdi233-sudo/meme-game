extends ColorRect
## The moment in which the player's own sight goes over into the picture of the elevator's security camera: it tears into square pieces, and piece by
## piece the other picture is there (shaders/elevator_ride_tear.gdshader). It lies over everything on the screen that is drawn before it.

const SHADER := preload("res://shaders/elevator_ride_tear.gdshader")
const ViewScript := preload("res://scripts/world/elevator_ride_view.gd")

## How long it takes (seconds), and how many times a second the pieces fall anew.
const SECONDS := 0.46
const STEPS_PER_SECOND := 14.0
## When the first and the last piece goes over, and how hard it is torn at which moment, both as shares of SECONDS.
const GOES := Vector2(0.18, 0.80)
const TORN: Array[Vector2] = [Vector2(0.0, 0.35), Vector2(0.15, 0.8), Vector2(0.45, 1.0), Vector2(0.75, 0.7), Vector2(1.0, 0.25)]

var _since := -1.0
var _sheet: ShaderMaterial


func build(view: ElevatorRideView) -> void:
	name = "ElevatorRideTear"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_sheet = ShaderMaterial.new()
	_sheet.shader = SHADER
	_sheet.set_shader_parameter("taken", view.picture())
	material = _sheet


func begin(view: ElevatorRideView) -> void:
	_since = 0.0
	visible = true
	_show(view)


## Answers whether it is still tearing.
func advance(delta: float, view: ElevatorRideView) -> bool:
	if _since < 0.0:
		return false
	_since += delta
	if _since >= SECONDS:
		_since = -1.0
		visible = false
		return false
	_show(view)
	return true


## How much of the screen is the security camera's picture `share` of the way through.
static func gone(share: float) -> float:
	return smoothstep(GOES.x, GOES.y, share)


static func torn(share: float) -> float:
	for index in range(1, TORN.size()):
		if share <= TORN[index].x:
			return lerpf(TORN[index - 1].y, TORN[index].y, inverse_lerp(TORN[index - 1].x, TORN[index].x, share))
	return 0.0


func _show(view: ElevatorRideView) -> void:
	# It holds each of its steps: a picture that tears anew in every frame is only noise.
	var number := floorf(_since * STEPS_PER_SECOND)
	var share := number / STEPS_PER_SECOND / SECONDS
	var seen := get_viewport_rect().size
	_sheet.set_shader_parameter("gone", gone(share + 0.5 / STEPS_PER_SECOND / SECONDS))
	_sheet.set_shader_parameter("torn", torn(share))
	_sheet.set_shader_parameter("step_of", number + 1.0)
	_sheet.set_shader_parameter("aspect", seen.x / maxf(seen.y, 1.0))
	_sheet.set_shader_parameter("lies_at", view.picture_lies_at())
	_sheet.set_shader_parameter("taken_share", view.picture_share())
