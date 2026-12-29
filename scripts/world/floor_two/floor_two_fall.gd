class_name FloorTwoFall
extends RefCounted
## What the camera sees when the player walks into the piece of a corridor that is not there: the edge goes up past the lens, then the hotel's well with all
## of its lamps, storey after storey of the same one, and then the carpet. There it lies askew and looks at the ceiling until it is picked up.
## The player can do nothing meanwhile. It knows times and places only; `FloorTwoVisit` carries the camera along it. Places are the maze's own, y is up.

## Seconds: until the edge is gone, until the blow, how long nothing is seen then, how long it lies there, and until it is held again.
const TIPS := 0.46
const FALLS := 1.95
const DARK := 0.13
const LIES := 1.75
const RISES := 1.45
const G := 9.8
## In the well, beside the tower: across and along in the plan, how high it begins, and how fast it is there already.
const IN_WELL := Vector2(2.12, 6.0)
const FROM_HIGH := 27.0
const COMES_WITH := 7.0
## How it lies, seen from where the player will stand: aside, behind and up; and how it looks (degrees): up, aside, askew.
const LIES_AT := Vector3(0.27, 0.085, 0.86)
const LIES_LOOKING := Vector3(47.0, 7.0, 31.0)

## What there is to be heard: `falls` as it begins, `lands`, `taken` as the hands close round it again.
signal sounded(what: StringName)

enum Part {TIPS, FALLS, DARK, LIES, RISES, OVER}

var part := Part.TIPS
## Where the camera is.
var camera := Transform3D.IDENTITY
## How dark the picture is, 0 to 1.
var darkness := 0.0

var _time := 0.0
var _from := Transform3D.IDENTITY
var _stands := Transform3D.IDENTITY
var _spin := Vector3.ZERO
var _turned := Basis.IDENTITY
var _random := RandomNumberGenerator.new()


## `eye` is where the camera was when the floor ended.
func begin(eye: Transform3D) -> void:
	_from = eye.orthonormalized()
	camera = _from
	_turned = _from.basis
	# Head over heels first, then whichever way it goes.
	_spin = Vector3(-3.4, _random.randf_range(-0.7, 0.7), _random.randf_range(0.9, 1.6) * (1.0 if _random.randf() > 0.5 else -1.0))
	sounded.emit(&"falls")


func is_over() -> bool:
	return part == Part.OVER


## Only the well is there: nothing of the maze lies in the way of a camera that falls.
func is_in_well() -> bool:
	return part == Part.FALLS


## `stands` is where the player's eye is once they stand again: it is asked for when the camera has hit the floor. Returns whether that was just now.
func advance(delta: float) -> bool:
	_time += delta
	match part:
		Part.TIPS:
			_tumble(delta, 1.0)
			camera = Transform3D(_turned, _from.origin - _from.basis.z * Vector3(1.0, 0.0, 1.0) * 1.9 * _time + Vector3.DOWN * 0.5 * G * _time * _time)
			if _time >= TIPS:
				_next(Part.FALLS)
		Part.FALLS:
			_tumble(delta, 1.0 + 1.1 * _time)
			var swings := Vector3(0.36 * sin(_time * 5.3 + 0.6), 0.0, 0.42 * sin(_time * 4.1))
			camera = Transform3D(_turned, Vector3(IN_WELL.x, FROM_HIGH - COMES_WITH * _time - 0.5 * G * _time * _time, -IN_WELL.y) + swings)
			if _time >= FALLS:
				_next(Part.DARK)
				darkness = 1.0
				sounded.emit(&"lands")
				return true
		Part.DARK:
			if _time >= DARK:
				_next(Part.LIES)
		Part.LIES:
			darkness = move_toward(darkness, 0.0, delta / 0.07)
			camera = _lying(_time)
			if _time >= LIES:
				_next(Part.RISES)
				sounded.emit(&"taken")
		Part.RISES:
			camera = _rising(clampf(_time / RISES, 0.0, 1.0))
			if _time >= RISES:
				_next(Part.OVER)
	return false


## Where the player's eye is, now that they are put where they fell from.
func stand(eye: Transform3D) -> void:
	_stands = eye.orthonormalized()


func _next(which: Part) -> void:
	part = which
	_time = 0.0


func _tumble(delta: float, faster: float) -> void:
	_spin += Vector3(_random.randf_range(-9.0, 9.0), _random.randf_range(-8.0, 8.0), _random.randf_range(-9.0, 9.0)) * delta
	var spin := _spin * faster
	_turned = (_turned * Basis(spin.normalized(), spin.length() * delta)).orthonormalized()


## It bounces once, slides a little and comes to rest.
func _lying(since: float) -> Transform3D:
	var dies := exp(-since * 6.5)
	var up := 0.13 * absf(sin(since * 11.0)) * dies
	var slides := Vector3(-0.10, 0.0, 0.16) * exp(-since * 5.0)
	var looks := LIES_LOOKING + Vector3(-19.0 * cos(since * 15.0), 8.0 * sin(since * 9.0), 24.0 * cos(since * 12.0)) * dies
	# Nobody holds it: the least that moves is the floor under a hand that comes for it.
	looks += Vector3(0.0, 0.0, 0.5) * smoothstep(LIES - 0.35, LIES, since)
	var yaw := Basis(Vector3.UP, _stands.basis.get_euler().y)
	var turned := yaw * Basis.from_euler(Vector3(deg_to_rad(looks.x), deg_to_rad(looks.y), deg_to_rad(looks.z)))
	return Transform3D(turned, Vector3(_stands.origin.x, 0.0, _stands.origin.z) + yaw * (LIES_AT + slides) + Vector3.UP * up)


## Hands take it, a little too fast, look at the floor for a moment and then ahead.
func _rising(share: float) -> Transform3D:
	var lay := _lying(LIES)
	var goes := share * share * (3.0 - 2.0 * share)
	var turned := lay.basis.get_rotation_quaternion().slerp(_stands.basis.get_rotation_quaternion(), smoothstep(0.0, 0.92, share))
	var shakes := sin(share * PI)
	var wobble := Basis.from_euler(Vector3(-0.30 * shakes * sin(share * 5.2), 0.10 * shakes * sin(share * 9.0), 0.16 * shakes * sin(share * 7.0 + 1.0)))
	return Transform3D(Basis(turned) * wobble, lay.origin.lerp(_stands.origin, goes) + Vector3.UP * 0.05 * shakes * sin(share * 8.0))
