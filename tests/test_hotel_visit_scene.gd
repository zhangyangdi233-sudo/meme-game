extends "res://tests/test_elevator_ride_scene.gd"
## The full version with the hotel on floor two, in the whole game: it is read behind the player's walk through the dream, stands before the elevator's
## doors with the player's camera in its hands already, and films them when they step out; nothing of the game's own lies over that picture. The security camera's picture is not cut there:
## it comes away from its corner and into their eyes (planner, 2026-12-26), and until it is there nothing of the hotel's own happens. Settings hold it. The
## long corridor is walked to the door at its end and on into the maze, and no title comes there. Whoever leaves the hotel has the game's own eyes, body and
## picture back, and a save made in it comes back into it by the elevator. The exit's lift goes on to the church.

const Way = preload("res://scripts/world/floor_two/floor_two_way.gd")
const Church = preload("res://scripts/church/church_floor.gd")
const Maze = preload("res://scripts/world/floor_two/floor_two.gd")
const Well = preload("res://scripts/world/floor_two/floor_two_well.gd")
## Just before the door at the end of the long corridor (metres along the way ahead).
const LONG_CORRIDOR := 38.0


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_files()
	await _run()
	_remove_files()
	if _failures.is_empty():
		print("hotel visit scene tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	_assert_true(HotelVisit.is_here(), "setup needs the hotel's files")
	var scene := load("res://scenes/babel_meme_game.tscn") as PackedScene
	var game_root = scene.instantiate()
	game_root._save_path = TEST_SAVE_PATH
	root.add_child(game_root)
	await process_frame
	game_root._locale.preferences_path = TEST_PREFERENCES_PATH
	game_root._locale.set_locale("zh")
	game_root.new_game()
	await process_frame
	while game_root.game.advance_opening_narration():
		pass
	game_root.game.complete_opening_knock()
	game_root.game.open_opening_door()
	game_root.game.pick_up_phone()
	game_root._save_progress()
	game_root.show_main_menu()
	await process_frame
	_assert_true(game_root.continue_game(), "setup should continue the basement save")
	await process_frame
	_play(game_root, true)
	await _test_the_hotel_waits_behind_the_dream(game_root)
	await _test_it_films_whoever_walks_out(game_root)
	await _test_settings_hold_it(game_root)
	await _test_a_jump_gives_the_eyes_back(game_root)
	await _test_the_long_corridor_is_walked_to_its_end(game_root)
	await _test_a_save_in_the_hotel_comes_back_into_it(game_root)
	await _test_nobody_waits_for_a_hotel_that_is_not_wanted(game_root)
	_play(game_root, true)
	await _test_floor_two_can_be_tried_alone(game_root)
	await _test_its_exit_leads_to_the_church(game_root)
	await _test_the_panel_leads_from_floor_two_into_the_dream(game_root)
	game_root.queue_free()
	await process_frame
	await _test_nothing_holds_the_picture_up()


func _test_the_hotel_waits_behind_the_dream(game_root) -> void:
	await _step_into_the_last_elevator(game_root)
	var adapter = game_root._reality_scene_adapter
	_assert_true(adapter._floor_two is Way, "the hotel should be floor two")
	_assert_true(not adapter._floor_two.is_inside_tree() and not adapter.sight_is_filmed(), "it should wait outside the world")
	_skip_the_ride(game_root)
	_assert_true(adapter._floor_two.is_inside_tree() and adapter.on_security_camera(), "the elevator should bring the player to it")
	await process_frame
	_assert_true(adapter.sight_is_filmed() and adapter.on_security_camera(), "with the player's camera in its hands already, behind the security camera's picture")
	_assert_true(game_root._camera.global_position.distance_to(_corner(game_root)) < 0.01, "and standing where that one hangs: %s" % game_root._camera.global_position)


func _test_it_films_whoever_walks_out(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var camera: Camera3D = game_root._camera
	_walk_out(game_root)
	_assert_true(adapter.sight_is_filmed(), "over the threshold the hotel should film them")
	_assert_true(not game_root._vhs_overlay.visible and not game_root._vignette.visible, "nothing of the game's own should lie over that picture")
	_assert_eq(float(adapter._crossing._glass._material.get_shader_parameter("lens_bow")), 0.0, "so nothing bows the print on it either")
	_assert_true(adapter._crossing._glass.visible, "which is still before their eyes")
	await _come_to_the_eyes(game_root)
	await process_frame
	await process_frame
	var eyes: Vector3 = adapter.player.position + Vector3(0.0, RealitySceneAdapter.EYE_HEIGHT, 0.0)
	_assert_true(camera.global_position.distance_to(eyes) < 0.2, "the picture should come from their eyes: %s, not %s" % [camera.global_position, eyes])
	var before := camera.global_rotation_degrees.y
	adapter.apply_look_delta(Vector2(-300.0, 0.0), 0.1)
	var wanted: float = adapter.yaw
	for frame in 90:
		await process_frame
	_assert_true(absf(wrapf(camera.global_rotation_degrees.y - wanted, -180.0, 180.0)) < 4.0 and absf(wrapf(before - wanted, -180.0, 180.0)) > 20.0, "it should turn where they look: %.1f, not %.1f degrees" % [camera.global_rotation_degrees.y, wanted])
	adapter.yaw = 0.0
	adapter._floor_two.look(0.0, 0.0)
	# From the threshold on the first moments are played before them, and nobody walks away from those.
	adapter.player.position = adapter._crossing.to_global(Vector3(0.0, 0.05, -0.7))
	for tick in 12:
		await physics_frame
	_assert_true(adapter._floor_two.shows(), "the first moments should begin at the threshold: part %d" % adapter._floor_two.opening.part)
	adapter._floor_two.opening.skip()
	# While the picture came they may have gone some of the way to the parapet: from the doors again, to be sure of a step.
	adapter.player.position = adapter._crossing.to_global(Vector3(0.0, 0.05, -0.4))
	var steps := [0]
	adapter._floor_two.hotel.filming.stepped.connect(func(_weight: float, _running: float) -> void: steps[0] += 1)
	var carpet: int = adapter._footsteps.step_count
	Input.action_press("reality_forward")
	# The engine's own ticks: a body moved outside of them goes as far as the last picture took, which on a busy computer is a leap, not a step.
	for tick in 150:
		await physics_frame
	Input.action_release("reality_forward")
	var stands: Vector3 = adapter._crossing.to_local(adapter.player.position)
	_assert_true(stands.z < -2.4 and stands.z > -3.6, "they should walk to the parapet and no further: %s" % stands)
	_assert_true(steps[0] >= 1, "their steps should be the hotel's: %d" % steps[0])
	_assert_eq(adapter._footsteps.step_count, carpet, "and not the basement's as well")
	_assert_true(not adapter.pose().has("sway_offset"), "nor its walking shake")
	_tick(game_root, 4.0)
	_assert_true(adapter._crossing.over() and adapter._crossing.car.doors_open <= 0.0, "the elevator should have shut behind them")


func _test_settings_hold_it(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var visit: HotelVisit = adapter._floor_two.hotel
	var settings_open = game_root._value_model(PropertyKeysScript.SETTINGS_OPEN)
	settings_open.write(true)
	await process_frame
	await process_frame
	var held: Transform3D = game_root._camera.global_transform
	for frame in 20:
		await process_frame
	_assert_true(game_root._camera.global_transform == held and (visit.sounds._beds["air_hall"] as AudioStreamPlayer).stream_paused, "open settings should hold the picture and its sound")
	game_root._present_vhs(false)
	game_root._present_vhs(true)
	_assert_true(not game_root._vhs_overlay.visible, "and lay no filter over it, not even one that is switched on in them")
	settings_open.write(false)
	await process_frame
	for frame in 20:
		await process_frame
	_assert_true(game_root._camera.global_transform != held and not (visit.sounds._beds["air_hall"] as AudioStreamPlayer).stream_paused, "afterwards it should go on")


func _test_a_jump_gives_the_eyes_back(game_root) -> void:
	await _jump(game_root, 2)
	await _assert_eyes_are_the_games(game_root, "after a jump to another round")
	_assert_true(game_root._vhs_overlay.visible and game_root._vignette.visible, "with the game's own picture whole again")
	_assert_true(_find(game_root, "Hotel") == null, "and the hotel gone")


func _test_the_long_corridor_is_walked_to_its_end(game_root) -> void:
	await _step_into_the_last_elevator(game_root)
	_skip_the_ride(game_root)
	_walk_out(game_root)
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = adapter._crossing.to_global(Vector3(0.0, 0.05, 3.0 - LONG_CORRIDOR))
	adapter.yaw = 0.0
	Input.action_press("reality_forward")
	for frame in 300:
		await physics_frame
		if str(adapter.interaction_outcome().get("kind")) != "none" or game_root.session_mode() != "gameplay":
			break
	# Behind the shut door the player waits until the rest has been read, however long this computer takes for it.
	var latest := Time.get_ticks_msec() + 180000
	while not adapter._floor_two.leads() and Time.get_ticks_msec() < latest:
		await physics_frame
	Input.action_release("reality_forward")
	var stands: Vector3 = adapter._crossing.to_local(adapter.player.position)
	_assert_true(stands.z < -LONG_CORRIDOR - 1.4 and absf(stands.y) < 0.06, "the door at its end should give way: %s" % stands)
	_assert_true(adapter._floor_two.leads(), "and the maze behind it should have taken them over")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "nothing should end there")
	_assert_eq(game_root.session_mode(), "gameplay", "the game should go on")
	_assert_true(_find(game_root, "TitleCard") == null and _find(game_root, "DoorFade") == null, "with no title and no black")
	_assert_true(adapter.sight_is_filmed(), "and the hotel still before their eyes")


func _test_a_save_in_the_hotel_comes_back_into_it(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	game_root.show_main_menu()
	await process_frame
	_assert_true(_find(game_root, "Hotel") == null and _find(game_root, "ElevatorRideCrossing") == null, "the main menu should leave nothing of the hotel")
	await _go_on_in_the_elevator(game_root)
	_assert_true(adapter._floor_two is Way and adapter.on_security_camera(), "the elevator should bring the player to the hotel")
	_walk_out(game_root)
	_assert_true(adapter.sight_is_filmed() and not game_root._vhs_overlay.visible, "which films them as it did before")
	_assert_eq(game_root.session_mode(), "gameplay", "and the game goes on in it")
	await _jump(game_root, 2)
	await _assert_eyes_are_the_games(game_root, "after that")


## What holds the picture up is done while nobody sees it: the lobby has been read before the floor is put before the doors, and the maze is hung up
## while there is nothing but black.
func _test_nothing_holds_the_picture_up() -> void:
	Way.Light.forget()
	var way := Way.new()
	way.build()
	while not way.is_built():
		await process_frame
	_assert_true(Way.Light._books.has(Way.Lobby.HOME + "real/"), "the lobby should have been read when the floor is ready")
	var camera := Camera3D.new()
	root.add_child(camera)
	var car := ElevatorCar.new()
	root.add_child(car)
	car.build()
	car.stand_in_building()
	root.add_child(way)
	way.take_camera(camera, car)
	while not way.maze.is_built():
		await process_frame
	for i in 3:
		await process_frame
	_assert_true(way.maze.get_parent() == null, "under a picture that is seen the maze should wait")
	way.nobody_sees()
	_assert_true(way.is_maze_ready() and not way.maze.visible, "in a black it should be hung up")
	way.queue_free()
	car.queue_free()
	camera.queue_free()
	await process_frame


## `--floor-two` begins in the elevator, in a run of its own; from the hotel the F9 panel puts the player anywhere on the way.
func _test_floor_two_can_be_tried_alone(game_root) -> void:
	game_root.start_on_floor_two()
	_assert_true(game_root._save_path == game_root.FLOOR_TWO_TRY_PATH, "it should leave the player's own save alone: %s" % game_root._save_path)
	game_root._save_path = TEST_SAVE_PATH
	var adapter = game_root._reality_scene_adapter
	_assert_true(adapter.on_security_camera() and game_root.session_mode() == "gameplay" and game_root.game.phone_owned, "it should begin in the elevator, with the phone")
	_assert_true(not adapter.start_on_floor_two("exit"), "where nobody can be put anywhere yet")
	await _wait_for_the_ride(adapter)
	_skip_the_ride(game_root)
	_walk_out(game_root)
	_assert_true(adapter.sight_is_filmed() and not adapter.floor_two_leads(), "setup should stand in the hotel")
	_assert_true(not adapter.start_on_floor_two("exit"), "nor as long as the camera is on its way into their eyes")
	var latest := Time.get_ticks_msec() + 180000
	while not (adapter._crossing.seen_by_player() and adapter._floor_two.is_maze_ready()) and Time.get_ticks_msec() < latest:
		await process_frame
	var rules = adapter._floor_two.maze.floor_two.rules
	for place: String in ["lobby", "stretched", "exit"]:
		GameEventBus.raise(UiIntents.FLOOR_TWO_JUMP_REQUESTED, {UiIntents.KEY_PLACE: place})
		await physics_frame
		await physics_frame
		_assert_true(adapter.floor_two_leads() and rules.in_lobby == (place == "lobby"), "it should stand at %s" % place)
		var stands: Vector2 = Vector2(rules.STARTS[place][0], rules.STARTS[place][1]) if place != "lobby" else rules.plan.LOBBY.get_center()
		_assert_true(Vector2(rules.x, rules.y).distance_to(stands) < 1.2, "just there: %s is not %s" % [Vector2(rules.x, rules.y), stands])
		var seen: Vector3 = adapter._floor_two.maze.to_local(adapter.player.position)
		_assert_true(Vector2(seen.x, -seen.z).distance_to(Vector2(rules.x, rules.y)) < 0.1, "and the game knows it: %s" % seen)
	_assert_true(not adapter.start_on_floor_two("nowhere"), "a place that is not there is refused")
	# The floor turns the view as well (a fall, a film, the corridor that turns). Whatever it did, the mouse still reaches as far down and up as ever.
	for turned: float in [0.5, -0.4]:
		for way: float in [3000.0, -3000.0]:
			adapter.apply_look_delta(Vector2(0.0, way), 0.1)
			rules.pitch = turned
			adapter.apply_look_delta(Vector2(0.0, way), 0.1)
			_assert_true(is_equal_approx(rules.pitch, Maze.LOOK_DOWN if way > 0.0 else Maze.LOOK_UP), "from %.1f the view should go all the way: %.2f" % [turned, rules.pitch])
	adapter.apply_look_delta(Vector2(0.0, 300.0), 0.1)
	_assert_true(rules.pitch < Maze.LOOK_UP - 0.4, "and come back at once: %.2f" % rules.pitch)


## In the lift at the end the doors shut and it goes; when they open the player stands before the church, in the dark, and the same hands hold the camera.
## They wade in, and the water turns red. Whoever leaves for the main menu leaves nothing behind.
func _test_its_exit_leads_to_the_church(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var way: Way = adapter._floor_two
	_assert_true(way.church != null, "setup needs the church's files")
	var latest := Time.get_ticks_msec() + 180000
	while not way.is_maze_ready() and Time.get_ticks_msec() < latest:
		await process_frame
	GameEventBus.raise(UiIntents.FLOOR_TWO_JUMP_REQUESTED, {UiIntents.KEY_PLACE: Way.CHURCH})
	await physics_frame
	await physics_frame
	var maze := way.maze
	_assert_true(maze.floor_two.rules.done and way.part_of_floor() == "maze", "it should stand in the exit")
	_assert_true(way.church.church == null, "the church is only read behind the lift's shut doors")
	var camera: Camera3D = root.get_camera_3d()
	_tick(game_root, maze.GOES_AT + 0.5)
	await process_frame
	await process_frame
	_assert_true(way.is_gone() and way.part_of_floor() == Way.CHURCH, "the lift should go on with the player")
	_assert_true(not maze.floor_two.outside.is_visible_in_tree() and not maze.hud.visible, "and nothing of the maze be seen any more")
	_assert_true(root.get_camera_3d() == camera, "but by the same camera")
	_assert_true(not adapter.start_on_floor_two("exit"), "from here nobody goes back")
	var ride := way.church
	_assert_true(ride.is_in_lift() and way.is_busy(), "they stand in the lift")
	while ride.doors < ride.OPEN_ENOUGH and Time.get_ticks_msec() < latest:
		await process_frame
	_assert_true(ride.doors >= ride.OPEN_ENOUGH and ride.church.lit == 0.0, "which opens on the dark")
	while ride.church.lit < 1.0 and Time.get_ticks_msec() < latest:
		await process_frame
	_assert_true(ride.church.lit == 1.0 and ride.church.water_red == 0.0, "then there is light over an island in clear water")
	_assert_true(maze._to_give_back.is_empty() and not Way.Light._books.has(Way.Light.HOME), "by then the maze has given back what it had on the graphics card")
	_assert_true(not maze.floor_two.can_process() and not way.lobby.can_process(), "and nothing in it works on")
	var stood: Vector3 = ride.church.to_local(adapter.player.position)
	stood -= Church.DOORS_AT
	_assert_true(Vector2(stood.x, stood.z).length() < 2.0, "right before the player: %s from its doorway" % stood)
	for tick in 60 * 30:
		way.lead(1.0 / 60.0, Vector2(0.0, 1.0), false)
		if ride.church.lit > 0.0 and ride.church._coming:
			break
		await physics_frame
	_assert_true(ride.church._coming, "near the building the water turns: %s" % ride.church.to_local(ride.body.global_position))
	_assert_true(ride.doors < 1.0 and not way.is_busy(), "and the lift has shut behind them")
	game_root.show_main_menu()
	await process_frame
	await process_frame
	_assert_true(_find(game_root, "FloorTwo") == null and not is_instance_valid(ride), "with nothing of the floor left")


## The F9 panel's dream from inside floor two, for whoever tests: out of the maze and out of the church, with the dream's own sight and the game's own body
## and picture back.
func _test_the_panel_leads_from_floor_two_into_the_dream(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	for place: String in ["giant", Way.CHURCH]:
		game_root.start_on_floor_two()
		game_root._save_path = TEST_SAVE_PATH
		await _wait_for_the_ride(adapter)
		_skip_the_ride(game_root)
		_walk_out(game_root)
		var way: Way = adapter._floor_two
		var latest := Time.get_ticks_msec() + 60000
		while not (adapter._crossing.seen_by_player() and way.is_maze_ready()) and Time.get_ticks_msec() < latest:
			await process_frame
		GameEventBus.raise(UiIntents.FLOOR_TWO_JUMP_REQUESTED, {UiIntents.KEY_PLACE: place})
		await physics_frame
		await physics_frame
		if place == Way.CHURCH:
			_tick(game_root, way.maze.GOES_AT + 0.5)
			await process_frame
			await process_frame
		_assert_eq(way.part_of_floor(), Way.CHURCH if place == Way.CHURCH else "maze", "setup should be in the %s" % place)
		GameEventBus.raise(UiIntents.DREAM_JUMP_REQUESTED)
		await process_frame
		await process_frame
		_assert_true(adapter.in_dream() and not adapter.floor_two_leads() and not is_instance_valid(way), "from the %s: the player should be in the dream, and nothing of the floor left" % place)
		var camera: Camera3D = game_root._camera
		_assert_true(root.get_camera_3d() == camera and camera.attributes == null and is_equal_approx(camera.far, game_root.DREAM_SIGHT.y), "seen as the dream is after the %s: up to %.1f m" % [place, camera.far])
		_assert_true(root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale, game_root.world_scale(root.size.y, game_root.DREAM_LINES)), "and drawn as it is: %d, %.2f" % [root.msaa_3d, root.scaling_3d_scale])
		var player: CharacterBody3D = adapter.player
		var capsule := player.shape_owner_get_shape(player.get_shape_owners()[0], 0) as CapsuleShape3D
		_assert_true(is_equal_approx(capsule.radius, 0.34), "by the game's own body: %.2f m" % capsule.radius)
		_assert_true(game_root._vhs_overlay.visible and game_root._vignette.visible, "with the game's own picture whole again")


## Whoever leaves the dream while the hotel is still being read does not wait for it.
func _test_nobody_waits_for_a_hotel_that_is_not_wanted(game_root) -> void:
	await _jump(game_root, LAST_ROUND)
	await _leave_the_last_round(game_root)
	var adapter = game_root._reality_scene_adapter
	for frame in 3000:
		await physics_frame
		if adapter._floor_two_comes != null:
			break
	_assert_true(adapter._floor_two_comes != null and not adapter._floor_two_comes.is_built(), "setup should be reading the hotel")
	var hotel: HotelFloor = adapter._floor_two_comes.hotel._reading.hotel
	# The walk through the demo's dream makes no ride.
	_play(game_root, false)
	var began := Time.get_ticks_msec()
	adapter._clear_crossing()
	_assert_true(Time.get_ticks_msec() - began < 200, "leaving should not stop the game: %d ms" % (Time.get_ticks_msec() - began))
	_assert_true(adapter._floor_two_comes == null and adapter._crossing == null, "the ride should be gone")
	for frame in 20000:
		await process_frame
		if not is_instance_valid(hotel):
			break
	_assert_true(not is_instance_valid(hotel), "and the hotel as soon as it can")


func _skip_the_ride(game_root) -> void:
	var crossing: ElevatorRideCrossing = game_root._reality_scene_adapter._crossing
	# Out of the dream its doors shut before the player's own eyes first.
	for tick in 900:
		if not crossing.before_own_eyes():
			break
		_tick(game_root, TICK)
	_tick(game_root, 0.5)
	_hold_space(true)
	_tick(game_root, 1.0)
	_hold_space(false)
	_assert_eq(game_root._reality_scene_adapter._crossing.ride.part(), &"arrival", "setup should skip to the opening doors")


func _walk_out(game_root) -> void:
	Input.action_press("reality_forward")
	for tick in 900:
		_tick(game_root, TICK)
		if not game_root._reality_scene_adapter._crossing.riding():
			break
	Input.action_release("reality_forward")
	_assert_true(not game_root._reality_scene_adapter._crossing.riding(), "setup should walk out")


## Where the elevator's security camera hangs.
func _corner(game_root) -> Vector3:
	var crossing: ElevatorRideCrossing = game_root._reality_scene_adapter._crossing
	return crossing.car.to_global(crossing.ride.camera_place().origin)


## The picture's way out of the security camera's corner into the player's hand and up before their eyes. It does not jump, settings hold it, and the mouse
## does not count before it is there. (The engine ticks as well, more often the slower the computer is: the way has a clock of its own.)
func _come_to_the_eyes(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var camera: Camera3D = game_root._camera
	# One whole frame.
	await process_frame
	await process_frame
	_assert_true(adapter._crossing._taking != null and camera.global_position.distance_to(_corner(game_root)) < 0.05, "the picture should not be cut when the camera comes off its wall: %s" % camera.global_position)
	var last := camera.global_position
	var looks: float = adapter.yaw
	var then: float = adapter._crossing._taking.time
	var was_held := false
	var gone_before := 0.0
	var hung: bool = adapter._floor_two.maze.is_inside_tree()
	for tick in 600:
		if adapter._crossing._taking == null:
			break
		var now: float = adapter._crossing._taking.time
		if now < 1.0:
			adapter.apply_look_delta(Vector2(-300.0, 0.0), 0.1)
			_assert_true(is_equal_approx(adapter.yaw, looks), "the mouse should not count after %.2f s" % now)
		elif not was_held:
			was_held = true
			await _assert_settings_hold(game_root)
			last = camera.global_position
		_tick(game_root, TICK)
		await process_frame
		var gone: float = (adapter._crossing._taking.time if adapter._crossing._taking != null else ElevatorRideCrossing.TakingScript.SECONDS) - then
		# What is seen now was drawn in the frame before, which may have been a slower one.
		_assert_true(camera.global_position.distance_to(last) < 3.0 * maxf(gone, gone_before) + 0.08, "it should not jump from %s to %s in %.2f s" % [last, camera.global_position, gone])
		last = camera.global_position
		then += gone
		gone_before = gone
		if adapter._crossing._taking != null:
			_assert_true(adapter._floor_two.well.does == Well.Does.WAITS and not adapter.floor_two_leads() and adapter._floor_two.is_busy() and adapter.floor_two_words() == null, "nothing should happen in the hotel before it is there")
			_assert_true(adapter._floor_two.maze.is_inside_tree() == hung, "nor hold it up on its way")
	_assert_true(adapter._crossing.to_local(adapter.player.position).z < 0.6, "they should have come up to the doors by themselves with no key held: %s" % adapter.player.position)
	_assert_true(was_held and adapter._crossing._taking == null and adapter._crossing.hands() == 1.0, "it should come to its end, and the player have their hands then")


func _assert_settings_hold(game_root) -> void:
	var settings_open = game_root._value_model(PropertyKeysScript.SETTINGS_OPEN)
	settings_open.write(true)
	await process_frame
	await process_frame
	var held: Transform3D = game_root._camera.global_transform
	for frame in 20:
		await process_frame
	_assert_true(game_root._camera.global_transform == held, "open settings should hold the camera on its way: %s, not %s" % [held.origin, game_root._camera.global_position])
	settings_open.write(false)
	await process_frame


func _assert_eyes_are_the_games(game_root, when: String) -> void:
	var camera: Camera3D = game_root._camera
	await process_frame
	await process_frame
	_assert_true(is_equal_approx(camera.near, game_root.WORLD_SIGHT.x) and is_equal_approx(camera.far, game_root.WORLD_SIGHT.y), "the sight should be the game's own %s: %.3f to %.1f" % [when, camera.near, camera.far])
	_assert_true(camera.attributes != null and is_equal_approx(root.scaling_3d_scale, game_root.world_scale(root.size.y)), "and its focus and its size: %.2f" % root.scaling_3d_scale)
	_assert_eq(int(root.msaa_3d), int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")), "and how finely it is drawn")
	var player: CharacterBody3D = game_root._reality_scene_adapter.player
	if player != null:
		var capsule := player.shape_owner_get_shape(player.get_shape_owners()[0], 0) as CapsuleShape3D
		_assert_true(is_equal_approx(capsule.radius, 0.34), "and the player's body: %.2f m" % capsule.radius)
