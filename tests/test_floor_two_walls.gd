extends SceneTree
## The walls that stand across floor two's corridors (`FloorTwoPlan.WALLED`): in the looks in which one stands nobody gets through,
## in the others there is none. Where a second stands behind the first there is no look without either: it takes two portals.
## Together with those that part the storeys (`BESIDE_SUNK`) they make three mazes out of one, each larger than its way.

const Climber = preload("res://tests/harness/floor_two_climber.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")

## Crossings of the second storey and of the third, whose halves a guest room joins; and how many each has altogether.
const SECOND: Array[Vector2i] = [Vector2i(3, 7)]
const THIRD: Array[Vector2i] = [Vector2i(-4, 7), Vector2i(-4, 5)]
const CROSSINGS := [17, 34]

var failures := 0


func _init() -> void:
	for id: String in Plan.WALLED:
		_test_nobody_gets_through_without(id)
	_test_two_walls_take_two_portals()
	_test_it_is_open_from_behind_as_well()
	_test_the_storeys_are_apart()
	_test_nobody_stays_in_a_wall()
	quit(failures)
	if failures == 0:
		print("floor two walls tests passed")


## Before the wall `id`, this far off, looking at it.
func _before(id: String, off: float) -> Climber:
	var climber := Climber.new(Plan.BEHIND_WALL.get(id, id))
	climber.rules.recall(["lesson", "walk", "x", "hold", "go"])
	if Plan.BEHIND_WALL.has(id):
		climber.rules.places.walls[Plan.BEHIND_WALL[id]] = Places.Side.RIGHT
	climber.rules.look = _where_it_stands(climber.rules, id)
	_stand_before(climber, id, -off)
	return climber


## A look in which the wall is there.
func _where_it_stands(rules: Rules, id: String) -> int:
	for look: int in [Looks.NOW] + Looks.IN_TURN:
		if rules.is_wrong_in(id, look):
			return look
	return Looks.NOW


## At the wall `id`, `along` its way from it, looking at it.
func _stand_before(climber: Climber, id: String, along: float) -> void:
	var wall := Plan.side_way(id)
	var way := Climber.flat(wall.basis.y) * -signf(along)
	climber.stand(Climber.flat(wall * Vector3(0.0, along, 0.0)), atan2(-way.x, way.y))
	climber.hold(false, 0.3)


func _is_through(climber: Climber, id: String) -> bool:
	return (Plan.side_way(id).affine_inverse() * Vector3(climber.rules.x, climber.rules.y, 0.0)).y > Plan.SHUTTER + Plan.BODY


func _test_nobody_gets_through_without(id: String) -> void:
	var climber := _before(id, 1.6)
	check(climber.rules.aimed == id, "%s: one stands before it, not before '%s'" % [id, climber.rules.aimed])
	climber.walk(2.0)
	check(not _is_through(climber, id), id + ": nobody walks through a wall")
	_stand_before(climber, id, Plan.SHUTTER + 1.0)
	climber.walk(2.0)
	check((Plan.side_way(id).affine_inverse() * Vector3(climber.rules.x, climber.rules.y, 0.0)).y > Plan.SHUTTER, id + ": from behind neither")
	_check_all(climber, id)


## Every look has one of the two: whoever goes through a portal past the first stands before the second, and opens another there.
func _test_two_walls_take_two_portals() -> void:
	var climber := _before("second_wall", 1.6)
	var rules := climber.rules
	for look in Looks.NAMES.size():
		check(rules.is_wrong_in("second_wall", look) != rules.is_wrong_in("third_wall", look), "one of the two should stand in look %d" % look)
	check(climber.open(), "some look should be without the first")
	climber.walk(3.0)
	check(_is_through(climber, "second_wall") and not _is_through(climber, "third_wall"), "through the first portal one comes as far as the second wall")
	_stand_before(climber, "third_wall", -1.3)
	check(rules.aimed == "third_wall", "that is before the player now, not '%s'" % rules.aimed)
	check(climber.open(), "and some other look should be without it")
	climber.walk(4.0)
	check(_is_through(climber, "third_wall"), "through both one comes out behind, not at (%.1f, %.1f)" % [rules.x, rules.y])
	_check_all(climber, "two walls")


func _test_it_is_open_from_behind_as_well() -> void:
	var climber := _before("first_wall", 1.6)
	check(climber.open(), "some look should be without it")
	climber.walk(1.6)
	check(_is_through(climber, "first_wall"), "one should come through")
	climber.rules.yaw += PI
	climber.walk(1.8)
	check(not _is_through(climber, "first_wall"), "and back again, not stay at (%.1f, %.1f)" % [climber.rules.x, climber.rules.y])
	_check_all(climber, "back again")


## From storey to storey there is no way on foot, and each has more to it than the way through.
## Through a portal close before a wall one may come out where there is only the wall in the other look.
func _test_nobody_stays_in_a_wall() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var tried := 0
	for look in Looks.NAMES.size():
		var climber := Climber.new("maze")
		var rules := climber.rules
		rules.look = look
		for step in 300:
			var cell: Vector2i = Plan.WAY[dice.randi() % Plan.WAY.size()]
			var free := Plan.at(cell) + Vector2(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.7, 0.7))
			var from := free + Vector2.from_angle(dice.randf_range(-PI, PI)) * dice.randf_range(0.05, 0.35)
			if not rules._free(free.x, free.y, rules._ways()) or rules._free(from.x, from.y, rules._ways()):
				continue
			tried += 1
			climber.stand(from, dice.randf_range(-PI, PI))
			for wait in 20:
				climber.tick()
			check(rules._free(rules.x, rules.y, rules._ways()), "whoever is in a wall gets out of it: %s, look %d" % [from, look])
			check(from.distance_to(Vector2(rules.x, rules.y)) < 0.4, "and no farther than out of it: %.2f m from %s" % [from.distance_to(Vector2(rules.x, rules.y)), from])
	check(tried > 100, "enough places in walls were tried: %d" % tried)


func _test_the_storeys_are_apart() -> void:
	var plan := Plan.new()
	var second := _reached(plan, SECOND)
	var third := _reached(plan, THIRD)
	check([second.size(), third.size()] == CROSSINGS, "each storey should be a maze of its own: %d and %d crossings" % [second.size(), third.size()])
	for cell: Vector2i in second:
		check(not third.has(cell), "%s belongs to two storeys" % cell)


## Every crossing one gets to on foot from one of `from`, with the walls between the storeys standing.
func _reached(plan: Plan, from: Array[Vector2i]) -> Dictionary:
	var parted := {}
	for id: String in Plan.BESIDE_SUNK:
		parted[_edge(Plan.BESIDE_SUNK[id][0], Plan.BESIDE_SUNK[id][1])] = true
	var found := {}
	var open := from.duplicate()
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		found[cell] = true
		for heading in 4:
			var lane := plan.leaving(cell, heading)
			if lane == null or lane.id == "road" or parted.has(_edge(cell, heading)):
				continue
			var next := lane.to_cell if lane.from_cell == cell else lane.from_cell
			if not found.has(next) and not open.has(next):
				open.append(next)
	return found


static func _edge(cell: Vector2i, heading: int) -> Array:
	var other := cell + Vector2i(Plan.HEADINGS[heading])
	return [cell, other] if cell < other else [other, cell]


func _check_all(climber: Climber, what: String) -> void:
	for failed in climber.failed:
		check(false, "%s: %s" % [what, failed])


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
