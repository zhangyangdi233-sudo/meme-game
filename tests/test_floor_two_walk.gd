extends SceneTree
## Floor two walked from every place one may skip to, and through its rooms and round its corners. Nobody gets
## past a wrong place without the X-ray, not even at a run, nor out of the hall or back into the lobby.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Climber = preload("res://tests/harness/floor_two_climber.gd")
const Walker = preload("res://tests/harness/floor_two_walker.gd")

## They may be skipped to, but nothing in them has to be put right to go on.
const SIDE_WAYS := ["narrow", "maze"]
const SOON := 12.0

var _failures: Array[String] = []
var _plan := Plan.new()


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_every_place_can_be_skipped_to()
	_test_nothing_opens_without_the_xray()
	_test_the_lobby_is_left_for_good()
	_test_whoever_is_put_into_the_lobby_is_not_stuck()
	_test_the_hall_is_walked_all_round()
	_test_the_empty_room_is_walked_through()
	_test_what_stands_out_is_walked_round()
	_test_no_corner_catches_whoever_walks_along_a_wall()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two walk tests passed")
	quit(0 if _failures.is_empty() else 1)


## Whoever skips stands before a place with everything before it done, and gets through with the X-ray, films and all. From the lobby on
## the whole way is walked in `test_floor_two_storeys.gd`.
func _test_every_place_can_be_skipped_to() -> void:
	for start: String in Rules.STARTS:
		var climber := Climber.new(start)
		var rules := climber.rules
		_assert(rules.has_phone, "%s: whoever skips has the phone already" % start)
		for place: String in Rules.STARTS:
			if place == start:
				break
			_assert(place in SIDE_WAYS or rules.is_right(place), "%s: %s lies before it and should be right" % [start, place])
		if start == "narrow":
			continue
		if start == "exit":
			_assert(climber.go(Vector2(0.0, 9.1)) and climber.go(Vector2(0.0, 5.8)) and rules.done, "exit: it should be reached, not (%.1f, %.1f)" % [rules.x, rules.y])
			continue
		if Plan.PASSAGES.has(start):
			_assert(_climbs(climber, start), "%s: one should get up there, not stand at (%.1f, %.1f)" % [start, rules.x, rules.y])
			continue
		var corner := int(Rules.STARTS[start][3])
		for next in range(corner + 1, corner + 4):
			if Climber.STOREYS.any(func(storey: Array) -> bool: return corner >= int(storey[0]) - 1 and corner <= int(storey[1]) and next <= int(storey[1])):
				_assert(climber.go(Plan.at(Plan.WAY[next])), "%s: the way on should be open, not end at (%.1f, %.1f)" % [start, rules.x, rules.y])
		if start == "first_wall":
			# Behind it is the wall with the way up.
			_assert(climber.go(Vector2(5.1, 36.0)), "first_wall: the way on should be open, not end at (%.1f, %.1f)" % [rules.x, rules.y])
		if start != "maze":
			_assert(rules.fixed_count > 0, "%s: it should have been put right on the way" % start)
		for failed in climber.failed:
			_assert(false, "%s: %s" % [start, failed])


func _climbs(climber: Climber, place: String) -> bool:
	climber.rules.yaw = Plan.PASSAGES[place][1]
	for step in 400:
		if climber.rules.before_wall() == place:
			break
		climber.tick(Vector2(0.0, 1.0 if place == "doors" else 0.0))
	return climber.climb(place)


func _test_nothing_opens_without_the_xray() -> void:
	for start: String in ["crooked", "road", "doors", "turning", "exit"]:
		var rules := Rules.new(_plan)
		var walker := Walker.new(rules)
		walker.uses_xray = false
		walker.patience = SOON
		rules.begin(start)
		var corner := int(Rules.STARTS[start][3])
		var through := walker.finish() if start == "exit" else walker.walk(corner + 1, mini(corner + 2, Plan.WAY.size() - 1))
		_assert(not through and not rules.is_right(start), "%s should not be passed without the X-ray" % start)


## The door gives way to whoever walks at it from inside and stays open: one can go back for the phone. It falls shut once
## they are well away and look elsewhere, and from the maze nobody opens it.
func _test_the_lobby_is_left_for_good() -> void:
	var rules := Rules.new(_plan)
	var heard: Array[StringName] = []
	var how_far := [0.0]
	rules.sounded.connect(func(what: StringName, how: float) -> void:
		if what in [&"lobby_opens", &"lobby_shuts"]:
			heard.append(what)
			how_far[0] = how)
	rules.begin()
	_push(rules, Vector2.LEFT, 3.0)
	_assert(rules.in_lobby and rules.x > Plan.LOBBY.position.x, "the way back should be shut: %.1f" % rules.x)
	_push(rules, Vector2.RIGHT, 0.35)
	_assert(rules.lobby_door == 0.0, "from afar the door should not move, at %.1f" % rules.x)
	rules.x = 8.7
	rules.yaw = 0.0
	for i in 10:
		rules.advance(Walker.STEP, Vector2(1.0, 0.0))
	_assert(rules.lobby_door == 0.0 and rules.velocity_x > 0.5, "nor for whoever only passes it")
	_push(rules, Vector2.RIGHT, 0.2)
	_assert(rules.lobby_door > 0.0 and rules.lobby_door < 0.5, "it should give way to whoever walks at it: %.2f" % rules.lobby_door)
	_push(rules, Vector2.LEFT, 4.0)
	_assert(rules.in_lobby and rules.lobby_door == 1.0, "and stay open: %.2f" % rules.lobby_door)
	_push(rules, Vector2.RIGHT, 4.0)
	_assert(not rules.in_lobby and rules.x > Plan.at(Plan.WAY[0]).x, "one should get out by it: %.1f" % rules.x)
	_push(rules, Vector2.ZERO, 4.0)
	_assert(rules.lobby_door == 1.0 and rules.call_place == 0, "it should wait for whoever only stands before it")
	_push(rules, Vector2.LEFT, 1.5)
	_assert(rules.in_lobby and rules.take_phone(), "one should get back in to the phone, not stay at %.1f" % rules.x)
	_push(rules, Vector2.RIGHT, 2.0)
	rules.places.twist_times["crooked"] = 99.0
	# Backwards into the corridor, the eye on the door.
	rules.yaw = PI * 0.5
	for i in 120:
		if rules.x > Rules.LEFT_BEHIND_X + 1.0:
			break
		rules.advance(Walker.STEP, Vector2(0.0, -1.0))
	_assert(rules.x > Rules.LEFT_BEHIND_X and rules.lobby_door == 1.0, "nobody should see it fall: at %.1f it is %.2f" % [rules.x, rules.lobby_door])
	_assert(heard == [&"lobby_opens"], "until then nothing else should be heard of it: %s" % [heard])
	rules.yaw = -PI * 0.5
	rules.advance(Walker.STEP)
	_assert(rules.lobby_door < 1.0, "it should fall once they look elsewhere")
	_push(rules, Vector2.LEFT, 0.7, true)
	_push(rules, Vector2.LEFT, 1.5)
	_assert(rules.lobby_door == 1.0, "whoever is back in time should catch it: %.2f" % rules.lobby_door)
	_push(rules, Vector2.RIGHT, 2.5)
	_push(rules, Vector2.ZERO, 2.0)
	_assert(rules.lobby_door == 0.0 and heard == [&"lobby_opens", &"lobby_shuts"], "it should fall shut in the end: %.2f, %s" % [rules.lobby_door, heard])
	_assert(how_far[0] > 3.0, "well behind them, not %.1f m" % how_far[0])
	for aside: float in [-0.4, 0.0, 0.4]:
		_push(rules, Vector2(-1.0, aside), 3.0)
	_assert(not rules.in_lobby and rules.x > Plan.SIDE_WAY_X and rules.lobby_door == 0.0, "from the maze it should stay shut: %.1f" % rules.x)


## Whoever hands the player over has a body of its own, 0.27 m wide to each side. Wherever that could stand, these rules
## have to let them go on; and nowhere do they let them out through a wall.
func _test_whoever_is_put_into_the_lobby_is_not_stuck() -> void:
	var rules := Rules.new(_plan)
	var stands := Plan.LOBBY.grow(-0.27)
	for i in 6:
		for j in 6:
			var place := stands.position + stands.size * Vector2(i, j) / 5.0
			if place.distance_to(place.clamp(Plan.LOBBY_BOX.position, Plan.LOBBY_BOX.end)) < 0.27:
				continue
			rules.begin()
			rules.x = place.x
			rules.y = place.y
			for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.LEFT]:
				_push(rules, way, 0.5)
				_assert(rules.in_lobby and Plan.LOBBY.has_point(Vector2(rules.x, rules.y)), "from %s it leads out to (%.1f, %.1f)" % [place, rules.x, rules.y])
			var walker := Walker.new(rules)
			walker.uses_xray = false
			walker.patience = 6.0
			_assert(walker.go(Plan.LOBBY.get_center()) and walker.go(Plan.at(Plan.WAY[0])), "from %s one should get out, not stick at (%.2f, %.2f)" % [place, rules.x, rules.y])


## Round the well both ways, and out of the hall by neither of its side mouths.
func _test_the_hall_is_walked_all_round() -> void:
	var ring: Array[Vector2] = [Vector2(6.8, 9.3), Vector2(6.8, 1.2), Vector2(-6.8, 1.2), Vector2(-6.8, 9.3), Vector2(6.8, 9.3)]
	var rules := Rules.new(_plan)
	var walker := Walker.new(rules)
	walker.uses_xray = false
	walker.patience = SOON
	rules.begin("exit")
	for corner in ring:
		_assert(walker.go(corner), "on the way to %s one should not stick at (%.1f, %.1f)" % [corner, rules.x, rules.y])
	ring.reverse()
	for corner in ring:
		_assert(walker.go(corner), "on the way back to %s one should not stick at (%.1f, %.1f)" % [corner, rules.x, rules.y])
	for mouth: Vector2 in [Vector2(Plan.HALL_X, Plan.RIGHT_WAY_Y), Vector2(-Plan.HALL_X, Plan.LEFT_WAY_Y)]:
		for aside: float in [-0.5, 0.0, 0.5]:
			walker.go(Vector2(mouth.x - signf(mouth.x), mouth.y + aside))
			_push(rules, Vector2(signf(mouth.x), 0.0), 2.0)
			_assert(absf(rules.x) < Plan.HALL_X + 0.4 and not rules.in_lobby, "the mouth at %s should be shut: %.1f" % [mouth, rules.x])


## One gets into every corner of it and out again. Meanwhile the phone's map gains nothing.
func _test_the_empty_room_is_walked_through() -> void:
	var rules := Rules.new(_plan)
	var walker := Walker.new(rules)
	walker.uses_xray = false
	walker.patience = SOON
	rules.begin("maze")
	_assert(walker.go(Vector2(3.0, 28.05)), "one should get in, not stick at (%.1f, %.1f)" % [rules.x, rules.y])
	var seen := rules.map.seen.duplicate()
	for place: Vector2 in [
		Vector2(3.2, 31.0), Vector2(3.0, 28.2), Vector2(0.9, 28.2), Vector2(0.9, 31.0), Vector2(-1.5, 31.0), Vector2(-3.1, 30.0), Vector2(-3.1, 28.0),
		Vector2(-1.7, 27.9), Vector2(-1.8, 25.0), Vector2(-3.3, 25.0), Vector2(-1.8, 25.0), Vector2(-1.7, 27.9), Vector2(0.6, 27.6), Vector2(0.6, 24.8),
		Vector2(3.4, 24.8), Vector2(3.4, 28.05),
	]:
		_assert(walker.go(place), "on the way to %s one should not stick at (%.1f, %.1f)" % [place, rules.x, rules.y])
		_assert(_plan.ground(rules.x, rules.y) == Plan.Ground.UNMAPPED, "one should be in the room, not at (%.1f, %.1f)" % [rules.x, rules.y])
	_assert(rules.map.seen == seen and not rules.map.shows(3.0, 28.05), "it is on no map")
	_assert(walker.go(Plan.at(Vector2i(1, 5))) and walker.go(Plan.at(Vector2i(1, 6))), "one should get out again")


## By whoever only holds W, however close to either wall they walk: along the wall they are led past its front, and it
## leaves the turn into every other corridor free. The monkeys stand in the corners of nobody's way.
func _test_what_stands_out_is_walked_round() -> void:
	var rules := Rules.new(_plan)
	rules.begin("exit")
	for row: Array in Plan.LANDMARKS + Plan.STATUES:
		if row.size() == 5 and row[4] <= 0.0:
			continue
		var at := Plan.at(Vector2i(row[1], row[2]))
		var open := range(4).filter(func(heading: int) -> bool:
			var out: Vector2 = at + Plan.HEADINGS[heading] * (Plan.HALF + 0.1)
			return _plan.ground(out.x, out.y) != Plan.Ground.WALL
		)
		for from: int in open:
			for to: int in open:
				for off: float in [-0.45, 0.0, 0.45]:
					_assert(from == to or _passes(rules, at, from, to, off), "%s at %s: stuck from %d to %d, %.2f m off the middle" % [row[0], at, from, to, off])
		if row.size() == 4:
			rules.x = at.x
			rules.y = at.y
			_push(rules, Vector2.ONE.rotated(Plan.statue_turn(row)), 2.0)
			var off := (Plan.statue(row) - Vector2(rules.x, rules.y)).abs()
			_assert(maxf(off.x, off.y) > 0.15 + 0.1, "%s should be stood before, not walked into: %s" % [row[0], off])


## Walks into a junction from one side and out at another, turning where its middle is or where something stops them. Into
## a hotel room one only gets by its door, so whoever comes from there has gone in first.
func _passes(rules: Rules, at: Vector2, from: int, to: int, off: float) -> bool:
	var goes := Plan.HEADINGS[to]
	var way := -Plan.HEADINGS[from]
	var start := at - way * 2.0 + Vector2(way.y, -way.x) * off
	rules.x = start.x
	rules.y = start.y
	if _plan.ground(start.x, start.y) in [Plan.Ground.STRETCHED, Plan.Ground.GIANT]:
		rules.x = at.x
		rules.y = at.y
		if not Walker.new(rules).go(start) or rules.room.is_empty():
			return false
	for i in roundi(4.0 / Walker.STEP):
		var here := Vector2(rules.x, rules.y) - at
		if way != goes and (here.dot(way) > -0.05 or i > 90):
			way = goes
		if here.dot(goes) > 1.6:
			return true
		rules.yaw = atan2(-way.x, way.y)
		rules.advance(Walker.STEP, Vector2(0.0, 1.0))
	return false


## Along a wall and a little askew past every corridor that opens in it: the far corner must not stop the player dead.
func _test_no_corner_catches_whoever_walks_along_a_wall() -> void:
	var rules := Rules.new(_plan)
	rules.begin("exit")
	for cell: Vector2i in _plan.junctions:
		var at := Plan.at(cell)
		var open := range(4).map(func(heading: int) -> bool:
			var out: Vector2 = at + Plan.HEADINGS[heading] * (Plan.HALF + 0.1)
			return _plan.ground(out.x, out.y) in [Plan.Ground.ROAD, Plan.Ground.UNMAPPED]
		)
		for from in 4:
			var to := (from + 2) % 4
			for beside: int in [(from + 1) % 4, (from + 3) % 4]:
				if not (open[from] and open[to] and open[beside]):
					continue
				var goes := Plan.HEADINGS[to]
				var way := goes.slerp(Plan.HEADINGS[beside], 0.03)
				var start := at - goes * 1.5 + Plan.HEADINGS[beside] * (Plan.HALF - Plan.BODY)
				rules.x = start.x
				rules.y = start.y
				rules.yaw = atan2(-way.x, way.y)
				for i in roundi(1.5 / Walker.STEP):
					rules.advance(Walker.STEP, Vector2(0.0, 1.0))
				_assert((Vector2(rules.x, rules.y) - at).dot(goes) > 1.4, "%s: caught on the corner from %d to %d" % [cell, from, to])


## Walks one way on the plan, whatever is in it.
func _push(rules: Rules, way: Vector2, seconds: float, running: bool = false) -> void:
	if way != Vector2.ZERO:
		rules.yaw = atan2(-way.x, way.y)
	for i in roundi(seconds / Walker.STEP):
		rules.advance(Walker.STEP, Vector2(0.0, 1.0 if way != Vector2.ZERO else 0.0), running)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
