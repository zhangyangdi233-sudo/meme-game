class_name HotelVisit
extends ElevatorRideLevel
## Floor two as the elevator finds it: the hotel. It is read on a thread of its own while the player is still somewhere else, and stands before the
## doors when they open (`ElevatorRideCrossing`). Behind the shut doors already it takes the player's camera into their hands (`BodyCamera`). Once the
## player has stepped over the threshold, they lean over the parapet when they look down the well, and they hear the house, their feet, their clothes
## and their breath.
## Whoever moves the player says where the body is after each tick (`walked`) and where they look in each frame (`look`).

const ElevatorCarScript = preload("res://scripts/world/elevator_car.gd")
const HotelFloorScript = preload("res://scripts/world/hotel_floor.gd")
const HotelSoundsScript = preload("res://scripts/world/hotel_sounds.gd")
const BodyCameraScript = preload("res://scripts/world/body_camera.gd")
const BodyLensScript = preload("res://scripts/world/body_lens.gd")
const BodySoundScript = preload("res://scripts/world/body_sound.gd")
const SteadyPaceScript = preload("res://scripts/world/steady_pace.gd")
const StockScript = preload("res://scripts/world/hotel_stock.gd")
const OneFileScript = preload("res://scripts/world/one_file.gd")
const UploadGuardScript = preload("res://scripts/world/upload_guard.gd")

## The hotel's room doors are real ones, 80 cm wide: the player is a little slimmer here than in the basement.
const BODY_RADIUS := 0.27
const EYE_HEIGHT := 1.56
## How near and how far the player's camera sees (metres), and its field of view without the lens.
const SIGHT := Vector2(0.04, 160.0)
const BARE_FOV := 68.0
## The car's picture was made to be looked at as it is; here a camera films it. This is the exposure (stops) at which the camera makes the same
## picture of it: the smaller, the brighter the car stands beside the hotel's lamps.
const CAR_EXPOSURE := 3.3
## What falls out of the open doors onto the hall's carpet: how strong on white paper, in the hotel's measure, and its colour as the camera sees it.
const SPILL := 0.11
const SPILL_COLOR := Color(1.0, 0.86, 0.62)
## The shut landing doors are lit by the hall, not by the car; how far shut (0 to 1) they are when that begins.
const LANDING_LIGHT := 0.30
const LANDING_FROM := 0.7
## The parapet round the well, outside, along x and along the way ahead (metres), and how thick it is.
const WELL := Rect2(-3.35, 3.6, 6.7, 4.9)
const PARAPET := 0.15
## Somebody who stands against it and looks down leans over: how far past it their eyes get, how far from a corner they have to be, and how eagerly
## the body follows (1/s).
const LEANS_PAST := 0.10
const LEANS_FROM_CORNER := 0.55
const LEANS := 3.6
## The hotel's sound comes in with the first steps into it (seconds).
const LET_IN_SECONDS := 1.6
## A blow weaker than this makes no sound of its own.
const HEARD_BLOW := 0.12

## The plain room stands for the hotel even where the hotel is at hand: for the tests of that room.
static var left_out := false
## A hotel that is still being read, though nobody waits for it any more: whoever comes next takes it over. Two are never read at the same time;
## the engine loses count of its tasks then.
static var unclaimed: Reading

var hotel: HotelFloor
var environment: Environment
var filming: BodyCamera
var sounds: HotelSounds
var body_sound: BodySound
## Draws smaller while the computer cannot keep up. Off for a recorder, which takes its time.
var keeps_pace := true
## What was read stays in memory after the player has left, for one who comes again at once.
var stays_read := false

var _reading: Reading
var _kept: Kept
var _camera: Camera3D
var _received := false
var _car: ElevatorCar
var _spill: SpotLight3D
var _feet := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _lean := Vector3.ZERO
var _let_in := 0.0
var _handed_over := false
var _pace := SteadyPaceScript.new()


## The hotel while it is read from the disk, by one of the engine's threads.
class Reading extends RefCounted:
	var hotel: HotelFloor = HotelFloorScript.new()
	var _file := OneFileScript.new(hotel.load_level)

	func is_over() -> bool:
		return _file.is_over()

	## Waits for it and throws it away.
	func discard() -> void:
		UploadGuardScript.hurry = true
		_file.wait()
		UploadGuardScript.hurry = false
		hotel.free()
		StockScript.forget(HotelFloorScript.HOME)


## Lets a hotel go that nobody waits for any more, once it has been read; unless somebody comes for it before that.
class Farewell extends Node:
	var reading := HotelVisit.unclaimed

	func _process(_delta: float) -> void:
		if HotelVisit.unclaimed != reading or reading.is_over():
			queue_free()

	func _exit_tree() -> void:
		if HotelVisit.unclaimed == reading:
			HotelVisit.unclaimed = null
			reading.discard()


## How the player's view and body were before.
class Kept extends RefCounted:
	var draws := false
	var msaa: Viewport.MSAA
	var smoothing: Viewport.ScreenSpaceAA
	var near: float
	var far: float
	var attributes: CameraAttributes
	var capsule: CapsuleShape3D
	var radius: float


## Whether the hotel is there at all: its surfaces and its light are too large for every copy of the project.
static func is_here() -> bool:
	return not left_out and ResourceLoader.exists(HotelFloorScript.HOME + "/level.scn")


func build() -> void:
	name = "Hotel"
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	BodyLensScript.leave_picture_alone(environment)
	_reading = unclaimed if unclaimed != null else Reading.new()
	unclaimed = null


func is_built() -> bool:
	if _reading != null and _reading.is_over():
		hotel = _reading.hotel
		_reading = null
	return hotel != null and hotel.level != null


## The hotel is before the doors, and they are still shut.
func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	add_child(hotel)
	hotel.place()
	filming = BodyCameraScript.new()
	add_child(filming)
	sounds = HotelSoundsScript.new()
	add_child(sounds)
	body_sound = BodySoundScript.new()
	add_child(body_sound)
	body_sound.listen_to(filming)
	filming.stepped.connect(sounds.step)
	filming.struck.connect(_on_struck)
	_kept = Kept.new()


func take_camera(camera: Camera3D, car: ElevatorCar) -> void:
	_kept.near = camera.near
	_kept.far = camera.far
	_kept.attributes = camera.attributes
	_camera = camera
	camera.near = SIGHT.x
	camera.far = SIGHT.y
	camera.attributes = null
	filming.wear(camera, environment)
	filming.put(global_position)
	_car = car
	_film_car()
	hotel.leave_out_far_storeys()


func receive(body: CharacterBody3D, camera: Camera3D, car: ElevatorCar) -> void:
	if _camera == null:
		take_camera(camera, car)
	_received = true
	_kept.capsule = body.shape_owner_get_shape(body.get_shape_owners()[0], 0) as CapsuleShape3D
	_kept.radius = _kept.capsule.radius
	_kept.capsule.radius = BODY_RADIUS
	_feet = body.position
	filming.put(body.position)


func walked(feet: Vector3, on_floor: bool, delta: float) -> void:
	_feet = feet
	filming.moved(feet, on_floor, delta)


func keep_step(gone: float) -> void:
	if gone >= 0.0 and filming.seen_step < 0.0:
		filming.shake.fall_in(gone)
	filming.seen_step = gone


func look(yaw: float, pitch: float) -> void:
	_yaw = yaw
	_pitch = pitch


func is_filmed() -> bool:
	return _camera != null


func set_paused(paused: bool) -> void:
	if not is_node_ready():
		return
	set_process(not paused)
	sounds.set_paused(paused)
	body_sound.set_paused(paused)


func dismiss(tree: SceneTree) -> void:
	if not is_built() and _reading != null:
		unclaimed = _reading
		_reading = null
		tree.root.add_child.call_deferred(Farewell.new())
	queue_free()


## Somebody else films the player from now on, with `hands`. The hotel stays their ears: its sounds and their breath go on, and whoever has the
## player now says where they are (`sounds.hear_in`, `body_sound.breathe`). Its rooms may go (`clear_rooms`).
func hand_over(hands: BodyCamera) -> void:
	_handed_over = true
	_let_in = 1.0
	sounds.let_in(1.0)
	filming.take_off()
	filming.stepped.disconnect(sounds.step)
	filming.struck.disconnect(_on_struck)
	body_sound.listen_to(hands)
	hands.stepped.connect(sounds.step)
	hands.struck.connect(_on_struck)


func clear_rooms() -> void:
	hotel.queue_free()
	hotel = null
	StockScript.forget(HotelFloorScript.HOME)


## Puts the lens away, or takes it up again: for whoever wants to see the hotel as it is.
func wear_lens(worn: bool) -> void:
	if worn == filming.is_worn() or _camera == null:
		return
	if worn:
		filming.wear(_camera, environment)
	else:
		filming.take_off()
		_camera.fov = BARE_FOV


## How far the eyes are from where they would be, because the player at `feet` leans over the parapet to look down the well.
func lean(feet: Vector3, yaw: float, pitch: float) -> Vector3:
	var at := Vector2(feet.x, -feet.z)
	var edge := at.clamp(WELL.position, WELL.end)
	var way := edge - at
	var far := way.length()
	if far < 0.05 or far > 0.8:
		return Vector3.ZERO
	var into := way / far
	var ahead := Vector2(-sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
	var along := edge.x if absf(into.y) > 0.7 else edge.y - WELL.get_center().y
	var side := (WELL.size.x if absf(into.y) > 0.7 else WELL.size.y) * 0.5 - absf(along)
	var much := (1.0 - smoothstep(0.45, 0.8, far)) * smoothstep(0.25, 0.75, ahead.dot(into)) * maxf(smoothstep(8.0, 38.0, -pitch), smoothstep(18.0, 46.0, pitch)) * smoothstep(0.2, LEANS_FROM_CORNER, side)
	var reach := (far + PARAPET + LEANS_PAST) * much
	return Vector3(into.x * reach, -0.05 * much, -into.y * reach)


func _process(delta: float) -> void:
	_draw_finely()
	if _camera == null or _handed_over:
		return
	if keeps_pace:
		var lines := SteadyPaceScript.picture_of(get_viewport()).y
		_pace.keep(get_viewport(), clampf(BodyCameraScript.LINES / maxf(lines, 1.0), 0.5, 1.0) if filming.is_worn() else 1.0, delta)
	# Whoever takes the camera along the ride's way has left it where it was seen last.
	if to_local(_camera.global_position).z < 0.0:
		hotel.draw_next_storeys()
	var here := to_local(_feet)
	filming.follow(_yaw, _pitch, delta)
	if not filming.is_worn():
		_camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(_pitch), deg_to_rad(_yaw), 0.0)), _feet + Vector3(0.0, EYE_HEIGHT, 0.0))
	_spill.light_energy = SPILL * _car.doors_open
	if not _received:
		return
	_lean = _lean.lerp(lean(here, _yaw, _pitch), 1.0 - exp(-LEANS * delta))
	_camera.global_position += _lean
	_let_in = minf(1.0, _let_in + delta / LET_IN_SECONDS)
	sounds.let_in(_let_in)
	sounds.hear(here, delta)
	body_sound.breathe(filming.shake.breath_phase(), filming.shake.exertion())
	_car.set_light_level(lerpf(1.0, LANDING_LIGHT, smoothstep(LANDING_FROM, 1.0, 1.0 - _car.doors_open)))


## Several samples a pixel, for the thin steel and the joints. It is so from the first picture on, behind the shut doors: a change makes the graphics
## card prepare everything anew. By then whoever owns the picture has done with the level that was left.
func _draw_finely() -> void:
	var view := get_viewport()
	if not _kept.draws:
		_kept.draws = true
		_kept.msaa = view.msaa_3d
		_kept.smoothing = view.screen_space_aa
	view.msaa_3d = Viewport.MSAA_4X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


func _exit_tree() -> void:
	if _kept == null:
		return
	if _kept.draws:
		get_viewport().msaa_3d = _kept.msaa
		get_viewport().screen_space_aa = _kept.smoothing
	if is_instance_valid(_camera):
		if not _handed_over:
			filming.take_off()
		_camera.near = _kept.near
		_camera.far = _kept.far
		_camera.attributes = _kept.attributes
	if _kept.capsule != null:
		_kept.capsule.radius = _kept.radius
	_camera = null
	_kept = null
	if not stays_read:
		StockScript.forget(HotelFloorScript.HOME)


func _notification(what: int) -> void:
	# It may go while it is still being read, or before it ever stood anywhere.
	if what != NOTIFICATION_PREDELETE:
		return
	if _reading != null:
		_reading.discard()
	if is_instance_valid(hotel) and hotel.get_parent() == null:
		hotel.free()
		if not stays_read:
			StockScript.forget(HotelFloorScript.HOME)


func _on_struck(strength: float) -> void:
	if strength > HEARD_BLOW:
		sounds.strike(strength)


## The car's colours become light that the camera turns back into the same colours, at `CAR_EXPOSURE` and its white balance.
func _film_car() -> void:
	_spill = _car.get_node("ElevatorSpill") as SpotLight3D
	_spill.light_specular = 1.0
	var cast := Color(SPILL_COLOR.srgb_to_linear())
	var balance := BodyLensScript.WHITE_BALANCE
	cast = Color(cast.r / balance.x, cast.g / balance.y, cast.b / balance.z)
	var most := maxf(cast.r, maxf(cast.g, cast.b))
	_spill.light_color = Color(cast.r / most, cast.g / most, cast.b / most).linear_to_srgb()
	var grade := PackedFloat32Array()
	for step in ElevatorCarScript.GRADE_KNOTS:
		var shown := Color(1.0, 1.0, 1.0) * (ElevatorCarScript.GRADE_REACH * step / (ElevatorCarScript.GRADE_KNOTS - 1.0))
		grade.append(_light_for(shown.linear_to_srgb().r * 255.0) / pow(2.0, CAR_EXPOSURE))
	for node: Node in _car.find_children("*", "MeshInstance3D", true, false):
		var material := (node as MeshInstance3D).material_override as ShaderMaterial
		if material == null:
			continue
		material.set_shader_parameter("grade", grade)
		material.set_shader_parameter("grade_in", Basis.IDENTITY)
		material.set_shader_parameter("grade_out", Basis.from_scale(Vector3.ONE / balance))


## How much light after the exposure the camera turns into this code value.
func _light_for(code: float) -> float:
	var curve := BodyLensScript.CURVE
	if code <= curve[0].y:
		return curve[0].x * code / curve[0].y
	for index in curve.size() - 1:
		if code <= curve[index + 1].y:
			var share := (code - curve[index].y) / (curve[index + 1].y - curve[index].y)
			return exp(lerpf(log(curve[index].x), log(curve[index + 1].x), share))
	return curve[-1].x
