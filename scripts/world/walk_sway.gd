class_name WalkSway
extends RefCounted
## The small shake the view has while the player walks: at each foot's contact the head drops a little, leans over that
## foot and nods, every step a bit different from the last, more at a sprint. The heel's blow runs through the arms that
## hold the camera, the hands never hold it quite steady on the way, and the body's weight tips the view as the player
## sets off, turns aside and stops (planner, 2026-12-16). Standing still it dies away, so a held or resting view never
## moves by itself.
## The Reality scene adapter feeds it the distance walked, at the footsteps' own stride, so a step that sounds is a step
## that shows. It only says how far the view is off (`offset`, `turn`); the view's owner lays that over the camera.

const CarpetFootstepsScript = preload("res://scripts/world/carpet_footsteps.gd")

## The walking view's greatest drop and lean sideways (metres), and its nod and roll (degrees).
const DROP := 0.034
const LEAN := 0.018
const NOD := 0.30
const ROLL := 0.36
## How far the head turns towards the foot that carries (degrees).
const SWING := 0.34
## The heel's blow: how far it shakes the view (degrees), how fast (Hz), how soon it is gone (1/s).
const BLOW := 0.13
const BLOW_HZ := 8.5
const BLOW_FADE := 15.0
## The hands' own unrest on the way (degrees).
const UNREST := 0.085
## The weight: degrees of tilt for a change of speed of 1 m/s2, the most it tips, how it swings back (Hz, and how much of
## the swing is damped).
const WEIGHT := 0.055
const WEIGHT_MOST := 0.85
const WEIGHT_HZ := 1.5
const WEIGHT_DAMPING := 0.42
## A sprint shakes this much more.
const SPRINT_SHAKE := 1.6
## How much one step differs from another.
const UNEVEN := 0.18
## How fast the shake follows the player's speed (1/s): it comes with the first step and is gone soon after the last.
const FOLLOW := 7.0
## Below this it counts as still.
const STILL := 0.002

var walk_speed := 3.3
var sprint_speed := 6.105
var _last_position := Vector3.ZERO
var _has_position := false
## Contacts walked so far: whole at a contact, half way between two in the middle of a step.
var _steps := 0.0
var _strength := 0.0
## Since the last contact, and since the walk began, in seconds.
var _since_contact := 1.0
var _clock := 0.0
## How fast the player goes, along the floor, and how their weight tips the view for it (x the nod, y the roll) and how
## fast that swings.
var _velocity := Vector2.ZERO
var _tilt := Vector2.ZERO
var _tilt_speed := Vector2.ZERO


func reset() -> void:
	_has_position = false
	_steps = 0.0
	_strength = 0.0
	_since_contact = 1.0
	_clock = 0.0
	_velocity = Vector2.ZERO
	_tilt = Vector2.ZERO
	_tilt_speed = Vector2.ZERO


## The player has been carried off with everything round them: the step they were in goes on there.
func carry(by: Transform3D) -> void:
	_last_position = by * _last_position


## One tick. `walking` is the player on their feet and free to move; `stride` the distance between contacts at this
## speed; `contact` how far the sounding footsteps are in their step (0 to 1), or below zero when none sound; `yaw` where
## the player faces (degrees).
func advance(position: Vector3, walking: bool, stride: float, delta: float, contact: float = -1.0, yaw: float = 0.0) -> void:
	var moved := Vector2(position.x - _last_position.x, position.z - _last_position.z) if _has_position else Vector2.ZERO
	var motion := moved.length()
	_last_position = position
	_has_position = true
	if motion > CarpetFootstepsScript.MAX_FRAME_DISTANCE:
		motion = 0.0
		moved = Vector2.ZERO
	var wanted := 0.0
	if walking and delta > 0.0:
		var speed := motion / delta
		wanted = minf(speed / walk_speed, 1.0) * lerpf(1.0, SPRINT_SHAKE, clampf((speed - walk_speed) / (sprint_speed - walk_speed), 0.0, 1.0))
		_steps += motion / maxf(stride, 0.1)
	if contact >= 0.0:
		_steps = roundf(_steps - contact) + contact
	_strength = lerpf(_strength, wanted, 1.0 - exp(-FOLLOW * delta))
	if wanted <= 0.0 and _strength < STILL:
		_strength = 0.0
	if delta <= 0.0:
		return
	_clock = fmod(_clock + delta, 1000.0)
	var past := _steps - floorf(_steps)
	_since_contact = past * maxf(stride, 0.1) / maxf(motion / delta, 0.5) if motion > 0.0 else _since_contact + delta
	_tip(moved / delta if walking else Vector2.ZERO, yaw, delta)


## The weight goes on when the feet change their mind: a spring the changes of speed pull at.
func _tip(velocity: Vector2, yaw: float, delta: float) -> void:
	var change := (velocity - _velocity) / delta
	_velocity = velocity
	var facing := deg_to_rad(yaw)
	var ahead := change.dot(Vector2(-sin(facing), -cos(facing)))
	var aside := change.dot(Vector2(cos(facing), -sin(facing)))
	# Setting off tips the head back, stopping forward; a step aside leaves it behind.
	var pull := (Vector2(ahead, aside) * WEIGHT).limit_length(WEIGHT_MOST)
	var stiff := pow(TAU * WEIGHT_HZ, 2.0)
	# In small steps, so a slow frame does not throw it.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var slice := minf(left, 1.0 / 120.0)
		_tilt_speed += ((pull - _tilt) * stiff - _tilt_speed * 2.0 * WEIGHT_DAMPING * TAU * WEIGHT_HZ) * slice
		_tilt += _tilt_speed * slice
		left -= slice
	if _strength <= 0.0 and _tilt.length() < 0.004 and _tilt_speed.length() < 0.03:
		_tilt = Vector2.ZERO
		_tilt_speed = Vector2.ZERO


## How far the eyes are from where they rest: x to the right, y up.
func offset() -> Vector2:
	return Vector2(LEAN * _foot(), -DROP * _drop(_steps)) * _strength


## How far the look is turned, in degrees: x the nod, y the roll.
func turn() -> Vector2:
	# The head nods just after it has dropped.
	var walked := Vector2(-NOD * _drop(_steps - 0.1), -ROLL * _foot())
	var blow := BLOW * exp(-BLOW_FADE * _since_contact) * sin(TAU * BLOW_HZ * _since_contact)
	walked += Vector2(-blow, 0.6 * blow * signf(_foot()))
	walked += UNREST * Vector2(_unrest(0.0), 0.8 * _unrest(31.0))
	return walked * _strength + _tilt


## How many times a foot has come down so far.
func contacts() -> int:
	return floori(_steps)


## How far the look is turned aside, in degrees.
func swing() -> float:
	return (SWING * cos(PI * (_steps - 0.25)) + 1.3 * UNREST * _unrest(67.0)) * _strength


## How much the view shakes: 0 at rest. A walk is 1; what is left of the body's swing after a stop is less.
func strength() -> float:
	return maxf(_strength, minf(_tilt.length() * 0.01, 0.009))


## Unsteady hands: slow drift with a quick tremble in it, never the same twice in a walk. Roughly -1 to 1.
func _unrest(apart: float) -> float:
	var t := _clock + apart
	return 0.50 * sin(TAU * 0.83 * t) + 0.30 * sin(TAU * 1.97 * t + 1.3) + 0.22 * sin(TAU * 4.71 * t + 0.4) + 0.14 * sin(TAU * 9.13 * t + 2.1)


## 1 over the right foot, -1 over the left one.
func _foot() -> float:
	return cos(PI * _steps)


## 1 at a contact, 0 in the middle of a step, quicker down and up than a swing; no two steps drop quite the same.
func _drop(steps: float) -> float:
	var step := roundi(steps)
	var uneven := 1.0 + UNEVEN * sin(float(step) * 2.4)
	return pow(0.5 + 0.5 * cos(TAU * steps), 1.5) * uneven
