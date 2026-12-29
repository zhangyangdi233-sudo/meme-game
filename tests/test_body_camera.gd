extends SceneTree
## The camera somebody carries through floor two: it shakes as much as the planner's own clips do and no more, it never
## changes where the player is or looks, its feet are the player's, a wall is felt once, and its lens can be asked where a
## point of the screen lies.

const Body = preload("res://scripts/world/body_camera.gd")
const Shake = preload("res://scripts/world/body_shake.gd")
const Lens = preload("res://scripts/world/body_lens.gd")

const STEP := 1.0 / 60.0
const WALK := 3.3
const RUN := 6.105

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_the_lens_can_be_asked_both_ways()
	_test_the_picture_gets_brighter_with_the_light()
	_test_it_shakes_as_the_clips_do()
	_test_the_look_is_followed_and_not_changed()
	_test_feet_and_walls()
	_test_a_camera_moved_by_somebody_else()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("body camera tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_the_lens_can_be_asked_both_ways() -> void:
	for aspect: float in [16.0 / 9.0, 16.0 / 10.0, 4.0 / 3.0, 21.0 / 9.0]:
		for at: Vector2 in [Vector2(0.5, 0.5), Vector2(0.3, 0.22), Vector2(0.7, 0.74), Vector2(0.02, 0.97), Vector2(1.0, 0.0)]:
			var back := Lens.flat_to_picture(Lens.picture_to_flat(at, aspect), aspect)
			_assert(back.distance_to(at) < 0.0005, "%s at %.2f comes back as %s" % [at, aspect, back])
		var corner := Lens.picture_to_flat(Vector2.ZERO, aspect)
		_assert(corner.length() < 0.0005, "the flat picture should reach just into the corners, not %s" % corner)
	_assert(absf(Lens.flat_fov(16.0 / 9.0) - Lens.FLAT_FOV) < 0.01, "the flat picture's angle is not the noted one")
	var middle := Lens.picture_to_flat(Vector2(0.6, 0.5), 16.0 / 9.0).x - 0.5
	_assert(middle < 0.1 and middle > 0.07, "the lens should enlarge the middle a little")


func _test_the_picture_gets_brighter_with_the_light() -> void:
	var stops: Array[Vector2] = []
	for point in Lens.CURVE:
		stops.append(Vector2(log(point.x) / log(2.0), point.y))
	var before := 0.0
	for index in 400:
		var code := Lens.monotone(stops, lerpf(stops[0].x, stops[-1].x, index / 399.0))
		_assert(code >= before, "more light should never be darker")
		before = code


## Degrees the picture turns against the look (nod, pan, roll) in twelve seconds of going straight on.
func _shaken(speed: float) -> Vector3:
	var shake := Shake.new()
	var at := Vector3.ZERO
	var sum := Vector3.ZERO
	var frames := 0
	for index in 840:
		at.z -= speed * STEP
		shake.advance(at, true, 1.95 if speed < 4.0 else 1.90, STEP, -1.0, 0.0, 0.0)
		if index >= 120:
			var turn := shake.turn()
			sum += turn * turn
			frames += 1
	sum /= frames
	return Vector3(sqrt(sum.x), sqrt(sum.y), sqrt(sum.z))


func _test_it_shakes_as_the_clips_do() -> void:
	var standing := _shaken(0.0)
	var walking := _shaken(WALK)
	var running := _shaken(RUN)
	for axis in 3:
		_assert(standing[axis] > 0.02 and standing[axis] < 0.45, "hands are never still, nor do they fly: %s" % standing)
		_assert(walking[axis] > 0.2 and walking[axis] < 1.2, "a walk should shake as the clips do: %s" % walking)
		_assert(running[axis] > walking[axis] * 1.3 and running[axis] < 2.6, "a run should shake more, but be seen through: %s" % running)
	var shake := Shake.new()
	shake.amount = 0.0
	for index in 120:
		shake.advance(Vector3(0.0, 0.0, -WALK * STEP * index), true, 1.95, STEP, -1.0, 0.0, 0.0)
		_assert(shake.turn() == Vector3.ZERO and shake.offset() == Vector3.ZERO, "without shake the picture should rest")


## A quick turn: the picture comes to rest where the player looks.
func _test_the_look_is_followed_and_not_changed() -> void:
	var shake := Shake.new()
	for index in 200:
		shake.advance(Vector3.ZERO, true, 1.95, STEP, -1.0, 0.0 if index < 20 else 350.0, 0.0)
	_assert(shake.look().distance_to(Vector2(0.0, 350.0)) < 0.05, "the picture should end where the player looks, not at %s" % shake.look())
	shake = Shake.new()
	var farthest := 0.0
	for index in 60:
		shake.advance(Vector3.ZERO, true, 1.95, STEP, -1.0, 355.0 if index < 20 else -5.0, 0.0)
		farthest = maxf(farthest, absf(wrapf(shake.look().y + 5.0, -180.0, 180.0)))
	_assert(farthest < 0.05, "355 and -5 degrees are the same look")


func _test_feet_and_walls() -> void:
	var body := Body.new()
	body.every_frame = true
	body.carries = false
	var steps := [0]
	var blows: Array[float] = []
	body.stepped.connect(func(_weight: float, _running: float) -> void: steps[0] += 1)
	body.struck.connect(func(strength: float) -> void: blows.append(strength))
	var at := Vector3.ZERO
	var speed := 0.0
	for index in 360:
		# Ten metres of a walk, then a run into a wall that stops the body within one frame.
		speed = move_toward(speed, WALK if index < 200 else RUN, 14.0 * STEP)
		if index >= 300:
			speed = 0.0
		at.z -= speed * STEP
		body.moved(at, true, STEP)
		body.follow(0.0, 0.0, STEP)
	var expected := absf(at.z) / 1.93
	_assert(absf(steps[0] - expected) <= 2.0, "%d steps for %.1f metres" % [steps[0], absf(at.z)])
	_assert(blows.size() == 1 and blows[0] > 0.9, "a run into a wall is one blow with full strength, not %s" % [blows])
	blows.clear()
	body.put(Vector3(40.0, 0.0, 0.0))
	for index in 30:
		body.moved(Vector3(40.0, 0.0, 0.0), true, STEP)
		body.follow(0.0, 0.0, STEP)
	_assert(blows.is_empty(), "to be put somewhere else is no blow")
	body.free()


## `sway` on top of the player's own eye has to be the camera that `follow` would have placed itself.
func _test_a_camera_moved_by_somebody_else() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	var body := Body.new()
	world.add_child(body)
	body.wear(camera)
	body.every_frame = true
	var at := Vector3(3.0, 0.0, 2.0)
	for index in 90:
		at += Vector3(0.6, 0.0, -0.8) * WALK * STEP
		var yaw := -37.0 + index * 0.5
		var pitch := 12.0 - index * 0.2
		body.moved(at, true, STEP)
		body.follow(yaw, pitch, STEP)
		var own := Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)), at + Vector3(0.0, body.eye_height, 0.0))
		_assert((own * body.sway()).is_equal_approx(camera.global_transform), "the two ways to hold the camera differ in frame %d" % index)
		_assert(camera.global_position.distance_to(own.origin) < 0.12, "the camera should stay in the hands")
	body.take_off()
	world.free()


func _assert(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
