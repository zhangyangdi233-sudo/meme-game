extends SceneTree
## A new run plays chapter one's opening in the main scene: black, the white door and the narration, the knock on
## its line, the door opening by itself once both are done, and the elevator behind it down to the basement. The narration locks movement, look and
## the phone, settings pauses it, and a save in the middle continues on the same line without replaying the knock.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const GameEventsScript = preload("res://scripts/game_events.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const RegistryScript = preload("res://framework/service_registry.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")
const TEST_SAVE_PATH := "user://test_opening_scene_save.dat"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_save()
	await _run()
	_remove_save()
	if _failures.is_empty():
		print("opening scene tests passed")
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
	game_root._locale.set_locale("zh")
	game_root.new_game()
	await process_frame
	await process_frame
	await _test_a_new_run_opens_on_black_water_and_the_narration(game_root)
	await _test_the_narration_locks_movement_look_and_the_phone(game_root)
	await _test_a_click_reads_the_next_line(game_root)
	await _test_the_knock_sounds_on_its_line_and_settings_pauses_it(game_root)
	await _test_a_save_continues_on_the_same_line_without_the_knock(game_root)
	await _test_the_door_waits_for_the_knock_then_the_elevator_goes_to_the_basement(game_root)
	game_root.queue_free()
	await process_frame


func _test_a_new_run_opens_on_black_water_and_the_narration(game_root) -> void:
	_assert_eq(game_root.session_mode(), "prologue", "a new run should open on the narration")
	var panel := Harness.find_node_by_name(game_root, "OpeningNarrationPanel") as Control
	_assert_true(panel != null and panel.visible, "a new run should mount the opening narration")
	_assert_true(Harness.find_node_by_name(game_root, "OpeningWorld") != null, "a new run should build the black water and the white door")
	_assert_true(Harness.find_node_by_name(game_root, "PrologueOverlay") == null, "the old prologue should be gone")
	_assert_eq(str(game_root.game.view_state), "npc_up", "the opening should look at the world, not the phone")
	var black := Harness.find_node_by_name(panel, "OpeningBlack") as ColorRect
	_assert_true(black != null and black.visible, "the opening should start on black")
	panel._process(2.1)
	var line := Harness.find_node_by_name(panel, "OpeningNarrationLine") as Label
	_assert_true(line != null and line.visible, "the first line should follow the black")
	_assert_eq(line.text, "？？？：你好。看来你又一次遗忘了我……", "the first line should be the manuscript's first line behind the speaker tag")


func _test_the_narration_locks_movement_look_and_the_phone(game_root) -> void:
	var toggle := Harness.find_node_by_name(game_root, "PhoneEdgeTab") as Control
	_assert_true(toggle == null or not toggle.is_visible_in_tree(), "the narration should hide the phone toggle")
	game_root.set_view_state("phone_down")
	_assert_eq(str(game_root.game.view_state), "npc_up", "the narration should refuse to raise the phone")
	_push_key(game_root, KEY_TAB)
	await process_frame
	_assert_eq(str(game_root.game.view_state), "npc_up", "Tab should not raise the phone during the narration")
	var pose_before: Dictionary = game_root._reality_scene_adapter.pose()
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(240, 120)
	motion.position = Vector2(800, 450)
	game_root.get_viewport().push_input(motion, true)
	var drag := InputEventScreenDrag.new()
	drag.relative = Vector2(240, 0)
	drag.screen_relative = Vector2(240, 0)
	game_root.get_viewport().push_input(drag, true)
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(4, 0)
	game_root.get_viewport().push_input(pan, true)
	Input.action_press("ui_up")
	var forward := InputEventKey.new()
	forward.physical_keycode = KEY_W
	forward.keycode = KEY_W
	forward.pressed = true
	Input.parse_input_event(forward)
	for frame in 20:
		await physics_frame
	forward.pressed = false
	Input.parse_input_event(forward)
	Input.action_release("ui_up")
	var pose_after: Dictionary = game_root._reality_scene_adapter.pose()
	_assert_near(float(pose_after.get("yaw")), float(pose_before.get("yaw")), 0.001, "the narration should lock turning")
	_assert_near(float(pose_after.get("pitch")), float(pose_before.get("pitch")), 0.001, "the narration should lock looking up and down")
	var moved: float = (pose_after.get("player_position") as Vector3).distance_to(pose_before.get("player_position") as Vector3)
	_assert_true(moved < 0.05, "the narration should lock walking (moved %.3f m)" % moved)


func _test_a_click_reads_the_next_line(game_root) -> void:
	await _click(game_root, Vector2(800, 450))
	_assert_eq(int(game_root.game.chapter_one_progress.get("line_index")), 1, "a click on the narration should read the next line")
	var line := Harness.find_node_by_name(game_root, "OpeningNarrationLine") as Label
	_assert_eq(line.text, "？？？：它每次都把我关起来。看来……你也被它关起来了", "the panel should show the next line behind the speaker tag")


func _test_the_knock_sounds_on_its_line_and_settings_pauses_it(game_root) -> void:
	var knock := Harness.find_node_by_name(game_root, "OpeningKnock") as AudioStreamPlayer3D
	while int(game_root.game.chapter_one_progress.get("line_index")) < ProgressScript.KNOCK_LINE_INDEX - 1:
		GameEventBus.raise(UiIntentsScript.OPENING_NARRATION_ADVANCED)
	await process_frame
	_assert_true(knock != null and not knock.playing, "the knock should wait for its line")
	GameEventBus.raise(UiIntentsScript.OPENING_NARRATION_ADVANCED)
	await process_frame
	_assert_true(knock.playing, "the knock should sound on its line")
	await physics_frame
	await physics_frame
	game_root._toggle_settings_window()
	await process_frame
	_assert_true(knock.stream_paused, "opening settings should pause the knock")
	var line_before := int(game_root.game.chapter_one_progress.get("line_index"))
	var panel := Harness.find_node_by_name(game_root, "OpeningNarrationPanel") as Control
	panel._gui_input(_left_click(Vector2(800, 450), true))
	_assert_eq(int(game_root.game.chapter_one_progress.get("line_index")), line_before, "the narration should hold while settings is open")
	game_root._close_settings_window()
	await process_frame
	_assert_true(not knock.stream_paused, "closing settings should resume the knock")
	knock.finished.emit()
	await process_frame
	_assert_true(bool(game_root.game.chapter_one_progress.get("knock_complete")), "a finished knock should be recorded on the run")


func _test_a_save_continues_on_the_same_line_without_the_knock(game_root) -> void:
	var line_before := int(game_root.game.chapter_one_progress.get("line_index"))
	_assert_true(game_root._save_progress(), "saving in the middle of the narration should write the save")
	game_root.show_main_menu()
	await process_frame
	_assert_true(game_root.continue_game(), "the save should continue")
	await process_frame
	await process_frame
	_assert_eq(game_root.session_mode(), "prologue", "a save in the narration should continue in the narration")
	_assert_eq(int(game_root.game.chapter_one_progress.get("line_index")), line_before, "continuing should come back on the same line")
	var panel := Harness.find_node_by_name(game_root, "OpeningNarrationPanel") as Control
	panel._process(2.1)
	var line := Harness.find_node_by_name(game_root, "OpeningNarrationLine") as Label
	_assert_true(line != null and line.visible, "continuing should show the saved line after the black")
	var knock := Harness.find_node_by_name(game_root, "OpeningKnock") as AudioStreamPlayer3D
	for frame in 3:
		await process_frame
	_assert_true(knock != null and not knock.playing, "a knock already heard should not play again after continuing")


func _test_the_door_waits_for_the_knock_then_the_elevator_goes_to_the_basement(game_root) -> void:
	# A fresh run read to the end before the knock finishes: the door must still refuse.
	game_root.new_game()
	await process_frame
	while ProgressScript.is_reading_narration(game_root.game.chapter_one_progress):
		GameEventBus.raise(UiIntentsScript.OPENING_NARRATION_ADVANCED)
	await process_frame
	_assert_eq(game_root.session_mode(), "gameplay", "reading the last line should hand the player the world")
	_assert_true(Harness.find_node_by_name(game_root, "OpeningNarrationPanel") == null, "the narration should unmount once read")
	var adapter = game_root._reality_scene_adapter
	var elevator := Harness.find_node_by_name(game_root, "Elevator") as Node3D
	_step(game_root, 2.0)
	_assert_true(elevator != null and not elevator.visible, "the door should stay shut before the knock finishes")
	GameEventBus.raise_event(GameEventsScript.OPENING_KNOCK_FINISHED)
	await process_frame
	_step(game_root, 4.0)
	_assert_true(elevator.visible, "the door should open by itself on the elevator once the knock has finished")
	_assert_eq(str(adapter.nearby_outcome().get("kind")), "none", "the open door should ask for no key")
	_test_the_movement_hint_waits_ten_seconds(game_root)
	for at: Vector3 in [Vector3(0.0, 0.04, -17.4), Vector3(0.0, 0.04, -19.1)]:
		adapter.player.position = at
		_step(game_root, 0.1)
	_assert_eq(str(game_root.game.chapter_one_progress.get("phase")), ProgressScript.PHASE_BASEMENT, "stepping into the elevator should enter the basement")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "elevator", "the elevator should ride")
	game_root._try_reality_interaction()
	game_root.set_view_state("phone_down")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "elevator", "neither F nor the phone should cut the ride short")
	_assert_eq(str(game_root.game.view_state), "npc_up", "the phone should stay down during the ride")
	_assert_true(not game_root._reality_interaction_is_active(), "the player should be free to look round the car")
	var camera := game_root._camera as Camera3D
	var faded := false
	var jump := 0.0
	for step in 400:
		var eye_before: Vector3 = elevator.to_local(camera.global_position)
		game_root._physics_process(0.05)
		game_root._process(0.05)
		# The camera first trails the player to where the test put them.
		if step > 20:
			jump = maxf(jump, elevator.to_local(camera.global_position).distance_to(eye_before))
		faded = faded or Harness.find_node_by_name(game_root, "DoorFade") != null
		await process_frame
		if str(adapter.interaction_outcome().get("kind")) == "none":
			break
	_assert_true(not faded, "the ride should not black the screen out")
	_assert_true(jump < 0.05, "the view should stay in the car when the level changes round it (jumped %.2f m)" % jump)
	_assert_true(elevator.holds_player(), "the doors should open with the player still in the car")
	_assert_true(Harness.find_node_by_name(game_root, "BasementRoom") != null, "the basement should follow the elevator")
	_assert_true(Harness.find_node_by_name(game_root, "OpeningWorld") == null, "the opening should be gone in the basement")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "the basement should hand the player back control")
	_assert_eq(int(game_root.game.chapter_one_progress.get("round")), 1, "the basement should be round one")
	# The phone lies on the basement's table: no edge tab until it is picked up.
	var toggle := Harness.find_node_by_name(game_root, "PhoneEdgeTab") as Control
	_assert_true(toggle == null or not toggle.is_visible_in_tree(), "the basement should show no phone toggle before the phone is picked up")
	_assert_true(game_root._reality_scene_adapter.chapter_phone_position() != Vector3.ZERO, "the phone should lie on round one's table")
	await _walk_shakes_the_view(game_root, camera)




## Walking out of the car the view shakes a little at each step, over the camera and not in its place, and rests again
## once the player stands.
func _walk_shakes_the_view(game_root, camera: Camera3D) -> void:
	_assert_true(absf(camera.v_offset) < 0.001 and absf(camera.rotation.z) < 0.001, "a standing player's view should rest")
	var lowest := 0.0
	Input.action_press("reality_forward")
	for step in 45:
		game_root._physics_process(1.0 / 60.0)
		game_root._process(1.0 / 60.0)
		lowest = minf(lowest, camera.v_offset)
		await process_frame
	Input.action_release("reality_forward")
	_assert_true(lowest < -0.004 and lowest > -0.05, "walking should shake the view by centimetres: %f" % lowest)
	for step in 150:
		game_root._physics_process(1.0 / 60.0)
		game_root._process(1.0 / 60.0)
		await process_frame
	_assert_true(absf(camera.v_offset) < 0.001 and absf(camera.h_offset) < 0.001 and absf(camera.rotation_degrees.z) < 0.05, "the view should come to rest where the player stands")
	var eye: Vector3 = game_root._reality_scene_adapter.player.position + Vector3(0.0, game_root._reality_scene_adapter.EYE_HEIGHT, 0.0)
	_assert_true(camera.position.distance_to(eye) < 0.02, "the shake should not move the camera itself")
func _test_the_movement_hint_waits_ten_seconds(game_root) -> void:
	var hint := Harness.find_node_by_name(game_root, "MovementHintPanel") as MovementHintPanel
	_assert_true(hint != null, "the in-run interface should carry the movement hint")
	if hint == null:
		return
	var keys := hint.get_node("MovementHintKeys") as Control
	hint.advance(0.1, true)
	hint.advance(9.8, false)
	_assert_true(not hint.is_hint_shown(), "the hint should wait until the player has stood still for ten seconds")
	hint.advance(0.4, false)
	_assert_true(hint.is_hint_shown(), "ten seconds without a step should show the keys")
	hint.advance(2.0, false)
	_assert_near(keys.modulate.a, MovementHintPanel.OPACITY, 0.001, "the keys should be half see-through")
	_assert_eq((keys.get_node("Columns/Forward/Word") as Label).text, "前进", "W should be named in the game's language")
	hint.advance(1.0, true)
	_assert_true(not hint.is_hint_shown() and keys.modulate.a <= 0.0, "walking should put the keys away")


func _step(game_root, seconds: float) -> void:
	for step in roundi(seconds / 0.1):
		game_root._physics_process(0.1)
		game_root._process(0.1)


func _push_key(game_root, keycode: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		game_root.get_viewport().push_input(key, true)


func _click(game_root, point: Vector2) -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	game_root.get_viewport().push_input(_left_click(point, true), true)
	await process_frame
	game_root.get_viewport().push_input(_left_click(point, false), true)
	await process_frame


func _left_click(point: Vector2, pressed: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.position = point
	click.global_position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.pressed = pressed
	return click


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(TEST_SAVE_PATH)


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _assert_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	if absf(actual - expected) > tolerance:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
