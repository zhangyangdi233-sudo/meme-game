extends SceneTree
## The dream passage by itself (planner, 2026-12-17). The green ball comes over the edge of the hole in the first room's
## ceiling and falls like a ball: faster and faster, bouncing lower each time, until it lies in the light; a held world
## stops it in the air. In the great hall the basement's things and plaster busts hang among the trees, out of the way to
## the door, and the same ones over the same square of the wood whenever it is grown again.

const STEP := 1.0 / 60.0
## Where the light from the hole falls on the floor, and how far it reaches.
const LIGHT := Vector2(0.0, -9.15)
const LIGHT_REACH := Vector2(0.78, 1.05)

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	await _test_the_ball_falls_bounces_and_comes_to_rest_in_the_light()
	await _test_a_held_world_stops_the_ball_in_the_air()
	await _test_things_hang_in_the_hall_out_of_the_way()
	if _failures.is_empty():
		print("dream passage tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_the_ball_falls_bounces_and_comes_to_rest_in_the_light() -> void:
	var passage := await _passage_in_its_first_show()
	var ball := passage.ball
	_assert_true(not ball.visible and ball.freeze, "the ball should wait unseen while the room gathers")
	_assert_true(ball.position.y > DreamPassage.ROOM_HIGH, "it should wait above the ceiling: %s" % str(ball.position))
	var fastest := 0.0
	var tops: Array[float] = []
	var top := 0.0
	var landed := false
	var rising := false
	for frame in 560:
		await _tick(passage)
		var speed := ball.linear_velocity.y
		if not landed:
			fastest = minf(fastest, speed)
			landed = speed > 1.0
			rising = landed
			continue
		if rising:
			top = maxf(top, ball.position.y)
			if speed < -0.6:
				tops.append(top)
				top = 0.0
				rising = false
		elif speed > 0.6:
			rising = true
	_assert_true(landed and fastest < -7.0, "it should fall at gravity's pace from the ceiling, %.1f m/s at the floor" % -fastest)
	_assert_true(tops.size() >= 2, "it should bounce more than once: %s" % str(tops))
	for i in tops.size():
		_assert_true(tops[i] < (DreamPassage.ROOM_HIGH if i == 0 else tops[i - 1]) * 0.75, "each bounce should be lower than the last: %s" % str(tops))
	_assert_true(tops.size() > 0 and tops[0] > 0.6, "the first bounce should be a ball's, not a stone's: %s" % str(tops))
	_assert_true(ball.linear_velocity.length() < 0.05 and absf(ball.position.y - DreamBall.RADIUS) < 0.02, "it should come to rest on the floor: %s" % str(ball.position))
	var off := (Vector2(ball.position.x, ball.position.z) - LIGHT) / LIGHT_REACH
	_assert_true(off.length() < 0.8, "it should be left lying in the light: %s" % str(ball.position))
	_assert_true(ball.visible and not ball.freeze, "it should be there to be kicked")
	# Whoever walks into it kicks it on towards the way out.
	var from := ball.position
	for frame in 60:
		passage.track_player(Vector3(from.x, 0.0, from.z + 1.2 - frame * 3.3 * STEP))
		await _tick(passage)
	_assert_true(ball.position.z < from.z - 1.0 and not ball.untouched, "a walker should kick it ahead: %s" % str(ball.position))
	await _free(passage)


func _test_a_held_world_stops_the_ball_in_the_air() -> void:
	var passage := await _passage_in_its_first_show()
	var ball := passage.ball
	for frame in 400:
		await _tick(passage)
		if ball.linear_velocity.y < -3.0:
			break
	var speed := ball.linear_velocity
	passage.hold(true)
	await physics_frame
	var at := ball.position
	for frame in 20:
		await physics_frame
	_assert_true(ball.position.is_equal_approx(at) and at.y > 1.0, "a held world should stop the ball in the air: %s" % str(ball.position))
	passage.hold(false)
	_assert_true(ball.linear_velocity.is_equal_approx(speed), "it should go on as fast as it was")
	for frame in 20:
		await _tick(passage)
	_assert_true(ball.position.y < at.y - 0.5, "it should fall on from there")
	await _free(passage)


func _test_things_hang_in_the_hall_out_of_the_way() -> void:
	var passage := await _passage_in_its_first_show()
	# On to the hall, and until everything in it stands.
	for frame in 400:
		passage.advance(STEP)
	passage.track_player(Vector3(0.0, 0.0, DreamPassage.LINE_TWO - 0.1))
	for frame in 700:
		passage.advance(STEP)
	for kind: Array in DreamPassage.ADRIFT:
		if kind[0] != "Bust":
			var mesh: Mesh = passage._wholes.get(kind[0])
			_assert_true(mesh != null and mesh.get_surface_count() in range(1, 6), "%s should be one mesh of few surfaces" % kind[0])
	var busts := 0
	var near := 0
	for key: Vector2i in passage._chunks:
		var origin: Vector3 = passage._chunks[key]["node"].position
		for thing: DreamPassage.Adrift in passage._chunks[key]["adrift"]:
			var at := origin + thing.place
			near += int(Vector2(at.x - passage._player.x, at.z - passage._player.z).length() < 25.0)
			busts += int(thing.looks)
			_assert_true(at.y < DreamPassage.CEILING, "nothing should hang above the ceiling")
			if at.y < 4.0 and at.z > DreamPassage.LIFT_NEAR and at.z < DreamPassage.PASSAGE_TO:
				_assert_true(absf(at.x) > 2.7, "nothing low should hang near the way to the door: %s" % str(at))
	_assert_true(near >= 20 and busts >= 5, "many things should hang around the player, busts among them: %d, %d" % [near, busts])
	_assert_true(passage._flotsam.size() >= 20, "and more of them beside the way to the door: %d" % passage._flotsam.size())
	_test_a_square_is_hung_the_same_again(passage)
	_test_what_hangs_low_gives_way_and_busts_look(passage)
	await _free(passage)


func _test_a_square_is_hung_the_same_again(passage: DreamPassage) -> void:
	var first: Array = passage._chunks[Vector2i(0, 2)]["adrift"]
	var node := Node3D.new()
	passage.add_child(node)
	# The same square one period on.
	node.position = (passage._chunks[Vector2i(0, 2)]["node"] as Node3D).position + Vector3(DreamPassage.PERIOD, 0.0, 0.0)
	var again := passage._hang_up(node, 2 * DreamPassage.CHUNKS)
	_assert_true(first.size() == again.size() and not first.is_empty(), "a square should be hung with as many things again")
	for i in mini(first.size(), again.size()):
		_assert_true((first[i].place as Vector3).is_equal_approx(again[i].place) and is_equal_approx(first[i].size, again[i].size), "and with the same ones")


func _test_what_hangs_low_gives_way_and_busts_look(passage: DreamPassage) -> void:
	var node := Node3D.new()
	passage.add_child(node)
	var bust := passage._adrift(node, "Bust", Vector3(30.0, 1.8, -90.0), Vector3.ZERO, 2.0)
	for side: float in [-1.0, 1.0]:
		var stand := Vector3(30.0 + 6.0 * side, 0.0, -90.0)
		for frame in 900:
			passage.track_player(stand)
			passage.advance(STEP)
			passage._hang(bust, Vector3.ZERO)
		var face := -bust.node.basis.z.normalized()
		_assert_true(face.dot(Vector3(side, 0.0, 0.0)) > 0.85, "a bust should turn its face to the player: %s" % str(face))
	_assert_true(bust.node.position.y < 2.0, "it should hang low while nobody is near")
	for frame in 60:
		passage.track_player(Vector3(30.2, 0.0, -90.0))
		passage.advance(STEP)
	passage._hang(bust, Vector3.ZERO)
	_assert_true(bust.node.position.y - bust.reach > 1.85, "and rise over whoever walks under it: %.2f" % (bust.node.position.y - bust.reach))


## A passage whose first show has just begun.
func _passage_in_its_first_show() -> DreamPassage:
	var passage := DreamPassage.new()
	root.add_child(passage)
	passage.build()
	await physics_frame
	passage.track_player(Vector3(0.0, 0.0, DreamPassage.LINE_ONE + 0.1))
	passage.track_player(Vector3(0.0, 0.0, DreamPassage.LINE_ONE - 0.01))
	passage.advance(STEP)
	_assert_true(passage.shows_played() == 1, "the first show should run")
	return passage


func _tick(passage: DreamPassage) -> void:
	passage.advance(STEP)
	await physics_frame


func _free(passage: DreamPassage) -> void:
	passage.queue_free()
	await process_frame
	await process_frame


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)
