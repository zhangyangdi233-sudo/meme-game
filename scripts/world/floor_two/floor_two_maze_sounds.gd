class_name FloorTwoMazeSounds
extends "res://scripts/world/floor_two/floor_two_speakers.gd"
## What the maze does, heard where it happens: what its rules tell (`FloorTwoRules.sounded`), the lift tower that turns its
## back, the storeys above it that come straight, the drinks machines and the cart (`FloorTwoSlips`). This node stands in
## the maze and has its axes. The place itself, the soles and the breath are the player's own (`HotelSounds`,
## `BodySound`); what this does to them goes into their breath.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Side = preload("res://scripts/world/floor_two/floor_two_side.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")
const Car = preload("res://scripts/world/elevator_car.gd")

const KINDS := {
	"sets": [-7.0, 6.0], "tower_turns": [-1.0, 5.0], "tower_stands": [-5.0, 7.0], "draws_out": [-8.0, 7.0], "swells": [-6.0, 9.0],
	"doors_all": [-6.0, 6.0], "lamps_drop": [-11.0, 4.0], "slam": [-9.0, 4.0], "handle": [-17.0, 2.0], "phone_on_steel": [-13.0, 2.6],
	"phone_in_hand": [-24.0, 1.0], "turns_near": [-6.0, 9.0], "turns_far": [-7.0, 22.0], "stands": [-9.0, 12.0], "strikes": [-15.0, 5.0],
	"vend_hum": [-14.0, 1.4], "vend_relay": [-11.0, 2.2], "on_bin": [-13.0, 1.8], "on_bottle": [-15.0, 1.6], "on_flap": [-14.0, 1.8],
	"on_floor": [-15.0, 1.6], "water": [-14.0, 1.5], "back_to_normal": [-10.0, 2.2], "lamp": [-17.0, 2.2], "glass": [-17.0, 1.8],
	"castor": [-20.0, 1.8], "falls": [-9.0, 6.0], "lands": [-6.0, 6.0], "taken": [-15.0, 2.0], "jerks": [-17.0, 2.2],
}
const AT_ONCE := 20
## The bell of the exit carries across the whole floor, only fainter: how loud next to it, and less by each metre.
const BELL_DB := -12.0
const BELL_FADES := 0.05
## The tower turns this fast at most (degrees a second): then its motor is loudest.
const TOWER_RUNS := 70.0
## What has got farther from one picture to the next than it turns in so many seconds has not turned: it is counted anew.
const JUMPS := 0.35
## The last corridor's rings are lighter than the tower: their motor runs so much higher.
const RINGS_PITCH := 1.22
## Round a corner only this much of a noise is left, and nothing above this (Hz).
const ROUND_A_CORNER := 0.22
const CORNER_CUTOFF := 900.0
const MACHINE_FROM := 14.0
## How uneasy the player is at most, what a place does to it when it turns wrong or is put right, and how fast it comes.
const UNEASY := 0.8
const TURNED_WRONG := 0.20
const PUT_RIGHT := -0.14
const UNEASE_A_SECOND := 0.05
## Heard by whoever falls themselves: it is wherever they are.
const AT_THE_EAR := ["falls", "lands", "taken"]
## What takes their breath away, and how much (0 to 1). `BodySound` leaves out what is too weak or comes too soon.
const STARTLES := {&"slam": 0.75, &"grow": 0.55, &"stretch": 0.50, &"haul": 0.40, &"relay": 0.45, &"water": 0.7, &"glass": 0.5}
const STARTLED_BY_PLACE := 0.45

## Somebody catches their breath: how much, 0 to 1.
signal startled(strength: float)

var unease := 0.0
## The player is in the film between two storeys: nothing of the maze is heard there.
var is_away := false
## The drinks machines that words have made silent, or taken away, by their number.
var hushed: Array[int] = []

var _floor: Floor
var _bell := AudioStreamPlayer3D.new()
var _wanted_unease := 0.0
var _tower_was := 0.0
var _tower_speed := 0.0
var _rings_were := 0.0
var _rings_speed := 0.0
var _storeys := {}
var _phone_taken := false


func _init() -> void:
	name = "MazeSounds"


func listen(floor_two: Floor, bus: StringName) -> void:
	_floor = floor_two
	have(KINDS, AT_ONCE, bus)
	_bell.stream = load(Car.DING_PATH) as AudioStream
	_bell.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_bell.bus = bus
	add_child(_bell)
	_floor.rules.sounded.connect(_on_sounded)
	_floor.rules.turned_wrong.connect(_on_turned_wrong)
	_floor.rules.put_right.connect(_on_put_right)
	_floor.slips.sounded.connect(_on_slipped)
	if _floor.outside.doubles != null:
		_floor.outside.doubles.jerked.connect(jerk)
	_tower_was = _floor.rules.exit_back


## What goes on and on, and what no signal tells: once a picture, for `delta` seconds more.
func hear(delta: float) -> void:
	unease = move_toward(unease, _wanted_unease, UNEASE_A_SECOND * delta)
	_hear_machines()
	_hear_tower(delta)
	_hear_rings(delta)
	_hear_storeys()


## The exit goes with the player in it.
func goes() -> void:
	_floor.outside.exit_car.sound_running()


func set_paused(paused: bool) -> void:
	super(paused)
	_bell.stream_paused = paused


func _hear_machines() -> void:
	var here := _here()
	for index in _floor.slips.machines.size():
		var machine := _floor.slips.machines[index]
		var place := _at(machine.place(Vector3(0.0, 0.28, 0.5)))
		var far := here.distance_to(machine.at)
		var clear := 0.0 if is_away or index in hushed else _clear(here, machine.at)
		var near := smoothstep(MACHINE_FROM, MACHINE_FROM * 0.5, far)
		# Its compressor stops with its lamps.
		keep("vend_hum", "machine %d" % index, place, near * clear * smoothstep(0.1, 0.6, machine.light))
		muffle("machine %d" % index, FULL_HZ if clear == 1.0 else CORNER_CUTOFF)
		keep("water", "water %d" % index, place, near * clear * smoothstep(0.0, 0.12, machine.water))


## The tower is heard by how fast it turns.
func _hear_tower(delta: float) -> void:
	var stands := Side.exit_angle(_floor.rules, Side.exit_home(_floor.rules))
	var turned := absf(wrapf(stands - _tower_was, -180.0, 180.0))
	_tower_was = stands
	_tower_speed = _smoothed(_tower_speed, turned if turned < TOWER_RUNS * JUMPS else 0.0, delta)
	var runs := minf(_tower_speed / TOWER_RUNS, 1.0)
	var loud := 0.0 if is_away else smoothstep(0.02, 0.8, runs)
	var here := _here()
	var in_hall := absf(here.x) < Plan.HALL_X and here.y < Plan.HALL_Y and not _floor.rules.in_lobby
	keep("tower_turns", "tower", Vector3(0.0, 1.2, -Plan.TOWER_Y), loud * (1.0 if in_hall else ROUND_A_CORNER), lerpf(0.72, 1.06, runs))
	muffle("tower", FULL_HZ if in_hall else CORNER_CUTOFF)


## The last corridor's rings under the X-ray, heard from where they turn just now.
func _hear_rings(delta: float) -> void:
	var twist := _floor.rules.plan.twist("turning")
	var pulled: float = 1.0 if _floor.rules.is_right("turning") else _floor.rules.pulled["turning"]
	var turned := absf(pulled - _rings_were) * Rules.TURN_HOLD
	_rings_were = pulled
	_rings_speed = _smoothed(_rings_speed, turned if turned < JUMPS else 0.0, delta)
	var way: Vector2 = Plan.HEADINGS[twist.heading]
	var turns := twist.mouth + way * (pulled * twist.rings * twist.ring_length)
	keep("tower_turns", "rings", _at(Vector3(turns.x, turns.y, 1.2)), 0.0 if is_away else smoothstep(0.05, 0.8, _rings_speed), RINGS_PITCH)


## How fast something turns that has turned by so much since the last picture. The rules go on in steps of their own, and some pictures
## show none: only the mean of them is a speed.
func _smoothed(speed: float, turned: float, delta: float) -> float:
	return lerpf(speed, turned / maxf(delta, 0.001), 1.0 - exp(-7.0 * delta))


## The storeys come straight, one after another from the nearest, and their lamps strike. Those that have gone all the way back are heard again.
func _hear_storeys() -> void:
	var rise := _floor.rules.rise
	if rise < 0.0:
		_storeys.clear()
		return
	for step in range(-Side.STOREYS, Side.STOREYS + 1):
		if step == 0:
			continue
		var turned := Side.storey_straight(step, rise)
		if turned <= 0.0:
			_storeys.erase(step)
		elif not _storeys.has(step):
			_storeys[step] = false
			sound("turns_near" if absi(step) <= 3 else "turns_far", _storey(step), 1.0 + 0.018 * clampf(step, -8.0, 12.0))
		elif turned < 0.9:
			_storeys[step] = false
		elif turned >= 1.0 and not _storeys[step]:
			_storeys[step] = true
			sound("strikes", _storey(step), randf_range(0.97, 1.03))


func _on_sounded(what: StringName, how: float) -> void:
	var rules := _floor.rules
	var over_head := _at(Vector3(rules.x, rules.y, 2.1))
	match what:
		&"ding":
			_bell.position = Vector3(0.0, 1.9, -Plan.TOWER_Y)
			_bell.volume_db = BELL_DB + linear_to_db(1.0 / (1.0 + how * BELL_FADES))
			_bell.attenuation_filter_cutoff_hz = lerpf(FULL_HZ, 1800.0, smoothstep(6.0, 30.0, how))
			_bell.play()
		&"doors":
			_floor.outside.exit_car.sound_doors()
		&"stick":
			# A place is put right, or the phone is picked up.
			if rules.has_phone and not _phone_taken:
				_phone_taken = true
				sound("handle", _before(0.5, 1.0), 1.5)
			else:
				sound("sets", _before(2.0, 1.2), randf_range(0.97, 1.03))
		&"clack":
			sound("lamps_drop", over_head, randf_range(0.94, 1.04))
		&"slam":
			sound("slam", _before(1.0, 1.1), randf_range(0.96, 1.04))
		&"stretch":
			sound("draws_out", _before(3.0, 1.0))
		&"grow":
			sound("swells", _before(2.0, 1.6))
		&"lock":
			sound("tower_stands", Vector3(0.0, 1.2, -Plan.TOWER_Y))
		&"buzz":
			if how > 0.0:
				var lies: Vector3 = Rules.CALLS[rules.call_place]
				sound("phone_on_steel", _at(lies))
			else:
				sound("phone_in_hand", _before(0.35, 1.15))
	startled.emit(STARTLES.get(what, 0.0))


func _on_slipped(what: StringName, place: Vector3, how: float) -> void:
	var at := _at(place)
	match what:
		&"relay":
			sound("vend_relay", at)
		&"never_was":
			sound("back_to_normal", at)
		&"lamp", &"tubes":
			sound("lamp", at, randf_range(0.95, 1.05), linear_to_db(maxf(how, 0.1)))
		&"glass":
			sound("glass", at)
			sound("castor", at)
		&"bottle_on_bin", &"bottle_on_bottle", &"bottle_on_flap", &"bottle_on_floor", &"bottle_on_bin_wall":
			var kind := String(what).trim_prefix("bottle_")
			sound(kind if has_kind(kind) else "on_bin", at, randf_range(0.92, 1.10), linear_to_db(clampf(how, 0.05, 1.0)))
	startled.emit(STARTLES.get(what, 0.0))


## The player falls (`FloorTwoFall`): the air at the microphone, the blow, and the hands that take the camera up again.
func fall(what: StringName) -> void:
	if String(what) in AT_THE_EAR:
		sound_at_ear(String(what))


## One of the things that got stuck has moved on by a jerk (`FloorTwoDoubles`).
func jerk(place: Vector3) -> void:
	sound("jerks", _at(place), randf_range(0.9, 1.12))


func _on_turned_wrong(place: String) -> void:
	_wanted_unease = minf(_wanted_unease + TURNED_WRONG, UNEASY)
	if place == "doors":
		sound("doors_all", _before(2.5, 1.2))
	startled.emit(STARTLED_BY_PLACE)


func _on_put_right(_place: String) -> void:
	_wanted_unease = maxf(_wanted_unease + PUT_RIGHT, 0.0)


func _here() -> Vector2:
	return Vector2(_floor.rules.x, _floor.rules.y)


## 1 if one could see from there to there along a corridor, else what comes round the corner.
static func _clear(from: Vector2, to: Vector2) -> float:
	var off := (to - from).abs()
	return 1.0 if minf(off.x, off.y) < 1.3 else ROUND_A_CORNER


## So far before the player, so high.
func _before(metres: float, height: float) -> Vector3:
	var rules := _floor.rules
	return _at(Vector3(rules.x - sin(rules.yaw) * metres, rules.y + cos(rules.yaw) * metres, height))


static func _storey(step: int) -> Vector3:
	return Vector3(0.0, 3.0 * step + (1.6 if step <= 0 else 0.2), -Plan.TOWER_Y)


## The plan's x, y and height in Godot's axes.
static func _at(place: Vector3) -> Vector3:
	return Vector3(place.x, place.z, -place.y)
