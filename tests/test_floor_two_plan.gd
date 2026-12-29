extends SceneTree
## Floor two's plan and the phone's map of it: the way through hangs together, the signs stand at its corners and the map
## only ever shows what has been in sight.

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Map = preload("res://scripts/world/floor_two/floor_two_map.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var plan := Plan.new()
	_test_the_way_hangs_together(plan)
	_test_signs_stand_at_corners_and_tell_the_way(plan)
	_test_the_lamps_hang_on_walls(plan)
	_test_things_stand_at_walls_without_a_door(plan)
	_test_the_monkeys_stand_in_corners(plan)
	_test_the_lobby_is_shut_off_from_the_hall(plan)
	_test_the_empty_room_is_on_no_map(plan)
	_test_the_map_shows_what_was_seen(plan)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two plan tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_the_way_hangs_together(plan: Plan) -> void:
	_assert(plan.corridors.size() == 100, "the maze should have its 100 corridors, not %d" % plan.corridors.size())
	var met := {}
	for corner in range(1, Plan.WAY.size()):
		var from := Plan.at(Plan.WAY[corner - 1])
		var to := Plan.at(Plan.WAY[corner])
		_assert(is_equal_approx(from.x, to.x) or is_equal_approx(from.y, to.y), "leg %d should run straight" % corner)
		_assert(plan.junctions.has(Plan.WAY[corner]), "the way should turn where corridors meet: %s" % Plan.WAY[corner])
		var steps := ceili(from.distance_to(to) / 0.2)
		for step in steps + 1:
			var at := from.lerp(to, float(step) / steps)
			var ground := plan.ground(at.x, at.y)
			_assert(ground != Plan.Ground.WALL, "a wall stands on leg %d at %s" % [corner, at])
			met[ground] = true
	for changing: Plan.Ground in [
		Plan.Ground.CROOKED, Plan.Ground.STRETCHED, Plan.Ground.VANISHING, Plan.Ground.UPSIDE, Plan.Ground.GIANT, Plan.Ground.DOORS,
	]:
		_assert(met.has(changing), "every lesson should lie on the way, %d does not" % changing)
	_assert(not met.has(Plan.Ground.NARROWING), "the narrow corridor is a dead end, not the way")


func _test_signs_stand_at_corners_and_tell_the_way(plan: Plan) -> void:
	var lying := 0
	for row: Array in Plan.SIGNS:
		var cell := Vector2i(row[0], row[1])
		_assert(plan.junctions.has(cell), "a sign hangs where nothing meets: %s" % cell)
		lying += 1 if row[3] != row[4] else 0
		var corner := Plan.WAY.find(cell)
		if corner < 1 or corner + 1 >= Plan.WAY.size():
			continue
		var came := (Plan.at(cell) - Plan.at(Plan.WAY[corner - 1])).normalized()
		if came.dot(Plan.HEADINGS[row[2]]) < 0.9:
			continue
		var on := (Plan.at(Plan.WAY[corner + 1]) - Plan.at(cell)).normalized()
		var says: Vector2 = {"ahead": came, "left": Vector2(-came.y, came.x), "right": Vector2(came.y, -came.x)}[row[3]]
		_assert(says.dot(on) > 0.9, "the sign at %s should tell the way once X has righted it" % cell)
	_assert(lying > 0 and lying < Plan.SIGNS.size(), "some signs lie and some do not")


## The exit lamps are low on a wall, whichever way they point: wall behind them over all their length, corridor before them.
func _test_the_lamps_hang_on_walls(plan: Plan) -> void:
	for index in Plan.SIGNS.size():
		for way: String in [Plan.SIGNS[index][3], Plan.SIGNS[index][4]]:
			var hangs := Plan.sign_at(index, way)
			_assert(hangs.origin.z > 0.15 and hangs.origin.z < 0.5, "lamp %d should be just above the skirting: %.2f m" % [index, hangs.origin.z])
			for along: float in [-0.24, 0.0, 0.24]:
				var behind := hangs * Vector3(along, 0.06, 0.0)
				var before := hangs * Vector3(along, -0.20, 0.0)
				_assert(plan.ground(behind.x, behind.y) == Plan.Ground.WALL, "lamp %d (%s) has no wall behind it at %s" % [index, way, behind])
				_assert(plan.ground(before.x, before.y) != Plan.Ground.WALL, "lamp %d (%s) looks into a wall at %s" % [index, way, before])


func _test_things_stand_at_walls_without_a_door(plan: Plan) -> void:
	var met := {}
	for row: Array in Plan.LANDMARKS:
		var cell := Vector2i(row[1], row[2])
		_assert(row.size() == 5 and plan.junctions.has(cell), "%s stands where nothing meets: %s" % [row[0], cell])
		# The thinnest walls, those of the empty room, are 0.2 m.
		var behind: Vector2 = Plan.at(cell) + Plan.HEADINGS[row[3]] * (Plan.HALF + 0.1)
		_assert(plan.ground(behind.x, behind.y) == Plan.Ground.WALL, "the %s at %s stands in a way" % [row[0], cell])
		_assert(row[4] >= 0.0 and row[4] < Plan.HALF, "the %s at %s should leave room to pass" % [row[0], cell])
		if row[0] == "vending":
			_assert(_is_dead_end(plan, cell), "the drinks machine at %s should stand where a corridor ends" % cell)
		if row[0] in ["vending", "cart"]:
			met[cell] = row[0]
	_assert(met.values().count("vending") == 2 and met.values().count("cart") == 1, "there are two machines and a cart: %s" % met)


## Whether nobody comes by here who only wants to get to the exit: one corridor leads here and none further.
func _is_dead_end(plan: Plan, cell: Vector2i) -> bool:
	return not Plan.WAY.has(cell) and plan.junctions[cell].size() == 1


## By the wall straight on, and in a real corner but where a corridor goes on to their right; nothing else is where they stand.
func _test_the_monkeys_stand_in_corners(plan: Plan) -> void:
	_assert(Plan.STATUES.size() == 3, "there are three monkeys")
	for row: Array in Plan.STATUES:
		var cell := Vector2i(row[1], row[2])
		var place := Plan.statue(row)
		_assert(plan.junctions.has(cell), "%s stands where nothing meets" % row[0])
		if row[0] == "monkey_hear":
			_assert(_is_dead_end(plan, cell), "%s should have to be looked for" % row[0])
		else:
			_assert(Plan.WAY.has(cell), "%s should be met on the way" % row[0])
		_assert(plan.ground(place.x, place.y) == Plan.Ground.ROAD, "%s should stand on the floor" % row[0])
		for heading: int in [2 * int(row[3])] if plan.leaving(cell, 1) != null else [2 * int(row[3]), 1]:
			for beside: float in [-0.12, 0.12]:
				var way := Plan.HEADINGS[heading]
				var behind := place + way * (Plan.STATUE_FROM_WALL + 0.1) + Vector2(way.y, way.x) * beside
				_assert(plan.ground(behind.x, behind.y) == Plan.Ground.WALL, "%s has no wall behind it at %s" % [row[0], behind])
			for thing: Array in Plan.LANDMARKS:
				_assert(Vector2i(thing[1], thing[2]) != cell or thing[3] != heading or thing[4] == 0.0, "%s stands in front of the %s" % [row[0], thing[0]])


## The two lie side by side and partly on top of each other: no look may ever lead from one into the other.
func _test_the_lobby_is_shut_off_from_the_hall(plan: Plan) -> void:
	var everything := ~(1 << Plan.Ground.WALL)
	for y in range(2, 100, 3):
		var in_hall := Vector2(Plan.HALL_X - 0.3, y * 0.1)
		for lobby_y: float in [1.7, 2.55, 3.4]:
			_assert(not plan.in_sight(in_hall, Vector2(9.0, lobby_y), everything), "the lobby can be seen from the hall at %s" % in_hall)
	_assert(plan.ground(9.32, 2.55) == Plan.Ground.LOBBY_DOOR, "its door should stand between it and the first junction")
	_assert(plan.in_sight(Vector2(8.6, 2.55), Vector2(10.2, 2.55), everything), "and lead straight into it")
	for y: float in [1.85, 3.25]:
		_assert(plan.ground(9.32, y) == Plan.Ground.WALL, "there should be wall beside the door")


func _test_the_empty_room_is_on_no_map(plan: Plan) -> void:
	var middle := Plan.EMPTY_ROOM.get_center()
	_assert(plan.ground(middle.x, middle.y) == Plan.Ground.UNMAPPED, "the room should be there")
	var clear := 1 << Plan.Ground.ROAD | 1 << Plan.Ground.UNMAPPED
	_assert(plan.in_sight(Plan.at(Vector2i(1, 5)), Vector2(3.0, 28.05), clear), "it should be open to the junction beside it")
	for wall in Plan.EMPTY_WALLS:
		var at := wall.get_center()
		_assert(plan.ground(at.x, at.y) == Plan.Ground.WALL, "a wall is missing in it at %s" % at)
	var map := Map.new(plan)
	map.look(5.1, 28.05, 1 << Plan.Ground.ROAD)
	_assert(map.shows(5.1, 28.05) and not map.shows(3.0, 28.05), "the map should end where it begins")


func _test_the_map_shows_what_was_seen(plan: Plan) -> void:
	var map := Map.new(plan)
	_assert(map.share() == 0.0, "a new map should be black")
	var version := map.version
	map.look(10.2, 2.55, 1 << Plan.Ground.ROAD)
	_assert(map.version > version, "whoever draws the map should notice that it has grown")
	_assert(map.shows(10.2, 2.55), "the corridor the player stands in should be drawn")
	_assert(not map.shows(-20.4, 35.7), "a room nobody has been to should stay black")
	_assert(not map.shows(5.0, 2.55), "the hall behind the lobby should stay black")
	var once := map.share()
	_assert(once > 0.0 and once < 0.2, "one look should not give the floor away: %f" % once)
	map.look(10.2, 2.55, 1 << Plan.Ground.ROAD)
	_assert(is_equal_approx(map.share(), once), "looking again should add nothing")


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
