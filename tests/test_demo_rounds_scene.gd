extends SceneTree
## #127: in the main scene the basement's three rounds (planner, 2026-12-17) are played by their rules alone, from the
## white door to the demo's end: nobody to help (the demo has no NPC: planner, 2026-11-16, overriding #129), each round's
## own words spell a clean exit rule, posting it makes its object the way out, and F there plays the shared transition
## into the next round. The last round's door opens on the elevator, which rides into the dream, and the dream leads to
## the title. #131: the same run is played in every language the game ships, without the camera; each takes other ways.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const RoomContentScript = preload("res://scripts/game/room_content.gd")
const WordDropScript = preload("res://scripts/game/word_drop.gd")
const TEST_SAVE_PATH := "user://test_demo_rounds_scene_save.dat"
const TEST_PREFERENCES_PATH := "user://test_demo_rounds_scene_preferences.cfg"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_files()
	await _run()
	_remove_files()
	if _failures.is_empty():
		print("demo rounds scene tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	for locale_code: String in ["zh", "ja", "en"]:
		await _play_the_demo(locale_code)
		_remove_files()


func _play_the_demo(locale_code: String) -> void:
	var scene := load("res://scenes/babel_meme_game.tscn") as PackedScene
	var game_root = scene.instantiate()
	game_root._save_path = TEST_SAVE_PATH
	root.add_child(game_root)
	await process_frame
	game_root._locale.preferences_path = TEST_PREFERENCES_PATH
	game_root._locale.set_locale(locale_code)
	await _enter_round_one(game_root)
	_assert_true(game_root._camera_session == null or not game_root._camera_session.enabled, "the %s run should be played without the camera" % locale_code)
	var used: Array = []
	for round_number in range(1, ProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_eq(ProgressScript.round_of(game_root.game.chapter_one_progress), round_number, "the %s run should stand in round %d" % [locale_code, round_number])
		# The demo has no NPC (planner, 2026-11-16): nobody to talk to behind the sealed door as a round starts; the
		# last round's door answers only after its bang (planner, 2026-11-20).
		if round_number != ProgressScript.BASEMENT_ROUND_COUNT:
			_assert_true(Harness.find_node_by_name(game_root, "BasementNPC") == null, "%s round %d should stand no NPC behind the door" % [locale_code, round_number])
		_assert_eq(game_root._reality_scene_adapter.chapter_npc_position(), Vector3.ZERO, "%s round %d should offer nobody to talk to as it starts" % [locale_code, round_number])
		used.append(await _leave_by_a_clean_exit_rule(game_root, round_number, locale_code))
	_assert_eq(used.size(), ProgressScript.BASEMENT_ROUND_COUNT, "every %s round should have been left by a rule" % locale_code)
	var distinct: Array = []
	for object_name: String in used:
		if object_name not in distinct:
			distinct.append(object_name)
	_assert_eq(distinct.size(), used.size(), "each %s round should go out by another thing: %s" % [locale_code, used])
	_assert_eq(str(game_root.game.chapter_one_progress.get("phase")), ProgressScript.PHASE_PASSAGE, "the last %s round should lead to the passage" % locale_code)
	_assert_true(game_root._in_dream(), "the last %s round should lead into the dream" % locale_code)
	game_root._reality_scene_adapter._ending.passage.entered.emit()
	for frame in 4000:
		await process_frame
		if game_root.session_mode() == "ending":
			break
	_assert_eq(str(game_root.game.chapter_one_progress.get("phase")), ProgressScript.PHASE_DEMO_END, "the dream's elevator should end the %s demo" % locale_code)
	_assert_eq(game_root.session_mode(), "ending", "the %s end screen should show" % locale_code)
	game_root.queue_free()
	await process_frame


## Posts an exit rule the round drops clean (the first in Chinese, the last in the other languages), then F at its
## object, or a step into the elevator at the last round's door; answers the object.
func _leave_by_a_clean_exit_rule(game_root, round_number: int, locale_code: String) -> String:
	var game = game_root.game
	var room: Dictionary = RoomContentScript.room(round_number)
	var dropped: Array = WordDropScript.dropped_exit_rules(room, locale_code, game.polluted_words, game.pollution_policy)
	_assert_eq(dropped.size(), int(room.get("guaranteed_exit_rules")), "%s round %d should drop every way out it offers" % [locale_code, round_number])
	if dropped.is_empty():
		return ""
	var rule: Dictionary = dropped[0 if locale_code == "zh" else -1]
	var units: Array = WordDropScript.sentence_units(rule, locale_code, room)
	var on_offer: Array = game.get_pickup_unit_pool(locale_code)
	_assert_true(units.all(func(unit: String) -> bool: return unit in on_offer), "%s round %d should offer the words of %s: %s" % [locale_code, round_number, rule["id"], units])
	game.free_sentence_units = units
	_assert_eq(str(game.submit_free_sentence(locale_code).get("tier")), "rule", "%s round %d should hear %s from %s" % [locale_code, round_number, rule["id"], units])
	var object_name := str(rule["object"])
	_assert_eq(game.basement_exits(), [object_name], "%s round %d's %s should make the %s the way out" % [locale_code, round_number, rule["id"], object_name])
	var adapter = game_root._reality_scene_adapter
	if round_number == ProgressScript.BASEMENT_ROUND_COUNT:
		await _ride_the_elevator(game_root, locale_code)
		return object_name
	await _stand_at(game_root, adapter.chapter_exit_reaches(object_name)[0])
	_assert_eq(str(adapter.nearby_outcome().get("object")), object_name, "the %s should answer F in %s round %d" % [object_name, locale_code, round_number])
	_push_key(game_root, KEY_F)
	await process_frame
	for frame in 900:
		if str(adapter.interaction_outcome().get("kind")) != "exit" and Harness.find_node_by_name(game_root, "DoorFade") == null:
			break
		await process_frame
	await process_frame
	return object_name


## The last round's door swings open on the elevator by itself; a step into it rides into the dream.
func _ride_the_elevator(game_root, locale_code: String) -> void:
	var adapter = game_root._reality_scene_adapter
	await create_timer(3.0).timeout
	# In through the doorway: from before it to inside the car.
	await _stand_at(game_root, Vector3(-2.6, 0.0, -3.3))
	await _stand_at(game_root, Vector3(-4.6, 0.0, -3.3))
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "elevator", "the elevator should take the %s player away" % locale_code)
	for frame in 20000:
		if game_root._in_dream() and str(adapter.interaction_outcome().get("kind")) != "elevator":
			break
		await process_frame


## A new run read to the end, knocked, and in basement round one with the phone.
func _enter_round_one(game_root) -> void:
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


func _stand_at(game_root, reach: Vector3) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = reach + Vector3(0.0, 0.05, 0.0)
	adapter.player.velocity = Vector3.ZERO
	for frame in 6:
		await physics_frame
	await process_frame


func _push_key(game_root, keycode: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		game_root.get_viewport().push_input(key, true)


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
