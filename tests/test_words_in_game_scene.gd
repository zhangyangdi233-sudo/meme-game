extends SceneTree
## The words in the whole game, full version: floor one has no terminal and no phone; what the narrator says about a thing
## can be taken word by word, put together in Emida's notebook and held over his line, and what he then has to read is so.
## All three rounds are left by what words made a way out, saves keep words and changes, another round begins afresh with
## the words still in the notebook. The demo has nothing of this.

const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const Play = preload("res://scripts/words/word_play.gd")
const BasementWords = preload("res://scripts/world/basement_words.gd")
const Reader = preload("res://scripts/words/word_reader.gd")
const TEST_SAVE_PATH := "user://test_words_in_game_scene_save.dat"
const TEST_PREFERENCES_PATH := "user://test_words_in_game_scene_preferences.cfg"
## The chime and the swing of the exit's door take less than that.
const SWINGS := 3.6
const TICK := 1.0 / 60.0
const FEET_IN_ROOM := Vector3(-1.2, 0.04, -2.6)
const BEFORE_THE_PARTITION := Vector3(-1.15, 0.04, -2.2)

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_files()
	await _run()
	_remove_files()
	if _failures.is_empty():
		print("words in game scene tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	HotelVisit.left_out = true
	var scene := load("res://scenes/babel_meme_game.tscn") as PackedScene
	var game_root = scene.instantiate()
	game_root._save_path = TEST_SAVE_PATH
	root.add_child(game_root)
	await process_frame
	game_root._locale.preferences_path = TEST_PREFERENCES_PATH
	game_root._locale.set_locale("zh")
	await _test_the_demo_has_no_words(game_root)
	await _test_the_first_round_teaches_to_take(game_root)
	await _test_a_save_keeps_words_and_changes(game_root)
	await _test_the_first_round_is_left_by_the_door(game_root)
	await _test_a_red_post_is_in_one_of_the_screens(game_root)
	await _test_the_second_round_is_left_by_a_sentence(game_root)
	await _test_the_third_round_opens_on_the_elevator(game_root)
	await _test_the_view_follows_what_is_said_of_her(game_root)
	game_root.queue_free()
	await process_frame


func _begin(game_root, full_version: bool) -> void:
	game_root._full_version = full_version
	game_root.new_game()
	await process_frame
	while game_root.game.advance_opening_narration():
		pass
	game_root.game.complete_opening_knock()
	game_root.game.open_opening_door()
	game_root._finish_opening_narration()
	game_root.game.set_view_state("npc_up")
	for frame in 4:
		await process_frame


func _test_the_demo_has_no_words(game_root) -> void:
	await _begin(game_root, false)
	_assert_eq(ProgressScript.round_of(game_root.game.chapter_one_progress), 1, "setup should be in round one")
	for frame in 6:
		await process_frame
	_assert_true(game_root._words == null and game_root.find_child("WordPlay", true, false) == null, "the demo should have no word play")
	_assert_true(game_root._reality_scene_adapter.chapter_phone_position() != Vector3.ZERO, "its phone lies on the table")
	_assert_true(game_root.game.words.is_empty(), "and nothing is saved for words")


func _test_the_first_round_teaches_to_take(game_root) -> void:
	await _begin(game_root, true)
	var play: Play = _play(game_root)
	_assert_true(play != null and play.is_running(), "the full version should play with words on floor one")
	if play == null:
		return
	_assert_true(game_root._reality_scene_adapter.chapter_phone_position() == Vector3.ZERO, "no phone lies on the table")
	_test_every_thing_is_where_it_is_listed(game_root)
	_assert_true(not game_root._room_events().any(func(event: Dictionary) -> bool: return event["id"] == "crt_focus"), "nor is the terminal taught")
	# (On a very busy machine the first pictures take so long that he has begun already.)
	_assert_true(not play.line.is_up() or play._line_id == "begin#0", "on the stairs he says nothing else")
	_stand(game_root, FEET_IN_ROOM, Vector3(-3.2, 1.25, -3.43))
	await _pass(game_root, 0.5)
	_assert_eq(play._line_id, "begin#0", "in the room he begins by himself")
	await _pass(game_root, 3.0)
	_assert_eq(_line(play), "你在找门？那扇门不是出口。", "with the first lesson")
	_take(game_root, "不")
	await _pass(game_root, 1.4)
	_assert_true(play.stock.any(func(word: Dictionary) -> bool: return word["text"] == "不"), "the word should be hers: %s" % str(play.stock))
	_assert_eq(_line(play), "你在找门？那扇门是出口。", "and what is left of the line closes up")
	_assert_eq(game_root.game.basement_exits(), ["door"], "and is so: the door is the way out")
	_assert_true(game_root._reality_scene_adapter.basement_stage()._exit_target > 0.5, "it opens")


## The first word taken must not make the picture stand still: what draws it has been made before.
## Whoever looks at a thing finds it: where it is listed is where it hangs or stands, in every round.
func _test_every_thing_is_where_it_is_listed(game_root) -> void:
	for thing in _play(game_root).level.things():
		var box := AABB()
		for node: Node in thing.nodes:
			for mesh: Node in [node] + node.find_children("*", "GeometryInstance3D", true, false):
				if mesh is GeometryInstance3D and (mesh as GeometryInstance3D).is_visible_in_tree():
					var bounds := (mesh as GeometryInstance3D).global_transform * (mesh as GeometryInstance3D).get_aabb()
					box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
		_assert_true(box.size == Vector3.ZERO or box.grow(0.45).has_point(thing.at()), "%s is listed at %s, but it is at %s" % [thing.id, thing.at(), box])


func _test_a_save_keeps_words_and_changes(game_root) -> void:
	_assert_true(game_root._save_progress(), "the run should save")
	var before: Dictionary = game_root.game.words
	game_root.show_main_menu()
	for frame in 3:
		await process_frame
	_assert_true(game_root._words == null or not game_root._words.is_running(), "nobody speaks in the main menu")
	_assert_true(game_root.continue_game(), "the save should continue")
	for frame in 6:
		await process_frame
	var play := _play(game_root)
	_assert_true(play.is_running(), "with the words")
	_assert_eq(play.stock.map(func(word: Dictionary) -> String: return word["text"]), (before["words"] as Array).map(func(word: Dictionary) -> String: return word["text"]), "all of hers")
	_assert_eq(game_root.game.basement_exits(), ["door"], "the door is still the way out")
	_assert_true(play.world.thing(&"door").has_role(&"exit"), "for the words too")
	_assert_true(not play._said_here.is_empty(), "and what he said by himself he does not say again")


func _test_the_first_round_is_left_by_the_door(game_root) -> void:
	_stand(game_root, BEFORE_THE_PARTITION, Vector3(-3.2, 1.25, -3.43))
	await _pass(game_root, 0.6)
	_assert_true(_aimed(game_root) != "door", "a wall hides the door behind it")
	_stand(game_root, FEET_IN_ROOM, Vector3(-3.2, 1.25, -3.43))
	await _pass(game_root, 0.6)
	_assert_eq(_aimed(game_root), "door", "she should look at the door")
	_assert_true(await _doorway_is_free(game_root), "it has swung open: the leaf is out of the doorway")
	_key(game_root, KEY_F)
	_assert_eq(str(game_root._reality_scene_adapter.interaction_outcome().get("kind")), "exit", "F at a way out leaves by it")
	await _until_round(game_root, 2)
	_assert_eq(ProgressScript.round_of(game_root.game.chapter_one_progress), 2, "into round two")
	var play := _play(game_root)
	_assert_true(play.is_running() and play.world.ways_out().is_empty(), "where nothing is a way out yet")
	_assert_true(play.stock.size() == 1, "and her word is still in the notebook")


## One of round two's screens has it. She can have it, the save knows, and nobody needs it.
func _test_a_red_post_is_in_one_of_the_screens(game_root) -> void:
	var play := _play(game_root)
	var screen = play.world.thing(&"red_post")
	_assert_true(screen != null, "round two should have a screen with a red post in it")
	if screen == null:
		return
	var glass: Node3D = play.level.stage.room_part("sunken_crts").get_node("SunkenCrt%02d/Glass" % BasementWords.POST_SCREEN)
	var out: Vector3 = glass.global_basis.z.normalized()
	var feet: Vector3 = screen.at() + Vector3(out.x, 0.0, out.z).normalized() * 1.5
	_stand(game_root, Vector3(feet.x, 0.04, feet.z), screen.at())
	await _pass(game_root, 1.0)
	_assert_eq(_aimed(game_root), "red_post", "she should be able to stand before it and look at it")
	_key(game_root, KEY_F)
	_assert_eq(play.state, Play.HAVING, "F should send her hand into the glass")
	await _pass(game_root, 4.0)
	_assert_true(play.has.has(&"red_post"), "the post should be hers")
	_key(game_root, KEY_F)
	await _pass(game_root, 1.5)
	_assert_eq(play.state, Play.IDLE, "F should put it away")
	_assert_true("red_post" in play.to_save()["has"], "the save should know")
	_assert_true(play.world.thing(&"red_post") == null, "there is no second one")
	_assert_true(not play.stock.any(func(word: Dictionary) -> bool: return str(word.get("text", "")).contains("红")), "it is no word")


func _test_the_second_round_is_left_by_a_sentence(game_root) -> void:
	var play := _play(game_root)
	_stand(game_root, Vector3(0.1, 0.04, -0.4), Vector3(-1.18, 0.6, 0.0))
	await _pass(game_root, 4.5)
	_test_every_thing_is_where_it_is_listed(game_root)
	_give(play, ["椅子", "是", "出口"])
	_key(game_root, KEY_TAB)
	_assert_true(play.state == Play.NOTING and game_root._words.holds_player(), "Tab should open the notebook and hold the feet")
	_assert_true(bool(game_root._reality_scene_deps()["hands_busy"]), "the player stands")
	await _pass(game_root, 1.5)
	_frame(play, ["椅子", "是", "出口"])
	await _pass(game_root, 0.8)
	_assert_eq(play.book.framed_words().map(func(word: Dictionary) -> String: return word["text"]), ["椅子", "是", "出口"], "the frame holds the sentence")
	_key(game_root, KEY_F)
	await _pass(game_root, 2.6)
	_assert_eq(play.state, Play.HOLDING, "torn out, it is in her hand")
	_key(game_root, KEY_F)
	await _pass(game_root, 4.0)
	_assert_true("chair" in game_root.game.basement_exits(), "he reads it, and a chair is the way out: %s" % str(game_root.game.basement_exits()))
	_assert_true(not play.stock.any(func(word: Dictionary) -> bool: return word["text"] == "椅子"), "the words are used up")
	if play.world.ways_out().is_empty():
		return
	var chair = play.world.ways_out()[0]
	_stand(game_root, Vector3(chair.at().x + 0.9, 0.04, chair.at().z + 0.6), chair.at())
	await _pass(game_root, 1.0)
	_assert_eq(_aimed(game_root), str(chair.id), "she should look at the chair")
	_key(game_root, KEY_F)
	await _until_round(game_root, 3)
	_assert_eq(ProgressScript.round_of(game_root.game.chapter_one_progress), 3, "into round three")


func _test_the_third_round_opens_on_the_elevator(game_root) -> void:
	var play := _play(game_root)
	_stand(game_root, FEET_IN_ROOM, Vector3(-3.2, 1.25, -3.43))
	await _pass(game_root, 5.0)
	_test_every_thing_is_where_it_is_listed(game_root)
	_tell(game_root, ["门", "是", "出口"])
	await _pass(game_root, 0.5)
	_assert_eq(game_root.game.basement_exits(), ["door"], "the door is the way out")
	_assert_true(play.level.is_walked_through(play.world.thing(&"door")), "an elevator is walked into, not left by a key")
	_assert_true(await _doorway_is_free(game_root), "and the leaf stands out of the way of it")
	_tell(game_root, ["门", "不", "是", "出口"])
	await _pass(game_root, 0.5)
	_assert_eq(game_root.game.basement_exits(), [], "what was said can be unsaid")
	_assert_true(not await _doorway_is_free(game_root), "and the door is shut again")
	_tell(game_root, ["没有", "门"])
	await _pass(game_root, 0.5)
	_assert_eq(game_root.game.basement_exits(), ["door"], "where no door is one can go through as well")
	_assert_true(await _doorway_is_free(game_root), "and nothing is in the way")
	_tell(game_root, ["门", "不", "是", "出口"])
	await _pass(game_root, 0.5)
	_assert_true(not await _doorway_is_free(game_root), "whatever is seen there, he said it is no way out")
	_tell(game_root, ["一切", "正常"])
	await _pass(game_root, 0.5)
	_tell(game_root, ["灯", "是", "出口"])
	_assert_eq(game_root.game.basement_exits(), ["light"], "a lamp will do as well")
	_tell(game_root, ["杯子", "是", "出口"])
	_assert_eq(game_root.game.basement_exits(), ["light", "words"], "and so will what never was one")


func _test_the_view_follows_what_is_said_of_her(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	_stand(game_root, Vector3(0.6, 0.04, 0.4), Vector3(1.9, 1.1, 3.4))
	await _pass(game_root, 0.5)
	var usual: float = game_root._camera.position.y
	_tell(game_root, ["我", "是", "小", "的"])
	await _pass(game_root, 2.5)
	_assert_true(game_root._camera.position.y < usual - 0.4, "small, she sees from below: %.2f" % game_root._camera.position.y)
	_tell(game_root, ["我", "是", "我"])
	_tell(game_root, ["房间", "是", "倒", "的"])
	await _pass(game_root, 3.0)
	_assert_true(absf(game_root._camera.rotation_degrees.z) > 150.0 and absf(game_root._words.roll()) > 150.0, "a room upside down: %.1f" % game_root._camera.rotation_degrees.z)
	_assert_eq(game_root._words.looks(Vector2(4.0, 2.0)), Vector2(-4.0, -2.0), "and what was right is left")
	_assert_true(game_root._camera.position.y < usual + 0.1 and game_root._camera.position.y > usual - 0.2, "with her eyes where they were: %.2f, before %.2f" % [game_root._camera.position.y, usual])
	_assert_true(adapter.player != null, "she stands")


# --- helpers ------------------------------------------------------------------------------------------------------------


func _play(game_root) -> Play:
	return game_root._words.play if game_root._words != null else null


func _aimed(game_root) -> String:
	var play := _play(game_root)
	return str(play._aimed.id) if play._aimed != null else ""


func _line(play: Play) -> String:
	return "".join(PackedStringArray(play.line.left()))


func _stand(game_root, feet: Vector3, look_at: Vector3) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = feet
	adapter.player.velocity = Vector3.ZERO
	var to := look_at - (feet + Vector3.UP * 1.56)
	adapter.yaw = rad_to_deg(atan2(-to.x, -to.z))
	adapter.pitch = rad_to_deg(asin(clampf(to.normalized().y, -1.0, 1.0)))


## Time goes by for the whole game.
func _pass(game_root, seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		game_root._reality_scene_adapter.update_player(TICK, game_root._reality_scene_deps())
		game_root._process(TICK)
		if tick % 20 == 0:
			await physics_frame


## Whether one can walk through the exit's doorway, once the door has had its time to swing.
func _doorway_is_free(game_root) -> bool:
	await create_timer(SWINGS).timeout
	await physics_frame
	var player: CharacterBody3D = game_root._reality_scene_adapter.player
	var query := PhysicsRayQueryParameters3D.create(Vector3(-2.4, 1.0, -3.43), Vector3(-3.5, 1.0, -3.43))
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _key(game_root, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	game_root.handle_gameplay_unhandled_input(event)


## Puts the hand out, goes to the word and pulls.
func _take(game_root, text: String) -> void:
	var play := _play(game_root)
	var at := -1
	for index in play.line.words.size():
		if play.line.words[index]["text"] == text:
			at = index
	_assert_true(at >= 0, "he should be saying %s" % text)
	if at < 0:
		return
	_button(game_root, MOUSE_BUTTON_RIGHT, true)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(play.line.rect_of(at).get_center().x - play._pointer.x, 0.0)
	game_root.handle_gameplay_unhandled_input(motion)
	for tick in 150:
		game_root._advance_words(TICK)
		if play.state == Play.IDLE:
			break
	_button(game_root, MOUSE_BUTTON_RIGHT, false)


func _button(game_root, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	game_root.handle_gameplay_unhandled_input(event)


func _give(play: Play, texts: Array) -> void:
	for text: String in texts:
		play._add({"text": text, "sense": Reader.sense(text, play.locale), "from": "screen", "seed": text.hash() % 997, "locale": play.locale})


func _frame(play: Play, texts: Array) -> void:
	for number in texts.size():
		var text: String = texts[number]
		for piece in play.book._pieces:
			if piece.word["text"] == text and piece not in play.book._framed:
				# Clear of what else lies there, so that the click means this one.
				piece.position = Vector2(150.0, 180.0 + 190.0 * number)
				play.book.pointer = piece.position
				_assert_true(play.book._piece_at(play.book.pointer) == piece, "the click should find %s" % text)
				play.book.toss()
				break


## Says it at once, as the narrator would have to.
func _tell(game_root, words: Array) -> void:
	var play := _play(game_root)
	var outcome: Dictionary = play.world.tell(Reader.read(words, play.locale), play._aimed, play._eye())
	_assert_eq(outcome["answer"], "", "he should have to say %s" % "".join(PackedStringArray(words)))


func _until_round(game_root, number: int) -> void:
	for tick in 60:
		await _pass(game_root, 0.1)
		if ProgressScript.round_of(game_root.game.chapter_one_progress) == number and game_root._reality_scene_adapter._built_round == number and str(game_root._reality_scene_adapter.interaction_outcome().get("kind")) == "none":
			return
		if ProgressScript.phase_of(game_root.game.chapter_one_progress) == ProgressScript.PHASE_PASSAGE:
			game_root.game.cross_passage()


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
