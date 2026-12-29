extends SceneTree
## The hotel as a maze, as the player comes into it from its lobby (`scripts/world/floor_two/floor_two_visit.gd`): it is read
## while the game runs on, waits unseen behind the last door, takes the player over as they walk and goes on with the picture
## they had; X, F and the look reach the maze's rules, and the player's own eyes come back when it goes. Through a film one
## comes up to its next storey, and in the world only the maze moves for that.

const VisitScript = preload("res://scripts/world/floor_two/floor_two_visit.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const BodyCameraScript = preload("res://scripts/world/body_camera.gd")

const TICK := 1.0 / 60.0
## Where the lobby is walked into, in the plan: just inside its first door, looking east.
const FIRST_STEP := Vector2(7.6, 2.55)
const EAST := -90.0
## The film that runs dead straight from its wall to its door.
const STRAIGHT := &"wes"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	await _run()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two visit tests passed")
	quit(0 if _failures.is_empty() else 1)


func _run() -> void:
	await _test_it_may_go_before_it_is_read()
	var visit := VisitScript.new()
	visit.build()
	while not visit.is_built():
		await process_frame
	var player := _player()
	var camera := player.get_child(0) as Camera3D
	root.add_child(visit)
	_assert(not visit.leads() and not visit.is_filmed() and not visit.visible, "behind its door the maze should wait unseen")
	_assert(root.get_camera_3d() == camera, "and the picture should still be the player's own")
	var hands := BodyCameraScript.new()
	root.add_child(hands)
	visit.take_over(Vector3(FIRST_STEP.x, 0.0, -FIRST_STEP.y), Vector3(1.2, 0.0, 0.0), EAST + 4.0, -6.0, hands)
	_assert(visit.leads() and visit.is_filmed() and visit.visible, "from the last door on the maze should lead and film the player")
	_assert(root.get_camera_3d() == visit.floor_two.camera, "with its own camera")
	_test_it_goes_on_as_they_came(visit)
	_test_the_look_is_the_hosts(visit)
	_test_it_walks_by_its_own_rules(visit)
	_test_the_frame_is_held_where_the_hands_are(visit)
	_test_it_can_be_held(visit)
	if VisitScript.Films.is_here():
		while visit.films == null:
			await process_frame
		_test_it_climbs_through_a_film(visit)
	_test_without_the_church_it_is_over(visit)
	root.remove_child(visit)
	_assert(root.get_camera_3d() == camera, "the player's own eyes should come back")
	visit.queue_free()
	hands.queue_free()
	player.queue_free()
	await process_frame


func _test_it_may_go_before_it_is_read() -> void:
	var visit := VisitScript.new()
	visit.build()
	visit.dismiss(self)
	await process_frame
	_assert(not is_instance_valid(visit), "nobody waits for a floor that is not wanted")
	while root.get_children().any(func(node: Node) -> bool: return node is VisitScript.Light.Farewell):
		await process_frame


func _test_it_goes_on_as_they_came(visit: VisitScript) -> void:
	var rules := visit.floor_two.rules
	_assert(Vector2(rules.x, rules.y).distance_to(FIRST_STEP) < 0.001, "the player should stand where they stood: (%.2f, %.2f)" % [rules.x, rules.y])
	_assert(absf(rules.velocity_x - 1.2) < 0.001 and absf(rules.velocity_y) < 0.001, "and go on as they came")
	_assert(is_equal_approx(rules.yaw, deg_to_rad(EAST + 4.0)) and is_equal_approx(rules.pitch, deg_to_rad(-6.0)), "looking where the game has them look")


func _test_the_look_is_the_hosts(visit: VisitScript) -> void:
	var rules := visit.floor_two.rules
	visit.look(14.0, 2.0)
	_assert(absf(rad_to_deg(rules.yaw) - 14.0) < 0.01 and absf(rad_to_deg(rules.pitch) - 2.0) < 0.01, "the look should follow the host's")
	visit.look(-176.0, 2.0)
	visit.look(178.0, 2.0)
	_assert(absf(rad_to_deg(wrapf(rules.yaw, -PI, PI)) - 178.0) < 0.01, "also over the half turn")
	visit.look(0.0, 0.0)


func _test_it_walks_by_its_own_rules(visit: VisitScript) -> void:
	visit.look(EAST, 0.0)
	var before := visit.place()
	for tick in 40:
		visit.lead(TICK, Vector2(0.0, 1.0), false)
	var after := visit.place()
	_assert(after.origin.x > before.origin.x + 0.6 and absf(after.origin.z - before.origin.z) < 0.1, "they should walk through the lobby: %s" % after.origin)
	var rules := visit.floor_two.rules
	rules.x = Rules.CALLS[rules.call_place].x
	rules.y = Rules.CALLS[rules.call_place].y - 0.4
	_assert(visit.use() and rules.has_phone, "F should pick up the ringing phone")


func _test_the_frame_is_held_where_the_hands_are(visit: VisitScript) -> void:
	var rules := visit.floor_two.rules
	visit.hold_xray(true, Rect2())
	_assert(rules.holding and visit.film.frame == Rules.KEY_FRAME, "the key holds the frame in the middle")
	var hands := Rect2(0.1, 0.3, 0.3, 0.3)
	visit.hold_xray(true, hands)
	visit.lead(TICK, Vector2.ZERO, false)
	_assert(visit.film.frame == hands, "the hands hold it where they are")
	visit.hold_xray(false, Rect2())
	_assert(not rules.holding, "and it is let go")


func _test_it_can_be_held(visit: VisitScript) -> void:
	var at := visit.place().origin
	visit.set_paused(true)
	visit.hold_xray(true, Rect2())
	for tick in 20:
		visit.lead(TICK, Vector2(0.0, 1.0), true)
	_assert(visit.place().origin == at and not visit.floor_two.rules.holding, "nothing should move while the game is held")
	visit.set_paused(false)


func _test_it_climbs_through_a_film(visit: VisitScript) -> void:
	var home := visit.transform
	_assert(visit.start_at("road"), "there should be a road")
	var rules := visit.floor_two.rules
	var passage := visit.films.passage
	rules.places.road = Places.Road.GONE
	rules.x = 16.9
	rules.y = 17.85
	rules.yaw = PI / 2.0
	rules.pitch = 0.0
	_lead(visit, 0.2, 0.0, false)
	for time in VisitScript.Films.there().size():
		_lead(visit, 0.3, 0.0, true)
		if passage.film == STRAIGHT:
			break
		_lead(visit, 0.3, 0.0, false)
	_assert(passage.film == STRAIGHT and passage.shows_film(), "each time the frame is raised it should show the next film")
	_lead(visit, 3.0, 0.0, true)
	_assert(passage.place == "road" and visit.films.is_inside() == false, "the wall should give way")
	_lead(visit, 0.5, 0.0, false)
	_lead(visit, 2.0, 1.0, false)
	_assert(visit.is_in_film(), "and let the player through, into the film")
	var before := visit.place()
	visit.look(30.0, 0.0)
	visit.look(20.0, 0.0)
	_assert(absf(wrapf(visit.place().basis.get_euler().y - before.basis.get_euler().y, -PI, PI) - deg_to_rad(-10.0)) < 0.001, "they look round in it as anywhere")
	visit.look(30.0, 0.0)
	var highest := 0.0
	for second in 30:
		if passage.storey > 0:
			break
		_lead(visit, 1.0, 1.0, false)
		highest = visit.place().origin.y
	_assert(passage.storey == 1 and not visit.is_in_film(), "out of its door they come into the maze again")
	_assert(absf(highest - 3.0) < 0.01 and visit.transform != home, "one storey higher, and the maze has come there: %s" % visit.place().origin)
	_assert(rules.places.road == Places.Road.PASSED and rules.fixed_count > 0, "the road stays what it was: a wall they went through")
	_assert(visit.start_at("upside") and visit.transform.is_equal_approx(home), "whoever is put somewhere finds the maze where it was")
	_assert(passage.storey == 1 and passage.place.is_empty(), "with the first storey behind them")


## In the exit the doors shut and it goes. Where nobody takes the player further its light sinks, and the floor is over.
func _test_without_the_church_it_is_over(visit: VisitScript) -> void:
	var heard := {"gone": 0, "left": 0}
	visit.gone.connect(func() -> void: heard.gone += 1)
	visit.left.connect(func() -> void: heard.left += 1)
	visit.board()
	_lead(visit, visit.GOES_AT + 0.5, 0.0, false)
	_assert(heard.gone == 1 and visit.film.body.lens.darkness == 0.0, "the lift should go while it is still light in it")
	_lead(visit, visit.SINKS.y - visit.GOES_AT, 0.0, false)
	_assert(visit.film.body.lens.darkness > 0.95 and heard.left == 0, "then its light should sink: %.2f" % visit.film.body.lens.darkness)
	_lead(visit, visit.OVER_AFTER - visit.SINKS.y + 0.5, 0.0, false)
	_assert(heard.left == 1 and heard.gone == 1, "and with it the floor be over")


## Seconds of the player's walk; in the world nobody is ever carried off.
func _lead(visit: VisitScript, seconds: float, ahead: float, held: bool) -> void:
	for tick in ceili(seconds / TICK):
		var before := visit.place().origin
		visit.hold_xray(held, Rect2())
		visit.lead(TICK, Vector2(0.0, ahead), false)
		var went := visit.place().origin.distance_to(before)
		if went > 0.1:
			_assert(false, "the player was carried %.2f m in one tick" % went)


func _player() -> CharacterBody3D:
	var player := CharacterBody3D.new()
	var camera := Camera3D.new()
	player.add_child(camera)
	root.add_child(player)
	camera.make_current()
	return player


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
