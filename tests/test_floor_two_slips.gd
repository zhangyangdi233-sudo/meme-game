extends SceneTree
## What is something else for a moment on floor two: medicine in the first drinks machine, red water at the next, the hospital's
## trolley. By the plan and the rules alone, without a picture.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")

const STEP := 1.0 / 60.0

var _failures: Array[String] = []
var _plan := Plan.new()
var _told: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_the_first_machine_sells_medicine()
	_test_whoever_goes_away_finds_drinks()
	_test_the_next_one_runs_red_and_never_did()
	_test_whoever_looks_away_finds_no_water()
	_test_they_stand_in_dead_ends()
	_test_the_cart_is_a_trolley_once()
	_test_nothing_slips_for_whoever_begins_behind_it()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two slips tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_the_first_machine_sells_medicine() -> void:
	var rules := _rules()
	var slips := _slips()
	slips.hits = [[0.4, 1.0, "bin"], [1.0, 0.6, "bottle"], [1.4, 0.8, "floor"]]
	_stand_before(rules, slips, 0, Slips.MEDICINE_FROM + 1.0, 1.0)
	_assert(not slips.is_busy(), "from far down the corridor it is a drinks machine")
	_stand_before(rules, slips, 0, 3.0, 1.0, true)
	_assert(not slips.is_busy(), "nothing should happen behind the player's back")
	var machine := slips.machines[0]
	var lit := []
	var changed_at := -1.0
	var stood := 0.0
	_put_before(rules, slips, 0, 3.0)
	for tick in roundi((Slips.FALLS_FROM - 0.2) / STEP):
		var was := machine.medicine
		slips.advance(STEP, rules)
		if machine.medicine and not was:
			changed_at = machine.light
		if machine.medicine and machine.light == 1.0:
			stood += STEP
		lit.append(machine.light)
	_assert(changed_at == 0.0, "the drinks should go while the tubes are out, not at %.2f" % changed_at)
	_assert(lit.max() == 1.0 and lit.min() == 0.0, "the tubes should flicker")
	_assert(machine.medicine and machine.fall < 0.0, "at first the medicine only stands there")
	_assert(stood > 2.5, "there is time to see what stands there: %.1f s in full light" % stood)
	_assert(not slips.machines[1].medicine, "the other machine is as it was")
	_stand_before(rules, slips, 0, 2.0, 0.2 + slips.fall_lasts() + 0.5)
	_assert(machine.fall > slips.fall_lasts(), "then it falls")
	_assert(_told.count("bottle_on_bin") == 1 and _told.count("bottle_on_bottle") == 1 and _told.count("bottle_on_floor") == 1, "every blow should be heard once: %s" % [_told])
	_stand_before(rules, slips, 0, 2.0, Slips.CHOKED_FOR - 1.0)
	_assert(machine.medicine and machine.light == 1.0, "the mouth stays full for a while")
	_stand_before(rules, slips, 0, 2.0, 3.0)
	_assert(not machine.medicine and machine.fall < 0.0 and machine.light == 1.0 and not slips.is_busy(), "before their eyes it is a drinks machine again")
	_stand_before(rules, slips, 0, 2.0, 6.0)
	_stand_before(rules, slips, 0, 2.0, 6.0, true)
	_stand_before(rules, slips, 0, 2.0, 6.0)
	_assert(not slips.is_busy(), "and as long as they do not go away nothing more happens")


func _test_whoever_goes_away_finds_drinks() -> void:
	var rules := _rules()
	var slips := _slips()
	slips.hits = [[0.4, 1.0, "bin"], [30.0, 0.6, "bottle"]]
	_stand_before(rules, slips, 0, 3.0, Slips.FALLS_FROM + 0.5)
	_assert(slips.machines[0].medicine and slips.is_busy(), "it sells medicine")
	_stand_before(rules, slips, 0, 3.0, Slips.FORGOTTEN_AFTER + 0.5, true)
	_assert(not slips.machines[0].medicine and not slips.is_busy(), "behind their back it is a drinks machine again")


func _test_the_next_one_runs_red_and_never_did() -> void:
	for which in 2:
		# The second time is the second time: at the other machine, or back at the same one.
		var name_ := "machine %d the second time: " % which
		var rules := _rules()
		var slips := _slips()
		_see_medicine(rules, slips)
		_assert(not slips.is_busy(), name_ + "the first time is over")
		_stand_before(rules, slips, which, Slips.WATER_FROM + 0.5, 1.0)
		_assert(not slips.is_busy(), name_ + "from afar it is only a machine")
		_told.clear()
		_stand_before(rules, slips, which, 2.2, 7.0)
		var machine := slips.machines[which]
		_assert(machine.water > 0.7 and machine.pool > 0.2, name_ + "near it the water should run")
		_assert(not machine.medicine, name_ + "it is drinks behind the water")
		_assert(_told.has("water"), name_ + "the water should be heard")
		_stand_before(rules, slips, which, 2.2, Slips.WATER_OVER - 6.0)
		_assert(machine.water < 0.0 and machine.pool < 0.0 and machine.light == 1.0, name_ + "then there never was any")
		_assert(_told.count("never_was") == 1, name_ + "and that is heard once")
		_stand_before(rules, slips, which, 2.2, 10.0)
		_stand_before(rules, slips, 1 - which, 2.2, 5.0)
		_assert(not slips.is_busy() and slips.machines.all(func(one: Slips.Machine) -> bool: return not one.medicine and one.water < 0.0), name_ + "it should not come again")


func _test_whoever_looks_away_finds_no_water() -> void:
	var rules := _rules()
	var slips := _slips()
	_see_medicine(rules, slips)
	_stand_before(rules, slips, 1, 2.2, 4.0)
	_assert(slips.machines[1].water > 0.2, "the water runs")
	_stand_before(rules, slips, 1, 2.2, Slips.LOOKED_AWAY + 0.2, true)
	_assert(slips.machines[1].water < 0.0, "whoever turns away should find it dry")


## Neither stands where one has to pass: at the end of a dead end each, and in sight only of who goes there.
func _test_they_stand_in_dead_ends() -> void:
	for row: Array in Slips.MACHINES:
		var middle := Plan.at(row[0])
		var open := 0
		for side in 4:
			var beside: Vector2 = middle + Plan.HEADINGS[side] * 1.4
			if _plan.ground(beside.x, beside.y) != Plan.Ground.WALL:
				open += 1
		_assert(open == 1, "the machine at %s stands in a dead end: %d ways" % [row[0], open])
		_assert(not Plan.WAY.has(row[0]), "the machine at %s is off the way" % [row[0]])


func _test_the_cart_is_a_trolley_once() -> void:
	var rules := _rules()
	var slips := _slips()
	_stand(rules, slips, Vector2(-15.3, 38.25), PI * 0.5, 1.0)
	_assert(not slips.trolley and slips.cart_light == 1.0, "from the crossing before it, it is a linen cart")
	var in_the_dark := false
	rules.x = -16.4
	for tick in roundi((float(Slips.CART_BLINK.back()[0]) + 0.3) / STEP):
		var was := slips.trolley
		slips.advance(STEP, rules)
		if slips.trolley and not was:
			in_the_dark = slips.cart_light == 0.0
	_assert(in_the_dark, "it should change while its lamp is out")
	_assert(slips.trolley and slips.cart_light == 1.0, "then it stands there, lit")
	_assert(_told.has("glass"), "its bottles should be heard")
	_stand(rules, slips, Vector2(-15.3, 38.25), -PI * 0.5, 2.0)
	_assert(slips.trolley, "it should not change back at once")
	_stand(rules, slips, Vector2(-12.0, 38.25), -PI * 0.5, 5.0)
	_assert(not slips.trolley, "behind the player's back it is the hotel's again")
	_stand(rules, slips, Vector2(-17.6, 38.25), PI * 0.5, 3.0)
	_assert(not slips.trolley and slips.cart_light == 1.0, "and stays it")


func _test_nothing_slips_for_whoever_begins_behind_it() -> void:
	var rules := _rules()
	var slips := _slips()
	slips.begin(true)
	_stand_before(rules, slips, 0, 3.0, 3.0)
	_stand_before(rules, slips, 1, 2.2, 3.0)
	_stand(rules, slips, Vector2(-17.6, 38.25), PI * 0.5, 3.0)
	_assert(not slips.is_busy() and not slips.trolley and not slips.machines[0].medicine, "nothing should change")


func _rules() -> Rules:
	var rules := Rules.new(_plan)
	rules.begin("maze")
	return rules


func _slips() -> Slips:
	var slips := Slips.new(_plan)
	_told.clear()
	slips.sounded.connect(func(what: StringName, _place: Vector3, _how: float) -> void: _told.append(String(what)))
	return slips


## All of the first time, and then away from it.
func _see_medicine(rules: Rules, slips: Slips) -> void:
	_stand_before(rules, slips, 0, 3.0, 14.0)
	_stand(rules, slips, Vector2(5.1, 28.05), 0.0, Slips.FORGOTTEN_AFTER + 0.5)


## Before a machine, `off` metres from the middle of its crossing, looking at it or (`away`) with the back to it.
func _put_before(rules: Rules, slips: Slips, which: int, off: float, away := false) -> void:
	var machine := slips.machines[which]
	var at := machine.at + machine.looks * off
	var way := machine.looks if away else -machine.looks
	rules.x = at.x
	rules.y = at.y
	rules.yaw = atan2(-way.x, way.y)


func _stand_before(rules: Rules, slips: Slips, which: int, off: float, seconds: float, away := false) -> void:
	_put_before(rules, slips, which, off, away)
	for tick in roundi(seconds / STEP):
		slips.advance(STEP, rules)


func _stand(rules: Rules, slips: Slips, at: Vector2, yaw: float, seconds: float) -> void:
	rules.x = at.x
	rules.y = at.y
	rules.yaw = yaw
	for tick in roundi(seconds / STEP):
		slips.advance(STEP, rules)


func _assert(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
