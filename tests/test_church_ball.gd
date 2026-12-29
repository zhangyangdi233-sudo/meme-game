extends SceneTree
## The green ball in the church (`scripts/church/church_ball.gd`): it lies on the spring's eye, the outbreak lifts it, at the top of that it
## tips off the water, it comes to rest on the ground or the water near by, and a foot moves it. Each throw is another one: none may stay up, get stuck or fly away.

const Church := preload("res://scripts/church/church_floor.gd")
const Ball := preload("res://scripts/church/church_ball.gd")
const Spring := preload("res://scripts/church/church_spring.gd")

const TICK := 1.0 / 60.0
const THROWS := 6
## The layer the ride puts all of the church's bodies on (ChurchRide.SOLID).
const RIDE := 1 << 19

var _failures: Array[String] = []
var _hits := 0
var _plunges := 0


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	if not Church.is_here():
		print("church ball tests skipped: the level is not in this copy")
		quit(0)
		return
	await _run()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("church ball tests passed")
	quit(0 if _failures.is_empty() else 1)


func _run() -> void:
	var church := Church.new()
	church.load_level()
	root.add_child(church)
	church.place()
	for solid: CollisionObject3D in church.find_children("*", "CollisionObject3D", true, false):
		solid.collision_layer = RIDE
	church.begin_anew()
	church.lit = 1.0
	var ball := church.ball
	ball.struck.connect(func(_speed: float) -> void: _hits += 1)
	ball.plunged.connect(func(_speed: float) -> void: _plunges += 1)
	for throw in THROWS:
		var name_ := "throw %d: " % throw
		_check(_from_eye(ball) < 0.01 and ball.state == Ball.LIES, name_ + "it lies on the spring's eye")
		var feet := Vector3(-1.2 + throw * 0.6, Church.GROUND, -11.0)
		church.walked(feet, true, TICK)
		_hits = 0
		church.break_out()
		var waited := 0.0
		var top := 0.0
		var held := throw > 0
		while ball.state != Ball.GONE and waited < 4.0:
			await physics_frame
			waited += TICK
			top = maxf(top, ball.position.y)
			if not held and ball.position.y > 0.8:
				held = true
				await _hold(church, ball)
		_check(ball.state == Ball.GONE and waited < Spring.SWELL + 1.1, name_ + "it leaves the water as soon as it is up: %.2f s" % waited)
		_check(ball.collision_layer & RIDE == 0, name_ + "nobody who walks is held up by it")
		_check(top > 1.0, name_ + "the water lifts it: %.2f m" % top)
		await _wait(7.0)
		var far := _from_eye(ball)
		_check(ball.position.y < 0.15 and ball.position.y > Church.GROUND and far > 1.2 and far < 8.0, name_ + "it ends near by and low: %s" % ball.position)
		_check(_hits > 0, name_ + "it hit the ground")
		var slow := Vector2(ball.linear_velocity.x, ball.linear_velocity.z).length()
		_check(slow < 0.5, name_ + "it has come to rest: %.2f m/s" % slow)
		await _kick(church, ball, name_)
		church.begin_anew()
		await physics_frame
	_check(_plunges > 0, "it falls into water")


## The world is held while it rises: it stays in the air, and goes on afterwards.
func _hold(church: Church, ball: Ball) -> void:
	church.set_paused(true)
	await physics_frame
	var at := ball.position
	await _wait(0.5)
	_check(ball.position.distance_to(at) < 0.001, "while the world is held it hangs still")
	church.set_paused(false)
	await _wait(0.1)
	_check(ball.position.distance_to(at) > 0.005, "and goes on afterwards")


## Somebody wades into it.
func _kick(church: Church, ball: Ball, name_: String) -> void:
	var way := Vector3(ball.position.x - church.SPRING.x, 0.0, ball.position.z - church.SPRING.z).normalized()
	var from := ball.position
	var feet := Vector3(from.x, Church.GROUND, from.z) - way * 0.9
	church.walked(feet, true, 0.0)
	for tick in 50:
		await physics_frame
		feet += way * 1.4 * TICK
		church.walked(feet, true, TICK)
	_check((ball.position - from).dot(way) > 0.4, name_ + "a foot sends it on: %.2f m" % (ball.position - from).dot(way))


func _wait(seconds: float) -> void:
	for tick in int(seconds / TICK):
		await physics_frame


func _from_eye(ball: Ball) -> float:
	return Vector2(ball.position.x - Church.SPRING.x, ball.position.z - Church.SPRING.z).length()


func _check(so: bool, what: String) -> void:
	if not so:
		_failures.append(what)
