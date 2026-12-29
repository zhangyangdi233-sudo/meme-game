class_name FloorTwoFilm
extends Node
## Floor two as it is meant to be seen: filmed by the one who walks through it. This builds a `FloorTwo` so that its light
## is what `BodyLens` measures, gives its camera the walk, the breath and the hands of `BodyCamera`, and lets lens, glow,
## exposure and grain go over the X-ray's frame and what is round it alike. Nothing of the floor's rules is changed.
##
##     var film := FloorTwoFilm.new()
##     add_child(film)
##     film.build(floor_two)          # instead of floor_two.build()
##     hud.bend = film.on_glass       # what is drawn round the frame follows the lens
##
## Without the renderer it needs, the floor is built as it is and only the hands are left.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Xray = preload("res://scripts/world/floor_two/floor_two_xray.gd")
const Body = preload("res://scripts/world/body_camera.gd")
const Lens = preload("res://scripts/world/body_lens.gd")

## The white box's light in the lens's measure: a lit wall of the hotel sends out about 0.02, under orange lamps.
const WHITEBOX_LIGHT := 0.034
## What is left of the shake for players who asked for less motion.
const CALM := 0.25

## The hands and the lens: `body.shake.amount`, `body.lens.glow` and the rest are there to be turned.
var body := Body.new()
## Where the X-ray's frame is on the screen (0 to 1 from the left upper corner): the key's, or where the player's hands hold it.
var frame := Rules.KEY_FRAME
## How much wider than the lens's own the picture is for a moment (1: not at all), as while the elevator's camera comes closer.
var widened := 1.0
## How much the hands shake, for whoever films a place in a way of its own (1: as they do).
var shakes := 1.0

var _floor: Floor


func _init() -> void:
	name = "FloorTwoFilm"
	add_child(body)


## `before_lens` are effects that belong to what is filmed, as `BodyCamera.wear` takes them; they come after the X-ray's.
func build(floor_two: Floor, before_lens: Array[CompositorEffect] = []) -> void:
	_floor = floor_two
	body.every_frame = true
	body.carries = false
	floor_two.moved.connect(_on_moved)
	if RenderingServer.get_rendering_device() == null:
		floor_two.build()
		return
	var environment := film_environment()
	var pieces := Pieces.new()
	pieces.set_for_film(Vector3.ONE * WHITEBOX_LIGHT / Lens.WHITE_BALANCE)
	floor_two.build(environment, pieces)
	var xray := Xray.new()
	floor_two.film_through(xray)
	var effects: Array[CompositorEffect] = [xray]
	effects.append_array(before_lens)
	body.wear(floor_two.camera, environment, effects)


## The hands that have filmed the player until now go on in this floor's: nothing of their movement is lost. `by` carries what
## they know of places into the floor's own axes.
func take_over(hands: Body, by: Transform3D) -> void:
	body.take_over(hands, by)
	_measure()
	_floor.sway = body.sway()


## Whether the picture goes through the lens.
func is_filmed() -> bool:
	return body.is_worn()


## Where a point of the picture the engine draws lies in the finished one, both 0 to 1 from the left upper corner.
func on_glass(at: Vector2) -> Vector2:
	return Lens.flat_to_picture(at, _floor.rules.aspect, body.lens.bow) if is_filmed() else at


## All the light is in the pieces, and all that is made of it is the lens's business.
static func film_environment() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	Lens.leave_picture_alone(environment)
	return environment


## How much of the floor is in the picture, and where the X-ray's frame is in it.
func _measure() -> void:
	var rules := _floor.rules
	if is_filmed():
		rules.fov = 2.0 * rad_to_deg(atan(tan(deg_to_rad(Lens.flat_fov(rules.aspect)) * 0.5) * widened))
		rules.frame = flat_frame(rules.aspect, body.lens.bow, frame)
	else:
		rules.frame = frame


func _on_moved(delta: float) -> void:
	var rules := _floor.rules
	film_at(Vector3(rules.x, rules.y, rules.raised), rules.yaw, rules.pitch, rules.holding, not rules.done, delta)


## The hands after a moment of `delta` seconds, wherever the player is: their feet in the plan's axes, where they look
## (radians), whether they hold the X-ray up and whether they walk by themselves.
func film_at(feet: Vector3, yaw: float, pitch: float, holding: bool, walking: bool, delta: float) -> void:
	_measure()
	body.shake.amount = shakes * (CALM if _floor.rules.calm else 1.0)
	body.shake.steady = 1.0 if holding else 0.0
	# The plan's x, y and up are Godot's x, -z and y.
	body.moved(Vector3(feet.x, feet.z, -feet.y), walking, delta)
	body.follow(rad_to_deg(yaw), rad_to_deg(pitch), delta)
	_floor.sway = body.sway()


## The X-ray's frame in the picture the engine draws, so that its corners are where they were asked for in the finished one.
static func flat_frame(aspect: float, bow: float, asked: Rect2 = Rules.KEY_FRAME) -> Rect2:
	var from := Lens.picture_to_flat(asked.position, aspect, bow)
	var to := Lens.picture_to_flat(asked.end, aspect, bow)
	return Rect2(from, to - from)
