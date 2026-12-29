extends SceneTree
## Round one's locked CRT lesson (the old tutorial, planner 2026-11-16): its words are the shortest natural sentence of
## the clock exit rule in each language (planner, 2026-12-16), with the copula only where the round drops it; posting
## exactly them in round one is a red post that makes the clock the exit. The step is read from the models, the lesson
## refuses what would break its step, and once the round's exit is open only the way off the screen is shown, to a
## player who posted there.

const BreathingScript = preload("res://scripts/ui/breathing_text_effect.gd")
const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const LessonScript = preload("res://scripts/game/crt_lesson.gd")
const NarrativeCatalogScript = preload("res://scripts/game/narrative_session_catalog.gd")
const PickupCharPoolScript = preload("res://scripts/narrative/pickup_char_pool.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const RoomContentScript = preload("res://scripts/game/room_content.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")

const EXPECTED := {"zh": ["钟", "是", "出", "口"], "en": ["clock", "is", "exit"], "ja": ["とけい", "でぐち"]}

var _failures: Array[String] = []


func _init() -> void:
	test_the_lesson_words_are_the_clock_exit_sentence_in_each_language()
	test_posting_exactly_the_lesson_words_makes_the_clock_the_exit_in_each_language()
	test_every_lesson_word_lies_in_a_post_of_round_one()
	test_the_step_follows_the_models()
	test_the_words_are_spread_over_more_than_one_post_in_chinese()
	test_an_open_exit_ends_the_lesson()
	test_a_post_made_here_leaves_the_way_off_the_screen()
	test_only_round_one_has_a_lesson()
	test_the_lesson_refuses_what_would_break_its_step()
	test_the_captions_are_the_old_ones_in_every_language()
	test_the_open_post_lights_only_the_missing_words()
	test_the_lit_words_breathe()
	test_a_word_the_sentence_cannot_keep_is_found()
	if _failures.is_empty():
		print("crt lesson tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func test_the_lesson_words_are_the_clock_exit_sentence_in_each_language() -> void:
	for locale: String in EXPECTED:
		_assert_eq(LessonScript.teaching_units(RoomContentScript.room(1), locale), EXPECTED[locale], "the %s lesson words" % locale)


func test_posting_exactly_the_lesson_words_makes_the_clock_the_exit_in_each_language() -> void:
	for locale: String in EXPECTED:
		var game := _round_one()
		var units := LessonScript.teaching_units(RoomContentScript.room(1), locale)
		for unit: String in units:
			var post_id := _post_offering(unit, locale)
			_assert_true(bool(game.pick_social_char(post_id, unit, locale).get("picked", false)), "%s: %s should be picked up from %s" % [locale, unit, post_id])
			_assert_true(game.free_sentence_place(unit, locale), "%s: %s should be placed" % [locale, unit])
		var posted: Dictionary = game.submit_free_sentence(locale)
		_assert_eq(str(posted.get("tier", "")), "rule", "%s: the lesson sentence should be a red post" % locale)
		_assert_eq(game.basement_exits(), ["clock"], "%s: the lesson sentence should make the clock the exit" % locale)


func test_every_lesson_word_lies_in_a_post_of_round_one() -> void:
	for locale: String in EXPECTED:
		var pool := RoomContentScript.words(1, locale)
		for unit: String in LessonScript.teaching_units(RoomContentScript.room(1), locale):
			_assert_true(unit in pool, "%s: round one should drop %s" % [locale, unit])
			_assert_true(not _post_offering(unit, locale).is_empty(), "%s: some post should offer %s" % [locale, unit])


func test_the_step_follows_the_models() -> void:
	var progress := _progress()
	var teaching: Array = EXPECTED["zh"]
	_assert_eq(LessonScript.step(progress, teaching, [], [], [], false), LessonScript.STEP_POST, "nothing held and no post open should ask for a post")
	_assert_eq(LessonScript.step(progress, teaching, [], [], ["钟"], false), LessonScript.STEP_COLLECT, "an open post with a missing word should ask to pick it")
	_assert_eq(LessonScript.step(progress, teaching, ["钟"], [], [], false), LessonScript.STEP_POST, "a word still missing elsewhere should ask for the next post")
	_assert_eq(LessonScript.step(progress, teaching, teaching, [], [], false), LessonScript.STEP_NOTEBOOK, "every word held should ask for the notebook")
	_assert_eq(LessonScript.step(progress, teaching, teaching, [], [], true), LessonScript.STEP_COMPOSE, "the notebook showing should ask for the sentence")
	_assert_eq(LessonScript.step(progress, teaching, teaching, ["钟", "出"], [], true), LessonScript.STEP_COMPOSE, "a partial sentence should still ask for the sentence")
	_assert_eq(LessonScript.step(progress, teaching, teaching, ["口", "钟", "出", "是"], [], true), LessonScript.STEP_PUBLISH, "the lesson words in any order should ask to post")
	_assert_eq(LessonScript.step(progress, teaching, teaching, ["钟", "是", "出", "口"], [], false), LessonScript.STEP_NOTEBOOK, "leaving the notebook should ask for it again")
	_assert_eq(LessonScript.step(progress, teaching, teaching + ["房"], ["钟", "是", "出", "口"], [], true), LessonScript.STEP_PUBLISH, "other held words should not matter")


## A word placed on the phone before the lesson must not leave the compose step stuck: the lesson names it to take out.
func test_a_word_the_sentence_cannot_keep_is_found() -> void:
	var teaching: Array = EXPECTED["zh"]
	_assert_eq(LessonScript.stray_index(teaching, []), -1, "an empty sentence has nothing to take out")
	_assert_eq(LessonScript.stray_index(teaching, ["钟", "是"]), -1, "lesson words belong in the sentence")
	_assert_eq(LessonScript.stray_index(teaching, ["我", "钟"]), 0, "a word that is not the lesson's should be taken out")
	_assert_eq(LessonScript.stray_index(teaching, ["钟", "是", "钟"]), 2, "a second copy of a lesson word should be taken out")
	_assert_true(not LessonScript.is_exact(teaching, ["钟", "钟", "出", "口"]), "a repeated word is not the lesson's sentence")
	_assert_eq(LessonScript.step(_progress(), teaching, teaching, ["我"], [], true), LessonScript.STEP_COMPOSE, "a stray word should keep the compose step")


func test_the_words_are_spread_over_more_than_one_post_in_chinese() -> void:
	var teaching := LessonScript.teaching_units(RoomContentScript.room(1), "zh")
	var first_post := _post_offering(str(teaching[0]), "zh")
	var offered := LessonScript.offered_by(first_post, teaching, "zh")
	_assert_true(not offered.is_empty() and offered.size() < teaching.size(), "one post should not offer every Chinese lesson word: %s" % [offered])


func test_an_open_exit_ends_the_lesson() -> void:
	var opened := ProgressScript.deliver(_progress(), ["clock"])
	_assert_eq(LessonScript.step(opened, EXPECTED["zh"], [], [], [], false), "", "an open exit should end the lesson")
	var other_exit := ProgressScript.deliver(_progress(), ["tv"])
	_assert_eq(LessonScript.step(other_exit, EXPECTED["zh"], [], [], [], false), "", "an exit opened another way (on the phone) should end it too")


## The post made, the lesson has one thing left to show a player still at the screen: the way off it (planner,
## 2026-12-16). Nothing else can be used meanwhile.
func test_a_post_made_here_leaves_the_way_off_the_screen() -> void:
	var opened := ProgressScript.deliver(_progress(), ["clock"])
	_assert_eq(LessonScript.step(opened, EXPECTED["zh"], EXPECTED["zh"], [], [], true, true), LessonScript.STEP_EXIT, "a post made on this screen should show the way off it")
	_assert_eq(LessonScript.step(_progress(), EXPECTED["zh"], [], [], [], false, true), LessonScript.STEP_POST, "with no exit open there is nothing to leave for")
	var second := Harness.new_state()
	second.jump_to_basement_round(2)
	_assert_eq(LessonScript.step(ProgressScript.deliver(second.chapter_one_progress, ["chair"]), EXPECTED["zh"], [], [], [], true, true), "", "round two should show nothing of the kind")
	for intent: String in [UiIntentsScript.SOCIAL_CARD_CLICKED, UiIntentsScript.SOCIAL_PICKUP_UNIT_CLICKED, UiIntentsScript.TERMINAL_APP_SELECTED, UiIntentsScript.NOTEBOOK_COMPOSER_BANK_TAPPED, UiIntentsScript.NOTEBOOK_CRAFT_REQUESTED, UiIntentsScript.SOCIAL_LIKE_PRESSED]:
		_assert_true(not LessonScript.allows(LessonScript.STEP_EXIT, intent, {UiIntentsScript.KEY_POST_INDEX: 2, UiIntentsScript.KEY_META: "钟", UiIntentsScript.KEY_UNIT: "钟", UiIntentsScript.KEY_APP_ID: "social"}, {"teaching": EXPECTED["zh"], "missing": [], "offering_posts": [2]}), "only the exit should be usable: %s" % intent)


func test_only_round_one_has_a_lesson() -> void:
	var game := Harness.new_state()
	_assert_true(game.jump_to_basement_round(2), "setup should reach round two")
	_assert_eq(LessonScript.step(game.chapter_one_progress, EXPECTED["zh"], [], [], [], false), "", "round two should have no lesson")
	_assert_eq(LessonScript.step(ProgressScript.tower(), EXPECTED["zh"], [], [], [], false), "", "the tower should have no lesson")
	_assert_eq(LessonScript.step(_progress(), [], [], [], [], false), "", "a room without the clock rule should have no lesson")


func test_the_lesson_refuses_what_would_break_its_step() -> void:
	var context := {"teaching": EXPECTED["zh"], "missing": ["是", "出"], "open_post_id": "floor_13", "offering_posts": [2]}
	_assert_true(LessonScript.allows(LessonScript.STEP_POST, UiIntentsScript.SOCIAL_CARD_CLICKED, {UiIntentsScript.KEY_POST_INDEX: 2}, context), "the lit post should open")
	_assert_true(not LessonScript.allows(LessonScript.STEP_POST, UiIntentsScript.SOCIAL_CARD_CLICKED, {UiIntentsScript.KEY_POST_INDEX: 0}, context), "another post should not open")
	_assert_true(not LessonScript.allows(LessonScript.STEP_COLLECT, UiIntentsScript.SOCIAL_CARD_CLICKED, {UiIntentsScript.KEY_POST_INDEX: 2}, context), "no post should open while collecting")
	_assert_true(LessonScript.allows(LessonScript.STEP_COLLECT, UiIntentsScript.SOCIAL_PICKUP_UNIT_CLICKED, {UiIntentsScript.KEY_META: "是", UiIntentsScript.KEY_POST_ID: "floor_13"}, context), "a missing lesson word should be picked")
	_assert_true(not LessonScript.allows(LessonScript.STEP_COLLECT, UiIntentsScript.SOCIAL_PICKUP_UNIT_CLICKED, {UiIntentsScript.KEY_META: "房", UiIntentsScript.KEY_POST_ID: "floor_13"}, context), "another word should not be picked")
	_assert_true(not LessonScript.allows(LessonScript.STEP_COLLECT, UiIntentsScript.SOCIAL_LIKE_PRESSED, {UiIntentsScript.KEY_POST_ID: "floor_13"}, context), "a like should be refused")
	_assert_true(not LessonScript.allows(LessonScript.STEP_COLLECT, UiIntentsScript.TERMINAL_APP_SELECTED, {UiIntentsScript.KEY_APP_ID: "notebook"}, context), "the notebook tab should wait until every word is held")
	_assert_true(LessonScript.allows(LessonScript.STEP_NOTEBOOK, UiIntentsScript.TERMINAL_APP_SELECTED, {UiIntentsScript.KEY_APP_ID: "notebook"}, context), "the notebook tab should open the notebook")
	_assert_true(LessonScript.allows(LessonScript.STEP_COMPOSE, UiIntentsScript.NOTEBOOK_COMPOSER_BANK_TAPPED, {UiIntentsScript.KEY_UNIT: "钟"}, context), "a lesson word should be placed")
	_assert_true(not LessonScript.allows(LessonScript.STEP_COMPOSE, UiIntentsScript.NOTEBOOK_COMPOSER_BANK_TAPPED, {UiIntentsScript.KEY_UNIT: "房"}, context), "another word should not be placed")
	_assert_true(not LessonScript.allows(LessonScript.STEP_COMPOSE, UiIntentsScript.NOTEBOOK_CRAFT_REQUESTED, {}, context), "an unfinished sentence should not be posted")
	_assert_true(LessonScript.allows(LessonScript.STEP_PUBLISH, UiIntentsScript.NOTEBOOK_CRAFT_REQUESTED, {}, context), "the lesson sentence should be posted")
	for current_step: String in LessonScript.STEPS:
		_assert_true(LessonScript.allows(current_step, UiIntentsScript.TERMINAL_EXIT_REQUESTED, {}, context), "leaving the screen should always work (%s)" % current_step)
	_assert_true(LessonScript.allows("", UiIntentsScript.SOCIAL_LIKE_PRESSED, {}, context), "without a lesson nothing is refused")


## The old captions (report 1.2 B), with the adaptations the planner reviews: `collect` names no count, `notebook` is
## the old guide line, `compose` points at this notebook's tray and sentence bar and says tap, not drag.
func test_the_captions_are_the_old_ones_in_every_language() -> void:
	_assert_eq(LessonScript.caption(LessonScript.STEP_POST, "zh", EXPECTED["zh"]), "先打开这一条\n亮着的帖子。", "the post caption")
	_assert_eq(LessonScript.caption(LessonScript.STEP_COLLECT, "zh", EXPECTED["zh"]), "点亮的字：\n钟 / 是 / 出 / 口。\n把它们拾进笔记本。", "the collect caption names the words")
	_assert_eq(LessonScript.caption(LessonScript.STEP_PUBLISH, "en", EXPECTED["en"]), "Click\nPublish", "the publish caption")
	_assert_eq(LessonScript.caption(LessonScript.STEP_COMPOSE, "ja", EXPECTED["ja"]), "下のトレイの\nとけい / でぐち を\nタップして上の文へ。", "the compose caption in Japanese")
	for current_step: String in LessonScript.STEPS:
		for locale: String in EXPECTED:
			_assert_true(not NarrativeCatalogScript.crt_lesson_caption(current_step, locale).is_empty(), "the %s caption in %s" % [current_step, locale])
	_assert_true(bool(NarrativeCatalogScript.validate().get("ok", false)), "the catalog should be valid: %s" % [NarrativeCatalogScript.validate().get("problems")])


func test_the_open_post_lights_only_the_missing_words() -> void:
	var bbcode := LessonScript.lesson_bbcode("钟停了。没人出来。", "zh", ["出"], ["钟"], EXPECTED["zh"])
	_assert_true("[url=出]" in bbcode, "a missing lesson word should be a link: %s" % bbcode)
	_assert_true("[url=钟]" not in bbcode and "#84917c]钟" in bbcode, "a held lesson word should be dimmed and inert: %s" % bbcode)
	_assert_true("[url=没]" not in bbcode and "#72796c" in bbcode, "other words should be greyed and inert: %s" % bbcode)
	var english := LessonScript.lesson_bbcode("The clock is slow.", "en", ["clock"], [], EXPECTED["en"])
	_assert_true("[url=clock]" in english and "[url=is]" not in english, "English should light whole words only: %s" % english)
	_assert_eq(bbcode.count("[breathe]"), 1, "only the word to pick should breathe: %s" % bbcode)
	_assert_true("[breathe][u]出[/u][/breathe]" in bbcode, "the word to pick should breathe: %s" % bbcode)
	_assert_eq(_spoken(bbcode), "钟停了。没人 出 来。", "a lit word should have room to breathe on either side")
	_assert_eq(_spoken(LessonScript.lesson_bbcode("出口在这里。", "zh", ["出", "口"], [], EXPECTED["zh"])), " 出 口 在这里。", "lit words side by side should share the space between them")
	_assert_eq(_spoken(english), "The clock is slow.", "a word with spaces round it needs no more")


## The lit words grow and shrink a little, over and over, until they are clicked (planner, 2026-12-16).
func test_the_lit_words_breathe() -> void:
	_assert_eq(BreathingScript.new().bbcode, LessonScript.LIT_TAG, "the effect should answer to the lesson's tag")
	var smallest := INF
	var largest := 0.0
	for step in 100:
		var size: float = BreathingScript.scale_at(step * BreathingScript.SECONDS / 100.0)
		smallest = minf(smallest, size)
		largest = maxf(largest, size)
	_assert_eq(BreathingScript.scale_at(0.0), 1.0, "a word should begin at its own size")
	_assert_true(smallest >= 1.0 and largest > 1.1 and largest < 1.35, "a word should grow a little and no more: %s to %s" % [smallest, largest])
	_assert_true(is_equal_approx(BreathingScript.scale_at(0.4), BreathingScript.scale_at(0.4 + BreathingScript.SECONDS * 5.0)), "it should go on breathing")


## The text without its tags.
func _spoken(bbcode: String) -> String:
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(bbcode, "", true)


func _round_one() -> MemeGameState:
	var game := Harness.new_state()
	_assert_true(game.jump_to_basement_round(1), "setup should reach round one")
	return game


func _progress() -> Dictionary:
	return _round_one().chapter_one_progress


func _post_offering(unit: String, locale: String) -> String:
	for post_id in PickupCharPoolScript.get_post_ids():
		if PickupCharPoolScript.is_unit_seeded_in_post(str(post_id), unit, locale):
			return str(post_id)
	return ""


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, expected, actual])
