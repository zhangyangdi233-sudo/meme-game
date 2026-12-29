extends SceneTree
## The way out of the last round in the whole game: its exit door opens on an elevator, whose doors shut behind the player
## and open again only once the dream stands (planner, 2026-12-16). The dream takes the phone, the look and the drawing
## for itself and gives them back; its elevator goes black and leads to the title, and the title to the main menu. A save
## made in the dream begins it again, one made at the title comes back on the title alone.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const WAYS := ["door"]
const LAST_ROUND := ProgressScript.BASEMENT_ROUND_COUNT
const TEST_SAVE_PATH := "user://test_dream_ending_scene_save.dat"
const TEST_PREFERENCES_PATH := "user://test_dream_ending_scene_preferences.cfg"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_files()
	await _run()
	_remove_files()
	if _failures.is_empty():
		print("dream ending scene tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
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
	_assert_true(game_root._save_progress(), "setup should save the run in the basement")
	game_root.show_main_menu()
	await process_frame
	_assert_true(game_root.continue_game(), "setup should continue the basement save")
	await process_frame
	await process_frame
	await _test_only_the_last_round_has_the_dream_ready(game_root)
	await _test_the_exit_door_opens_on_the_elevator(game_root)
	await _test_the_elevator_opens_again_once_the_dream_stands(game_root)
	await _test_the_elevator_stays_behind_and_goes_out(game_root)
	await _jump(game_root, LAST_ROUND)
	await _test_the_exit_leads_into_the_dream(game_root)
	await _test_the_dream_holds_with_the_settings_open(game_root)
	await _test_the_first_show_takes_the_look_and_the_walk(game_root)
	await _test_a_save_in_the_dream_begins_it_again(game_root)
	await _test_the_elevator_goes_black_and_leads_to_the_title(game_root)
	await _test_the_title_waits_and_leads_to_the_main_menu(game_root)
	await _test_a_save_at_the_title_comes_back_on_the_title_alone(game_root)
	await _test_a_jump_out_of_the_dream_gives_everything_back(game_root)
	game_root.queue_free()
	await process_frame


func _test_only_the_last_round_has_the_dream_ready(game_root) -> void:
	await _jump(game_root, LAST_ROUND - 1)
	_assert_true(game_root.find_child("DreamEnding", true, false) == null, "the round before the last should have no dream ready")
	await _jump(game_root, LAST_ROUND)
	var ready := game_root.find_child("DreamEnding", true, false) as DreamEnding
	_assert_true(ready != null and ready.get_viewport() != game_root.get_viewport(), "the last round should have the dream ready out of sight, in a world of its own")
	_assert_true(ready != null and ready.sound == null and not ready.is_processing(), "the dream should stand still and silent until it is walked into")
	_assert_true(not game_root._in_dream() and not game_root._phone_locked(), "the last round should be played as any other")


## Until the door is named the elevator is nowhere to be seen; then the leaf swings open by itself on the lit car, and
## there is nothing to press.
func _test_the_exit_door_opens_on_the_elevator(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var stage: ChapterOneStage = adapter._chapter_stage
	_assert_true(stage._elevator != null and not stage._elevator.visible, "the elevator should wait unseen behind the shut door")
	game_root.game.free_sentence_units = ["门", "是", "出", "口"]
	_assert_eq(str(game_root.game.submit_free_sentence("zh").get("tier")), "rule", "门是出口 should be the last round's rule")
	_assert_eq(game_root.game.basement_exits(), ["door"], "门是出口 should make the door the exit")
	await create_timer(3.0).timeout
	_assert_true(stage._elevator.visible and is_equal_approx(stage._elevator.doors_open, 1.0), "the door should open on the elevator, its own doors open")
	await _stand_at(game_root, Vector3(-2.6, 0.05, -3.3))
	_assert_true(str(adapter.nearby_outcome().get("kind")) != "exit", "there should be nothing to press at the open door")
	_assert_true(not stage.exit_elevator_boarded(), "the elevator should wait for the player")


## The elevator takes the player on their own feet. Its doors shut, the basement goes and the dream comes while they are
## shut, and they open only once it stands: no black screen, and nothing to be seen of the change.
func _test_the_elevator_opens_again_once_the_dream_stands(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var ready := game_root.find_child("DreamEnding", true, false) as DreamEnding
	adapter.yaw = 90.0
	Input.action_press("reality_forward")
	for frame in 400:
		await physics_frame
		if str(adapter.interaction_outcome().get("kind")) == "elevator":
			break
	Input.action_release("reality_forward")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "elevator", "walking in through the door should start the ride")
	_assert_eq(ProgressScript.phase_of(game_root.game.chapter_one_progress), ProgressScript.PHASE_PASSAGE, "the ride should leave the last round")
	var car: ElevatorCar = adapter._chapter_stage._elevator
	var shut_before := false
	var gap_at_change := INF
	var blackened := false
	for frame in 20000:
		await process_frame
		blackened = blackened or Harness.find_node_by_name(game_root, "DoorFade") != null
		if not adapter.in_dream():
			shut_before = shut_before or car.doors_open <= 0.0
		elif is_inf(gap_at_change):
			gap_at_change = car.doors_open
		if adapter.in_dream() and str(adapter.interaction_outcome().get("kind")) != "elevator":
			break
	_assert_true(shut_before and gap_at_change <= 0.0, "the dream should come only behind shut doors: %s" % str(gap_at_change))
	_assert_true(not blackened, "the screen should not go black for the ride")
	_assert_true(adapter.in_dream() and adapter._ending == ready, "the ride should end in the dream the last round had ready")
	_assert_true(Harness.find_node_by_name(game_root, "BasementRoom") == null, "nothing should be left of the basement")
	_assert_true(is_instance_valid(car) and ready.is_ancestor_of(car) and is_equal_approx(car.doors_open, 1.0), "the same elevator should stand in the dream with its doors open")
	_assert_true(adapter.player.position.distance_to(car.global_position) < 2.5, "the player should still stand in it: %s" % str(adapter.player.position))
	_assert_eq(ready.passage.shows_played(), 0, "the dream should not have begun without the player")


## Walking out, the player begins the dream; the elevator shuts behind them, goes out and is gone.
func _test_the_elevator_stays_behind_and_goes_out(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var car: ElevatorCar = adapter._ending._arrival
	adapter.yaw = 0.0
	Input.action_press("reality_forward")
	for frame in 600:
		await physics_frame
		if adapter.player.position.z < car.global_position.z - 1.2:
			break
	Input.action_release("reality_forward")
	_assert_true(adapter.player.position.z < car.global_position.z - 1.2, "the player should walk out of the elevator: %s" % str(adapter.player.position))
	await create_timer(4.0).timeout
	_assert_true(not is_instance_valid(car), "the elevator should be gone once it has shut behind the player")
	_assert_true(adapter.in_dream(), "the player should be left in the dream")


func _test_the_exit_leads_into_the_dream(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var slide: float = adapter.player.wall_min_slide_angle
	var ready := game_root.find_child("DreamEnding", true, false) as DreamEnding
	await _leave_the_last_round(game_root)
	_assert_true(adapter.in_dream() and adapter._ending == ready, "the exit should lead into the dream the last round had ready")
	_assert_true(ready.get_viewport() == game_root.get_viewport(), "the dream should stand in the game's own world")
	_assert_true(Harness.find_node_by_name(game_root, "BasementRoom") == null and Harness.find_node_by_name(game_root, "OpeningWorld") == null, "neither the basement nor the white door's world should be left")
	_assert_true(not adapter.floor.visible, "the tower's street should stay out of sight")
	_assert_true(adapter.player.position.distance_to(ready.start_position()) < 0.3, "the player should stand at the dream's beginning: %s" % str(adapter.player.position))
	_assert_true(game_root._camera.global_position.distance_to(adapter.player.position + Vector3(0.0, RealitySceneAdapter.EYE_HEIGHT, 0.0)) < 0.2, "the view should stand in the player's eyes at once")
	_assert_true(game_root._phone_locked(), "the phone should stay down in the dream")
	_assert_true(game_root.get_viewport().msaa_3d == Viewport.MSAA_DISABLED and game_root.get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA, "the dream should be smoothed as a finished picture")
	_assert_true(game_root._camera.compositor == null and game_root._camera.attributes == null, "the dream should be seen without blur")
	_assert_eq(adapter.player.wall_min_slide_angle, 0.0, "the player should slide along the dream's round trunks")
	_assert_true(AudioServer.get_bus_index(DreamSound.ALL_BUS) > 0, "the dream should be heard")
	for player in [game_root._audio_controller.phone_ambience, game_root._audio_controller.reality_ambience, game_root._audio_controller.pollution_ambience]:
		_assert_eq(float(player.get_meta("target_volume_db")), -60.0, "the game's own music should fall silent in the dream")
	game_root.set_meta("slide", slide)


func _test_the_dream_holds_with_the_settings_open(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var settings_open = game_root._value_model(PropertyKeysScript.SETTINGS_OPEN)
	settings_open.write(true)
	await process_frame
	var clock: float = adapter._ending.passage.clock
	var stood: Vector3 = adapter.player.position
	Input.action_press("reality_forward")
	for frame in 10:
		await physics_frame
		await process_frame
	Input.action_release("reality_forward")
	_assert_eq(adapter._ending.passage.clock, clock, "no time should go by in the dream under open settings")
	_assert_true(adapter.player.position.distance_to(stood) < 0.05, "nobody should walk under open settings")
	settings_open.write(false)
	for frame in 3:
		await process_frame
	_assert_true(adapter._ending.passage.clock > clock, "the dream should go on once the settings are closed")


func _test_the_first_show_takes_the_look_and_the_walk(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = Vector3(0.0, 0.03, DreamPassage.LINE_ONE + 0.3)
	adapter.yaw = 25.0
	Input.action_press("reality_forward")
	for frame in 120:
		await physics_frame
		if adapter._ending.passage.shows_played() > 0:
			break
	_assert_eq(adapter._ending.passage.shows_played(), 1, "walking on should begin the first show")
	for frame in 240:
		await process_frame
		if float(adapter._ending.passage.staging()["weight"]) >= 0.999:
			break
	for frame in 2:
		await physics_frame
	_assert_true(float(adapter._ending.passage.staging()["weight"]) >= 0.999, "the first show should take the look")
	_assert_true(absf(adapter.yaw - float(adapter._ending.passage.staging()["yaw"])) < 1.0, "the look handed back should be the one the show ends on")
	Input.action_release("reality_forward")


func _test_a_save_in_the_dream_begins_it_again(game_root) -> void:
	_assert_true(game_root._save_progress(), "the dream should save")
	game_root.show_main_menu()
	await process_frame
	_assert_true(AudioServer.get_bus_index(DreamSound.ALL_BUS) < 0, "the dream should not be heard behind the main menu")
	_assert_true(game_root.continue_game(), "the save should continue")
	for frame in 4:
		await process_frame
	var adapter = game_root._reality_scene_adapter
	_assert_eq(ProgressScript.phase_of(game_root.game.chapter_one_progress), ProgressScript.PHASE_PASSAGE, "the save should come back in the passage")
	_assert_true(adapter.in_dream() and adapter._ending.passage.shows_played() == 0, "the dream should begin again")
	_assert_true(adapter.player.position.distance_to(adapter._ending.start_position()) < 0.3, "the player should stand at its beginning: %s" % str(adapter.player.position))
	_assert_true(game_root._phone_locked(), "the phone should stay down in the continued dream")


func _test_the_elevator_goes_black_and_leads_to_the_title(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter._ending.passage.entered.emit()
	_assert_eq(ProgressScript.phase_of(game_root.game.chapter_one_progress), ProgressScript.PHASE_DEMO_END, "the elevator should end the demo")
	await process_frame
	await process_frame
	_assert_eq(game_root.session_mode(), "gameplay", "the title should wait for the black")
	var darkest := 0.0
	var color := Color.WHITE
	for frame in 4000:
		await process_frame
		var fade := Harness.find_node_by_name(game_root, "DoorFade") as ColorRect
		if fade != null and fade.color.a > darkest:
			darkest = fade.color.a
			color = fade.color
		if game_root.session_mode() == "ending":
			break
	_assert_true(darkest > 0.99 and color.get_luminance() < 0.05, "the screen should go black, not white: %s" % str(color))
	_assert_eq(game_root.session_mode(), "ending", "the black should lead to the title")
	var title := Harness.find_node_by_name(game_root, "TitleCard") as TitleCard
	_assert_true(title != null and title.is_visible_in_tree(), "the title should show")
	_assert_true(Harness.find_node_by_name(game_root, "EndingScreen") == null, "the tower's ending should stay out of the demo")
	for frame in 4000:
		await process_frame
		if not adapter.in_dream():
			break
	for frame in 2:
		await process_frame
	_assert_true(not adapter.in_dream(), "the dream should go away behind the title")
	_assert_true(AudioServer.get_bus_index(DreamSound.ALL_BUS) < 0, "nothing of the dream should be heard behind the title")
	_assert_eq(adapter.player.wall_min_slide_angle, float(game_root.get_meta("slide")), "the player should slide as before")
	_assert_eq(int(game_root.get_viewport().msaa_3d), int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")), "the drawing should be the game's own again")


func _test_the_title_waits_and_leads_to_the_main_menu(game_root) -> void:
	var title := Harness.find_node_by_name(game_root, "TitleCard") as TitleCard
	title.shown = 0.5
	_push_key(game_root, KEY_SPACE)
	_assert_eq(game_root.session_mode(), "ending", "a key before the name stands should not skip it")
	_assert_true(game_root._save_progress(), "the title should save")
	title.shown = TitleCard.READY_AT
	_push_click(game_root)
	await process_frame
	await process_frame
	_assert_eq(game_root.session_mode(), "main_menu", "a click on the title should lead to the main menu")
	_assert_true(Harness.find_node_by_name(game_root, "TitleCard") == null, "the title should go away with the run")


func _test_a_save_at_the_title_comes_back_on_the_title_alone(game_root) -> void:
	_assert_true(game_root.continue_game(), "the save should continue")
	for frame in 6:
		await process_frame
	_assert_eq(game_root.session_mode(), "ending", "a save at the title should come back on it")
	_assert_true(Harness.find_node_by_name(game_root, "TitleCard") != null, "the title should come back")
	_assert_true(game_root.find_child("DreamEnding", true, false) == null and AudioServer.get_bus_index(DreamSound.ALL_BUS) < 0, "no dream should be built or heard behind it")


func _test_a_jump_out_of_the_dream_gives_everything_back(game_root) -> void:
	await _jump(game_root, LAST_ROUND)
	_assert_eq(game_root.session_mode(), "gameplay", "a jump should leave the title")
	await _leave_the_last_round(game_root)
	_assert_true(game_root._in_dream(), "the last round played again should lead into the dream again")
	await _jump(game_root, 2)
	_assert_true(not game_root._in_dream() and game_root.find_child("DreamEnding", true, false) == null, "the jump should take the dream away")
	_assert_true(Harness.find_node_by_name(game_root, "BasementRoom") != null, "the round jumped to should stand")
	# The motion blur needs a drawing device, which a headless run has none of.
	_assert_true(game_root._camera.attributes != null, "the basement should be seen through its own lens again")
	_assert_eq(game_root._camera.compositor != null, RenderingServer.get_rendering_device() != null, "the basement should have its motion blur again")
	_assert_true(not game_root._phone_locked(), "the phone should come up again")
	_assert_eq(game_root._reality_scene_adapter.player.wall_min_slide_angle, float(game_root.get_meta("slide")), "the player should slide as before")


func _jump(game_root, round_number: int) -> void:
	GameEventBus.raise(UiIntentsScript.CHAPTER_ROUND_JUMP_REQUESTED, {UiIntentsScript.KEY_INDEX: round_number})
	for frame in 4:
		await process_frame


func _stand_at(game_root, at: Vector3) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = at
	adapter.player.velocity = Vector3.ZERO
	for frame in 6:
		await physics_frame
	await process_frame


## The round's state moves on with nobody in its elevator, as a save loaded past it does: the dream then begins by itself.
func _leave_the_last_round(game_root) -> void:
	game_root.game._step_chapter_one(ProgressScript.deliver(game_root.game.chapter_one_progress, WAYS))
	_assert_true(game_root.game.leave_basement_round(WAYS[0]), "the last round should be left by its exit")
	for frame in 4:
		await process_frame


func _push_key(game_root, keycode: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		game_root.get_viewport().push_input(key, true)


func _push_click(game_root) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = Vector2(400.0, 300.0)
		click.pressed = pressed
		game_root.get_viewport().push_input(click, true)


func _remove_files() -> void:
	for path in [TEST_SAVE_PATH, TEST_PREFERENCES_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
