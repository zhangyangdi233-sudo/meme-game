class_name BodyShake
extends RefCounted
## How a camera moves that somebody carries in front of their face through a hotel they want to get out of: the gait, the
## foot falls ringing through the arms, the hands' own tremble, the breath, the body leaning into a turn and a blow
## against a wall. Walking, it shakes as much as the phone did in the planner's own clips of the hotel (measured from
## them: 0.3 degrees of nod, 0.8 of pan, 0.7 of roll); running, as much as in the hotel film.
## Nobody's position or look is changed here: it says how far the picture is off (`offset`, `turn`) and how the view
## trails the look (`look`). `steady` calms it all, for the moments when the player holds the frame up and must see.

## Metres and degrees at a walk and at a run: the head's drop and lean, the push along the way, nod, pan and roll.
const DROP := Vector2(0.021, 0.034)
const LEAN := Vector2(0.020, 0.030)
const PUSH := Vector2(0.007, 0.018)
const NOD := Vector2(0.55, 1.90)
const PAN := Vector2(1.45, 2.00)
const ROLL := Vector2(1.25, 2.10)
## What a foot fall sets ringing: how fast (Hz), how much of it is damped, how far at a walk and at a run (degrees).
const NOD_RING := [[8.5, 0.17, 0.40, 1.50], [17.0, 0.12, 0.10, 0.50]]
const PAN_RING := [[7.2, 0.19, 0.26, 1.00], [19.0, 0.12, 0.07, 0.32]]
const ROLL_RING := [[6.4, 0.20, 0.40, 1.30]]
## The hands: how fast they wander (Hz) and how far (degrees) at full strength; what of it is left standing and walking.
const WANDER_HZ := [0.41, 0.95, 2.05, 4.8, 9.1]
const WANDER_NOD := [0.55, 0.34, 0.20, 0.10, 0.055]
const WANDER_PAN := [0.70, 0.36, 0.20, 0.10, 0.050]
const WANDER_ROLL := [0.55, 0.28, 0.14, 0.06, 0.030]
const WANDER_STANDING := 0.34
const WANDER_WALKING := 0.55
## The breath: turns of it per second at rest and out of breath, how far it lifts the camera (metres) and nods it.
const BREATH_HZ := Vector2(0.27, 0.68)
const BREATH_LIFT := Vector2(0.0022, 0.0075)
const BREATH_NOD := Vector2(0.09, 0.40)
## Seconds until a run has taken the breath away, and until it is back.
const TIRES := 5.5
const RECOVERS := 13.0
## The look: the camera trails it like a weight on a spring, a touch too far and back (Hz, damping), stiffer when steady.
const TRAIL_HZ := Vector2(4.6, 7.5)
const TRAIL_DAMPING := Vector2(0.74, 1.0)
## Degrees of roll for a turn of one degree a second, and the most of it.
const LEAN_IN := 0.0105
const LEAN_IN_MOST := 2.4
## The body's weight when it sets off, stops or steps aside: degrees for a change of 1 m/s2, the most, how it swings back.
const WEIGHT := 0.075
const WEIGHT_MOST := 1.25
const WEIGHT_HZ := 1.5
const WEIGHT_DAMPING := 0.40
## A blow against something: how it rings (nod, pan, roll: Hz, damping, degrees at full strength).
const BLOW := [[4.6, 0.22, 5.2], [5.4, 0.20, 2.4], [3.8, 0.24, 3.8]]
## How fast the shake follows the feet (1/s).
const FOLLOW := 7.0
## No two steps are alike: how different in weight.
const UNEVEN := 0.38
## A jump longer than this in one tick is no step.
const FARTHEST_STEP := 0.6

## All of it together: 0 none, 1 as filmed. For players who get seasick.
var amount := 1.0
## 0 the camera hangs loose, 1 both hands hold it still.
var steady := 0.0
var walk_speed := 3.3
var sprint_speed := 6.105

var _gait := 0.0
var _run := 0.0
var _calm := 0.0
var _steps := 0.0
var _side := 1.0
var _step_weight := 1.0
var _next_weight := 1.0
var _exertion := 0.0
var _breath := 0.0
var _clock := 0.0
var _last_position := Vector3.ZERO
var _has_position := false
var _velocity := Vector2.ZERO
var _tilt := Vector2.ZERO
var _tilt_speed := Vector2.ZERO
var _look := Vector2.ZERO
var _look_speed := Vector2.ZERO
var _has_look := false
var _lean_in := 0.0
var _rings: Array[Ring] = []
var _blows: Array[Ring] = []
var _random := RandomNumberGenerator.new()


## Something that rings after a blow and dies away, exact at any frame rate.
class Ring extends RefCounted:
	var at := 0.0
	var speed := 0.0
	var _turns: float
	var _fades: float
	var _own: float

	func _init(hz: float, damping: float) -> void:
		_own = TAU * hz
		_fades = damping * _own
		_turns = _own * sqrt(1.0 - damping * damping)

	func strike(size: float) -> void:
		speed += size * _own

	func advance(delta: float) -> void:
		var left := exp(-_fades * delta)
		var c := cos(_turns * delta)
		var s := sin(_turns * delta)
		var next := left * (at * c + (speed + _fades * at) / _turns * s)
		speed = left * (speed * c - (_fades * speed + _own * _own * at) / _turns * s)
		at = next


func _init(seed_ := 1010) -> void:
	_random.seed = seed_
	for ring: Array in NOD_RING + PAN_RING + ROLL_RING:
		_rings.append(Ring.new(ring[0], ring[1]))
	for blow: Array in BLOW:
		_blows.append(Ring.new(blow[0], blow[1]))


## The player begins somewhere else, or has been carried off with everything round them.
func reset() -> void:
	_has_position = false
	_has_look = false
	_gait = 0.0
	_run = 0.0
	_velocity = Vector2.ZERO
	_tilt = Vector2.ZERO
	_tilt_speed = Vector2.ZERO
	_look_speed = Vector2.ZERO
	_lean_in = 0.0
	for ring in _rings + _blows:
		ring.at = 0.0
		ring.speed = 0.0


func carry(by: Transform3D) -> void:
	_last_position = by * _last_position


## One tick. `walking`: on their feet and free to move; `stride`: metres between two foot falls at this speed; `contact`:
## how far the footsteps that sound are in their step (0 to 1), below zero when none sound; `yaw`, `pitch`: the look.
func advance(position: Vector3, walking: bool, stride: float, delta: float, contact: float, yaw: float, pitch: float) -> void:
	if delta <= 0.0:
		return
	_clock = fmod(_clock + delta, 4000.0)
	var moved := Vector2(position.x - _last_position.x, position.z - _last_position.z) if _has_position else Vector2.ZERO
	_last_position = position
	_has_position = true
	if moved.length() > FARTHEST_STEP or not walking:
		moved = Vector2.ZERO
	var speed := moved.length() / delta
	var run := clampf((speed - walk_speed) / maxf(sprint_speed - walk_speed, 0.1), 0.0, 1.0)
	var follow := 1.0 - exp(-FOLLOW * delta)
	_gait = lerpf(_gait, minf(speed / walk_speed, 1.0), follow)
	_run = lerpf(_run, run, follow)
	_calm = lerpf(_calm, clampf(steady, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	_exertion = move_toward(_exertion, 1.0, delta / TIRES * run) if run > 0.3 else move_toward(_exertion, 0.0, delta / RECOVERS * (1.0 - 0.5 * minf(_gait, 1.0)))
	_breath = fmod(_breath + delta * lerpf(BREATH_HZ.x, BREATH_HZ.y, _exertion), 1.0)
	var before := floorf(_steps)
	_steps += moved.length() / maxf(stride, 0.1)
	if contact >= 0.0:
		_steps = roundf(_steps - contact) + contact
	if floorf(_steps) != before and _gait > 0.08:
		_foot_falls()
	for ring in _rings + _blows:
		ring.advance(delta)
	_tip(moved / delta, yaw, delta)
	_trail(Vector2(pitch, yaw), delta)


## A blow: `strength` 1 is running into a wall; `aside` -1 from the left to 1 from the right.
func strike(strength: float, aside := 0.0) -> void:
	_blows[0].strike(-BLOW[0][2] * strength)
	_blows[1].strike(BLOW[1][2] * strength * (aside if absf(aside) > 0.2 else _side))
	_blows[2].strike(BLOW[2][2] * strength * (aside if absf(aside) > 0.2 else _side))


func _foot_falls() -> void:
	_side = -_side
	_step_weight = _next_weight
	_next_weight = clampf(1.0 + _random.randfn(0.0, UNEVEN * 0.62), 1.0 - UNEVEN, 1.0 + UNEVEN)
	var index := 0
	for ring: Array in NOD_RING:
		_rings[index].strike(_between(Vector2(ring[2], ring[3])) * _gait * _step_weight * (1.0 if index == 0 else _either()) * _random.randf_range(0.8, 1.2))
		index += 1
	for ring: Array in PAN_RING + ROLL_RING:
		_rings[index].strike(_between(Vector2(ring[2], ring[3])) * _gait * _step_weight * _either() * _random.randf_range(0.8, 1.2))
		index += 1


func _either() -> float:
	return 1.0 if _random.randf() < 0.5 else -1.0


## The value between a walk's and a run's.
func _between(pair: Vector2) -> float:
	return lerpf(pair.x, pair.y, _run)


func _tip(velocity: Vector2, yaw: float, delta: float) -> void:
	var change := (velocity - _velocity) / delta
	_velocity = velocity
	var facing := deg_to_rad(yaw)
	var ahead := change.dot(Vector2(-sin(facing), -cos(facing)))
	var aside := change.dot(Vector2(cos(facing), -sin(facing)))
	var pull := (Vector2(ahead, aside) * WEIGHT).limit_length(WEIGHT_MOST)
	var stiff := pow(TAU * WEIGHT_HZ, 2.0)
	var left := minf(delta, 0.1)
	while left > 0.0:
		var slice := minf(left, 1.0 / 120.0)
		_tilt_speed += ((pull - _tilt) * stiff - _tilt_speed * 2.0 * WEIGHT_DAMPING * TAU * WEIGHT_HZ) * slice
		_tilt += _tilt_speed * slice
		left -= slice


func _trail(look_: Vector2, delta: float) -> void:
	if not _has_look:
		_look = look_
		_has_look = true
	# The short way round.
	_look.y = look_.y - wrapf(look_.y - _look.y, -180.0, 180.0)
	if amount <= 0.0:
		_look = look_
		_look_speed = Vector2.ZERO
		_lean_in = 0.0
		return
	var own := TAU * lerpf(TRAIL_HZ.x, TRAIL_HZ.y, _calm)
	var damping := lerpf(TRAIL_DAMPING.x, TRAIL_DAMPING.y, _calm)
	var left := minf(delta, 0.1)
	while left > 0.0:
		var slice := minf(left, 1.0 / 240.0)
		_look_speed += ((look_ - _look) * own * own - _look_speed * 2.0 * damping * own) * slice
		_look += _look_speed * slice
		left -= slice
	var lean := clampf(_look_speed.y * LEAN_IN, -LEAN_IN_MOST, LEAN_IN_MOST)
	_lean_in = lerpf(_lean_in, lean, 1.0 - exp(-9.0 * delta))


## Where the camera looks while it trails the player's look (degrees): x up, y to the left.
func look() -> Vector2:
	return _look


## How far the lens is from the player's eyes, seen along their look (metres): x right, y up, z back.
func offset() -> Vector3:
	var gait := _gait * _step_weight_now()
	var right := _between(LEAN) * sin(PI * (_steps + 0.15)) * _gait + 0.012 * _hold(0.6) * _wander([0.31, 0.72, 1.4], [0.8, 0.35, 0.1], 5.0)
	var up := -_between(DROP) * cos(TAU * (_steps - 0.10)) * gait + 0.006 * _hold(0.6) * _wander([0.23, 0.51, 1.1], [0.6, 0.4, 0.2], 9.0)
	up += lerpf(BREATH_LIFT.x, BREATH_LIFT.y, _exertion) * _lungs()
	var back := -_between(PUSH) * sin(TAU * (_steps + 0.25)) * gait
	return Vector3(right, up, back) * amount * (1.0 - 0.72 * _calm)


## How far the camera is turned away from where it looks (degrees): x up, y to the left, z against the clock.
func turn() -> Vector3:
	var gait := _gait * _step_weight_now()
	var hands := lerpf(WANDER_STANDING, lerpf(WANDER_WALKING, 1.0, _run), _gait)
	var nod := _between(NOD) * cos(TAU * (_steps + 0.13)) * gait + _rings[0].at + _rings[1].at + hands * _wander(WANDER_HZ, WANDER_NOD, 0.0)
	var pan := _between(PAN) * sin(PI * (_steps + 0.55)) * gait + _rings[2].at + _rings[3].at + hands * _wander(WANDER_HZ, WANDER_PAN, 31.0)
	var roll := -_between(ROLL) * sin(PI * (_steps + 0.05)) * gait + _rings[4].at + hands * _wander(WANDER_HZ, WANDER_ROLL, 67.0)
	nod += lerpf(BREATH_NOD.x, BREATH_NOD.y, _exertion) * _lungs() * (1.0 - 0.6 * _gait)
	nod += _tilt.x
	roll += -_tilt.y + _lean_in
	var calmed := Vector3(nod, pan, roll) * (1.0 - 0.75 * _calm)
	return (calmed + Vector3(_blows[0].at, _blows[1].at, _blows[2].at)) * amount


## 0 rested, 1 out of breath.
func exertion() -> float:
	return _exertion


## Where the breath is: 0 to 1, in for the first two fifths of it.
func breath_phase() -> float:
	return _breath


## How many times a foot has come down so far.
func contacts() -> int:
	return floori(_steps)


## Somebody else's steps lead from here on, the present one `gone` so far (0 to 1): no foot falls by it.
func fall_in(gone: float) -> void:
	_steps = floorf(_steps) + gone


## How hard the last foot came down: 1 on average.
func step_weight() -> float:
	return _step_weight


func gait() -> float:
	return _gait


func running() -> float:
	return _run


## Weight passes from one foot to the next on the way.
func _step_weight_now() -> float:
	var past := _steps - floorf(_steps)
	return 0.35 + 0.65 * lerpf(_step_weight, _next_weight, past * past * (3.0 - 2.0 * past))


func _hold(when_standing: float) -> float:
	return lerpf(when_standing, 1.0, _gait)


## The chest: up quickly, down slowly. -1 to 1.
func _lungs() -> float:
	return -cos(PI * _breath / 0.42) if _breath < 0.42 else cos(PI * (_breath - 0.42) / 0.58)


## Hands that never hold still: waves that never meet again. `apart` keeps two of them from moving alike.
func _wander(hertz: Array, sizes: Array, apart: float) -> float:
	var sum := 0.0
	for index in hertz.size():
		var hz: float = hertz[index]
		sum += float(sizes[index]) * sin(TAU * hz * (_clock + apart * (1.0 + 0.37 * index)) + 0.55 * sin(TAU * hz * 0.23 * _clock + apart + index))
	return sum
