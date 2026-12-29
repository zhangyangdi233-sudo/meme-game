extends RigidBody3D
## The green ball that lies on the spring's eye, the dream's own (DreamBall: as big, as heavy, as green). When the water breaks out it lifts the ball, and
## where the ball gets no higher its own weight carries it off to a side: it falls, bounces on the platform and rolls away with the running water.
## Where the water is deep it floats. Whoever walks into it kicks it ahead of them.
## Nothing of that is an animation: the water pushes (`_jet`), carries (`_float`) and brakes it. Only one thing is made sure of: that it leaves the column at
## once, and for the open side, not for the altar or the desk. All places are in the church's axes, which is its parent.
## (No class_name: whoever wants it preloads it.)

## It hit something hard, or the water, this fast (metres a second).
signal struck(speed: float)
signal plunged(speed: float)

const Dream := preload("res://scripts/world/dream_ball.gd")
const Spring := preload("res://scripts/church/church_spring.gd")
const Column := preload("res://scripts/church/church_column.gd")

const RADIUS := Dream.RADIUS
## A layer of its own: bodies that walk look for theirs only, so the ball holds nobody up. The world lies on the first, or on the ride's (ChurchRide.SOLID).
const LAYER := 1 << 1
const WORLD := 1 | 1 << 19
const WATER := 1000.0
const G := 9.8
## How wide the column carries, and how it holds what dances on it: pull to its middle (1/s²), and how it brakes a sway (1/s).
const WIDE := 0.24
const HOLD := 75.0
const CALM := 7.0
## It rises with the outbreak. Slower than this (metres a second) it is at its top, and tips off the column: so fast to the side and up. If it is thrown
## higher than the water, or hangs there, it goes after so long (seconds after the outbreak).
const AT_ITS_TOP := 0.45
const RISES := Vector2(0.18, 0.95)
const FLUNG := Vector2(0.85, 1.25)
const FLUNG_UP := Vector2(0.1, 0.5)
const FLING := 0.16
## To where: from straight ahead of the altar (0) to the right, in degrees; the desk stands on the left.
const OPEN_SIDE := Vector2(-16.0, 48.0)
## The water runs away from the spring this fast, and no further than this.
const RUNS := 0.55
const RUNS_TO := 3.4
const QUIET := 0.40

enum {LIES, RISES_UP, GONE}

var spring: Spring
## The level of the still water, and the spring's place.
var level := -0.03
var eye := Vector3.ZERO
## Where the player stands, or nowhere: it is flung roughly to them.
var towards := Vector3.INF
var state := LIES
## How wet it is with the red: 1 in the column.
var soaked := 0.0

var _way := Vector3.BACK
var _fast := 1.4
var _up := 1.2
var _flinging := 0.0
var _since_kick := 10.0
var _expected := Vector3.INF
var _deep := 0.0
var _clock := 0.0
var _kept: Array[Vector3] = []
var _chance := RandomNumberGenerator.new()


func _init() -> void:
	mass = 0.6
	linear_damp = 0.02
	angular_damp = 0.35
	continuous_cd = true
	can_sleep = false
	freeze = true
	var rubber := PhysicsMaterial.new()
	rubber.bounce = Dream.BOUNCE
	rubber.friction = 0.7
	physics_material_override = rubber
	var ball := SphereShape3D.new()
	ball.radius = RADIUS
	var shape := CollisionShape3D.new()
	shape.shape = ball
	add_child(shape)
	collision_layer = LAYER
	collision_mask = WORLD
	_chance.randomize()


## Back on the eye of the spring, as when the doors opened.
func lie_down() -> void:
	freeze = true
	state = LIES
	soaked = 0.0
	towards = Vector3.INF
	_kept.clear()
	_expected = Vector3.INF
	_deep = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	transform = Transform3D(Basis.IDENTITY, eye + Vector3.UP * RADIUS)


## The water under it begins to heave.
func let_go() -> void:
	if state != LIES:
		return
	state = RISES_UP
	freeze = false
	_fast = _chance.randf_range(FLUNG.x, FLUNG.y)
	_up = _chance.randf_range(FLUNG_UP.x, FLUNG_UP.y)


## The world is held, or goes on: the ball stops in the air and falls on from there.
func hold(held: bool) -> void:
	if held and not freeze:
		_kept = [linear_velocity, angular_velocity]
		freeze = true
	elif not held and not _kept.is_empty():
		freeze = false
		linear_velocity = _kept[0]
		angular_velocity = _kept[1]
		_expected = Vector3.INF
		_kept.clear()


## A walker stands at `feet` and moves at `velocity`, both in the church's axes.
func touched_by(feet: Vector3, velocity: Vector3) -> void:
	if freeze or state != GONE or _since_kick < Dream.REST or position.y > feet.y + 1.2:
		return
	var to := Vector3(position.x - feet.x, 0.0, position.z - feet.z)
	var far := to.length()
	if far > Dream.REACH:
		return
	var way := to / far if far > 0.03 else Vector3(velocity.x, 0.0, velocity.z).normalized()
	var turned := (get_parent() as Node3D).global_basis
	var closing := (velocity - turned.inverse() * linear_velocity).dot(way)
	if closing < 0.12:
		return
	_since_kick = 0.0
	way = turned * way
	linear_velocity += way * closing * (1.0 + Dream.SPRING) + Vector3.UP * clampf(closing * 0.55, 0.0, 1.6)
	angular_velocity = Vector3.UP.cross(way) * linear_velocity.dot(way) / RADIUS
	_expected = Vector3.INF
	struck.emit(closing * 1.4)


func _integrate_forces(body: PhysicsDirectBodyState3D) -> void:
	if freeze or spring == null:
		return
	if collision_layer != LAYER:
		collision_layer = LAYER															# the ride puts all of the church's bodies on its own
	var step := body.step
	_clock += step
	_since_kick += step
	var home := get_parent() as Node3D
	var turned := home.global_basis
	var at := home.to_local(body.transform.origin)
	var v := turned.inverse() * body.linear_velocity
	var spin := turned.inverse() * body.angular_velocity
	if _expected != Vector3.INF:
		var hit := (v - _expected).length()
		if hit > QUIET:
			struck.emit(hit)
	var after := spring.seconds - Spring.SWELL
	if state == RISES_UP:
		if after > RISES.x and v.y < AT_ITS_TOP or after > RISES.y:
			_fling(at)
		else:
			v = _jet(at, v, step)
			spin += _jet_spin(at) * step
	elif _flinging > 0.0:
		_flinging -= step
		v += (_way * _fast + Vector3.UP * (_up + G * FLING)) / FLING * step
	else:
		var off := Vector3(at.x - eye.x, 0.0, at.z - eye.z)
		if off.length() < 0.75:															# the column's falling water lets nothing back in
			v += (off.normalized() if off.length() > 0.02 else _way) * 14.0 * (1.0 - off.length() / 0.75) * step
	v = _float(at, v, step)
	soaked = move_toward(soaked, 1.0 if state == RISES_UP and after > 0.0 else 0.75, step * (4.0 if state == RISES_UP else 0.12))
	spin *= exp(-step * 5.0 * clampf(_deep / RADIUS, 0.0, 1.0))
	body.linear_velocity = turned * v
	body.angular_velocity = turned * spin
	_expected = v + Vector3.DOWN * G * step


## The column's middle (x, z) at the height of the ball, and its top, in the church's axes; and how fast that top rises.
func _column() -> Array:
	var frame := spring.frame_now()
	var now := Column.at(frame)
	return [eye + now, maxf(0.0, (now.y - Column.at(maxf(frame - 1.0, 0.0)).y) * Spring.FPS) if frame < 24.0 else 0.0]


## The jet under it: water as fast as it must be to come as high as it does, slower the higher. The ball comes to rest where that just carries it, a hand
## under the top; the column sways and beats, and so does the ball.
func _jet(at: Vector3, v: Vector3, step: float) -> Vector3:
	var column := _column()
	var top: Vector3 = column[0]
	if top.y <= eye.y + 0.02:
		return v
	var under := at.y - RADIUS
	var grip := smoothstep(top.y + 0.06, top.y - 0.06, under)								# above the top there is only air
	var off := Vector3(top.x - at.x, 0.0, top.z - at.z)
	var carried := exp(-off.length_squared() / (WIDE * WIDE)) * grip
	var water := maxf(sqrt(2.0 * G * maxf(top.y - under, 0.0)), column[1])
	var braked := 1.0 - exp(-0.5 * WATER * 0.5 * PI * RADIUS * RADIUS * absf(water - v.y) * carried / mass * step)
	v.y += (water - v.y) * braked
	var boils := Vector3(sin(_clock * 11.3) + sin(_clock * 6.1 + 1.0), 0.0, sin(_clock * 9.2 + 2.0) + sin(_clock * 7.7 + 4.0)) * 1.9
	v += (off * HOLD * (0.25 + 0.75 * grip) + boils * grip) * step
	var sway := 1.0 - exp(-CALM * (0.15 + 0.85 * grip) * step)
	v.x -= v.x * sway
	v.z -= v.z * sway
	return v


func _jet_spin(at: Vector3) -> Vector3:
	var top: Vector3 = _column()[0]
	var off := Vector3(top.x - at.x, 0.0, top.z - at.z).limit_length(0.12)
	return off.cross(Vector3.UP) * 420.0 + Vector3(sin(_clock * 3.1), sin(_clock * 2.3) * 0.6, cos(_clock * 2.7)) * 14.0


## Off it goes: to the player if they stand on the open side, or near there.
func _fling(at: Vector3) -> void:
	state = GONE
	_flinging = FLING
	var angle := _chance.randf_range(OPEN_SIDE.x, OPEN_SIDE.y)
	if towards != Vector3.INF:
		var to := rad_to_deg(atan2(towards.x - at.x, towards.z - at.z))
		angle = clampf(to + _chance.randf_range(-24.0, 24.0), OPEN_SIDE.x, OPEN_SIDE.y)
	_way = Vector3(sin(deg_to_rad(angle)), 0.0, cos(deg_to_rad(angle)))


## Still water carries what it is pushed aside by, and brakes; near the spring it runs outward and takes the ball along.
func _float(at: Vector3, v: Vector3, step: float) -> Vector3:
	var off := Vector3(at.x - eye.x, 0.0, at.z - eye.z)
	var far := off.length()
	var high := level + 0.003 * sin(_clock * 2.1 + at.x * 3.0) + 0.002 * sin(_clock * 3.3 + at.z * 4.0)
	var grown := smoothstep(0.0, Spring.SWELL, spring.seconds) if spring.seconds > 0.0 else 0.0
	high = maxf(high, eye.y + 0.02 + 0.13 * grown * exp(-far * far / 0.08))					# the heap over the eye
	var before := _deep
	_deep = clampf(high - (at.y - RADIUS), 0.0, RADIUS * 2.0)
	if _deep <= 0.0:
		return v
	if before <= 0.0 and v.y < -0.6 and state == GONE:
		plunged.emit(-v.y)
	var aside := PI * _deep * _deep * (3.0 * RADIUS - _deep) / 3.0
	var heavy := mass + 0.5 * WATER * aside													# some of the water has to move with it
	v.y += ((WATER * aside - mass) * G / heavy + G) * step										# the engine takes G off again
	var runs := off / maxf(far, 0.05) * RUNS * smoothstep(RUNS_TO, 1.0, far) * smoothstep(0.0, 0.4, spring.seconds - Spring.SWELL) if spring.seconds > 0.0 else Vector3.ZERO
	var front := RADIUS * RADIUS * acos(clampf(1.0 - _deep / RADIUS, -1.0, 1.0)) - (RADIUS - _deep) * sqrt(maxf(0.0, 2.0 * RADIUS * _deep - _deep * _deep))
	var flat := Vector3(v.x - runs.x, 0.0, v.z - runs.z)
	flat *= exp(-(0.5 * WATER * 0.45 * front * flat.length() + 0.25 * aside * WATER) / heavy * step)
	var below := PI * minf(_deep, RADIUS) * (2.0 * RADIUS - minf(_deep, RADIUS))
	v.y *= exp(-(0.5 * WATER * 0.5 * below * absf(v.y) + 2.0 * aside * WATER) / heavy * step)
	return Vector3(flat.x + runs.x, v.y, flat.z + runs.z)
