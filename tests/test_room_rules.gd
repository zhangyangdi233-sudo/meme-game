extends SceneTree
## A room's data decides its words, its rules and how a red post changes the world: `RoomRules` reads a sentence with
## the rule engine and looks it up in the room, `RoomContent` loads and checks the authored rooms.

const RoomRulesScript = preload("res://scripts/game/room_rules.gd")
const ChapterOneProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const ContentJsonScript = preload("res://framework/content_json.gd")
const RoomContentScript = preload("res://scripts/game/room_content.gd")
const PoolScript = preload("res://scripts/narrative/pickup_char_pool.gd")
const PolicyScript = preload("res://scripts/game/pollution_policy.gd")
const HiddenItemsScript = preload("res://scripts/game/hidden_items.gd")
const WordDropScript = preload("res://scripts/game/word_drop.gd")

## The rooms as they stood before the demo was cut to its exit rules (2026-12-16): each offers the seven exit rules and
## rules of its own, and its round three whispers. What such rooms ask of the code is checked on them.
const FULL_BOX_ROOMS := "res://tests/fixtures/rooms_full_box.json"
## What each round of the demo can be left by naming (planner, 2026-12-17: three rounds, the second with all the rest).
const DEMO_EXITS := {1: ["clock_exit"], 2: ["chair_exit", "table_exit", "light_exit", "stairs_exit"], 3: ["door_exit"]}

const ROOM := {
	"vocabulary": {"subjects": {"zh": {"电灯": "light"}}, "predicates": {"zh": {"点亮": "lit"}}},
	"rules": [
		{"id": "door_opens", "subject": "door", "predicate": "can_open", "text": {"zh": "门可以打开"}, "state": {"brightness": 0.5}},
		{"id": "light_on", "subject": "light", "predicate": "lit", "text": {"zh": "灯亮"}, "state": {"brightness": 1.6}},
		{"id": "light_off", "subject": "light", "predicate": "lit", "negated": true, "object": "light", "text": {"zh": "灯不亮"}, "state": {"brightness": 0.2}},
		{"id": "exit_shown", "subject": "exit", "predicate": "exists", "object": "table", "text": {"zh": "出口存在"}, "state": {"objects": {"exit_lamp": true}}},
	],
	"state": {"brightness": 1.0, "hum": 0.3, "objects": {"exit_lamp": false}},
	"events": [],
}

var _failures: Array[String] = []


func _init() -> void:
	test_synonyms_and_word_orders_hit_one_rule()
	test_a_room_vocabulary_adds_synonyms()
	test_the_loose_match_catches_a_scattered_sentence()
	test_a_wrong_sentence_stays_green()
	test_the_room_replaces_the_written_table()
	test_a_negated_sentence_is_its_own_rule()
	test_rules_change_the_rooms_state()
	test_only_this_rounds_rules_count()
	test_any_of_a_rooms_escapes_opens_the_exit()
	test_a_rule_escape_asks_for_its_rule_in_force()
	test_each_round_opens_only_by_the_exit_rules_the_demo_keeps()
	test_an_escape_makes_its_object_the_exit()
	test_each_exit_subject_names_its_own_object()
	test_no_round_stands_an_npc_behind_the_door()
	test_a_talk_behind_the_door_leaves_the_exits_as_they_were()
	test_every_round_has_its_own_rules_and_more_than_one_way_out()
	test_an_xray_escape_opens_its_object_once_seen()
	test_round_two_hides_an_xray_way_out_at_the_clock()
	test_the_authored_rooms_are_valid()
	test_round_one_comes_from_its_data()
	test_every_round_one_word_can_be_picked_up()
	test_every_rule_and_room_is_written_in_every_language()
	test_every_round_reads_its_rules_in_every_language()
	test_pollution_follows_a_subject_across_languages()
	test_the_rule_escape_fixture_is_valid()
	test_a_room_can_carry_state_and_one_shot_events()
	test_validation_names_broken_rooms()
	test_a_floor_shares_one_rule_box()
	test_every_authored_round_draws_from_the_rule_box()
	test_validation_names_broken_rule_boxes()
	test_validation_holds_the_drop_guarantee()
	test_a_rooms_events_lay_their_state_over_it()
	test_validation_names_broken_events()
	test_each_round_plays_its_anomaly_from_its_data()
	test_no_round_gives_a_hidden_item()
	test_the_three_hidden_items_are_settled_content()
	test_validation_names_broken_gifts()
	test_validation_names_broken_hidden_items()
	if _failures.is_empty():
		print("room rules tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func test_synonyms_and_word_orders_hit_one_rule() -> void:
	for units in [["门", "可", "以", "打", "开"], ["打", "开", "门"], ["开", "门"], ["门", "被", "打", "开"]]:
		var judged: Dictionary = RoomRulesScript.judge(units, "zh", ROOM)
		_assert_eq(judged.get("tier"), "rule", "%s should be the door rule" % [units])
		_assert_eq(judged.get("rule_key"), "door|can_open", "%s should name the door rule" % [units])
		_assert_eq(judged.get("rule_id"), "door_opens", "%s should name the room's rule" % [units])


func test_a_room_vocabulary_adds_synonyms() -> void:
	var judged: Dictionary = RoomRulesScript.judge(["点", "亮", "电", "灯"], "zh", ROOM)
	_assert_eq(judged.get("rule_id"), "light_on", "the room's own words should reach the same rule")


func test_the_loose_match_catches_a_scattered_sentence() -> void:
	var judged: Dictionary = RoomRulesScript.judge(["出", "在", "存", "口"], "zh", ROOM)
	_assert_eq(judged.get("rule_id"), "exit_shown", "a rule's words scattered through the sentence should still hit it")


func test_a_wrong_sentence_stays_green() -> void:
	_assert_eq(RoomRulesScript.judge(["我", "想", "回", "家"], "zh", ROOM).get("tier"), "misread", "a sentence off the room's rules should be misread")
	_assert_eq(RoomRulesScript.judge(["灯"], "zh", ROOM).get("tier"), "misread", "half a rule should be misread")
	_assert_eq(RoomRulesScript.judge(["被", "安", "全"], "zh", ROOM).get("tier"), "noise", "words that mean nothing should be noise")
	_assert_eq(RoomRulesScript.judge(["被", "安", "全"], "zh", ROOM).get("rule_key"), "", "a green post should name no rule")
	_assert_eq(RoomRulesScript.judge([], "zh", ROOM).get("tier"), "noise", "an empty sentence should be noise")


func test_the_room_replaces_the_written_table() -> void:
	var empty_room := {"rules": []}
	_assert_eq(RoomRulesScript.judge(["灯", "亮"], "zh", empty_room).get("tier"), "misread", "a rule the room does not have should not count")
	var new_rule := {"rules": [{"id": "voice", "subject": "voice", "predicate": "stay", "text": {}, "state": {}}]}
	_assert_eq(RoomRulesScript.judge(["声", "音", "留", "下"], "zh", new_rule).get("rule_id"), "voice", "a rule added to the data alone should count")


func test_a_negated_sentence_is_its_own_rule() -> void:
	_assert_eq(RoomRulesScript.judge(["灯", "不", "亮"], "zh", ROOM).get("rule_id"), "light_off", "灯不亮 should hit the negated rule")
	var judged: Dictionary = RoomRulesScript.judge(["出", "口", "不", "存", "在"], "zh", ROOM)
	_assert_eq(judged.get("tier"), "misread", "a negation the room has no rule for should be green")


func test_rules_change_the_rooms_state() -> void:
	var base: Dictionary = RoomRulesScript.world_state(ROOM, {}, 1)
	_assert_eq(base.get("brightness"), 1.0, "with no rule the room should have its own brightness")
	_assert_eq((base.get("objects") as Dictionary).get("exit_lamp"), false, "with no rule the object should stay away")
	var lit: Dictionary = RoomRulesScript.world_state(ROOM, {"light|lit": {"negated": false, "round": 1}, "exit|exists": {"negated": false, "round": 1}}, 1)
	_assert_eq(lit.get("brightness"), 1.6, "the light rule should change the brightness")
	_assert_eq((lit.get("objects") as Dictionary).get("exit_lamp"), true, "the exit rule should bring the object")
	_assert_eq(lit.get("hum"), 0.3, "what no rule touches should stay")
	var dark: Dictionary = RoomRulesScript.world_state(ROOM, {"light|lit": {"negated": true, "round": 1}}, 1)
	_assert_eq(dark.get("brightness"), 0.2, "the rule's newest polarity should decide")


func test_only_this_rounds_rules_count() -> void:
	var state: Dictionary = RoomRulesScript.world_state(ROOM, {"light|lit": {"negated": false, "round": 2}}, 1)
	_assert_eq(state.get("brightness"), 1.0, "another round's rule should not change this room")
	var broken: Dictionary = RoomRulesScript.world_state(ROOM, {"light|lit": "broken", "door|lit": {"negated": false, "round": 1}}, 1)
	_assert_eq(broken.get("brightness"), 1.0, "a broken or unknown saved rule should change nothing")
	_assert_eq(RoomRulesScript.world_state({}, {}, 0), {}, "no room should have no state")


func test_any_of_a_rooms_escapes_opens_the_exit() -> void:
	var room := ROOM.duplicate(true)
	room["escapes"] = [{"kind": "delivery"}, {"kind": "rule", "rule": "exit_shown"}]
	var exit_rule := {"exit|exists": {"negated": false, "round": 1}}
	_assert_true(not _escaped(room, {}, 1, false), "nothing done should open nothing")
	_assert_true(_escaped(room, {}, 1, true), "the post and the NPC alone should open a room with both escapes")
	_assert_true(_escaped(room, exit_rule, 1, false), "the rule alone should open a room with both escapes")
	var talk_only := ROOM.duplicate(true)
	talk_only["escapes"] = [{"kind": "delivery"}]
	_assert_true(not _escaped(talk_only, exit_rule, 1, false), "a rule should open only a room that declares it")
	var rule_only := ROOM.duplicate(true)
	rule_only["escapes"] = [{"kind": "rule", "rule": "exit_shown"}]
	_assert_true(not _escaped(rule_only, {}, 1, true), "the NPC should open only a room that declares it")
	_assert_true(not _escaped({}, exit_rule, 0, true), "no room should have no escape")


func test_a_rule_escape_asks_for_its_rule_in_force() -> void:
	var room := ROOM.duplicate(true)
	room["escapes"] = [{"kind": "rule", "rule": "light_off"}]
	_assert_true(_escaped(room, {"light|lit": {"negated": true, "round": 1}}, 1, false), "a negated rule can be the way out")
	_assert_true(not _escaped(room, {"light|lit": {"negated": false, "round": 1}}, 1, false), "the other polarity is another rule")
	_assert_true(not _escaped(room, {"light|lit": {"negated": true, "round": 2}}, 1, false), "another round's rule should not open this exit")
	_assert_true(not _escaped(room, {"light|lit": "broken"}, 1, false), "a broken saved rule should open nothing")


func test_an_escape_makes_its_object_the_exit() -> void:
	var room := ROOM.duplicate(true)
	room["escapes"] = [{"kind": "delivery"}, {"kind": "rule", "rule": "exit_shown"}, {"kind": "rule", "rule": "light_off"}]
	_assert_eq(RoomRulesScript.open_exits(room, {}, 1, false), [], "nothing done should make nothing an exit")
	_assert_eq(RoomRulesScript.open_exits(room, {"exit|exists": {"negated": false, "round": 1}}, 1, false), ["table"], "a rule escape should make the rule's object the exit")
	_assert_eq(RoomRulesScript.open_exits(room, {}, 1, true), ["door"], "the NPC's help should open the exit door")
	var both := {"exit|exists": {"negated": false, "round": 1}, "light|lit": {"negated": true, "round": 1}}
	_assert_eq(RoomRulesScript.open_exits(room, both, 1, true), ["door", "table", "light"], "every escape that holds should name its object once, in the room's order")
	_assert_eq(RoomRulesScript.open_exits(room, {"exit|exists": {"negated": false, "round": 2}}, 1, false), [], "another round's rule should make nothing an exit")


func test_each_exit_subject_names_its_own_object() -> void:
	var expected := {"door": "door", "stairs": "stairs", "tv": "tv", "table": "table", "chair": "chair", "clock": "clock", "light": "light"}
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var room: Dictionary = RoomContentScript.room(round_number)
		for rule: Dictionary in RoomRulesScript.exit_rules(room):
			var rules := {"%s|%s" % [rule["subject"], rule["predicate"]]: {"negated": false, "round": round_number}}
			_assert_eq(RoomRulesScript.open_exits(room, rules, round_number, false), [expected[rule["subject"]]], "round %d's %s should make its own object the exit" % [round_number, rule["id"]])
	var objects: Array = RoomContentScript.EXIT_OBJECTS.duplicate()
	objects.sort()
	_assert_eq(objects, ["chair", "clock", "door", "light", "stairs", "table", "tv"], "the stage should know the seven exit objects")


## The demo (planner, 2026-12-16): the tutorial's clock first, two things to choose from in rounds two and
## three, and the door at the end.
func test_each_round_opens_only_by_the_exit_rules_the_demo_keeps() -> void:
	_assert_eq(ChapterOneProgressScript.BASEMENT_ROUND_COUNT, DEMO_EXITS.size(), "the basement should turn four times")
	for round_number: int in DEMO_EXITS:
		var room: Dictionary = RoomContentScript.room(round_number)
		_assert_eq((room.get("rules") as Array).map(func(rule: Dictionary) -> String: return rule["id"]), DEMO_EXITS[round_number], "round %d's rules" % round_number)
		_assert_eq(RoomRulesScript.exit_rules(room).size(), DEMO_EXITS[round_number].size(), "each of round %d's rules should be a way out" % round_number)
		_assert_true(not _escaped(room, {}, round_number, true), "a finished conversation should not open round %d" % round_number)
		for rule: Dictionary in room.get("rules"):
			_assert_true(_escaped(room, {"%s|exit" % rule["subject"]: {"negated": false, "round": round_number}}, round_number, false), "%s should open round %d" % [rule["id"], round_number])
			for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
				_assert_true(RoomRulesScript.can_be_written(rule, RoomContentScript.words(round_number, locale_code), locale_code, room), "round %d should drop the %s words of %s" % [round_number, locale_code, rule["id"]])
		_assert_true(not _escaped(room, {"tv|exit": {"negated": false, "round": round_number}}, round_number, false), "a way out round %d does not offer should leave it shut" % round_number)


## The planner's 2026-11-16 decision: the demo has no NPC at all (it overrides #119 Q2-2 / #129 / #130, which put one
## behind the sealed door in rounds two and four). Every round opens by its own escapes, and a finished conversation
## opens nothing.
func test_no_round_stands_an_npc_behind_the_door() -> void:
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var room: Dictionary = RoomContentScript.room(round_number)
		_assert_true({"kind": "delivery"} not in room.get("escapes"), "round %d should not open by an NPC's help" % round_number)
		_assert_true(not RoomRulesScript.stands_npc(room), "round %d should stand no NPC behind the door" % round_number)
		# The planner took the last round's talk out of the demo again on 2026-12-17.
		_assert_true(not RoomRulesScript.door_npc(room), "round %d should put nobody to talk to behind the door" % round_number)
		_assert_eq(RoomRulesScript.open_exits(room, {}, round_number, true), [], "a finished conversation should open nothing in round %d" % round_number)


## A room may put someone behind the door to talk to (`door_npc`, planner 2026-11-20; no round of the demo does since
## 2026-12-17): its way out stays its exit rule, and a finished conversation opens nothing.
func test_a_talk_behind_the_door_leaves_the_exits_as_they_were() -> void:
	var room: Dictionary = RoomContentScript.room(3).duplicate(true)
	room["door_npc"] = true
	_assert_true(RoomRulesScript.door_npc(room) and not RoomRulesScript.stands_npc(room), "the room should put someone to talk to behind the door, no help")
	var rule_escapes: Array = []
	for escape: Dictionary in room.get("escapes"):
		_assert_eq(escape.get("kind"), RoomRulesScript.ESCAPE_RULE, "the last round should open only by its rules")
		rule_escapes.append(escape.get("rule"))
	_assert_eq(rule_escapes, ["door_exit"], "the last round should open by its door alone")
	_assert_eq(RoomRulesScript.open_exits(room, {}, 3, true), [], "talking should open nothing in the last round")
	_assert_eq(RoomRulesScript.open_exits(room, {"door|exit": {"negated": false, "round": 3}}, 3, false), ["door"], "门是出口 should still open the last round")
	_assert_eq(RoomRulesScript.gift(room), "", "the last round's talk should give no item")


## Rooms that say something of their own besides the ways out do so with words they drop themselves, and offer at least
## two ways out.
func test_every_round_has_its_own_rules_and_more_than_one_way_out() -> void:
	var others_seen: Array = []
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var room: Dictionary = RoomContentScript.room(round_number, FULL_BOX_ROOMS)
		_assert_true((room.get("escapes") as Array).size() >= 2, "round %d should offer at least two ways out" % round_number)
		var exits := RoomRulesScript.exit_rules(room)
		var others: Array = (room.get("rules") as Array).filter(func(rule: Dictionary) -> bool: return rule not in exits)
		_assert_true(not others.is_empty(), "round %d should offer a rule that is no way out" % round_number)
		for rule: Dictionary in others:
			_assert_true(rule["id"] not in others_seen, "round %d's rule %s should be its own" % [round_number, rule["id"]])
			others_seen.append(rule["id"])
			_assert_true(RoomRulesScript.can_be_written(rule, (room["words"] as Dictionary)["zh"], "zh", room), "round %d should drop the words of %s" % [round_number, rule["id"]])
			var lamp: Variant = ((rule.get("state", {}) as Dictionary).get("objects", {}) as Dictionary).get("exit_lamp", false)
			_assert_true(lamp != true, "round %d's %s opens nothing, so it should not light the exit lamp" % [round_number, rule["id"]])
			var wording := str((rule.get("text", {}) as Dictionary).get("zh", ""))
			_assert_true(not wording.is_empty(), "round %d's %s should be worded" % [round_number, rule["id"]])
			var units: Array = Array(wording.split("", false))
			_assert_eq(RoomRulesScript.judge(units, "zh", room).get("rule_id"), rule["id"], "round %d should hear its wording %s as its rule" % [round_number, wording])


## #127: a room can hide a way out the X-ray shows: its object becomes the exit once the player looks at it through
## the X-ray, with no post and no rule.
func test_an_xray_escape_opens_its_object_once_seen() -> void:
	var room := ROOM.duplicate(true)
	room["escapes"] = [{"kind": "rule", "rule": "exit_shown"}, {"kind": "xray", "object": "clock"}]
	_assert_eq(RoomRulesScript.xray_objects(room), ["clock"], "the room should say which object the X-ray shows as a way out")
	_assert_eq(RoomRulesScript.open_exits(room, {}, 1, false), [], "an unseen X-ray way out should stay shut")
	_assert_eq(RoomRulesScript.open_exits(room, {}, 1, false, ["clock"]), ["clock"], "the clock seen through the X-ray should be the exit")
	_assert_eq(RoomRulesScript.open_exits(room, {}, 1, false, ["tv"]), [], "seeing another object through the X-ray should open nothing")
	_assert_eq(RoomRulesScript.xray_objects(ROOM), [], "a room without an X-ray way out should show none")
	var plain := ROOM.duplicate(true)
	plain["escapes"] = [{"kind": "rule", "rule": "exit_shown"}]
	_assert_eq(RoomRulesScript.open_exits(plain, {}, 1, false, ["clock"]), [], "the X-ray should open only a room that declares it")


## #142 Q1: the X-ray works from the start, unannounced; only round two hides a way out in it, at the clock its clue
## points to (#114; the half clock's round, which the demo plays second since 2026-11-25).
func test_round_two_hides_an_xray_way_out_at_the_clock() -> void:
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		if round_number != 2:
			_assert_eq(RoomRulesScript.xray_objects(RoomContentScript.room(round_number)), [], "round %d should hide nothing in the X-ray" % round_number)
	var round_two: Dictionary = RoomContentScript.room(2)
	_assert_eq(RoomRulesScript.xray_objects(round_two), ["clock"], "round two should hide its X-ray way out at the clock")
	_assert_eq(RoomRulesScript.open_exits(round_two, {}, 2, false, ["clock"]), ["clock"], "the clock seen through the X-ray should open round two")
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_eq(RoomRulesScript.xray_works(RoomContentScript.room(round_number)), round_number == 2, "whether the X-ray works in round %d (planner, 2026-12-17)" % round_number)


func test_the_authored_rooms_are_valid() -> void:
	var report: Dictionary = RoomContentScript.validate()
	_assert_true(bool(report.get("ok", false)), "the authored rooms should be valid: %s" % [report.get("problems")])
	_assert_true(RoomContentScript.validate(FULL_BOX_ROOMS).get("ok", false), "the rooms with the whole rule box should be valid: %s" % [RoomContentScript.validate(FULL_BOX_ROOMS).get("problems")])
	for round_number in range(1, 4):
		_assert_true(not RoomContentScript.room(round_number).is_empty(), "round %d should have a room" % round_number)
	_assert_true(RoomContentScript.room(0).is_empty(), "there should be no room outside the rounds")
	_assert_true(RoomContentScript.room(4).is_empty(), "there should be no fourth room")


func test_round_one_comes_from_its_data() -> void:
	_assert_eq(RoomRulesScript.judge(["钟", "是", "出", "口"], "zh", RoomContentScript.room(1)).get("rule_id"), "clock_exit", "钟是出口 should be round one's exit rule")
	_assert_eq(RoomRulesScript.judge(["门", "是", "出", "口"], "zh", RoomContentScript.room(1)).get("tier"), "misread", "门是出口 should wait for the last round")
	_assert_eq(RoomContentScript.rule_text(2, "chair|exit", false, "ja"), "いすは でぐち", "a rule should have its authored wording")
	var room: Dictionary = RoomContentScript.room(1, FULL_BOX_ROOMS)
	_assert_true(not (room.get("rules", []) as Array).is_empty(), "round one should have rules")
	_assert_eq(RoomRulesScript.judge(["房", "间", "亮"], "zh", room).get("tier"), "rule", "房间亮 should be a rule of a room that offers it")
	_assert_eq(RoomRulesScript.judge(["门", "是", "出", "口"], "zh", room).get("rule_id"), "door_exit", "门是出口 should be an exit rule of a room that offers it")
	_assert_eq(RoomRulesScript.judge(["楼", "梯", "是", "出", "口"], "zh", room).get("rule_id"), "stairs_exit", "the floor's vocabulary should reach every room")
	_assert_eq(RoomRulesScript.judge(["ドア", "でぐち"], "ja", room).get("rule_id"), "door_exit", "an exit rule should already read in Japanese through the engine's words")
	_assert_eq(RoomRulesScript.judge(["door", "is", "exit"], "en", room).get("rule_id"), "door_exit", "an exit rule should already read in English through the engine's words")
	_assert_eq(RoomContentScript.rule_text(1, "room|lit", false, "zh", FULL_BOX_ROOMS), "房间亮", "a rule should have its authored wording")
	_assert_eq(RoomContentScript.rule_text(1, "room|lit", false, "en", FULL_BOX_ROOMS), "the room is lit", "a rule should have its English wording")
	_assert_eq(RoomContentScript.rule_text(1, "door|lit", false, "zh"), "", "an unknown rule should have no wording")


func test_every_round_one_word_can_be_picked_up() -> void:
	var words: Array = RoomContentScript.words(1, "zh")
	_assert_true(not words.is_empty(), "round one should list its Chinese words")
	var seeded: Array = []
	for post_id in PoolScript.get_post_ids():
		seeded.append_array(PoolScript.get_post_units(post_id, "zh"))
	for word in words:
		_assert_true(word in seeded, "%s should lie in some post" % word)
	_assert_eq(RoomContentScript.words(1, "zh", "res://tests/fixtures/floor_two_rooms.json"), PoolScript.get_unit_pool("zh"), "a room without its words should keep the whole pool")
	for round_number in range(2, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_true(RoomContentScript.words(round_number, "zh") != PoolScript.get_unit_pool("zh"), "round %d should drop its own words, not the whole pool" % round_number)
		for word in RoomContentScript.words(round_number, "zh"):
			_assert_true(word in seeded, "round %d's %s should lie in some post" % [round_number, word])


## #131: Japanese and English have their own words, wording and drop, like Chinese. A rule's wording names its subject
## with a word the player can post, so pollution garbles it in the notebook.
func test_every_rule_and_room_is_written_in_every_language() -> void:
	var seeded := {}
	for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
		seeded[locale_code] = []
		for post_id in PoolScript.get_post_ids():
			(seeded[locale_code] as Array).append_array(PoolScript.get_post_units(post_id, locale_code))
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var room: Dictionary = RoomContentScript.room(round_number)
		for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
			var words: Array = ((room.get("words", {}) as Dictionary).get(locale_code, []) as Array)
			_assert_true(not words.is_empty(), "round %d should list its %s words" % [round_number, locale_code])
			for word in RoomContentScript.words(round_number, locale_code):
				_assert_true(word in seeded[locale_code], "round %d's %s word %s should lie in some post" % [round_number, locale_code, word])
			for rule: Dictionary in room.get("rules", []):
				var text := str((rule.get("text", {}) as Dictionary).get(locale_code, ""))
				_assert_true(not text.is_empty(), "rule %s should have %s wording" % [rule["id"], locale_code])
				var named := RoomRulesScript.subject_word_units(str(rule["subject"]), locale_code, room).any(
					func(units: Array) -> bool: return text.contains("".join(units)))
				_assert_true(named, "rule %s's %s wording %s should name its subject" % [rule["id"], locale_code, text])


## Every rule a round offers is heard from its shortest sentence in every language, and a Japanese negation or an
## English "here" reads the way the wording says it.
func test_every_round_reads_its_rules_in_every_language() -> void:
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var room: Dictionary = RoomContentScript.room(round_number)
		for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
			for rule: Dictionary in room.get("rules", []):
				var units := WordDropScript.sentence_units(rule, locale_code, room)
				_assert_eq(RoomRulesScript.judge(units, locale_code, room).get("rule_id"), rule["id"], "round %d should hear %s in %s from %s" % [round_number, rule["id"], locale_code, units])
	var box: Dictionary = ContentJsonScript.load_dictionary_cached(RoomContentScript.ROOMS_PATH, "test_room_rules")
	var whole := {"rules": box["rule_box"], "vocabulary": box["vocabulary"]}
	for heard: Array in [
		["ja", ["へや", "あかるい"], "light_on"],
		["ja", ["こえ", "ない"], "voice_gone"],
		["ja", ["いえ", "ない"], "home_gone"],
		["ja", ["いす", "でぐち"], "chair_exit"],
		["ja", ["でんき", "でぐち"], "light_exit"],
		["en", ["the", "voice", "is", "not", "here"], "voice_gone"],
		["en", ["the", "name", "stays"], "name_stays"],
		["en", ["the", "TV", "is", "the", "exit"], "tv_exit"],
	]:
		_assert_eq(RoomRulesScript.judge(heard[1], heard[0], whole).get("rule_id"), heard[2], "%s should be heard as %s" % [str(heard[1]), heard[2]])
	_assert_eq(RoomRulesScript.judge(["こえ", "でぐち", "ない"], "ja", whole).get("tier"), "misread", "the voice is not the exit should not silence the voice")
	_assert_eq(RoomRulesScript.judge(["いえ", "かえる", "ない"], "ja", whole).get("tier"), "misread", "not returning home should not be the home's rule")
	_assert_eq(RoomRulesScript.judge(["テレビ", "ない", "でぐち"], "ja", whole).get("predicate"), "exit", "a negation before the exit should not take the predicate")


## A subject a red post used up is polluted in every language: its words garble and its rule is void, whichever
## language the player switches to. The skeleton words stay clean.
func test_pollution_follows_a_subject_across_languages() -> void:
	var room: Dictionary = RoomContentScript.room(1, FULL_BOX_ROOMS)
	var policy := PolicyScript.settings()
	var polluted := PolicyScript.pollute({}, ["テレビ", "でぐち"], "tv", "ja", room, policy)
	_assert_eq(PolicyScript.polluted_units(polluted, "ja", room, policy), ["テレビ"], "the Japanese post should pollute テレビ, not でぐち")
	_assert_eq(PolicyScript.polluted_units(polluted, "en", room, policy), ["TV"], "the same subject should be polluted in English")
	_assert_eq(PolicyScript.polluted_units(polluted, "zh", room, policy), ["电", "视"], "the same subject should be polluted in Chinese")
	for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
		var tv_exit: Dictionary = room["rules"].filter(func(rule: Dictionary) -> bool: return rule["id"] == "tv_exit")[0]
		var units := WordDropScript.sentence_units(tv_exit, locale_code, room)
		_assert_true(PolicyScript.sentence_voids(units, locale_code, room, polluted, policy), "the TV rule should be void in %s once used" % locale_code)
	var english := PolicyScript.pollute({}, ["the", "chair", "is", "the", "exit"], "chair", "en", room, policy)
	_assert_eq(PolicyScript.polluted_units(english, "en", room, policy), ["chair"], "an English post should pollute only its subject")
	_assert_eq(PolicyScript.polluted_units(english, "ja", room, policy), ["いす"], "the chair should be polluted in Japanese too")


func test_the_rule_escape_fixture_is_valid() -> void:
	var catalog: Dictionary = ContentJsonScript.load_dictionary_cached("res://tests/fixtures/rooms_rule_escape.json", "test_room_rules")
	_assert_eq(RoomContentScript.problems_in(catalog, 2), [] as Array[String], "the test rooms should follow the authored rooms' shape")


func test_a_room_can_carry_state_and_one_shot_events() -> void:
	var rooms := {"rule_box": [], "rooms": {"1": {
		"words": {"zh": [], "ja": [], "en": []},
		"rules": [],
		"escapes": [{"kind": "delivery"}],
		"state": {"brightness": 0.0, "hum": 0.8, "objects": {"exit_lamp": false}},
		"events": [{"id": "whisper", "trigger": "entry_sealed", "delay": 2.5, "duration": 8.0, "cue": "whisper_flicker"}],
	}}}
	_assert_eq(RoomContentScript.problems_in(rooms, 1), [] as Array[String], "a room with state and an event should be valid")
	var event: Dictionary = (rooms["rooms"]["1"]["events"] as Array)[0]
	var again := {"rule_box": [], "rooms": {"1": rooms["rooms"]["1"].duplicate(true)}}
	(again["rooms"]["1"]["events"] as Array).append(event.duplicate())
	_assert_true(not RoomContentScript.problems_in(again, 1).is_empty(), "a one-shot event's id should be unique in its room")
	var authored: Array = RoomContentScript.events(3)
	_assert_eq(authored.size(), 1, "the authored rounds should be able to hold an event")
	_assert_eq((authored[0] as Dictionary).get("trigger"), "left_sealed_door", "an event should say what starts it")


func test_validation_names_broken_rooms() -> void:
	_assert_true(not RoomContentScript.problems_in({}, 1).is_empty(), "no rooms should be a problem")
	var good := {"rule_box": [], "rooms": {"1": {"words": {"zh": [], "ja": [], "en": []}, "rules": [], "escapes": [{"kind": "delivery"}], "state": {"brightness": 1.0, "hum": 0.0, "objects": {}}, "events": []}}}
	_assert_eq(RoomContentScript.problems_in(good, 1), [] as Array[String], "a plain room should be valid")
	var seen := good.duplicate(true)
	seen["rooms"]["1"]["escapes"] = [{"kind": "xray", "object": "clock"}]
	_assert_true(_names(RoomContentScript.problems_in(seen, 1), "X-ray"), "an X-ray way out in a room where the X-ray does not work should be reported")
	seen["rooms"]["1"]["xray"] = true
	_assert_eq(RoomContentScript.problems_in(seen, 1), [] as Array[String], "a room with an X-ray way out should be valid")
	for breakage in [
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"].erase("state"),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["words"] = {"zh": []},
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["state"]["objects"] = {"piano": true},
		func(catalog: Dictionary) -> void: _offer(catalog, {"id": "x", "subject": "light", "text": {}, "state": {}}),
		func(catalog: Dictionary) -> void: _offer(catalog, {"id": "x", "subject": "light", "predicate": "lit", "text": {}, "state": {"objects": {"piano": true}}}),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"] = [{"id": "x"}],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["state"].erase("objects"),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"].erase("escapes"),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = ["delivery"],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [{"kind": "wish"}],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [{"kind": "rule"}],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [{"kind": "rule", "rule": "no_such_rule"}],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["xray"] = "yes",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [{"kind": "xray"}],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [{"kind": "xray", "object": "piano"}],
		func(catalog: Dictionary) -> void:
			_offer(catalog, {"id": "x", "subject": "light", "predicate": "lit", "text": {}, "state": {}})
			catalog["rooms"]["1"]["escapes"] = [{"kind": "rule", "rule": "x"}],
		func(catalog: Dictionary) -> void:
			_offer(catalog, {"id": "x", "subject": "light", "predicate": "lit", "object": "piano", "text": {}, "state": {}})
			catalog["rooms"]["1"]["escapes"] = [{"kind": "rule", "rule": "x"}],
		func(catalog: Dictionary) -> void:
			catalog["rooms"]["1"]["words"]["zh"] = ["灯"]
			_offer(catalog, {"id": "x", "subject": "light", "predicate": "lit", "text": {}, "state": {}}),
	]:
		var broken := good.duplicate(true)
		breakage.call(broken)
		_assert_true(not RoomContentScript.problems_in(broken, 1).is_empty(), "a broken room should be reported: %s" % [broken])


## A second floor's fake data: three rooms draw on one box, and a rule two rooms offer is the same rule in both.
func test_a_floor_shares_one_rule_box() -> void:
	var path := "res://tests/fixtures/floor_two_rooms.json"
	var catalog: Dictionary = ContentJsonScript.load_dictionary_cached(path, "test_room_rules")
	_assert_eq(RoomContentScript.problems_in(catalog, 3), [] as Array[String], "a floor other than the basement should validate")
	_assert_true(RoomContentScript.validate(path, 3).get("ok"), "a floor should validate with its own room count: %s" % [RoomContentScript.validate(path, 3).get("problems")])
	var first: Dictionary = RoomContentScript.room(1, path)
	var second: Dictionary = RoomContentScript.room(2, path)
	_assert_eq((first["rules"] as Array).map(func(rule: Dictionary) -> String: return rule["id"]), ["light_on", "door_opens"], "a room should offer its rules in its own order")
	_assert_eq(first["rules"][1], catalog["rule_box"][0], "a room's rule should be the box's rule")
	_assert_eq(second["rules"][0], first["rules"][1], "two rooms should share one rule")
	_assert_eq(RoomRulesScript.judge(["门", "可", "以", "打", "开"], "zh", second).get("rule_id"), "door_opens", "a shared rule should be judged in every room offering it")
	_assert_eq(RoomRulesScript.judge(["灯", "亮"], "zh", second).get("tier"), "misread", "a rule of the box the room does not offer should stay green")
	_assert_eq(RoomContentScript.rule_text(2, "place|exists", false, "zh", path), "地方存在", "a shared rule should keep its wording")
	_assert_eq(RoomContentScript.rule_text(3, "door|can_open", false, "zh", path), "", "a room should have no wording for a rule it does not offer")
	_assert_true(_escaped(second, {"place|exists": {"negated": false, "round": 2}}, 2, false), "a shared rule should open the room declaring it")
	_assert_eq(RoomRulesScript.world_state(first, {"door|can_open": {"negated": false, "round": 1}}, 1).get("objects"), {"exit_lamp": true}, "a shared rule should change the room")


func test_every_authored_round_draws_from_the_rule_box() -> void:
	var catalog: Dictionary = ContentJsonScript.load_dictionary_cached(RoomContentScript.ROOMS_PATH, "test_room_rules")
	var ids: Array = (catalog.get("rule_box", []) as Array).map(func(rule: Dictionary) -> Variant: return rule.get("id"))
	_assert_true(not ids.is_empty(), "the basement should have a rule box")
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		for listed: Variant in catalog["rooms"][str(round_number)]["rules"]:
			_assert_true(listed is String and listed in ids, "round %d should name a rule of the box, not %s" % [round_number, listed])
	var subjects: Array = (catalog["rule_box"] as Array).filter(func(rule: Dictionary) -> bool: return rule["predicate"] == "exit").map(func(rule: Dictionary) -> String: return rule["subject"])
	subjects.sort()
	_assert_eq(subjects, ["chair", "clock", "door", "light", "stairs", "table", "tv"], "the box should hold the seven exit subjects")


func test_validation_names_broken_rule_boxes() -> void:
	var good := {"rule_box": [{"id": "light_on", "subject": "light", "predicate": "lit", "object": "light", "text": {}, "state": {}}], "rooms": {"1": {"words": {"zh": [], "ja": [], "en": []}, "rules": ["light_on"], "escapes": [{"kind": "rule", "rule": "light_on"}], "state": {"brightness": 1.0, "hum": 0.0, "objects": {}}, "events": []}}}
	_assert_eq(RoomContentScript.problems_in(good, 1), [] as Array[String], "a room offering a rule of the box should be valid")
	var unknown := good.duplicate(true)
	(unknown["rooms"]["1"]["rules"] as Array).append("light_off")
	_assert_eq(RoomContentScript.problems_in(unknown, 1), ["round 1 offers a rule the rule box lacks: light_off"] as Array[String], "a room naming a rule the box lacks should be reported")
	for breakage in [
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["rules"] = ["light_off"],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["rules"] = ["light_on", "light_on"],
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["rules"] = [catalog["rule_box"][0].duplicate()],
		func(catalog: Dictionary) -> void: catalog.erase("rule_box"),
		func(catalog: Dictionary) -> void: (catalog["rule_box"] as Array).append(catalog["rule_box"][0].duplicate()),
		func(catalog: Dictionary) -> void: catalog["rule_box"].append_array([{"subject": "light", "predicate": "lit", "text": {}, "state": {}}, {"subject": "door", "predicate": "can_open", "text": {}, "state": {}}]),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["rules"] = [],
	]:
		var broken := good.duplicate(true)
		breakage.call(broken)
		_assert_true(not RoomContentScript.problems_in(broken, 1).is_empty(), "a broken rule box should be reported: %s" % [broken])


## The content check plays the worst case: each earlier round used one exit up and every other rule was posted.
func test_validation_holds_the_drop_guarantee() -> void:
	_assert_eq(RoomContentScript.problems_in(ContentJsonScript.load_dictionary_cached(RoomContentScript.ROOMS_PATH, "test_room_rules")), [] as Array[String], "the demo's floor should keep its rounds' guarantees")
	var authored: Dictionary = ContentJsonScript.load_dictionary_cached(FULL_BOX_ROOMS, "test_room_rules")
	_assert_eq(RoomContentScript.problems_in(authored), [] as Array[String], "the floor of the whole rule box should keep the guarantee")
	var policy: Dictionary = PolicyScript.settings()
	var few_exits := authored.duplicate(true)
	var last: Dictionary = few_exits["rooms"]["3"]
	last["rules"] = (last["rules"] as Array).slice(0, 6)
	last["escapes"] = (last["escapes"] as Array).filter(func(escape: Dictionary) -> bool: return escape["kind"] != "rule" or escape["rule"] in last["rules"])
	_assert_true(_names(RoomContentScript.problems_in(few_exits), "round 3 can drop only"), "a last round with four exit rules cannot keep three after two rounds")
	last["guaranteed_exit_rules"] = 1
	_assert_true(not _names(RoomContentScript.problems_in(few_exits), "round 3 can drop only"), "a room that asks for fewer should be held to its own number: %s" % [RoomContentScript.problems_in(few_exits)])
	last.erase("guaranteed_exit_rules")
	var shared := authored.duplicate(true)
	(shared["rule_box"] as Array).append({"id": "lamp_lit", "subject": "light", "predicate": "lit", "text": {"zh": "灯亮"}, "state": {}})
	(shared["rooms"]["1"]["rules"] as Array).append("lamp_lit")
	(shared["rooms"]["1"]["words"]["zh"] as Array).append("灯")
	(shared["rooms"]["1"]["words"]["ja"] as Array).append_array(["でんき", "つく"])
	(shared["rooms"]["1"]["words"]["en"] as Array).append("light")
	_assert_true(_names(RoomContentScript.problems_in(shared), "the subject light belongs to an exit rule and to another rule"), "another rule on an exit subject should be reported")
	var lasting := policy.merged({"pollute_after_exit_opens": true}, true)
	_assert_true(_names(RoomContentScript.problems_in(authored, ChapterOneProgressScript.BASEMENT_ROUND_COUNT, lasting), "can drop only"), "pollution after the exit opens should break the guarantee")
	var bare_skeleton := policy.duplicate(true)
	bare_skeleton["skeleton_words"]["zh"] = ["出口", "是", "不", "可以"]
	var five_each := authored.duplicate(true)
	five_each["guaranteed_exit_rules"] = 5
	_assert_eq(RoomContentScript.problems_in(five_each), [] as Array[String], "seven exit rules should leave five clean after two rounds")
	_assert_true(_names(RoomContentScript.problems_in(five_each, ChapterOneProgressScript.BASEMENT_ROUND_COUNT, bare_skeleton), "can drop only"), "桌子 and 椅子 sharing a polluted 子 should break the guarantee")
	var unasked := few_exits.duplicate(true)
	unasked.erase("guaranteed_exit_rules")
	for listed: Dictionary in (unasked["rooms"] as Dictionary).values():
		for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
			listed["words"][locale_code] = []
	_assert_eq(RoomContentScript.problems_in(unasked), [] as Array[String], "a floor that asks for no guarantee should not be held to one")


func _names(problems: Array[String], part: String) -> bool:
	return problems.any(func(problem: String) -> bool: return part in problem)


## Puts a rule in the box and has room one offer it.
## Whether any of the room's escapes holds: some object is the way out.
func _escaped(room: Dictionary, rules: Dictionary, round_number: int, talked_with_post: bool) -> bool:
	return not RoomRulesScript.open_exits(room, rules, round_number, talked_with_post).is_empty()


## #114: an event the switch ends lays its `during` state over the room while it goes on and its `after` state once
## it is over; a timed event counts as over once it started, since the state keeps no clock. Rules in force go on top.
func test_a_rooms_events_lay_their_state_over_it() -> void:
	var room := ROOM.duplicate(true)
	room["events"] = [
		{"id": "blackout", "trigger": "entry_sealed", "cue": "blackout", "switch_ends": true, "during": {"lights": false, "hum": 0.0}, "after": {"brightness": 0.85, "objects": {"scattered_chairs": true}}},
		{"id": "whisper", "trigger": "entry_sealed", "duration": 8.0, "cue": "whisper_flicker", "switch_ends": true, "after": {"hum": 0.1}},
	]
	var calm: Dictionary = RoomRulesScript.world_state(room, {}, 1)
	_assert_eq(calm.get("lights", true), true, "before its events start the room should keep its lights")
	var dark: Dictionary = RoomRulesScript.world_state(room, {}, 1, ["blackout"])
	_assert_eq(dark.get("lights"), false, "an event going on until the switch should lay its state over the room")
	_assert_eq(dark.get("hum"), 0.0, "the outage should silence the hum")
	_assert_eq((dark.get("objects") as Dictionary).get("scattered_chairs", false), false, "the chairs should stay put during the outage")
	var restored: Dictionary = RoomRulesScript.world_state(room, {}, 1, ["blackout"], ["blackout"])
	_assert_eq(restored.get("lights", true), true, "the switch should bring the lights back")
	_assert_eq(restored.get("brightness"), 0.85, "the room should keep what the event left behind")
	_assert_eq((restored.get("objects") as Dictionary).get("scattered_chairs"), true, "the chairs should scatter once the lights are back")
	var whispered: Dictionary = RoomRulesScript.world_state(room, {}, 1, ["whisper"])
	_assert_eq(whispered.get("hum"), 0.1, "a timed event should count as over once it started")
	var lit: Dictionary = RoomRulesScript.world_state(room, {"light|lit": {"negated": false, "round": 1}}, 1, ["blackout"], ["blackout"])
	_assert_eq(lit.get("brightness"), 1.6, "a rule in force should go over what an event left")


func test_validation_names_broken_events() -> void:
	var good := {"rule_box": [], "rooms": {"1": {"words": {"zh": [], "ja": [], "en": []}, "rules": [], "escapes": [{"kind": "delivery"}], "state": {"brightness": 1.0, "hum": 0.0, "lights": true, "objects": {"wall_clock": true}}, "events": [
		{"id": "blackout", "trigger": "entry_sealed", "delay": 1.0, "cue": "blackout", "switch_ends": true, "during": {"lights": false}, "after": {"objects": {"scattered_chairs": true}}},
		{"id": "red", "trigger": "room_center", "duration": 8.0, "cue": "red_screens"},
		{"id": "bang", "trigger": "left_sealed_door", "duration": 3.0, "cue": "door_bang"},
	]}}}
	_assert_eq(RoomContentScript.problems_in(good, 1), [] as Array[String], "a room with well-formed events should be valid")
	for breakage in [
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1]["trigger"] = "midnight",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1]["cue"] = "fireworks",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1].erase("cue"),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1].erase("duration"),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1]["duration"] = -1.0,
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1]["delay"] = "soon",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][2].erase("duration"),
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][2]["cue"] = "whisper_flicker_door",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][1]["during"] = {"lights": false},
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][0]["after"] = {"objects": {"piano": true}},
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][0]["during"] = {"lights": "off"},
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][0]["during"] = {"colour": 1.0},
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["state"]["lights"] = 1,
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][0]["switch_ends"] = "true",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["events"][0]["duration"] = 5.0,
		func(catalog: Dictionary) -> void:
			catalog["rooms"]["1"]["events"][1].erase("duration")
			catalog["rooms"]["1"]["events"][1]["switch_ends"] = true,
	]:
		var broken := good.duplicate(true)
		breakage.call(broken)
		_assert_true(not RoomContentScript.problems_in(broken, 1).is_empty(), "a broken event should be reported: %s" % [broken["rooms"]["1"]])


## #114's table, read from the authored rooms: a clock in round one, the half clock with the red screens in round two,
## and the wall of clocks in the last round. The whisper and the outage went with the rounds the planner cut (2026-12-16,
## 2026-12-17); rooms that have them keep them.
func test_each_round_plays_its_anomaly_from_its_data() -> void:
	var objects := func(round_number: int, started: Array = [], ended: Array = []) -> Dictionary:
		return RoomRulesScript.world_state(RoomContentScript.room(round_number), {}, round_number, started, ended).get("objects", {})
	_assert_eq(objects.call(1).get("wall_clock"), true, "round one should have one wall clock")
	# The planner restored the old tutorial on 2026-11-16: round one's only event is the CRT focus cinematic.
	_assert_eq(RoomContentScript.events(1).map(func(event: Dictionary) -> String: return str(event["cue"])), ["crt_focus"], "round one should play only the CRT focus cinematic")
	_assert_eq(objects.call(2).get("half_clock"), true, "round two should have the half clock")
	var red: Dictionary = _event(2, "red_screens")
	_assert_eq([red.get("trigger"), red.get("duration"), red.get("switch_ends", false)], ["room_center", 8.0, false], "round two's screens should go black and red for 8 s from the room's middle, past the switch")
	_assert_eq(objects.call(2).get("sunken_crts"), true, "round two should have its sunken screens")
	_assert_eq(objects.call(3).get("scattered_chairs", false), false, "the last round's chairs should stand normally again")
	_assert_eq(objects.call(3).get("clock_wall"), true, "the last round should have the wall of clocks")
	_assert_eq(objects.call(3).get("wall_clock", false), false, "the last round's clocks should replace the single clock")
	var bang: Dictionary = _event(3, "door_bang")
	_assert_eq([bang.get("trigger"), bang.get("cue"), bang.get("duration"), bang.get("switch_ends", false)], ["left_sealed_door", "door_bang", 3.0, false], "the last round's sealed door should bang once for 3 s after the player walks away from it, past the switch")
	_assert_true(RoomContentScript.validate().get("ok", false), "the authored rooms with the door's bang should be valid: %s" % [RoomContentScript.validate().get("problems")])
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		_assert_true(RoomContentScript.events(round_number).all(func(event: Dictionary) -> bool: return event["cue"] not in ["whisper_flicker", "blackout"]), "round %d should neither whisper nor go dark" % round_number)
	var whisper: Dictionary = RoomContentScript.events(3, FULL_BOX_ROOMS)[0]
	_assert_eq([whisper.get("trigger"), whisper.get("delay"), whisper.get("duration"), whisper.get("switch_ends")], ["entry_sealed", 2.5, 8.0, true], "a room with the whisper should whisper 2.5 s after the entry shuts, for 8 s, until the switch")
	var outage: Dictionary = RoomContentScript.room(2, FULL_BOX_ROOMS)
	var blackout: Dictionary = (outage["events"] as Array)[0]
	_assert_true(str(blackout.get("cue")) == "blackout" and not blackout.has("duration") and bool(blackout.get("switch_ends")), "a room with the outage should keep it until the switch")
	_assert_eq(RoomRulesScript.world_state(outage, {}, 2, ["blackout"]).get("lights"), false, "that room should go dark once the outage starts")
	_assert_eq((RoomRulesScript.world_state(outage, {}, 2, ["blackout"]).get("objects") as Dictionary).get("scattered_chairs", false), false, "its chairs should stand normally in the dark")
	_assert_eq((RoomRulesScript.world_state(outage, {}, 2, ["blackout"], ["blackout"]).get("objects") as Dictionary).get("scattered_chairs"), true, "they should scatter once the switch brings the light back")


## The demo has no NPC (planner, 2026-11-16), so no round has the `gift` #130 gave round four's NPC to hand over.
func test_no_round_gives_a_hidden_item() -> void:
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var room: Dictionary = RoomContentScript.room(round_number)
		_assert_true(not room.has("gift"), "round %d should name no gift" % round_number)
		_assert_eq(RoomRulesScript.gift(room), "", "round %d's gift" % round_number)


## #145 Q1, Q2: all three items are content with the planner's settled lines; the second is spelled Logos.
func test_the_three_hidden_items_are_settled_content() -> void:
	_assert_eq(HiddenItemsScript.validate(), [] as Array[String], "the authored hidden items should be valid")
	var settled := {
		"enoch": ["以诺", "Enoch", "一本绿色的书，封面没有字。"],
		"logos": ["逻各斯", "Logos", "一篇蓝色的帖子，没有作者。"],
		"diagnosis": ["精神类疾病诊断书", "Psychiatric Diagnosis", "一张揉皱的纸，来自一个精神病院。"],
	}
	for item_id: String in settled:
		_assert_true(HiddenItemsScript.is_known(item_id), "%s should be a hidden item" % item_id)
		_assert_true(not HiddenItemsScript.is_provisional(item_id), "%s's wording is settled (#145 Q2)" % item_id)
		_assert_eq(HiddenItemsScript.item_name(item_id, "zh"), settled[item_id][0], "%s's Chinese name" % item_id)
		_assert_eq(HiddenItemsScript.item_name(item_id, "en"), settled[item_id][1], "%s's English name" % item_id)
		_assert_eq(HiddenItemsScript.description(item_id, "zh"), settled[item_id][2], "%s's settled line" % item_id)
		for locale_code: String in RoomContentScript.SUPPORTED_LOCALES:
			_assert_true(not HiddenItemsScript.item_name(item_id, locale_code).is_empty(), "%s should have a %s name" % [item_id, locale_code])
			_assert_true(not HiddenItemsScript.description(item_id, locale_code).is_empty(), "%s should have a %s line" % [item_id, locale_code])
	_assert_eq(HiddenItemsScript.item_name("nothing", "zh"), "", "an unknown item has no name")


## A gift is a known hidden item, given by a room's NPC: only a room that stands one (`delivery`) can name it.
func test_validation_names_broken_gifts() -> void:
	var good := {"rule_box": [], "rooms": {"1": {"words": {"zh": [], "ja": [], "en": []}, "rules": [], "escapes": [{"kind": "delivery"}], "gift": "enoch", "state": {"brightness": 1.0, "hum": 0.0, "objects": {}}, "events": []}}}
	_assert_eq(RoomContentScript.problems_in(good, 1), [] as Array[String], "a room whose NPC gives Enoch should be valid")
	for breakage in [
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["gift"] = "piano",
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["gift"] = 3,
		func(catalog: Dictionary) -> void: catalog["rooms"]["1"]["escapes"] = [{"kind": "xray", "object": "clock"}],
	]:
		var broken := good.duplicate(true)
		breakage.call(broken)
		_assert_true(not RoomContentScript.problems_in(broken, 1).is_empty(), "a broken gift should be reported: %s" % [broken["rooms"]["1"]])


func test_validation_names_broken_hidden_items() -> void:
	var good := {"items": {"x": {"provisional": true, "name": {"zh": "甲", "ja": "甲", "en": "A"}, "description": {"zh": "乙", "ja": "乙", "en": "B"}}}}
	_assert_eq(HiddenItemsScript.problems_in(good), [] as Array[String], "a whole item should be valid")
	_assert_true(not HiddenItemsScript.problems_in({}).is_empty(), "no items should be a problem")
	for breakage in [
		func(catalog: Dictionary) -> void: catalog["items"]["x"]["name"].erase("ja"),
		func(catalog: Dictionary) -> void: catalog["items"]["x"]["description"]["en"] = "",
		func(catalog: Dictionary) -> void: catalog["items"]["x"].erase("description"),
		func(catalog: Dictionary) -> void: catalog["items"]["x"]["provisional"] = "yes",
		func(catalog: Dictionary) -> void: catalog["items"]["x"] = "a book",
	]:
		var broken := good.duplicate(true)
		breakage.call(broken)
		_assert_true(not HiddenItemsScript.problems_in(broken).is_empty(), "a broken item should be reported: %s" % [broken])


func _event(round_number: int, event_id: String) -> Dictionary:
	for event: Dictionary in RoomContentScript.events(round_number):
		if event.get("id") == event_id:
			return event
	_failures.append("round %d should have the event %s" % [round_number, event_id])
	return {}


func _offer(catalog: Dictionary, rule: Dictionary) -> void:
	(catalog["rule_box"] as Array).append(rule)
	(catalog["rooms"]["1"]["rules"] as Array).append(rule["id"])


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if str(actual) != str(expected):
		_failures.append("%s (got %s, expected %s)" % [message, actual, expected])
