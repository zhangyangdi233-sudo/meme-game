extends SceneTree
## The X-ray's lesson on floor two: it begins at the first place that needs the X-ray, no step goes by before the player
## has done it, a slip is caught and costs nothing, and whoever has been taught, or skipped it, or has a save that says
## so, never sees it again. Nothing else is said while it is on the screen.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Lesson = preload("res://scripts/world/floor_two/floor_two_lesson.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Hud = preload("res://scripts/ui/floor_two_hud.gd")
const Words = preload("res://scripts/ui/floor_two_words.gd")
const Walker = preload("res://tests/harness/floor_two_walker.gd")

const STEP := 1.0 / 60.0
const AHEAD := Vector2(0.0, 1.0)
const LONG := 20.0
## Before the first corridor that is wrong, where one stops who is told to.
const BEFORE_IT := Vector2(9.9, 2.55)

var _failures: Array[String] = []
var _plan := Plan.new()


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	TranslationServer.set_locale("zh")
	_test_every_step_waits_until_it_is_done()
	_test_a_slip_is_caught()
	_test_a_frame_left_alone_still_ends_well()
	_test_whoever_does_it_unasked_is_not_held_up()
	_test_it_is_taught_wherever_one_begins()
	_test_whoever_has_been_taught_is_left_alone()
	_test_whoever_walked_in_is_not_told_how()
	_test_it_can_be_skipped()
	_test_a_room_walked_out_of_teaches_nothing()
	_test_everything_it_says_has_words()
	_test_it_is_said_in_every_language()
	await _test_it_is_shown()
	await _test_it_lets_him_finish()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two lesson tests passed")
	quit(0 if _failures.is_empty() else 1)


## From the lobby to the corridor and into it, dawdling at every step.
func _test_every_step_waits_until_it_is_done() -> void:
	var rules := Rules.new(_plan)
	var learnt: Array[String] = []
	var heard: Array[StringName] = []
	rules.learned.connect(func(what: String) -> void: learnt.append(what))
	rules.sounded.connect(func(what: StringName, _how: float) -> void:
		if what in [&"step", &"taught"]:
			heard.append(what))
	rules.begin()
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, 9.0)
	_assert(rules.in_lobby and rules.lesson.place.is_empty() and not rules.lesson.shown, "nothing should be taught behind a shut door")
	# Stop and look. Walking on is not stopping, however long it takes.
	_walk_to(rules, Vector2(9.6, 2.55))
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, 0.1, AHEAD)
	_assert(rules.lesson.shown and rules.lesson.step == &"look", "the lesson should begin on the way to it, not %s" % rules.lesson.step)
	for turn in 8:
		_advance(rules, 0.25, AHEAD if turn % 2 == 0 else -AHEAD)
	_assert(rules.lesson.step == &"look", "whoever keeps walking has not stopped yet")
	rules.yaw += PI
	_advance(rules, LONG)
	_assert(not rules.lesson.shown and rules.lesson.step == &"look", "with one's back to it nothing should be said or done")
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, 1.6)
	# Raise the frame.
	_assert(rules.lesson.step == &"raise" and rules.lesson.steps_done == 1, "having stood and looked the key should come, not %s" % rules.lesson.step)
	_advance(rules, LONG)
	_assert(rules.lesson.step == &"raise" and rules.lesson.slip.is_empty(), "without X it should stay there")
	# Bring it onto the place.
	rules.yaw += 0.9
	_advance(rules, 0.2)
	rules.holding = true
	_advance(rules, LONG)
	_assert(rules.lesson.shown and rules.lesson.step == &"aim" and rules.held == 0.0, "beside the place the frame should fill nothing: %s" % rules.lesson.step)
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, 0.3)
	_assert(rules.lesson.step == &"hold", "on the place it should be told to hold, not %s" % rules.lesson.step)
	# Hold it there.
	_advance(rules, Rules.HOLD_SECONDS - 0.6)
	_assert(rules.lesson.step == &"hold" and not rules.is_right("crooked"), "it should take the whole three seconds")
	_advance(rules, 0.6)
	_assert(rules.lesson.step == &"go" and rules.lesson.slip.is_empty() and rules.portals.size() == 1, "the portal should hang there now: %s" % rules.lesson.step)
	# Walk into it.
	_advance(rules, LONG)
	_assert(rules.lesson.step == &"go" and not learnt.has("lesson"), "it is not over before the player has gone in")
	_advance(rules, 2.4, AHEAD)
	_assert(rules.lesson.done and not rules.lesson.shown and rules.x > 11.2, "in the frame it should be over, at %.1f" % rules.x)
	_assert(learnt.count("lesson") == 1, "whoever saves should be told once: %s" % [learnt])
	_assert(heard == [&"step", &"step", &"step", &"step", &"taught"], "every step done should be heard once: %s" % [heard])
	_assert(rules.taught_for >= 0.0 and rules.line().is_empty(), "it should end with a word of its own, not with %s" % rules.line())
	_advance(rules, Rules.TAUGHT_SAID)
	_assert(rules.line().is_empty(), "then the player is left alone, and nobody says %s" % rules.line())


## The narrator writes where the lesson does: its sentence comes when his is gone. One that is there already stays.
func _test_it_lets_him_finish() -> void:
	var rules := _before_the_first()
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	hud.lesson.waits = true
	for frame in 90:
		_advance(rules, STEP)
		hud.show_rules(rules, STEP)
	_assert(rules.lesson.shown and hud.lesson.shows() == 0.0 and hud.lesson.leads() > 0.9, "while he speaks the lesson leads the eye and says nothing")
	hud.lesson.waits = false
	for frame in 40:
		hud.show_rules(rules, STEP)
	_assert(hud.lesson.shows() > 0.9, "then it says what to do")
	hud.lesson.waits = true
	hud.show_rules(rules, STEP)
	_assert(hud.lesson.shows() > 0.9, "and is not taken away again")
	hud.queue_free()


func _test_a_slip_is_caught() -> void:
	var rules := _before_the_first()
	rules.holding = true
	_advance(rules, 0.15)
	rules.holding = false
	_advance(rules, 0.1)
	_assert(rules.lesson.step == &"raise" and rules.lesson.slip == &"tapped", "a tap should be told from a hold: %s" % rules.lesson.slip)
	_advance(rules, LONG)
	_assert(rules.lesson.slip == &"tapped" and rules.lesson.shown, "it should stay until it is done right")
	rules.holding = true
	_advance(rules, 1.8)
	_assert(rules.lesson.step == &"hold" and rules.lesson.slip.is_empty(), "the slip should be forgotten with the next try")
	rules.holding = false
	_advance(rules, 0.1)
	_assert(rules.lesson.step == &"raise" and rules.lesson.slip == &"early" and rules.held == 0.0, "let go too early: %s" % rules.lesson.slip)
	rules.holding = true
	_advance(rules, 1.0)
	var held := rules.held
	for i in 40:
		rules.yaw += 0.03 * signf(sin(i * 0.8))
		rules.advance(STEP)
	_assert(rules.lesson.step == &"hold" and rules.lesson.slip == &"moved", "an unsteady hand should be told: %s" % rules.lesson.slip)
	_assert(rules.held >= held, "being unsteady should take nothing away")
	_advance(rules, 0.9)
	_assert(rules.lesson.slip.is_empty(), "standing still again should be enough")
	rules.yaw += 1.0
	_advance(rules, 0.5)
	_assert(rules.lesson.step == &"aim" and rules.lesson.slip == &"off", "off the place: %s %s" % [rules.lesson.step, rules.lesson.slip])
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, 3.4)
	_assert(rules.lesson.step == &"go" and rules.portals.size() == 1 and rules.is_right_in("crooked", rules.portals[0].behind), "after all that it should still work: %s" % rules.lesson.step)
	_assert(rules.lesson.steps_done == 4, "a slip should not undo what has been done")


## Turned away from, the frame goes on lying there, and walking into it is still the last step.
func _test_a_frame_left_alone_still_ends_well() -> void:
	var rules := _before_the_first()
	rules.holding = true
	_advance(rules, 3.2)
	_assert(rules.lesson.step == &"go", "the frame should lie there")
	rules.yaw += PI
	_advance(rules, LONG)
	_assert(rules.portals.size() == 1 and rules.lesson.step == &"go" and not rules.lesson.done, "it is there still, and the step is not done")
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, 1.0)
	_assert(rules.lesson.shown and rules.lesson.step == &"go" and rules.lesson.slip.is_empty(), "it should be told what to do with it: %s" % rules.lesson.step)
	_advance(rules, 2.4, AHEAD)
	_assert(rules.lesson.done and rules.learnt.has("lesson"), "walking in should end it")


## Held from afar before a word has been said: only what is left is shown, and at once.
func _test_whoever_does_it_unasked_is_not_held_up() -> void:
	var rules := Rules.new(_plan)
	rules.begin("first_wall")
	var wall := rules._way_to("first_wall") + Vector2(rules.x, rules.y)
	rules.y = wall.y - Rules.LESSON_FROM - 0.4
	_look_at(rules, wall)
	_advance(rules, 0.3)
	_assert(rules.aimed == "first_wall" and not rules.lesson.shown, "nothing should have been said yet, of '%s'" % rules.aimed)
	rules.holding = true
	_advance(rules, 0.2)
	_assert(rules.lesson.shown and rules.lesson.step == &"hold", "it should go straight to holding, not %s" % rules.lesson.step)
	_advance(rules, 3.0)
	_assert(rules.portals.size() == 1 and rules.lesson.step == &"go", "nothing should have held the hold up: %s" % rules.lesson.step)
	_walk_to(rules, wall + Vector2(0.0, 1.4))
	_assert(rules.lesson.done, "walking in should end it")


## The first place that needs it teaches it, whichever that is.
func _test_it_is_taught_wherever_one_begins() -> void:
	for start: String in Rules.STARTS:
		# There nothing is wrong.
		if start == "maze":
			continue
		var rules := Rules.new(_plan)
		rules.passages.assign(Plan.PASSAGES.keys())
		var walker := Walker.new(rules)
		walker.uses_xray = false
		walker.patience = 4.0
		rules.begin(start)
		var corner := int(Rules.STARTS[start][3])
		if start == "exit":
			_look_at(rules, Vector2(0.0, 7.0))
		elif start == "upside":
			# The lesson is for whoever stops before the gap; it lets one walk on, and fall.
			walker.go(Vector2(5.1, Rules.GAP.x - 0.9))
		elif start == "sunk":
			walker.go(Vector2(5.1, 38.3))
		elif start != "narrow":
			walker.go(Plan.at(Plan.WAY[mini(corner + 1, Plan.WAY.size() - 1)]))
		var steps := {}
		for i in roundi(12.0 / STEP):
			rules.advance(STEP)
			steps[rules.lesson.step] = true
			if rules.lesson.step == &"raise":
				break
		_assert(rules.lesson.shown and rules.lesson.place == start and rules.lesson.step == &"raise", "%s: it should be taught here: %s, %s" % [start, rules.lesson.place, rules.lesson.step])
		_assert(rules.hint().is_empty() and rules.line().is_empty(), "%s: nothing else should be said: %s, %s" % [start, rules.hint(), rules.line()])
		rules.holding = true
		_advance(rules, 3.4)
		var opens := rules.opened == start or start in Rules.TURNS_ROUND and rules.settled or rules.portals.size() == 1 and rules.is_right_in(start, rules.portals[0].behind)
		_assert(opens and rules.lesson.step == &"go", "%s: it should have been put right: %s" % [start, rules.lesson.step])
		if rules.opened == start:
			# What lies behind a wall is a film: whoever goes into it is out of these rules' hands.
			rules.leave_alone()
		elif start == "exit":
			# Its gate is not where it was held from: one walks round to it.
			walker.uses_xray = true
			walker.finish()
		else:
			_advance(rules, 7.0 if start in Rules.TURNS_ROUND else 3.0, AHEAD)
		_assert(rules.lesson.done and rules.learnt.has("lesson"), "%s: walking on should end it" % start)


func _test_whoever_has_been_taught_is_left_alone() -> void:
	# What a save keeps comes back from the disk as it was.
	var taught := _before_the_first()
	taught.holding = true
	_advance(taught, 3.2)
	_advance(taught, 3.0, AHEAD)
	var saved: Array = bytes_to_var(var_to_bytes(taught.learnt.keys()))
	_assert(saved.has("lesson"), "the save should know of the lesson: %s" % [saved])
	var rules := Rules.new(_plan)
	rules.begin()
	rules.recall(saved + ["nonsense", 7, null])
	_assert(not rules.learnt.has("nonsense") and rules.learnt.size() == saved.size(), "only what can be learnt should come back")
	var walker := Walker.new(rules)
	walker.uses_xray = false
	walker.patience = 8.0
	var shown := [false]
	rules.learned.connect(func(_what: String) -> void: shown[0] = shown[0] or rules.lesson.shown)
	walker.wait(9.0)
	walker.go(Plan.at(Plan.WAY[0]))
	walker.go(Plan.at(Plan.WAY[1]))
	_assert(rules.lesson.place.is_empty() and not rules.lesson.shown and not shown[0], "nothing should be taught again")
	_assert(rules.aimed == "crooked" and not walker.hints.has(&"x"), "the key should not be shown at once either")
	walker.wait(12.0)
	_assert(walker.hints.has(&"x"), "it should be recalled after a long time stuck")
	# The same for the rest of the walk on which it was taught.
	for i in 3:
		taught.places.twist_times["crooked"] = -1.0
	var on := Walker.new(taught)
	_assert(on.walk(2, 4), "the way on should be open, not end at (%.1f, %.1f)" % [taught.x, taught.y])
	_assert(taught.lesson.done and not taught.lesson.shown, "the next places should teach nothing")
	# And for whoever skips on to another place; from the lobby all is new.
	var floor_two := Floor.new()
	floor_two.build()
	floor_two.begin("crooked")
	floor_two.rules.recall(["lesson", "x"])
	floor_two.begin("road")
	_assert(floor_two.rules.learnt.has("lesson"), "skipping on should not forget the lesson")
	floor_two.begin()
	_assert(floor_two.rules.learnt.is_empty(), "from the lobby nothing should be known")
	floor_two.free()


## Whoever comes in from the hotel has walked there. Everything else is still to come, and nothing takes this from them.
func _test_whoever_walked_in_is_not_told_how() -> void:
	var rules := Rules.new(_plan)
	rules.begin()
	rules.recall(["walk"])
	var walker := Walker.new(rules)
	walker.uses_xray = false
	walker.wait(6.0)
	_assert(rules.learnt.keys() == ["walk"] and walker.lines.keys() == [&""], "standing about should change nothing: %s, %s" % [rules.learnt.keys(), walker.lines.keys()])
	walker.go(Vector2(8.3, 2.9))
	_assert(walker.hints.has(&"take"), "the phone should still be offered: %s" % [walker.hints.keys()])
	walker.go(Plan.at(Plan.WAY[0]))
	_assert(rules.lesson.shown and not rules.learnt.has("lesson"), "the X-ray should still be taught")
	_assert(not walker.hints.has(&"move"), "nobody should be told how to walk")
	var floor_two := Floor.new()
	floor_two.build()
	floor_two.begin()
	floor_two.rules.recall(["walk"])
	floor_two.begin("road")
	_assert(floor_two.rules.learnt.keys() == ["walk"], "nor after skipping on: %s" % [floor_two.rules.learnt.keys()])
	floor_two.free()


func _test_it_can_be_skipped() -> void:
	for seconds: float in [0.4, 1.9]:
		var rules := Rules.new(_plan)
		var told: Array[String] = []
		rules.learned.connect(func(what: String) -> void: told.append(what))
		rules.skip_lesson()
		_assert(not rules.learnt.has("lesson"), "there is nothing to skip before it has begun")
		rules.begin("crooked")
		rules.recall(["walk"])
		_advance(rules, seconds)
		_assert(rules.lesson.shown, "the lesson should be on")
		rules.skip_lesson()
		_advance(rules, 0.1)
		_assert(not rules.lesson.shown and rules.learnt.has("lesson") and told.count("lesson") == 1, "it should be over: %s" % [told])
		_advance(rules, 5.0)
		_assert(rules.hint().is_empty() and rules.line().is_empty(), "and nothing more: %s %s" % [rules.hint(), rules.line()])
		rules.holding = true
		_advance(rules, 3.2)
		_assert(rules.portals.size() == 1 and rules.is_right_in("crooked", rules.portals[0].behind), "the X-ray should work as ever")


## The room that grows longer lets go of whoever walks on for long enough. That is no X-ray, so it is taught further on.
func _test_a_room_walked_out_of_teaches_nothing() -> void:
	var rules := Rules.new(_plan)
	rules.begin("stretched")
	_advance(rules, 14.0, AHEAD, true)
	_assert(rules.room.is_empty() and rules.y > Plan.cell_y(3) - 1.2, "the room should let go: %.1f" % rules.y)
	_assert(rules.lesson.place != "stretched" and not rules.learnt.has("lesson"), "nothing has been learnt in it")


func _test_everything_it_says_has_words() -> void:
	for said: StringName in Lesson.STEPS + Lesson.SLIPS + [&"taught"]:
		_assert(Words.LESSON.has(said), "%s has no words" % said)
	for said: StringName in Words.LESSON_BY_HAND:
		_assert(Words.LESSON.has(said), "%s is said to nobody" % said)
	for row: Array in Words.LESSON.values() + Words.LESSON_BY_HAND.values():
		var words: String = row[1]
		_assert(words.length() <= 16, "%s is too long to be read at a glance" % words)
		_assert(not words.contains("电梯"), "the way out is 出口: %s" % words)


## Every sentence of floor two's page has its Japanese and its English, with the same numbers to fill in.
func _test_it_is_said_in_every_language() -> void:
	var page: Array[String] = [Words.SKIP[0], Words.SKIP[1], Words.MAP, Words.STOREY, Words.GOAL, Words.EXPLORED, Words.AWAY, Words.ENDED]
	for row: Array in Words.LESSON.values() + Words.LESSON_BY_HAND.values():
		page.append(row[1])
	for row: Array in Words.HINTS.values() + Words.HINTS_BY_HAND.values():
		page.append(row[2])
	for line: String in Words.LINES.values() + Words.PHONE.values():
		page.append(line)
	for code: String in ["ja", "en"]:
		TranslationServer.set_locale(code)
		var spoken: Dictionary = Words.IN[code]
		for sentence in page:
			_assert(spoken.has(sentence), "%s is not there in %s" % [sentence, code])
			var said := Words.said(sentence)
			_assert(said.count("%") == sentence.count("%"), "%s: other numbers in %s" % [sentence, code])
			_assert(not said.contains("エレベーター") and not said.to_lower().contains("elevator"), "the way out is the exit: %s" % said)
		for sentence: String in spoken:
			_assert(page.has(sentence), "%s is said nowhere" % sentence)
	TranslationServer.set_locale("zh")
	_assert(Words.said(Words.MAP) == Words.MAP, "in Chinese it is as it is written")


## On the screen: one sentence at a time, near the place, the rest stepping back; and Space, held, ends it.
func _test_it_is_shown() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(1600, 900)
	root.add_child(stage)
	var floor_two := Floor.new()
	floor_two.build()
	stage.add_child(floor_two)
	var hud := Hud.new()
	stage.add_child(hud)
	await process_frame
	var rules := floor_two.rules
	var said: Array[String] = []
	floor_two.begin("crooked")
	# Every step and most of the slips, by hand and by key.
	for by_hand: bool in [false, true]:
		floor_two.begin()
		rules.by_hand = by_hand
		rules.in_lobby = false
		rules.x = BEFORE_IT.x
		for act: Array in [
			[1.0, false, 0.0], [2.0, false, 0.0], [0.2, true, 0.0], [0.6, false, 0.0], [0.3, false, 1.1], [0.8, true, 0.0],
			[1.5, true, -1.1], [0.5, false, 0.0], [0.3, false, 1.9], [0.8, true, 0.0], [3.6, true, -1.9], [0.8, false, 0.0],
		]:
			floor_two.look_by(act[2], 0.0)
			floor_two.hold_xray(act[1])
			for i in roundi(float(act[0]) / STEP):
				floor_two.advance(STEP)
				hud.show_rules(rules, STEP)
				if not rules.holding:
					floor_two.hold_xray(false)
				if i % 12 == 0:
					await process_frame
				var words := hud.lesson.sentence()
				if not words.is_empty() and (said.is_empty() or said.back() != words):
					said.append(words)
		_assert(rules.lesson.step == &"go", "by %s it should have come to the door: %s" % ["hand" if by_hand else "key", rules.lesson.step])
		_assert(rules.lesson.steps_done == 4, "what went wrong should have cost nothing: %d" % rules.lesson.steps_done)
		for i in roundi(4.0 / STEP):
			floor_two.advance(STEP, AHEAD if i * STEP < 2.4 else Vector2.ZERO)
			hud.show_rules(rules, STEP)
		_assert(hud.lesson.sentence() == Words.LESSON[&"taught"][1], "it should end with a word: %s" % hud.lesson.sentence())
		await process_frame
	for id: StringName in [&"look", &"raise", &"aim", &"hold", &"go", &"tapped", &"early"]:
		_assert(said.has(Words.LESSON[id][1]), "%s was never on the screen: %s" % [id, said])
	for id: StringName in [&"raise", &"aim", &"hold", &"early"]:
		_assert(said.has(Words.LESSON_BY_HAND[id][1]), "%s was never on the screen for hands: %s" % [id, said])
	rules.by_hand = false
	floor_two.begin()
	floor_two.begin("crooked")
	for i in 60:
		floor_two.advance(STEP)
		hud.show_rules(rules, STEP)
	_assert(hud.lesson.steps_back() > 0.9, "the rest of the picture should step back: %.2f" % hud.lesson.steps_back())
	var phone: Control = hud.get_node("FloorTwoPhone")
	_assert(rules.has_phone and phone.position.y >= hud.size.y, "the phone should be lowered: %.0f of %.0f" % [phone.position.y, hud.size.y])
	_press(KEY_SPACE, true)
	for i in 30:
		floor_two.advance(STEP)
		hud.show_rules(rules, STEP)
	_assert(not rules.learnt.has("lesson"), "a short press should not skip it")
	for i in 30:
		floor_two.advance(STEP)
		hud.show_rules(rules, STEP)
	_press(KEY_SPACE, false)
	_assert(rules.learnt.has("lesson"), "Space held should skip it")
	for i in 60:
		floor_two.advance(STEP)
		hud.show_rules(rules, STEP)
	await process_frame
	_assert(hud.lesson.sentence().is_empty() and hud.lesson.steps_back() == 0.0, "nothing of it should be left on the screen")
	_assert(phone.position.y + phone.size.y * phone.scale.y < hud.size.y, "the phone should be back: %.0f" % phone.position.y)
	stage.queue_free()
	await process_frame


func _press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Standing before the first corridor that is wrong, told to hold X.
func _before_the_first() -> Rules:
	var rules := Rules.new(_plan)
	rules.begin()
	rules.x = BEFORE_IT.x
	rules.y = BEFORE_IT.y
	_look_at(rules, BEFORE_IT + Vector2(5.0, 0.0))
	_advance(rules, Lesson.READ - 0.3)
	_assert(rules.lesson.shown and rules.lesson.step == &"look", "the first sentence should stay until it is read: %s" % rules.lesson.step)
	_advance(rules, 0.6)
	_assert(rules.lesson.shown and rules.lesson.step == &"raise", "the key should be due: %s" % rules.lesson.step)
	return rules


func _look_at(rules: Rules, to: Vector2) -> void:
	rules.yaw = atan2(rules.x - to.x, to.y - rules.y)
	rules.pitch = 0.0


func _walk_to(rules: Rules, to: Vector2) -> void:
	for i in roundi(12.0 / STEP):
		if Vector2(rules.x, rules.y).distance_to(to) < 0.2:
			return
		_look_at(rules, to)
		rules.advance(STEP, AHEAD)


func _advance(rules: Rules, seconds: float, wish: Vector2 = Vector2.ZERO, running: bool = false) -> void:
	for i in roundi(seconds / STEP):
		rules.advance(STEP, wish, running)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
