extends SceneTree
## Floor two's rules, without a picture: X held for three seconds hangs a portal into another look of the same floor. One goes
## through it and stays in that look, opens more behind it, and comes round what is wrong in one of them by another. The
## notebook's words put a place right in all of them. At the end the floor is as it was, and no portal opens any more. The exit
## keeps its back to the player until then; the phone is picked up where it rings, and a new beginning leaves nothing behind.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Side = preload("res://scripts/world/floor_two/floor_two_side.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Portal = preload("res://scripts/world/floor_two/floor_two_portal.gd")
const Walker = preload("res://tests/harness/floor_two_walker.gd")

const STEP := 1.0 / 60.0
## As close round the well as its columns allow: the quickest way to its other side.
const RING: Array[Vector2] = [Vector2(3.9, 9.05), Vector2(3.9, 3.05), Vector2(-3.9, 3.05), Vector2(-3.9, 9.05)]

var _failures: Array[String] = []
var _plan := Plan.new()


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_three_seconds_hang_a_portal()
	_test_it_hangs_where_nobody_looks()
	_test_every_time_another_look_is_shown()
	_test_portals_behind_portals()
	_test_a_portal_opens_within_a_portal()
	_test_from_farther_off_another_takes_its_place()
	_test_before_a_wall_there_is_nothing_to_go_to()
	_test_nobody_is_shown_where_they_cannot_stand()
	_test_what_the_hands_frame()
	_test_letting_go_early_changes_nothing()
	_test_what_turns_round_turns_with_the_hold()
	_test_let_go_it_turns_back()
	_test_what_comes_first_is_wrong_for_whoever_comes()
	_test_where_the_floor_is_missing_one_falls()
	_test_the_floor_comes_to_rest_at_the_end()
	_test_what_is_taken_along()
	_test_words_do_more_than_the_hold_does()
	_test_words_are_believed_from_elsewhere()
	_test_words_come_too_early()
	_test_words_teach_nothing_of_the_xray()
	_test_the_exit_keeps_its_back_to_the_player()
	_test_the_exit_is_heard_when_it_turns()
	_test_the_exit_never_jumps_in_the_frame()
	_test_the_exit_is_put_right_from_the_gate_only()
	_test_nothing_of_the_hall_is_met_in_the_lobby()
	_test_the_phone_is_picked_up_where_it_rings()
	_test_a_new_beginning_is_new()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two rules tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_three_seconds_hang_a_portal() -> void:
	var rules := Rules.new(_plan)
	var told: Array[String] = []
	rules.put_right.connect(func(place: String) -> void: told.append("right " + place))
	rules.portal_hung.connect(func(portal: Portal) -> void: told.append("hung for " + portal.place))
	rules.look_changed.connect(func(from: int, to: int) -> void: told.append("%d to %d" % [from, to]))
	rules.begin("crooked")
	_advance(rules, 0.4)
	rules.holding = true
	_advance(rules, Rules.HOLD_SECONDS - 0.1)
	_assert(rules.holding and rules.held > 0.9 and rules.portals.is_empty(), "it should take the whole three seconds")
	_assert(rules.held_up != null and rules.held_up.behind == Looks.WES and rules.held_up.size().is_equal_approx(Portal.SIZE), "the key should hold up a door's size of the next look")
	_advance(rules, 0.2)
	_assert(not rules.holding, "the hold should let go by itself")
	_assert(told == ["right crooked", "hung for crooked"], "the portal and what it is good for should be told: %s" % [told])
	_assert(rules.portals.size() == 1 and rules.look == Looks.NOW and not rules.is_right("crooked"), "before it everything stays as it was")
	_assert(rules.is_right_in("crooked", Looks.WES) and rules.places.twist_times["crooked"] < 0.0, "behind it the corridor is straight")
	_advance(rules, 3.0)
	_assert(rules.portals.size() == 1 and rules.look == Looks.NOW, "it should hang there for as long as the player stands before it")
	_advance(rules, 2.0, Vector2(0.0, 1.0))
	_assert(rules.look == Looks.WES and rules.is_right("crooked") and told.back() == "0 to 1", "one should walk through it: %s at %.1f" % [told, rules.x])
	_advance(rules, 9.0, Vector2(0.0, 1.0))
	_assert(rules.x > 19.6 and rules.look == Looks.WES and rules.portals.size() == 1, "the look stays, at the other end too: %.1f" % rules.x)


## Nothing takes it away: not a look elsewhere, not a way far off. Whoever comes back finds it as they left it.
func _test_it_hangs_where_nobody_looks() -> void:
	var rules := Rules.new(_plan)
	rules.begin("crooked")
	_advance(rules, 0.4)
	rules.holding = true
	_advance(rules, Rules.HOLD_SECONDS + 0.1)
	var portal := rules.portals[0]
	rules.yaw += PI
	_advance(rules, 1.0)
	rules.x = -10.2
	rules.y = 33.0
	_advance(rules, 20.0)
	_assert(rules.portals == [portal], "it should still hang there")
	rules.begin("doors")
	_assert(rules.portals.is_empty() and rules.look == Looks.NOW, "a new beginning takes it away")


## The player chooses: let go and pressed again, the X-ray holds up another look, never the one they are in, and all in turn.
func _test_every_time_another_look_is_shown() -> void:
	var rules := _free_in_the_maze()
	for own: int in [Looks.NOW, Looks.SUB]:
		rules.look = own
		var shown: Array[int] = []
		for press in Looks.IN_TURN.size() - 1:
			rules.holding = true
			_advance(rules, 0.2)
			_assert(rules.held_up != null, "there should be room for a portal here")
			if rules.held_up == null:
				return
			shown.append(rules.held_up.behind)
			rules.holding = false
			_advance(rules, 0.1)
		var all := shown.duplicate()
		all.append(own)
		all.sort()
		_assert(all == [0, 1, 2, 3, 4, 5], "in look %d the others should come in turn: %s" % [own, shown])


## Through one, on a little, through another one behind it, and all the way back: every look is where it was left.
func _test_portals_behind_portals() -> void:
	var rules := _free_in_the_maze()
	var went: Array[int] = [rules.look]
	for deep in 3:
		rules.holding = true
		_advance(rules, Rules.HOLD_AGAIN + 0.2)
		_assert(rules.portals.size() == deep + 1, "portal %d should hang" % deep)
		for i in roundi(2.0 / STEP):
			if rules.look != went.back():
				break
			_advance(rules, STEP, Vector2(0.0, 1.0))
		_advance(rules, 0.3, Vector2(0.0, 1.0))
		_advance(rules, 0.5)
		went.append(rules.look)
	_assert(went.size() == 4 and went[1] != went[0] and went[2] != went[1] and went[3] != went[2], "each should lead on into another look: %s" % [went])
	var back: Array[int] = [rules.look]
	rules.look_changed.connect(func(_from: int, to: int) -> void: back.append(to))
	rules.yaw += PI
	_advance(rules, 3.0, Vector2(0.0, 1.0))
	went.reverse()
	_assert(back == went, "the way back should lead through all of them: %s, not %s" % [back, went])
	# Where one hangs already the next takes its place, and only so many hang at all.
	for more in Rules.MOST_PORTALS + 4:
		rules.holding = true
		_advance(rules, Rules.HOLD_AGAIN + 0.1)
		rules.yaw += PI
		_advance(rules, 0.8, Vector2(0.0, 1.0))
	_assert(rules.portals.size() <= Rules.MOST_PORTALS, "there should not be %d of them" % rules.portals.size())


## Whoever stands close before one sees the next within it, and goes through both of them into its look.
func _test_a_portal_opens_within_a_portal() -> void:
	var rules := _free_in_the_maze()
	_hang_one(rules)
	var first := rules.portals[0]
	for i in roundi(1.0 / STEP):
		if -first.seen_from(rules.eye()).y > Rules.NESTS_FROM - 0.2:
			_advance(rules, STEP, Vector2(0.0, 1.0))
	_advance(rules, 0.5)
	for press in Looks.IN_TURN.size() + 1:
		rules.holding = true
		_advance(rules, 0.3)
		var next := rules.held_up
		_assert(next != null and next.before == first.behind and next.behind != first.behind, "it should lead on from what the first one shows")
		if next == null:
			return
		_assert(first.seen_from(next.middle).y >= Rules.APART - 0.01 and rules.portals_shown() == [first, next], "it should hang behind the first one, which stays")
		rules.holding = false
		_advance(rules, 0.1)
	_hang_one(rules)
	_assert(rules.portals.size() == 2, "both should hang there")
	var went: Array[int] = [rules.look]
	rules.look_changed.connect(func(_from: int, to: int) -> void: went.append(to))
	_advance(rules, 1.6, Vector2(0.0, 1.0))
	_assert(went == [first.before, first.behind, rules.portals[1].behind], "straight on one should come through both: %s" % [went])


## Whoever stands farther off sees the next one where the first hangs, from the moment it is held up.
func _test_from_farther_off_another_takes_its_place() -> void:
	var rules := _free_in_the_maze()
	_hang_one(rules)
	var first := rules.portals[0]
	rules.holding = true
	_advance(rules, 0.2)
	var next := rules.held_up
	_assert(next != null and next.middle.distance_to(first.middle) < 0.02 and next.before == rules.look and next.behind != first.behind, "it should be held up in the first one's place, and show another look")
	_assert(rules.portals_shown() == [next] and rules.portals == [first], "only that is to be seen, but the first is not gone yet")
	rules.holding = false
	_advance(rules, 0.1)
	_assert(rules.portals_shown() == [first], "let go too early, the first is there as before")
	_hang_one(rules)
	_assert(rules.portals.size() == 1 and rules.portals[0] != first, "held for long enough it is the only one")


## Before a wall one that is walked at is gone, and whoever walked at it is in its look where they stand: not in the wall, and not back in the
## old look with the next step.
func _test_before_a_wall_there_is_nothing_to_go_to() -> void:
	for back in [0.0, 0.45, 1.1, 1.7]:
		for own in [Looks.NOW, Looks.PT]:
			var rules := _free_in_the_maze()
			rules.look = own
			_advance(rules, 9.0, Vector2(0.0, 1.0))
			var stands := Vector2(rules.x, rules.y)
			rules.x += sin(rules.yaw) * back
			rules.y -= cos(rules.yaw) * back
			_advance(rules, 0.4)
			var where := "%.2f m before the wall" % back
			for press in 3:
				var before := rules.look
				_hang_one(rules)
				_assert(rules.portals.size() == 1, where + ": one should hang there, not %d" % rules.portals.size())
				if rules.portals.size() != 1:
					return
				var shows := rules.portals[0].behind
				_advance(rules, 1.2, Vector2(0.0, 1.0))
				_assert(rules.look == shows and shows != before and rules.portals.is_empty(), where + ": walking at it should bring its look, and take it away")
				_assert(Vector2(rules.x, rules.y).distance_to(stands) < 0.06 and rules._free(rules.x, rules.y, rules._ways()), where + ": and nobody gets into the wall: %.2f, %.2f" % [rules.x, rules.y])
				_advance(rules, 0.5, Vector2(0.0, -1.0))
				_assert(rules.look == shows, where + ": walking away the look stays")
				_advance(rules, 0.6)


## In a corridor that is shut in some of the looks the X-ray shows only the others, and whoever goes through is never walled in.
func _test_nobody_is_shown_where_they_cannot_stand() -> void:
	for place in ["crooked", "narrow"]:
		var rules := Rules.new(_plan)
		rules.begin(place)
		rules.recall(Rules.LEARNT)
		var right := range(Looks.NAMES.size()).filter(func(in_look: int) -> bool: return rules.is_right_in(place, in_look))
		_assert(right.size() > 1 and right.size() < Looks.NAMES.size(), place + " should be right in some of the looks")
		var lane := _plan.corridor(place)
		var middle := lane.from.lerp(lane.to, 0.8)
		rules.look = right[0]
		rules.x = middle.x
		rules.y = middle.y
		rules.yaw = atan2(lane.from.x - lane.to.x, lane.to.y - lane.from.y)
		_advance(rules, 0.3)
		for press in 8:
			var before := rules.look
			_hang_one(rules)
			var where := "%s, press %d at (%.2f, %.2f)" % [place, press, rules.x, rules.y]
			_assert(rules.portals.size() == 1, where + ": one should hang there")
			if rules.portals.size() != 1:
				return
			var shows := rules.portals[0].behind
			_advance(rules, 1.0, Vector2(0.0, 1.0))
			_assert(rules.look == shows and shows != before, where + ": one should come into look %d, not %d" % [shows, rules.look])
			_assert(rules._free(rules.x, rules.y, rules._ways()), where + ": and stand free at (%.2f, %.2f) in look %d" % [rules.x, rules.y, rules.look])
			rules.portals.clear()
			rules.yaw += PI
			_advance(rules, 0.5)
	# However somebody came to be in a wall, they get out of it.
	var walled := _free_in_the_maze()
	walled.y += 2.4
	_assert(not walled._free(walled.x, walled.y, walled._ways()), "that should be in a wall")
	_advance(walled, 3.0)
	_assert(walled._free(walled.x, walled.y, walled._ways()), "nobody should stay in there: %.2f, %.2f" % [walled.x, walled.y])


func _hang_one(rules: Rules) -> void:
	rules.holding = true
	_advance(rules, Rules.HOLD_AGAIN + 0.1)
	rules.holding = false
	_advance(rules, 0.1)


## In the hands it is as large as they frame it. What nobody gets through is as large as the key's instead, and the player is told so.
func _test_what_the_hands_frame() -> void:
	var rules := _free_in_the_maze()
	rules.by_hand = true
	rules.aspect = 16.0 / 9.0
	rules.frame = Rect2(0.36, 0.14, 0.28, 0.78)
	rules.holding = true
	_advance(rules, 0.3)
	_assert(rules.held_up != null and not rules.held_up.was_too_small, "large hands should make a portal of their own")
	if rules.held_up == null:
		return
	var large := rules.held_up.size()
	_assert(large.x >= Rules.FITS_PORTAL.x and large.y >= Rules.FITS_PORTAL.y and not large.is_equal_approx(Portal.SIZE), "as large as they are held: %s" % large)
	_assert(rules.line() != &"small", "then there is nothing to say")
	rules.holding = false
	_advance(rules, 0.2)
	rules.frame = Rect2(0.46, 0.40, 0.08, 0.16)
	rules.holding = true
	_advance(rules, 0.3)
	_assert(rules.held_up != null and rules.held_up.was_too_small and rules.held_up.size().is_equal_approx(Portal.SIZE), "small ones should make one as large as the key's")
	_assert(rules.line() == &"small", "and the player should be told, not '%s'" % rules.line())
	_advance(rules, Rules.HOLD_AGAIN + 0.2)
	var before := rules.look
	_advance(rules, 1.0, Vector2(0.0, 1.0))
	_assert(rules.portals.size() == 1 and rules.look != before, "one gets through that")


func _test_letting_go_early_changes_nothing() -> void:
	var rules := Rules.new(_plan)
	rules.begin("turning")
	_advance(rules, 0.4)
	rules.holding = true
	_advance(rules, 2.0)
	rules.holding = false
	_advance(rules, STEP)
	_assert(rules.held == 0.0 and rules.portals.is_empty() and not rules.is_right("turning") and not rules.settled, "two seconds are not enough")


## The lift and the last corridor come round while the X-ray is held up to them, not after it: they move at once, never stand
## still or jump, and have come round when the hold has.
func _test_what_turns_round_turns_with_the_hold() -> void:
	for place: String in Rules.TURNS_ROUND:
		var rules := Rules.new(_plan)
		rules.begin(place)
		_advance(rules, 0.5)
		var lasts := _plan.twist(place).seconds if place == "turning" else 0.0
		var before := 0.0
		var took := 0.0
		var most := 0.0
		var at_quarters: Array[float] = []
		rules.holding = true
		while took < 6.0 and not rules.is_right(place):
			rules.advance(STEP)
			took += STEP
			var turned := _turned(rules, place, lasts)
			_assert(turned >= before, "%s should not go back while X is held: %.3f after %.3f" % [place, turned, before])
			most = maxf(most, turned - before)
			before = turned
			if took >= Rules.TURN_HOLD * 0.25 * (at_quarters.size() + 1):
				at_quarters.append(turned)
		_assert(absf(took - Rules.TURN_HOLD) < 0.1, "%s should have come round with the hold, not after %.2f s" % [place, took])
		_assert(at_quarters.size() >= 3 and at_quarters[0] > 0.1 and at_quarters[1] > 0.4 and at_quarters[2] > 0.75, "%s should turn all along: %s" % [place, at_quarters])
		_assert(before > 0.999 and most < 0.04, "%s should turn evenly up to the end: %.3f, at most %.3f in a picture" % [place, before, most])
		_assert(not rules.holding and rules.settled, "%s: then the hold lets go by itself" % place)
	_assert(Rules.comes_round(0.0) == 0.0 and is_equal_approx(Rules.comes_round(1.0), 1.0) and is_equal_approx(Rules.comes_round(9.0), 1.0), "from one end to the other")


## Whoever lets go too early sees it turn back, and whoever holds the X-ray up again goes on from where it stands.
func _test_let_go_it_turns_back() -> void:
	for place: String in Rules.TURNS_ROUND:
		var rules := Rules.new(_plan)
		rules.begin(place)
		_advance(rules, 0.5)
		rules.holding = true
		_advance(rules, Rules.TURN_HOLD * 0.7)
		var reached: float = rules.pulled[place]
		_assert(reached > 0.6 and not rules.is_right(place), "%s should be on its way: %.2f" % [place, reached])
		rules.holding = false
		_advance(rules, 0.5)
		var left: float = rules.pulled[place]
		_assert(left < reached - 0.2 and left > 0.1, "%s should turn back, not jump: from %.2f to %.2f" % [place, reached, left])
		rules.holding = true
		rules.advance(STEP)
		_assert(absf(rules.pulled[place] - left) < 0.03 and absf(rules.held - left) < 0.03, "%s should go on from %.2f, not %.2f" % [place, left, rules.pulled[place]])
		rules.holding = false
		_advance(rules, 1.0 / Rules.GOES_BACK)
		_assert(rules.pulled[place] == 0.0 and not rules.is_right(place) and not rules.settled and rules.rise < 0.0, "%s should be as wrong as before" % place)
		rules.holding = true
		_advance(rules, Rules.TURN_HOLD + 0.1)
		_assert(rules.is_right(place), "%s: a new hold is as good as the first" % place)


## How far it has come round, as it is drawn.
func _turned(rules: Rules, place: String, lasts: float) -> float:
	if place == "exit":
		return Side.exit_home(rules)
	var since: float = rules.places.twist_times[place]
	var rings := _plan.twist(place).rings
	var all := 0.0
	for ring in rings:
		all += Side.ring_straight(ring, since if since >= 0.0 else rules.pulled[place] * lasts)
	return all / rings


## Every place is wrong in three looks and right in three: in one of those one walks past it without a thought. But what comes
## first after a film is wrong in whatever look that film has left the player in.
func _test_what_comes_first_is_wrong_for_whoever_comes() -> void:
	for place: String in Looks.WRONG_IN:
		var ways := 0
		for look in Looks.NAMES.size():
			ways += 0 if (int(Looks.WRONG_IN[place]) >> look) & 1 else 1
		_assert(ways == 3, "%s should be right in three looks, not %d" % [place, ways])
	for passage: String in Rules.COMES_FIRST:
		for own in Looks.NAMES.size():
			var rules := Rules.new(_plan)
			rules.begin("maze")
			rules.stand_above(passage, own)
			_assert(rules.look == own, "above %s one should be in look %d, not %d" % [passage, own, rules.look])
			for place: String in Rules.COMES_FIRST[passage]:
				var ways := 0
				for look in Looks.NAMES.size():
					ways += 0 if rules.is_wrong_in(place, look) else 1
				_assert(rules.is_wrong_in(place, own) and ways == 3, "%s in look %d: it should be wrong, and right in three others, not %d" % [place, own, ways])


## In the middle of the corridor there is nothing: whoever walks on falls, cannot help it, and lies where they had come in. In
## another look the floor is there.
func _test_where_the_floor_is_missing_one_falls() -> void:
	var rules := Rules.new(_plan)
	rules.begin("upside")
	rules.recall(Rules.LEARNT)
	var fell := [0]
	rules.fell.connect(func() -> void: fell[0] += 1)
	var from := Vector2(rules.x, rules.y)
	var look := rules.look
	_advance(rules, 4.0, Vector2(0.0, 1.0))
	_assert(fell[0] == 1 and rules.falling >= 0.0 and rules.y > Rules.GAP.x and rules.y < Rules.GAP.y, "the player should have fallen once: %d at %.1f" % [fell[0], rules.y])
	var at := rules.y
	_advance(rules, 1.0, Vector2(0.0, 1.0))
	_assert(rules.y == at, "falling, nobody walks")
	rules.land()
	_assert(rules.falling < 0.0 and Vector2(rules.x, rules.y).distance_to(from) < 0.01, "they should lie where they came in")
	_advance(rules, 1.0)
	_assert(rules.look == look, "and in the look they fell in, not in %d" % rules.look)
	var walker := Walker.new(rules)
	_assert(walker.go(Plan.at(Plan.WAY[6])) and fell[0] == 1 and rules.look != Looks.NOW, "with a portal before it one gets across: (%.1f, %.1f)" % [rules.x, rules.y])


## The corridor that turns and the lift are the floor's own. Whoever puts them right, in whatever look, is in the floor as it was
## from then on, and no portal takes them out of it again.
func _test_the_floor_comes_to_rest_at_the_end() -> void:
	for place: String in Rules.TURNS_ROUND:
		for own: int in [Looks.NOW, Looks.RET, Looks.DS]:
			for by_words: bool in [false, true]:
				var where := "%s in look %d%s" % [place, own, " by words" if by_words else ""]
				var rules := Rules.new(_plan)
				var told := [0]
				rules.came_to_rest.connect(func() -> void: told[0] += 1)
				rules.begin(place)
				rules.recall(Rules.LEARNT)
				rules.look = own
				_advance(rules, 0.8)
				if by_words:
					_assert(rules.put_right_by_words(place), where + ": words should do it")
				else:
					rules.holding = true
					_advance(rules, Rules.HOLD_SECONDS + 0.2)
				_advance(rules, 1.2 if place == "exit" else _plan.twist(place).seconds)
				_assert(rules.is_right(place) or place == "exit" and rules.places.exit_time >= 0.0, where + ": it should come right")
				_assert(rules.settled and told[0] == 1 and rules.look == Looks.NOW and rules.portals.is_empty(), where + ": the floor should be itself again, not look %d" % rules.look)
				rules.yaw += PI
				rules.holding = true
				_advance(rules, Rules.HOLD_SECONDS + 0.5)
				_assert(rules.portals.is_empty() and rules.held_up == null and rules.look == Looks.NOW, where + ": no portal should open any more")


## Monkeys and slips are gone from where they stood once they are taken, and stay taken.
func _test_what_is_taken_along() -> void:
	var rules := Rules.new(_plan)
	var told: Array[StringName] = []
	rules.took.connect(func(id: StringName) -> void: told.append(id))
	rules.begin()
	for row: Array in Plan.STATUES:
		_assert(not rules.has_all_monkeys(), "not all of them yet")
		rules.take(StringName(row[0]))
		rules.take(StringName(row[0]))
	_assert(rules.has_all_monkeys() and told.size() == 3, "each should be told once: %s" % [told])
	rules.begin("doors")
	_assert(rules.has_all_monkeys(), "wherever the player begins again, they keep them")


## Words put a place right altogether, the X-ray behind its portal. Either way it counts, once, and is told.
func _test_words_do_more_than_the_hold_does() -> void:
	for place: String in Plan.LESSONS + ["narrow", "exit"]:
		var told: Array[Array] = [[], []]
		var both: Array[Rules] = [_come_to(place), _come_to(place)]
		for which in 2:
			# The wall of a passage is not put right, by either: it opens.
			both[which].wall_opened.connect(func(right: String) -> void: told[which].append("right " + right); both[which].fixed_count += 1)
			both[which].put_right.connect(func(right: String) -> void: told[which].append("right " + right))
		for press in Looks.IN_TURN.size():
			if both[0].fixed_count > 0:
				break
			both[0].holding = true
			_advance(both[0], Rules.HOLD_SECONDS + 0.3)
		_advance(both[1], 1.0)
		_assert(both[1].put_right_by_words(place), "%s: words should put it right" % place)
		_advance(both[1], 0.5)
		if Plan.PASSAGES.has(place):
			_assert(both[0].opened == place and both[1].opened == place, "%s should be open, for both" % place)
		else:
			for look in Looks.NAMES.size():
				_assert(both[1].is_right_in(place, look) or place == "exit", "%s: by words it is right in look %d too" % [place, look])
		_assert(told == [["right " + place], ["right " + place]], "%s: each should be told what it did: %s" % [place, told])
		_assert(both[0].fixed_count == 1 and both[1].fixed_count == 1, "%s should count once" % place)
		_assert(not both[1].put_right_by_words(place) and both[1].fixed_count == 1, "%s: what is right cannot be put right" % place)


## Whoever has come upon a place may turn away and write: it is right behind their back.
func _test_words_are_believed_from_elsewhere() -> void:
	var rules := _come_to("turning")
	rules.yaw += PI
	_advance(rules, 0.3)
	_assert(rules.aimed.is_empty(), "the player should look away now, not at %s" % rules.aimed)
	_assert(rules.put_right_by_words("turning") and rules.is_right("turning"), "it should be right all the same")
	_assert(rules.portals.is_empty(), "words hang no portal")


func _test_words_come_too_early() -> void:
	var rules := Rules.new(_plan)
	var told: Array[String] = []
	rules.put_right.connect(func(place: String) -> void: told.append(place))
	rules.begin()
	_advance(rules, 1.0)
	for place: String in Plan.LESSONS + ["narrow", "exit", "sign0", "nowhere", ""]:
		_assert(not rules.put_right_by_words(place), "'%s' cannot be put right from the lobby" % place)
	rules.begin("crooked")
	_advance(rules, 0.4)
	_assert(rules.aimed == "crooked" and not rules.put_right_by_words("crooked"), "the first corridor is the X-ray's to teach")
	_assert(told.is_empty() and rules.fixed_count == 0 and rules.portals.is_empty(), "nothing should have changed: %s" % [told])
	rules.recall(["lesson"])
	_assert(rules.put_right_by_words("crooked") and told == ["crooked"], "whoever has learnt it may use words there too")
	rules = _come_to("exit")
	rules.done = true
	_assert(not rules.put_right_by_words("exit"), "it is over")


func _test_words_teach_nothing_of_the_xray() -> void:
	var rules := _come_to("stretched", [])
	_assert(rules.lesson.place == "stretched", "the lesson should have begun here")
	_assert(rules.put_right_by_words("stretched"), "words should work before the X-ray is learnt, but for the first corridor")
	_advance(rules, 1.0)
	_assert(rules.lesson.place.is_empty(), "there is nothing left to teach here")
	for what: String in ["x", "hold", "go", "lesson"]:
		_assert(not rules.learnt.has(what), "words should not count as '%s' learnt" % what)


## At one end of the long straight corridor at the plan's upper edge, with everything learnt and twenty metres ahead with nothing wrong in them.
func _free_in_the_maze() -> Rules:
	var rules := Rules.new(_plan)
	rules.begin("maze")
	rules.recall(Rules.LEARNT)
	var stands := Plan.at(Vector2i(-1, 8))
	rules.x = stands.x
	rules.y = stands.y
	rules.yaw = PI * 0.5
	_advance(rules, 0.4)
	_assert(rules.aimed.is_empty(), "nothing should be wrong here, not %s" % rules.aimed)
	return rules


## Walks on from one of the starts, without the X-ray, until its wrong place is before the player's eyes.
func _come_to(place: String, knows: Array = ["lesson"]) -> Rules:
	var rules := Rules.new(_plan)
	var walker := Walker.new(rules)
	walker.uses_xray = false
	walker.patience = STEP
	var start: String = Plan.BEHIND_WALL.get(place, place)
	rules.passages.assign(Plan.PASSAGES.keys())
	rules.begin(start)
	rules.recall(knows)
	if start != place:
		rules.places.walls[start] = Places.Side.RIGHT
	while not rules.is_wrong_in(place, rules.look):
		rules.look += 1
	walker.wait(0.2)
	var corner := int(Rules.STARTS[start][3]) + 1
	var target := Plan.at(Plan.WAY[corner]) if corner < Plan.WAY.size() else Vector2(0.0, 9.1)
	if place == "doors":
		var before := Plan.passage(place) * Vector3(0.0, -1.0, 0.0)
		target = Vector2(before.x, before.y)
	for i in roundi(12.0 / STEP):
		if rules.aimed == place:
			return rules
		walker.go(target)
	_assert(false, "%s was never seen wrong" % place)
	return rules


## Whichever way they go round the well, however fast and however often they turn back: nobody ever sees its doorway.
func _test_the_exit_keeps_its_back_to_the_player() -> void:
	var chance := RandomNumberGenerator.new()
	for runs: bool in [false, true]:
		for turns_back: bool in [false, true]:
			chance.seed = 7
			var rules := Rules.new(_plan)
			rules.begin("exit")
			var corner := 0
			var on := 1
			var until := 2.0
			var fastest := 0.0
			var turned := 0.0
			for i in roundi(24.0 / STEP):
				if Vector2(rules.x, rules.y).distance_to(RING[corner]) < 0.4:
					corner = posmod(corner + on, RING.size())
				if turns_back and i * STEP > until:
					until += chance.randf_range(0.4, 3.0)
					on = -on
					corner = posmod(corner + on, RING.size())
				rules.yaw = atan2(rules.x - RING[corner].x, RING[corner].y - rules.y)
				var before := rules.exit_back
				rules.advance(STEP, Vector2(0.0, 1.0), runs)
				var by := wrapf(rules.exit_back - before, -180.0, 180.0)
				turned += by
				fastest = maxf(fastest, absf(by) / STEP)
				if _sees_the_doorway(rules):
					_assert(false, "the doorway showed at (%.1f, %.1f), %s%s" % [rules.x, rules.y, "running" if runs else "walking", ", turning back" if turns_back else ""])
					break
			_assert(turns_back or absf(turned) > 600.0, "it should have gone round with the player, not %.0f degrees" % turned)
			_assert(runs or fastest <= Rules.EXIT_TURNS + 0.1, "for whoever walks it should turn slowly: %.0f degrees a second" % fastest)
			_assert(rules.places.exit_time < 0.0 and rules.exit_back >= 0.0 and rules.exit_back <= 360.0, "it should still be wrong: %.1f" % rules.exit_back)


## Its doorway looks to (sin, -cos) of its angle, out of a front that lies before the tower's middle.
func _sees_the_doorway(rules: Rules) -> bool:
	var looks := deg_to_rad(rules.exit_back)
	return Vector2(rules.x, rules.y - Plan.TOWER_Y).dot(Vector2(sin(looks), -cos(looks))) > Plan.TOWER_HALF


func _test_the_exit_is_heard_when_it_turns() -> void:
	var rules := Rules.new(_plan)
	var heard: Array[StringName] = []
	var how_far: Array[float] = []
	rules.sounded.connect(func(what: StringName, how: float) -> void:
		if what in [&"haul", &"lock"]:
			heard.append(what)
			how_far.append(how))
	rules.begin("exit")
	_advance(rules, 3.0)
	_assert(heard.is_empty(), "it should stand still before whoever stands still: %s" % [heard])
	rules.yaw = PI * 0.5
	_advance(rules, 1.1, Vector2(0.0, 1.0))
	_advance(rules, 4.0)
	_assert(heard == [&"haul", &"lock"], "its beginning and its end should be heard once each: %s" % [heard])
	var off := Vector2(rules.x, rules.y - Plan.TOWER_Y).length()
	_assert(not how_far.is_empty() and absf(how_far.back() - off) < 0.1, "and how far off it is: %s, not %.1f" % [how_far, off])
	# From the corridors nobody sees it, and nobody hears it.
	heard.clear()
	rules.begin("doors")
	rules.exit_back = fposmod(rules.exit_back + 90.0, 360.0)
	_advance(rules, 5.0)
	_assert(heard.is_empty(), "out of sight it should not be heard: %s" % [heard])
	_assert(absf(wrapf(rules.exit_back - rules._back_to_player(), -180.0, 180.0)) < 1.0, "but it should have turned: %.0f" % rules.exit_back)


## Straight before the gate its back lies between 0 and 360 degrees: stepping from one side of that to the other with X held
## must not turn the picture in the frame about, nor may letting go.
func _test_the_exit_never_jumps_in_the_frame() -> void:
	var rules := Rules.new(_plan)
	rules.begin("exit")
	rules.x = -1.6
	rules.y = 9.4
	rules.yaw = PI
	rules.exit_back = rules._back_to_player()
	_advance(rules, 0.5)
	rules.holding = true
	_advance(rules, 1.6)
	_assert(rules.goal == "exit" and rules.held > 0.4, "it should be in the frame: %s, %.2f" % [rules.goal, rules.held])
	var before := Side.exit_angle(rules, Side.exit_home(rules))
	var most := 0.0
	var sides := {}
	for i in roundi(9.0 / STEP):
		rules.advance(STEP, Vector2(-1.0 if fmod(i * STEP, 6.0) < 3.0 else 1.0, 0.0))
		var now := Side.exit_angle(rules, Side.exit_home(rules))
		most = maxf(most, absf(wrapf(now - before, -180.0, 180.0)))
		before = now
		sides[signf(rules.x)] = true
	_assert(sides.size() > 1 and rules.holding, "the player should have stepped from one side to the other")
	_assert(most < 6.0, "in the frame it jumped by %.1f degrees" % most)
	rules.holding = false
	_advance(rules, 4.0)
	_assert(rules.exit_back >= 0.0 and rules.exit_back < 360.0, "let go, it should be counted as before: %.0f" % rules.exit_back)


func _test_the_exit_is_put_right_from_the_gate_only() -> void:
	for place: Vector2 in [Vector2(0.0, 2.0), Vector2(5.0, 2.4), Vector2(-5.6, 5.6), Vector2(5.6, 5.8)]:
		var rules := Rules.new(_plan)
		var lines := {}
		rules.begin("exit")
		rules.recall(Rules.LEARNT)
		_advance(rules, 9.0)
		rules.x = place.x
		rules.y = place.y
		rules.yaw = atan2(place.x, Plan.TOWER_Y - place.y)
		_advance(rules, 0.5)
		rules.holding = true
		for i in roundi(4.0 / STEP):
			rules.advance(STEP)
			lines[rules.line()] = true
		_assert(rules.held == 0.0 and rules.aimed.is_empty() and not rules.is_right("exit"), "it was held from the wrong side, at %s" % place)
		_assert(not rules.put_right_by_words("exit"), "words should not do it from there either, at %s" % place)
		_assert(lines.has(&"behind") and rules.hint().is_empty(), "the player should be told to go round, at %s: %s, %s" % [place, lines.keys(), rules.hint()])
	for place: Vector2 in [Vector2(0.0, 9.2), Vector2(5.0, 9.4), Vector2(-5.6, 6.6)]:
		var rules := Rules.new(_plan)
		rules.begin("exit")
		rules.x = place.x
		rules.y = place.y
		rules.yaw = atan2(place.x, Plan.TOWER_Y - place.y)
		_advance(rules, 0.5)
		rules.holding = true
		_advance(rules, Rules.HOLD_SECONDS + 0.2 + Rules.EXIT_TURN)
		_assert(rules.is_right("exit"), "from the gate's side it should come round, at %s" % place)


## The two share a piece of the plan. Whoever stands in the lobby is not in the hall: they neither meet the exit nor hear
## it turn, and nobody speaks to them of either.
func _test_nothing_of_the_hall_is_met_in_the_lobby() -> void:
	var rules := Rules.new(_plan)
	var turned := [false]
	rules.sounded.connect(func(what: StringName, _how: float) -> void: turned[0] = turned[0] or what in [&"haul", &"lock"])
	rules.begin()
	var said := {}
	for i in roundi(16.0 / STEP):
		rules.yaw += 0.9 * STEP
		rules.holding = fmod(i * STEP, 4.0) > 2.0
		rules.advance(STEP, Vector2(0.0, 1.0 if fmod(i * STEP, 3.0) > 1.6 and rules.x < 8.0 else 0.0))
		_assert(rules.in_lobby and not rules.across and rules.aimed.is_empty(), "at (%.1f, %.1f) the hall was met" % [rules.x, rules.y])
		said[rules.line()] = true
	_assert(said.keys().all(func(line: StringName) -> bool: return line in [&"", &"goal"]), "it was spoken of: %s" % [said.keys()])
	_assert(not turned[0], "the exit was heard through the wall")


func _test_the_phone_is_picked_up_where_it_rings() -> void:
	var rules := Rules.new(_plan)
	rules.begin()
	var here: Vector3 = Rules.CALLS[0]
	rules.x = here.x - 4.0
	_assert(not rules.take_phone() and not rules.has_phone, "the phone should be out of reach from afar")
	rules.x = here.x
	rules.y = here.y - 0.6
	_assert(rules.take_phone() and rules.has_phone, "the phone should be in reach from close by")
	_assert(not rules.take_phone(), "there is only one phone")
	# Left lying it is behind a wall, however near, and once that door is shut it rings somewhere else.
	rules.begin()
	rules.x = 9.8
	rules.y = 2.8
	_advance(rules, 2.0 * STEP)
	_assert(Vector2(rules.x - here.x, rules.y - here.y).length() < Rules.CALL_REACH and not rules.take_phone(), "nobody should reach through the wall")
	_assert(rules.call_place == 1 and Vector2(Rules.CALLS[1].x, Rules.CALLS[1].y).distance_to(Vector2(rules.x, rules.y)) > Rules.CALL_REACH, "it should ring further on")


## The same object begins anew: whoever listens stays connected, and nothing of the last walk is left in it.
func _test_a_new_beginning_is_new() -> void:
	var rules := Rules.new(_plan)
	var walker := Walker.new(rules)
	rules.fov = 61.0
	rules.begin("first_wall")
	walker.walk(6, 7)
	_assert(walker.righted.has("first_wall") and rules.look != Looks.NOW and not rules.portals.is_empty(), "the walk before should have changed something: %s" % [walker.righted])
	for start: String in ["", "giant"]:
		rules.begin(start)
		var fresh := Rules.new(_plan)
		fresh.fov = 61.0
		fresh.begin(start)
		for own: Dictionary in rules.get_property_list():
			var its_name: String = own["name"]
			if not int(own["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or rules.get(its_name) is Object or rules.get(its_name) is Callable:
				continue
			_assert(rules.get(its_name) == fresh.get(its_name), "%s should be as new after beginning at '%s'" % [its_name, start])
		_assert(rules.map.seen == fresh.map.seen, "the map should be as new")
		for place: String in Plan.LESSONS:
			_assert(rules.is_right(place) == fresh.is_right(place), "%s should be as new" % place)
	var before := walker.righted.size()
	rules.begin("crooked")
	walker.go(Plan.at(Plan.WAY[1]))
	_assert(walker.righted.size() == before + 1, "whoever listened before should be told still")


func _advance(rules: Rules, seconds: float, wish: Vector2 = Vector2.ZERO) -> void:
	for i in roundi(seconds / STEP):
		rules.advance(STEP, wish, false)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
