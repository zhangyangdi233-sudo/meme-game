extends RefCounted
## Walks the maze of floor two and the films between its storeys (`FloorTwoRules`, `FloorTwoPassage`) as somebody does who
## knows the way, and holds the X-ray up at whatever is wrong on it. Nothing is drawn. What went wrong is in `failed`: also
## if the player was ever moved by anything but their own feet, or the look they were in changed by itself.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Passage = preload("res://scripts/world/floor_two/floor_two_passage.gd")
const Worlds = preload("res://scripts/world/film_floors/film_plan.gd")
const Looks = preload("res://scripts/world/film_floors/film_looks.gd")
const Portal = preload("res://scripts/world/floor_two/floor_two_portal.gd")
const LooksOfMaze = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Walker = preload("res://tests/harness/floor_two_walker.gd")

const TICK := 1.0 / 60.0
const JUMP := 0.12
const NEAR := 0.3
## After so many seconds on the way to one place it gives up.
const PATIENCE := 25.0
## The corners of `Plan.WAY` that lie on each storey, first and last, and the passage that leads up from there.
const STOREYS := [[0, 4, "road"], [6, 6, "sunk"], [11, 19, "doors"], [21, 24, ""]]

var rules: Rules
var passage: Passage
var clock := 0.0
var failed: PackedStringArray = []
var shown: Array[StringName] = []
var entered: Array[StringName] = []
## Every look of the maze the player has been in, in turn.
var looks: Array[int] = []
var happened: PackedStringArray = []
## Every hint, line and phone word that was shown.
var hints := {}
var lines := {}
var phone_words := {}

## Where the maze stands now: for the player nothing moves, so it is this that does.
var _world := Transform3D.IDENTITY
## The way through each film from its wall to its door, in the film's own axes.
static var _ways: Dictionary[StringName, PackedVector3Array] = {}


## At one of `Rules.STARTS`, or without a name in the lobby.
func _init(place: String) -> void:
	rules = Rules.new(Plan.new())
	passage = Passage.new(rules, Worlds.new(), Looks.FILMS)
	rules.begin(place)
	passage.begin(place)
	passage.showed.connect(func(film: StringName) -> void: shown.append(film))
	passage.entered.connect(func(film: StringName) -> void: entered.append(film))
	passage.came_out.connect(func(at: String) -> void: happened.append("came_out " + at))
	passage.turned_back.connect(func() -> void: happened.append("turned_back"))
	passage.moved_up.connect(func(by: Transform3D) -> void: _world *= by.affine_inverse())


func world() -> Transform3D:
	return _world


func in_world() -> Vector3:
	return _world * passage.feet


## Puts the player there without walking.
func stand(at: Vector2, yaw: float) -> void:
	rules.x = at.x
	rules.y = at.y
	rules.yaw = yaw
	rules.pitch = 0.0
	rules.velocity_x = 0.0
	rules.velocity_y = 0.0
	passage.attend(0.0)


## Puts the player before a passage's wall, which has turned wrong by then.
func stand_before(place: String) -> void:
	match place:
		"road":
			rules.places.road = Places.Road.GONE
		"sunk":
			rules.places.sunk = Places.Side.WRONG
		"doors":
			rules.places.doors = Places.Side.WRONG
	stand(flat(Plan.passage(place) * Vector3(0.0, -2.4, 0.0)), Plan.PASSAGES[place][1])
	rules.pitch = -0.1
	for step in 4:
		tick()


func hold(held: bool, seconds: float, frame := Rect2()) -> void:
	for step in ceili(seconds / TICK):
		passage.hold_xray(held, frame)
		rules.holding = passage.holding and not passage.inside
		tick()


func walk(seconds: float) -> void:
	for step in ceili(seconds / TICK):
		tick(Vector2(0.0, 1.0))


func tick(wish := Vector2.ZERO) -> void:
	var before := in_world()
	var fixed := rules.fixed_count
	var shell := rules.shell
	var look := rules.look
	var hung := rules.portals
	var in_film := passage.inside
	clock += TICK
	if passage.inside:
		passage.advance(TICK, wish, false)
	else:
		rules.advance(TICK, wish, false)
		passage.attend(TICK)
		hints[rules.hint()] = true
		lines[rules.line()] = true
		phone_words[rules.phone_says] = true
	var went := (in_world() - before).length()
	# A room that goes back to its own size does so round the player: only its numbers are others.
	if went > JUMP and rules.fixed_count == fixed and rules.shell == shell:
		fail("the player jumps %.2f m in one tick at %s" % [went, passage.feet])
	if looks.is_empty() or looks.back() != rules.look:
		looks.append(rules.look)
	# What lies behind a film's last door is made ready while they are still in the film.
	if rules.look != look and not in_film and not (rules.settled and rules.look == LooksOfMaze.NOW) and not _went_through_a_portal(look, hung):
		fail("look %d becomes %d by itself at (%.1f, %.1f)" % [look, rules.look, rules.x, rules.y])


## Whether they stand in one of the portals that hung there, and it leads from that look to the one they are in now.
func _went_through_a_portal(from: int, hung: Array[Portal]) -> bool:
	return hung.any(func(portal: Portal) -> bool:
		return [portal.before, portal.behind] in [[from, rules.look], [rules.look, from]] and Vector2(portal.middle.x - rules.x, portal.middle.y - rules.y).length() < portal.right.length() + 0.1)


## To a place on the maze's plan, everything on the way put right that the X-ray puts right. False if it is not reached.
func go(to: Vector2) -> bool:
	var gives_up := clock + PATIENCE
	while clock < gives_up:
		var state := rules.places.room(rules.room) if not rules.room.is_empty() else null
		var at := to
		if state != null:
			at = Vector2(state.shift_x + state.size * to.x if rules.room == "giant" else to.x, state.shift_y + state.size * to.y)
		if at.distance_to(Vector2(rules.x, rules.y)) < NEAR or rules.done:
			return true
		rules.yaw = atan2(rules.x - at.x, at.y - rules.y)
		rules.pitch = 0.0
		if rules.aimed.is_empty() or rules.aimed.begins_with("sign") or rules.passages.has(rules.aimed) or Walker.leads_on(rules):
			tick(Vector2(0.0, 1.0))
		else:
			open()
	return false


## Holds the X-ray up, again and again, until a portal hangs there behind which what is wrong is right. False if no look does it.
func open() -> bool:
	for press in LooksOfMaze.IN_TURN.size():
		hold(false, 0.4)
		if rules.aimed.is_empty():
			return true
		var before := rules.fixed_count
		hold(true, Rules.HOLD_SECONDS + 0.2)
		hold(false, 0.1)
		if rules.fixed_count > before:
			return true
	return false


## Opens the wall of a passage and goes up behind it, from somewhere in the corridor before it.
func climb(place: String) -> bool:
	if not go(flat(Plan.passage(place) * Vector3(0.0, -2.4, 0.0))):
		return false
	rules.yaw = Plan.PASSAGES[place][1]
	tick()
	hold(true, Rules.HOLD_SECONDS + 0.3)
	hold(false, 0.4)
	return rules.opened == place and walk_through()


## From the open wall through the film to its far door, along the film's own ways: towards the exit, round what is between.
func walk_through() -> bool:
	var film := passage.behind
	walk(1.0)
	if not passage.inside:
		fail("the player should step through the wall")
		return false
	var ways := way_through(film)
	if ways.is_empty():
		fail("there is no way to the exit in %s" % film)
		return false
	var next := 0
	for step in ceili(60.0 / TICK):
		if not passage.inside:
			return true
		var place_of := passage.films.world(film).place
		while next < ways.size() - 1 and flat(passage.feet).distance_to(flat(place_of * ways[next])) < 0.35:
			next += 1
		var to := flat(place_of * ways[next]) - flat(passage.feet)
		if next == ways.size() - 1:
			var out: Transform3D = place_of * (passage.films.world(film).gates[Passage.EXIT] as Transform3D)
			to = flat(out * Vector3(0.0, 0.6, 0.0)) - flat(passage.feet)
		passage.yaw = atan2(-to.x, to.y)
		tick(Vector2(0.0, 1.0))
	fail("%s: the player should come out by the door at its end, not stand at %s" % [film, passage.feet])
	return false


## A way over the film's own floor from its wall to its exit, in the film's axes: found on a grid.
func way_through(film: StringName) -> PackedVector3Array:
	if not _ways.has(film):
		var of := passage.films.world(film)
		var was := of.place
		of.place = Transform3D.IDENTITY
		_ways[film] = _find_way(film, of.gates[Passage.EXIT])
		of.place = was
	return _ways[film]


func _find_way(film: StringName, out: Transform3D) -> PackedVector3Array:
	const CELL := 0.25
	const STEPS: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1),
	]
	var goal := out * Vector3(0.0, -0.45, 0.0)
	var start := Vector2i(0, roundi(0.75 / CELL))
	var open: Array[Vector2i] = [start]
	var from := {start: start}
	var high := {start: 0.0}
	var found := start
	while not open.is_empty():
		var cell: Vector2i = open.pop_front()
		var at := Vector3(cell.x * CELL, cell.y * CELL, high[cell])
		if flat(at).distance_to(flat(goal)) < CELL * 1.2 and absf(at.z - goal.z) < 0.6:
			found = cell
			break
		for step in STEPS:
			var next := cell + step
			if from.has(next) or next.y < 2:
				continue
			var to := Vector3(next.x * CELL, next.y * CELL, at.z)
			var ends := passage.films.walk(at, to, Passage.GIRTH + 0.02, [film])
			if flat(ends).distance_to(flat(to)) > 0.03 or passage.films.ground(ends, [film]) == INF:
				continue
			from[next] = cell
			high[next] = ends.z
			open.append(next)
	var way := PackedVector3Array()
	while found != start:
		way.append(Vector3(found.x * CELL, found.y * CELL, high[found]))
		found = from[found]
	way.reverse()
	return way


func fail(what: String) -> void:
	failed.append(what)


static func flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.y)
