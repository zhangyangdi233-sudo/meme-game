extends SceneTree
## #125: basement round one played through in the main scene the way a player would, without a document: no NPC
## stands in the room. Since the planner restored the old tutorial (2026-11-16), coming down the stairs first plays the
## CRT focus cinematic, which takes control until its seven lines are read; at the CRT the locked lesson walks the
## player from a lit post to the notebook and the post button, its words picked off the terminal's feed; 钟是出口 makes
## the clock the exit and the lesson shows the way off the screen; F at the clock starts round two.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const GuideScript = preload("res://scripts/game/basement_guide.gd")
const NarrativeCatalogScript = preload("res://scripts/game/narrative_session_catalog.gd")
const PostSlipScript = preload("res://scripts/ui/post_slip.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")
const ServiceRegistryScript = preload("res://framework/service_registry.gd")
const SocialFeedPanelScript = preload("res://scripts/ui/social_feed_panel.gd")
const LessonScript = preload("res://scripts/game/crt_lesson.gd")
const StageScript = preload("res://scripts/world/chapter_one_stage.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const TEST_SAVE_PATH := "user://test_round_one_flow_save.dat"
const TEST_PREFERENCES_PATH := "user://test_round_one_flow_preferences.cfg"
## The lesson's sentence: round one's clock exit rule.
const EXIT_RULE := ["钟", "是", "出", "口"]

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_files()
	await _run()
	_remove_files()
	if _failures.is_empty():
		print("round one flow tests passed")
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
	await _enter_round_one(game_root)
	await _test_coming_down_the_stairs_plays_the_crt_focus_once(game_root)
	await _test_round_one_is_escaped_by_an_exit_rule(game_root)
	game_root.queue_free()
	await process_frame


## The cinematic takes control once: the view sees only the CRT, F and Tab do nothing and the phone stays locked while
## the narrator reads its seven lines, one per click; then the room and control come back, and coming down again plays
## nothing.
func _test_coming_down_the_stairs_plays_the_crt_focus_once(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	await _come_down_the_stairs(game_root)
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "crt_focus", "coming down across the stairs' middle should start the cinematic")
	_assert_true("crt_focus" in ProgressScript.started_events(game_root.game.chapter_one_progress), "the state should record the cinematic at once")
	var narrator := Harness.find_node_by_name(game_root, "CrtFocusNarration") as Control
	_assert_true(narrator != null, "the narrator should speak the cinematic")
	_assert_eq(game_root._camera.cull_mask, StageScript.CRT_FOCUS_LAYER, "the view should see only the CRT")
	_push_key(game_root, KEY_F)
	_push_key(game_root, KEY_TAB)
	await process_frame
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "crt_focus", "F and Tab should do nothing during the cinematic")
	_assert_true(game_root._phone_locked(), "the phone should stay locked during the cinematic")
	for frame in 70:
		await physics_frame
	await process_frame
	var line := Harness.find_node_by_name(narrator, "OpeningNarrationLine") as Label
	_assert_true(line != null and line.visible and line.text.ends_with(str(NarrativeCatalogScript.crt_focus_lines("zh")[0])), "the first line should show once the view has turned")
	for read in NarrativeCatalogScript.CRT_FOCUS_LINE_COUNT:
		GameEventBus.raise(UiIntentsScript.CRT_FOCUS_ADVANCED)
		await process_frame
	for frame in 60:
		await physics_frame
	await process_frame
	await process_frame
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "control should come back after the seventh line")
	_assert_true(Harness.find_node_by_name(game_root, "CrtFocusNarration") == null, "the narrator should leave with the cinematic")
	_assert_eq(game_root._camera.cull_mask, game_root.CAMERA_CULL_ALL, "the view should see the room again")
	await _come_down_the_stairs(game_root)
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "coming down again should play nothing")


func _test_round_one_is_escaped_by_an_exit_rule(game_root) -> void:
	_assert_true(Harness.find_node_by_name(game_root, "BasementNPC") == null, "round one should stand no NPC")
	await _enter_terminal(game_root)
	var display := Harness.find_node_by_name(game_root, "CrtTerminalDisplay")
	var terminal = game_root._crt_terminal_panel
	_assert_eq(terminal.lesson_step(), LessonScript.STEP_POST, "the lesson should start by lighting a post")
	_assert_true(not (Harness.find_node_by_name(display, "TerminalGuide") as Label).visible, "the narrator should leave the saying to the lesson")

	var picked := await _pick_off_the_feed(game_root, display, EXIT_RULE)
	_assert_eq(picked, EXIT_RULE, "every word of 钟是出口 should be on offer in round one")
	_assert_eq(terminal.lesson_step(), LessonScript.STEP_NOTEBOOK, "held words should ask for the notebook")
	(Harness.find_node_by_name(display, "TerminalAppNotebook") as Button).pressed.emit()
	await process_frame
	await process_frame
	_assert_eq(terminal.lesson_step(), LessonScript.STEP_COMPOSE, "the notebook should ask for the sentence")

	await _post(game_root, display, EXIT_RULE)
	_assert_true(ProgressScript.exit_open(game_root.game.chapter_one_progress), "钟是出口 should open round one")
	await process_frame
	_assert_eq(terminal.lesson_step(), LessonScript.STEP_EXIT, "the post made should leave the way off the screen to show")
	(Harness.find_node_by_name(display, "TerminalExit") as Button).pressed.emit()
	await process_frame
	_assert_eq(str(game_root._reality_scene_adapter.interaction_outcome().get("kind")), "none", "the exit should leave the screen")
	await _enter_terminal(game_root)
	_assert_eq(terminal.lesson_step(), "", "the lesson should be over once the screen was left")
	_assert_eq(_guide_text(display), _narrated(GuideScript.STEP_OPEN), "the narrator should send the player out")
	_push_key(game_root, KEY_TAB)
	await process_frame
	_assert_eq(str(game_root._reality_scene_adapter.interaction_outcome().get("kind")), "none", "Tab should leave the screen")
	for frame in 90:
		await process_frame
	await _walk_out(game_root)
	_assert_eq(ProgressScript.round_of(game_root.game.chapter_one_progress), 2, "walking out should start round two")


func _come_down_the_stairs(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = Vector3(-2.5, 1.6, 0.3)
	adapter.player.velocity = Vector3.ZERO
	await physics_frame
	adapter.player.position = Vector3(-2.5, 1.3, 0.7)
	adapter.player.velocity = Vector3.ZERO
	for frame in 3:
		await physics_frame
	await process_frame


## A new run read to the end, knocked, and saved behind the white door continues in basement round one.
func _enter_round_one(game_root) -> void:
	game_root.new_game()
	await process_frame
	while game_root.game.advance_opening_narration():
		pass
	game_root.game.complete_opening_knock()
	game_root.game.open_opening_door()
	_assert_true(game_root._save_progress(), "setup should save the run in the basement")
	game_root.show_main_menu()
	await process_frame
	_assert_true(game_root.continue_game(), "setup should continue the basement save")
	await process_frame
	await process_frame
	_assert_eq(ProgressScript.round_of(game_root.game.chapter_one_progress), 1, "setup should stand in round one")


func _enter_terminal(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = adapter.chapter_terminal_position() + Vector3(0.0, 0.02, 0.0)
	adapter.player.velocity = Vector3.ZERO
	for frame in 10:
		await physics_frame
	_assert_eq(str(adapter.nearby_outcome().get("kind")), "terminal", "the CRT should answer in reach")
	_push_key(game_root, KEY_F)
	await process_frame
	await process_frame
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "terminal", "F at the CRT should enter its screen")


## Opens the terminal feed's posts one by one and clicks each wanted word where a post offers it, as a player would.
## Answers the words picked, in the order wanted.
func _pick_off_the_feed(game_root, display: Node, wanted: Array) -> Array:
	var social := Harness.find_node_by_name(game_root, "TerminalSocialFeedPanel") as SocialFeedPanel
	var source := ServiceRegistryScript.resolve(ServiceKeysScript.SOCIAL_FEED_SOURCE) as SocialFeedSource
	for post_index in source.visible_post_indices([], SocialFeedPanelScript.DEFAULT_CHANNEL):
		social.open_post(post_index)
		await process_frame
		# A pick repaints the post, so its links are looked up again after each one.
		var clicked := true
		while clicked:
			clicked = false
			for text in display.find_children("*", "RichTextLabel", true, false):
				var label := text as RichTextLabel
				var unit: Variant = _offered(game_root, label, wanted)
				if unit != null:
					label.meta_clicked.emit(unit)
					await process_frame
					clicked = true
					break
	return wanted.filter(func(unit: String) -> bool: return game_root.game.is_social_char_collected(unit, "zh"))


func _offered(game_root, label: RichTextLabel, wanted: Array) -> Variant:
	for unit in wanted:
		if not game_root.game.is_social_char_collected(unit, "zh") and label.text.contains("[url=%s]" % unit):
			return unit
	return null


## Taps the words into the sentence on the terminal's notebook and posts it with the notebook's button.
func _post(game_root, display: Node, units: Array) -> void:
	var canvas := Harness.find_node_by_name(display, "NotebookWordCanvas") as WordPhysicsCanvas
	_assert_true(canvas != null, "the terminal's notebook should show its words")
	for unit in units:
		if canvas != null:
			canvas.tile_tapped.emit(unit)
		await process_frame
		await process_frame
		canvas = Harness.find_node_by_name(display, "NotebookWordCanvas") as WordPhysicsCanvas
	_assert_eq(game_root._crt_terminal_panel.lesson_step(), LessonScript.STEP_PUBLISH, "the lesson's sentence should ask to be posted")
	var craft := Harness.find_node_by_name(display, "NotebookCraftButton") as Button
	_assert_true(craft != null and not craft.disabled, "the terminal's notebook should offer the post")
	if craft != null:
		craft.pressed.emit()
	await process_frame
	await process_frame


func _guide_text(display: Node) -> String:
	var guide := Harness.find_node_by_name(display, "TerminalGuide") as Label
	_assert_true(guide != null and guide.visible, "the narrator should show on the terminal")
	return guide.text if guide != null else ""


func _narrated(step: String) -> String:
	return NarrativeCatalogScript.opening_speaker("zh") + NarrativeCatalogScript.basement_guide_line(1, step, "zh")


func _walk_out(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = adapter.chapter_exit_reaches("clock")[0] + Vector3(0.0, 0.05, 0.0)
	adapter.player.velocity = Vector3.ZERO
	for frame in 6:
		await physics_frame
	await process_frame
	_assert_eq(str(adapter.nearby_outcome().get("object")), "clock", "the clock should answer as the exit")
	_push_key(game_root, KEY_F)
	await process_frame
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "exit", "F at the clock should take the player out")
	# The exit transition every exit object shares plays before the next stage is built.
	for frame in 900:
		if str(adapter.interaction_outcome().get("kind")) != "exit":
			break
		await process_frame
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
