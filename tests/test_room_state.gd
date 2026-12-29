extends SceneTree
## In a basement round a post is judged against that round's room: a red post changes the room and stays in the save,
## a green one leaves it alone, the next round starts over; every round opens by its exit rules alone and stands no NPC,
## round two also by its clock seen through the X-ray, and the way out a round used is void in the next.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const GameLocaleScript = preload("res://scripts/localization/game_locale.gd")
const PolicyScript = preload("res://scripts/game/pollution_policy.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const RoomContentScript = preload("res://scripts/game/room_content.gd")
const StateScript = preload("res://scripts/meme_game_state.gd")
const WordDropScript = preload("res://scripts/game/word_drop.gd")

const RULE_ESCAPE_ROOMS := "res://tests/fixtures/rooms_rule_escape.json"
## The demo's rounds offer their exit rules alone since 2026-12-16. What a room does with its other rules (and with the
## outage, round two here, and the whisper, round three) is played on the rooms as they stood before, which offer the whole rule box.
const FULL_BOX_ROOMS := "res://tests/fixtures/rooms_full_box.json"
## The demo has no NPC (planner, 2026-11-16), so the NPC code paths the old tower still uses are played on the fixture
## whose rounds stand one (round three gives Enoch).
const STANDING_NPC_ROOMS := "res://tests/fixtures/rooms_standing_npc.json"

var _failures: Array[String] = []


func _init() -> void:
	test_a_red_post_changes_the_room()
	test_a_green_post_leaves_the_room_alone()
	test_the_change_survives_a_save()
	test_a_later_post_can_turn_the_change_around()
	test_a_polluted_subject_cannot_turn_the_change_around()
	test_the_next_round_starts_from_its_own_room()
	test_a_debug_jump_forgets_the_rooms_rules()
	test_a_rule_that_is_no_way_out_leaves_the_round_shut()
	test_round_one_opens_by_an_exit_rule_without_an_npc()
	test_no_round_stands_an_npc_in_the_demo()
	test_a_room_declaring_delivery_stands_its_npc_whose_help_opens_the_exit_door()
	test_talking_to_the_npc_behind_the_door_is_recorded_and_its_help_says_so()
	test_the_xray_shows_round_twos_way_out_at_the_clock()
	test_helping_the_last_rounds_npc_hands_over_enoch()
	test_the_last_rounds_npc_gives_enoch_even_after_a_rule_opened_the_door()
	test_enoch_stays_in_the_save()
	test_the_xray_works_in_round_two_only()
	test_each_round_offers_the_ways_out_the_demo_keeps()
	test_each_round_voids_the_way_out_the_last_one_used()
	test_an_exit_rule_makes_its_object_the_way_out()
	test_a_rule_escape_opens_the_exit()
	test_the_exit_stays_open_when_the_rule_is_taken_back()
	test_the_npc_after_a_rule_escape_changes_nothing()
	test_the_other_escape_still_works_in_a_room_with_two()
	test_a_rule_escape_survives_a_save()
	test_an_escape_holds_in_its_own_round_only()
	test_the_npc_asks_for_a_post_only_without_one()
	test_only_the_rooms_words_can_be_picked_up()
	test_the_tower_keeps_its_rules()
	test_a_rooms_event_is_recorded_once_and_survives_a_save()
	test_the_switch_brings_an_outages_light_back()
	test_the_run_has_one_seed_that_a_save_keeps()
	if _failures.is_empty():
		print("room state tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func test_a_red_post_changes_the_room() -> void:
	var game := _full_box_basement()
	var before: float = game.room_world_state().get("brightness")
	var result: Dictionary = _post(game, ["房", "间", "亮"])
	_assert_eq(result.get("tier"), "rule", "房间亮 should be a rule in round one")
	_assert_eq(game.published_memes[0].get("tier"), "rule", "the post should record that it was red")
	_assert_true(float(game.room_world_state().get("brightness")) > before, "the room should be brighter")
	_assert_eq(game.get_world_rules().size(), 1, "the rule should show among the active rules")


func test_a_green_post_leaves_the_room_alone() -> void:
	var game := _basement()
	var before: Dictionary = game.room_world_state()
	var result: Dictionary = _post(game, ["我", "想", "回", "家"])
	_assert_eq(result.get("tier"), "misread", "an unknown sentence should be green")
	_assert_eq(game.room_world_state(), before, "the room should not change")
	_assert_eq(game.get_world_rules().size(), 0, "no rule should be recorded")


func test_the_change_survives_a_save() -> void:
	var game := _full_box_basement()
	_post(game, ["房", "间", "亮"])
	var saved: Dictionary = game.room_world_state()
	var loaded := StateScript.new()
	loaded.room_data_path = FULL_BOX_ROOMS
	_assert_true(loaded.load_save_data(game.to_save_data()), "the save should load")
	_assert_eq(loaded.room_world_state(), saved, "the changed room should come back from the save")
	_assert_eq(saved.get("brightness"), 1.6, "the rule should have brightened the room")


func test_a_later_post_can_turn_the_change_around() -> void:
	var game := _full_box_basement()
	game.pollution_policy = PolicyScript.settings().merged({"subject_voids_rule": false}, true)
	_post(game, ["房", "间", "亮"])
	var lit: float = game.room_world_state().get("brightness")
	_post(game, ["房", "间", "不", "亮"])
	_assert_true(float(game.room_world_state().get("brightness")) < lit, "房间不亮 should darken the lit room")
	_assert_eq(game.get_world_rules().size(), 1, "both sentences should be one rule at its newest polarity")


func test_a_polluted_subject_cannot_turn_the_change_around() -> void:
	var game := _full_box_basement()
	_post(game, ["房", "间", "亮"])
	var lit: float = game.room_world_state().get("brightness")
	_assert_eq(_post(game, ["房", "间", "不", "亮"]).get("tier"), "misread", "the polluted subject should void 房间不亮")
	_assert_eq(game.room_world_state().get("brightness"), lit, "the room should stay as it was")
	_assert_eq(game.published_memes[0].get("voided"), true, "the post should remember that pollution voided it")
	_assert_eq(game.published_memes[1].get("voided"), false, "a post that held should not say it was voided")


func test_the_next_round_starts_from_its_own_room() -> void:
	var game := _full_box_basement()
	_post(game, ["房", "间", "亮"])
	_post(game, ["门", "是", "出", "口"])
	_assert_true(game.leave_basement_round("door"), "the delivered round should lead on")
	_assert_eq(game.room_world_state(), RoomContentScript.room(2, FULL_BOX_ROOMS).get("state"), "round two should stand in its own room")
	_assert_eq(game.get_world_rules().size(), 0, "a rule should hold in its own room only")


func test_a_debug_jump_forgets_the_rooms_rules() -> void:
	var game := _full_box_basement()
	_post(game, ["房", "间", "亮"])
	_assert_true(game.jump_to_basement_round(2), "the jump should start a round fresh")
	_assert_eq(game.get_world_rules().size(), 0, "a fresh round should have no rules")


func test_a_rule_that_is_no_way_out_leaves_the_round_shut() -> void:
	var game := _full_box_basement()
	_assert_true(game.jump_to_basement_round(3), "setup should reach the round with a voice")
	_assert_eq(_post(game, ["声", "音", "在"]).get("rule_key"), "voice|exists", "声音在 should be that round's own rule")
	_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "a rule that is no way out should leave the round shut")
	_post(game, ["桌", "子", "是", "出", "口"])
	_assert_eq(game.basement_exits(), ["table"], "an exit rule should still open the round after it")


## #120: round one opens only by its exit rules, and stands no NPC to talk it open.
func test_round_one_opens_by_an_exit_rule_without_an_npc() -> void:
	var game := _full_box_basement()
	_assert_true(not game.basement_npc_stands(), "round one should stand no NPC")
	_post(game, ["房", "间", "亮"])
	_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "a rule that is no exit should leave round one shut")
	_post(game, ["门", "是", "出", "口"])
	_assert_true(ProgressScript.exit_open(game.chapter_one_progress), "门是出口 should open round one")
	_assert_true(game.leave_basement_round("door"), "the opened exit should lead on")
	_assert_true(not game.basement_npc_stands(), "round two should stand no NPC either (planner, 2026-11-16)")
	game.skip_chapter_one()
	_assert_true(not game.basement_npc_stands(), "the tower stands no basement NPC")


## The planner's 2026-11-16 decision: the demo has no NPC whose help is a way out, so a conversation opens nothing (it
## overrides #129's NPC behind the door in rounds two and four). The talk the planner brought back to the last round on
## 2026-11-20 (`door_npc`) is out of the demo again since 2026-12-17.
func test_no_round_stands_an_npc_in_the_demo() -> void:
	var game := _basement()
	for round_number in range(2, ProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_true(game.jump_to_basement_round(round_number), "setup should reach round %d" % round_number)
		_assert_true(not game.basement_npc_stands(), "round %d should stand nobody behind the door" % round_number)
		_finish_conversation_with(game, round_number)
		_assert_eq(game.basement_exits(), [], "a conversation without a post in round %d should open nothing" % round_number)
		game.end_typed_reality_conversation()
		_post(game, ["我", "是", "你"])
		_finish_conversation_with(game, round_number)
		_assert_eq(game.basement_exits(), [], "a conversation in round %d should open nothing" % round_number)
	_assert_eq(game.hidden_items, [], "no round should give a hidden item")


## A room that declares `delivery` still stands its NPC (the old tower's code path), whose help (this round's post, then
## the conversation) opens the exit door.
func test_a_room_declaring_delivery_stands_its_npc_whose_help_opens_the_exit_door() -> void:
	var game := _standing_basement()
	for round_number in range(2, ProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_true(game.jump_to_basement_round(round_number), "setup should reach round %d" % round_number)
		_assert_true(game.basement_npc_stands(), "round %d should stand its NPC" % round_number)
		_post(game, ["我", "是", "你"])
		_finish_conversation_with(game, round_number)
		_assert_eq(game.basement_exits(), ["door"], "the NPC's help in round %d should open only the exit door" % round_number)


## #129 (NPC code path, on the standing-NPC fixture): the first word to the one behind the door is recorded at once, so the knocking stops; finished with this
## round's post, the NPC says they will help the player out, and the exit door opens.
func test_talking_to_the_npc_behind_the_door_is_recorded_and_its_help_says_so() -> void:
	var game := _standing_basement()
	_assert_true(game.jump_to_basement_round(2), "setup should reach round two")
	_assert_true(not ProgressScript.talked_to_npc(game.chapter_one_progress), "nobody should have talked to round two's NPC yet")
	_assert_true(game.start_typed_reality_conversation("basement_npc_2", "basement_npc", "迟到者"), "the NPC behind the door should talk")
	_assert_true(ProgressScript.talked_to_npc(game.chapter_one_progress), "starting the conversation should record the talk")
	game.end_typed_reality_conversation()
	_assert_true(ProgressScript.talked_to_npc(game.chapter_one_progress), "leaving the conversation early should keep the talk")
	_finish_conversation_with(game, 2)
	_assert_true(game.conversation_feedback.ends_with(StateScript.BASEMENT_NO_POST_LINE), "without a post the NPC should send the player to the computer")
	_assert_true(not game.conversation_feedback.contains(StateScript.BASEMENT_HELPED_LINE), "without a post the NPC should not help yet")
	game.end_typed_reality_conversation()
	_post(game, ["我", "是", "你"])
	_finish_conversation_with(game, 2)
	_assert_true(game.conversation_feedback.ends_with(StateScript.BASEMENT_HELPED_LINE), "with this round's post the NPC should say they will help the player out")
	_assert_eq(game.basement_exits(), ["door"], "the NPC's help should open the exit door")
	_assert_true(game.leave_basement_round("door"), "the exit door should lead on")
	_assert_true(not ProgressScript.talked_to_npc(game.chapter_one_progress), "round three should start with nobody talked to")
	_post(game, ["门", "是", "出", "口"])
	_assert_eq(game.basement_exits(), ["door"], "门是出口 should open round three's exit door by itself")
	_finish_conversation_with(game, 3)
	_assert_true(not game.conversation_feedback.contains(StateScript.BASEMENT_HELPED_LINE), "the NPC should not claim a door a rule opened")


## #130 / #120 Q2 (NPC code path, on the standing-NPC fixture): round three's NPC gives Enoch once it is helped (this round's post, then the whole conversation), and
## says so; talking without a post gives nothing, nor does round two's NPC.
func test_helping_the_last_rounds_npc_hands_over_enoch() -> void:
	var game := _standing_basement()
	_assert_eq(game.hidden_items, [], "a new run should hold no hidden item")
	_assert_true(game.jump_to_basement_round(2), "setup should reach round two")
	_post(game, ["我", "是", "你"])
	_finish_conversation_with(game, 2)
	_assert_eq(game.basement_exits(), ["door"], "round two's NPC should still help")
	_assert_eq(game.hidden_items, [], "round two's NPC should give no item")
	_assert_true(game.jump_to_basement_round(3), "setup should reach round three")
	_finish_conversation_with(game, 3)
	_assert_eq(game.hidden_items, [], "talking without a post should not help, so no item")
	game.end_typed_reality_conversation()
	_post(game, ["我", "是", "你"])
	_finish_conversation_with(game, 3)
	_assert_eq(game.hidden_items, ["enoch"], "helping round three's NPC should hand over Enoch")
	_assert_true(game.has_hidden_item("enoch"), "the run should hold Enoch")
	_assert_true(game.conversation_feedback.contains("以诺"), "the NPC's reply should name what it gave")
	game.end_typed_reality_conversation()
	_finish_conversation_with(game, 3)
	_assert_eq(game.hidden_items, ["enoch"], "talking again should not give a second one")
	_assert_true(not game.conversation_feedback.contains("以诺"), "talking again should not hand it over again")


## Helping is the post and the conversation; a rule that opened the door first takes nothing from it.
func test_the_last_rounds_npc_gives_enoch_even_after_a_rule_opened_the_door() -> void:
	var game := _standing_basement()
	_assert_true(game.jump_to_basement_round(3), "setup should reach round three")
	_post(game, ["门", "是", "出", "口"])
	_assert_eq(game.basement_exits(), ["door"], "门是出口 should open round three's exit door")
	_finish_conversation_with(game, 3)
	_assert_eq(game.hidden_items, ["enoch"], "the NPC helped after a rule should still give Enoch")


func test_enoch_stays_in_the_save() -> void:
	_assert_true(PropertyKeysScript.HIDDEN_ITEMS in PropertyKeysScript.names_saved_as(PropertyKeysScript.SAVED_WITH_RUN), "the hidden items should be saved with the run")
	var game := _standing_basement()
	_assert_true(game.jump_to_basement_round(3), "setup should reach round three")
	_post(game, ["我", "是", "你"])
	_finish_conversation_with(game, 3)
	var loaded := StateScript.new()
	loaded.room_data_path = STANDING_NPC_ROOMS
	_assert_true(loaded.load_save_data(game.to_save_data()), "the save should load")
	_assert_eq(loaded.hidden_items, ["enoch"], "Enoch should stay after a load")
	_assert_true(loaded.leave_basement_round("door"), "the exit door should lead on")
	_assert_eq(loaded.hidden_items, ["enoch"], "Enoch should stay past the round")
	var tampered := game.to_save_data()
	tampered["state"][PropertyKeysScript.HIDDEN_ITEMS] = ["enoch", "enoch", "piano", 3]
	_assert_true(loaded.load_save_data(tampered), "a save with odd items should still load")
	_assert_eq(loaded.hidden_items, ["enoch"], "a load should keep each known item once")
	var old := game.to_save_data()
	(old["state"] as Dictionary).erase(PropertyKeysScript.HIDDEN_ITEMS)
	_assert_true(loaded.load_save_data(old), "a save made before hidden items should load")
	_assert_eq(loaded.hidden_items, [], "a save made before hidden items holds none")
	loaded.new_run()
	_assert_eq(loaded.hidden_items, [], "a new run should hold no hidden item")


## #127 / #142 Q1: the X-ray works from the start, unannounced. Round two's clock seen through it is a way out with no
## post, which stays open in the save; no other round hides one.
func test_the_xray_shows_round_twos_way_out_at_the_clock() -> void:
	var game := _basement()
	_assert_eq(game.basement_xray_objects(), [], "round one should hide nothing in the X-ray")
	_assert_true(not game.see_through_xray(["clock"]), "the clock seen through the X-ray should not open round one")
	_assert_true(game.jump_to_basement_round(3), "setup should reach round three")
	_assert_true(not game.see_through_xray(["clock"]), "nor round three")
	_assert_true(game.jump_to_basement_round(2), "setup should reach round two")
	_assert_eq(game.basement_xray_objects(), ["clock"], "round two should hide its way out at the clock")
	_assert_true(not game.see_through_xray([]), "seeing nothing should open nothing")
	_assert_true(not game.see_through_xray(["tv"]), "seeing another object should open nothing")
	_assert_true(game.see_through_xray(["clock"]), "the clock seen through the X-ray should open round two")
	_assert_eq(game.basement_exits(), ["clock"], "the clock should be round two's way out")
	_assert_true(not game.see_through_xray(["clock"]), "seeing it again should change nothing")
	_assert_eq(game.published_memes.size(), 0, "the X-ray way out should need no post")
	var loaded := StateScript.new()
	_assert_true(loaded.load_save_data(game.to_save_data()), "the save should load")
	_assert_eq(loaded.basement_exits(), ["clock"], "the save should keep the clock as the way out")
	_assert_true(loaded.leave_basement_round("clock"), "the clock should lead on")
	_assert_eq(ProgressScript.round_of(loaded.chapter_one_progress), 3, "leaving round two by the clock should start round three")


## The demo (planner, 2026-12-17): the X-ray is there in round two, where the portal it opens leads on,
## and in no other round.
func test_the_xray_works_in_round_two_only() -> void:
	var game := _basement()
	for round_number in range(1, ProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_true(round_number == 1 or game.jump_to_basement_round(round_number), "setup should reach round %d" % round_number)
		_assert_eq(game.basement_xray_works(), round_number == 2, "whether the X-ray works in round %d" % round_number)
		if round_number != 2:
			_assert_true(not game.leave_basement_round_by_portal(), "no portal should lead out of round %d" % round_number)
	_assert_true(game.jump_to_basement_round(2), "setup should reach round two")
	_assert_true(game.leave_basement_round_by_portal(), "round two's portal should lead out")
	_assert_true(not game.leave_basement_round_by_portal(), "a portal should lead out once")
	_assert_true(game.cross_passage(), "its passage should lead on")
	_assert_eq(ProgressScript.round_of(game.chapter_one_progress), 3, "the last round should follow round two")


## What each round can be left by naming (planner, 2026-12-17): the tutorial's clock, the four things of the round between,
## and the door at the end.
func test_each_round_offers_the_ways_out_the_demo_keeps() -> void:
	var game := _basement()
	var sentences := {
		1: {"clock": ["とけい", "でぐち"]},
		2: {"chair": ["いす", "でぐち"], "table": ["つくえ", "でぐち"], "light": ["でんき", "でぐち"], "stairs": ["かいだん", "でぐち"]},
		3: {"door": ["ドア", "でぐち"]},
	}
	for round_number: int in sentences:
		for object: String in sentences[round_number]:
			game = _basement()
			_assert_true(round_number == 1 or game.jump_to_basement_round(round_number), "setup should reach round %d" % round_number)
			var offered: Array = game.get_pickup_unit_pool("ja")
			for unit: String in sentences[round_number][object]:
				_assert_true(unit in offered, "round %d should offer %s" % [round_number, unit])
			game.free_sentence_units = sentences[round_number][object]
			_assert_eq(game.submit_free_sentence("ja").get("tier"), "rule", "%s should be a rule of round %d" % [str(sentences[round_number][object]), round_number])
			_assert_eq(game.basement_exits(), [object], "and make its thing the way out")
		for other: int in sentences:
			if other == round_number:
				continue
			for object: String in sentences[other]:
				game = _basement()
				game.jump_to_basement_round(round_number)
				game.free_sentence_units = sentences[other][object]
				game.submit_free_sentence("ja")
				_assert_eq(game.basement_exits(), [], "%s should open nothing in round %d" % [str(sentences[other][object]), round_number])


## #119 Q2-3b: a red post pollutes its subject, so the way out a round used says nothing in the next round, and the
## player has to name another thing. Every round goes on by a clean exit rule.
func test_each_round_voids_the_way_out_the_last_one_used() -> void:
	var game := _full_box_basement()
	var used: Array = []
	for round_number in range(1, ProgressScript.BASEMENT_ROUND_COUNT + 1):
		if not used.is_empty():
			var again: Dictionary = _post(game, used)
			_assert_true(again.get("tier") != "rule", "round %d should not hear the last round's way out %s" % [round_number, "".join(used)])
			_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "the used way out should leave round %d shut" % round_number)
			var slip: Dictionary = game.published_memes[0]
			_assert_true(bool(slip.get("voided", false)), "round %d's post should record that pollution voided it" % round_number)
		var rule := _first_clean_exit(game)
		used = WordDropScript.sentence_units(rule, "zh", RoomContentScript.room(round_number, FULL_BOX_ROOMS))
		_assert_eq(_post(game, used).get("rule_key"), "%s|%s" % [rule["subject"], rule["predicate"]], "round %d should hear the clean %s" % [round_number, rule["id"]])
		_assert_true(game.leave_basement_round(str(rule["object"])), "round %d's %s should lead on" % [round_number, rule["object"]])
	_assert_eq(str(game.chapter_one_progress.get("phase")), ProgressScript.PHASE_PASSAGE, "the rounds by their rules should reach the passage")


## #144: the object an exit rule names is the way out, and only that object.
func test_an_exit_rule_makes_its_object_the_way_out() -> void:
	var game := _full_box_basement()
	_post(game, ["椅", "子", "是", "出", "口"])
	_assert_eq(game.basement_exits(), ["chair"], "椅子是出口 should make the chair the exit")
	_assert_true(not ProgressScript.door_open(game.chapter_one_progress), "the exit door should stay locked")
	_assert_true(not game.leave_basement_round("door"), "the locked door should not lead on")
	_assert_true(not game.leave_basement_round("table"), "an object that is no exit should not lead on")
	var loaded := StateScript.new()
	loaded.room_data_path = FULL_BOX_ROOMS
	_assert_true(loaded.load_save_data(game.to_save_data()), "the save should load")
	_assert_eq(loaded.basement_exits(), ["chair"], "the save should keep the chair as the exit")
	_assert_true(loaded.leave_basement_round("chair"), "the loaded chair should still lead on")
	_assert_eq(ProgressScript.round_of(loaded.chapter_one_progress), 2, "leaving by the chair should start round two")
	_assert_eq(loaded.basement_exits(), [], "round two should start with no exit")


func test_a_rule_escape_opens_the_exit() -> void:
	var game := _rule_escape_basement()
	_post(game, ["我", "想", "回", "家"])
	_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "a green post should open nothing")
	_post(game, ["灯", "亮"])
	_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "another rule should open nothing")
	_post(game, ["门", "可", "以", "打", "开"])
	_assert_true(ProgressScript.exit_open(game.chapter_one_progress), "the rule should open the exit without the NPC")


func test_the_exit_stays_open_when_the_rule_is_taken_back() -> void:
	var game := _rule_escape_basement()
	game.pollution_policy = PolicyScript.settings().merged({"subject_voids_rule": false}, true)
	_post(game, ["门", "可", "以", "打", "开"])
	_assert_eq(_post(game, ["门", "不", "可", "以", "打", "开"]).get("tier"), "rule", "the rule should really be taken back")
	_assert_true(ProgressScript.exit_open(game.chapter_one_progress), "an opened exit should not trap the player again")


func test_the_npc_after_a_rule_escape_changes_nothing() -> void:
	var game := _rule_escape_basement()
	_post(game, ["门", "可", "以", "打", "开"])
	_finish_conversation(game)
	_assert_true(ProgressScript.exit_open(game.chapter_one_progress), "the NPC afterwards should change nothing")


func test_the_other_escape_still_works_in_a_room_with_two() -> void:
	var game := _rule_escape_basement()
	_post(game, ["灯", "亮"])
	_finish_conversation(game)
	_assert_true(ProgressScript.exit_open(game.chapter_one_progress), "the post and the NPC should open the same room")


func test_a_rule_escape_survives_a_save() -> void:
	var game := _rule_escape_basement()
	_post(game, ["门", "可", "以", "打", "开"])
	var loaded := StateScript.new()
	loaded.room_data_path = RULE_ESCAPE_ROOMS
	_assert_true(loaded.load_save_data(game.to_save_data()), "the save should load")
	_assert_true(ProgressScript.exit_open(loaded.chapter_one_progress), "the opened exit should come back from the save")
	_assert_true(loaded.leave_basement_round("door"), "the loaded exit should lead on")


func test_an_escape_holds_in_its_own_round_only() -> void:
	var game := _rule_escape_basement()
	_post(game, ["门", "可", "以", "打", "开"])
	_assert_true(game.leave_basement_round("door"), "the opened exit should lead on")
	_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "round two should start shut")
	_post(game, ["灯", "亮"])
	_finish_conversation_with(game, 2)
	_assert_true(not ProgressScript.exit_open(game.chapter_one_progress), "a post and the NPC should not open a rule-only room")
	_post(game, ["地", "方", "存", "在"])
	_assert_true(ProgressScript.exit_open(game.chapter_one_progress), "round two should need its own sentence")


func test_the_npc_asks_for_a_post_only_without_one() -> void:
	var game := _rule_escape_basement()
	_post(game, ["门", "可", "以", "打", "开"])
	_assert_true(game.leave_basement_round("door"), "the opened exit should lead on")
	var no_post_line: String = GameLocaleScript.for_locale("zh").translate(StateScript.BASEMENT_NO_POST_LINE)
	_finish_conversation_with(game, 2)
	_assert_true(no_post_line in game.conversation_feedback, "without a post the NPC should send the player to the computer")
	_post(game, ["灯", "亮"])
	_finish_conversation_with(game, 2)
	_assert_true(no_post_line not in game.conversation_feedback, "after a post the NPC should not ask for one")


func test_only_the_rooms_words_can_be_picked_up() -> void:
	var game := _full_box_basement()
	_assert_true("房" in game.get_pickup_unit_pool("zh"), "a room word should be on offer")
	_assert_true("家" not in game.get_pickup_unit_pool("zh"), "a word round one does not list should not be on offer")
	var post_with_home := _post_holding("家")
	var refused: Dictionary = game.pick_social_char(post_with_home, "家", "zh")
	_assert_eq(refused.get("reason"), "not-in-pool", "a word off the room's list should stay in the post")
	var picked: Dictionary = game.pick_social_char(_post_holding("房"), "房", "zh")
	_assert_true(bool(picked.get("picked", false)), "a room word should be picked up")


func test_the_tower_keeps_its_rules() -> void:
	var game := Harness.new_state()
	game.skip_chapter_one()
	_assert_eq(_post(game, ["门", "可", "以", "打", "开"]).get("tier"), "rule", "the tower should keep the old rule table")
	_assert_true(game.is_world_rule_active("door|can_open"), "the tower's door rule should hold")
	_assert_eq(game.room_world_state(), {}, "the tower has no room")
	_assert_true("家" in game.get_pickup_unit_pool("zh"), "the tower should keep the whole word pool")


## #114: the state records a one-shot event the moment the stage starts it, so a save never replays it.
func test_a_rooms_event_is_recorded_once_and_survives_a_save() -> void:
	var game := _basement()
	# The planner restored the old tutorial on 2026-11-16: round one's only event is the CRT focus cinematic.
	_assert_eq(game.basement_room_events().map(func(event: Dictionary) -> String: return str(event["id"])), ["crt_focus"], "round one should play only the CRT focus cinematic")
	_assert_true(not game.start_room_event("whisper"), "round one has no whisper to start")
	game.room_data_path = FULL_BOX_ROOMS
	game.jump_to_basement_round(3)
	_assert_eq((game.basement_room_events()[0] as Dictionary).get("id"), "whisper", "a round's events should come from its room")
	_assert_eq(game.basement_started_events(), [], "a fresh round should have started nothing")
	_assert_true(game.start_room_event("whisper"), "the whisper should be recorded when it starts")
	_assert_true(not game.start_room_event("whisper"), "the whisper should start only once")
	var restored := StateScript.new()
	restored.room_data_path = FULL_BOX_ROOMS
	_assert_true(restored.load_save_data(game.to_save_data()), "the save should load")
	_assert_eq(restored.basement_started_events(), ["whisper"], "a loaded round should know the whisper already played")
	_assert_true(not restored.start_room_event("whisper"), "a loaded round should not play the whisper again")


func test_the_switch_brings_an_outages_light_back() -> void:
	var game := _full_box_basement()
	game.jump_to_basement_round(2)
	_assert_eq(game.room_world_state().get("lights", true), true, "the round should be lit until the outage")
	_assert_true(not game.end_room_events(["blackout"]), "the switch should end nothing before the outage")
	game.start_room_event("blackout")
	_assert_eq(game.room_world_state().get("lights"), false, "the outage should put the lights out")
	_assert_true(game.end_room_events(["blackout"]), "the switch should end the outage")
	var state := game.room_world_state()
	_assert_eq(state.get("lights", true), true, "the switch should bring the lights back")
	_assert_eq((state.get("objects") as Dictionary).get("scattered_chairs"), true, "the chairs should scatter once the light is back")
	var restored := StateScript.new()
	restored.room_data_path = FULL_BOX_ROOMS
	restored.load_save_data(game.to_save_data())
	_assert_eq((restored.room_world_state().get("objects") as Dictionary).get("scattered_chairs"), true, "a save should keep the scattered chairs")
	game.room_data_path = RoomContentScript.ROOMS_PATH
	_assert_true(game.jump_to_basement_round(2), "setup should start the authored round two")
	game.start_room_event("red_screens")
	_assert_true(not game.end_room_events(["red_screens"]), "the switch should not end the red screens")


func test_the_run_has_one_seed_that_a_save_keeps() -> void:
	var game := _basement()
	_assert_true(PropertyKeysScript.RUN_SEED in PropertyKeysScript.names_saved_as(PropertyKeysScript.SAVED_WITH_RUN), "the run's seed should be saved with the run")
	var restored := StateScript.new()
	restored.load_save_data(game.to_save_data())
	_assert_eq(restored.run_seed, game.run_seed, "a save should keep the run's seed")
	var seeds := {}
	for attempt in 8:
		game.new_run()
		seeds[game.run_seed] = true
	_assert_true(seeds.size() > 1, "each new run should draw its own seed")


func _basement() -> MemeGameState:
	var game := Harness.new_state()
	while game.advance_opening_narration():
		pass
	game.complete_opening_knock()
	game.open_opening_door()
	_assert_eq(ProgressScript.round_of(game.chapter_one_progress), 1, "setup should reach round one")
	return game


func _full_box_basement() -> MemeGameState:
	var game := _basement()
	game.room_data_path = FULL_BOX_ROOMS
	return game


func _standing_basement() -> MemeGameState:
	var game := _basement()
	game.room_data_path = STANDING_NPC_ROOMS
	return game


func _rule_escape_basement() -> MemeGameState:
	var game := _basement()
	game.room_data_path = RULE_ESCAPE_ROOMS
	return game


## The first exit rule the round drops the words of, which pollution has left clean.
func _first_clean_exit(game: MemeGameState) -> Dictionary:
	var room: Dictionary = RoomContentScript.room(ProgressScript.round_of(game.chapter_one_progress), game.room_data_path)
	var dropped := WordDropScript.dropped_exit_rules(room, "zh", game.polluted_words, game.pollution_policy)
	_assert_true(not dropped.is_empty(), "the round should drop a clean exit rule")
	return dropped[0] if not dropped.is_empty() else {}


func _post(game: MemeGameState, units: Array) -> Dictionary:
	game.free_sentence_units = units
	return game.submit_free_sentence("zh")


func _finish_conversation(game: MemeGameState) -> void:
	_finish_conversation_with(game, 1)


func _finish_conversation_with(game: MemeGameState, round_number: int) -> void:
	_assert_true(game.start_typed_reality_conversation("basement_npc_%d" % round_number, "basement_npc", "护灯人"), "the NPC should talk")
	while true:
		while game.conversation_phase == "typing":
			game.advance_typed_reality_character()
		if not game.continue_typed_reality_conversation():
			return


func _post_holding(unit: String) -> String:
	var pool := preload("res://scripts/narrative/pickup_char_pool.gd")
	for post_id in pool.get_post_ids():
		if pool.is_unit_seeded_in_post(post_id, unit, "zh"):
			return post_id
	_failures.append("no post holds %s" % unit)
	return ""


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if str(actual) != str(expected):
		_failures.append("%s (got %s, expected %s)" % [message, actual, expected])
