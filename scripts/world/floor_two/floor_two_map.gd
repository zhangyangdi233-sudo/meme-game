class_name FloorTwoMap
extends RefCounted
## What the phone's map knows: only what has been walked past and looked at. It keeps the seen part of the plan as a
## picture (`seen`, a byte for each of PIXELS to the metre, the far side of the floor at the top) and how much of the
## floor that is. The drawing is the phone's (`scripts/ui/floor_two_phone.gd`).

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")

const LEFT := -28.0
const RIGHT := 33.0
const NEAR := -5.0
const FAR := 46.0
const PIXELS := 6
const WIDE := int(RIGHT - LEFT) * PIXELS
const HIGH := int(FAR - NEAR) * PIXELS
## How far one sees, and how much of a wall shows behind what is seen.
const REACH := 7.6
const WALL_SHOWS := 0.4
## What is no part of the floor it knows, a bit for each kind of ground. The empty room is one: the map ends where it begins.
const NOT_ON_IT := 1 << Plan.Ground.WALL | 1 << Plan.Ground.WELL | 1 << Plan.Ground.GRILLE | 1 << Plan.Ground.LOBBY_DOOR \
		| 1 << Plan.Ground.UNMAPPED
const STEP := 0.15
const RAYS := 120
## The share walked is counted in squares of this size.
const SQUARE := 0.6

var seen := PackedByteArray()
## Goes up whenever `seen` has changed.
var version := 0
var _plan: Plan
var _squares := {}
var _found := {}


func _init(plan: Plan) -> void:
	_plan = plan
	seen.resize(WIDE * HIGH)
	for j in Plan.GRID_SIZE.y:
		for i in Plan.GRID_SIZE.x:
			var what := _plan._ground[j * Plan.GRID_SIZE.x + i]
			if NOT_ON_IT >> what & 1:
				continue
			var x := i * Plan.GRID + Plan.GRID_ORIGIN.x
			var y := j * Plan.GRID + Plan.GRID_ORIGIN.y
			if not (absf(x) < Plan.HALL_X + 0.1 and y < Plan.HALL_Y):
				_squares[_square(i * Plan.GRID, j * Plan.GRID)] = true


## Adds what can be seen from a place. `clear` has a bit for each kind of ground a look goes through.
func look(x: float, y: float, clear: int, reach: float = REACH) -> void:
	# The well can be seen across: whoever is in the hall has the whole hall on the map.
	if y < Plan.HALL_Y and absf(x) < Plan.HALL_X:
		var hall := PackedVector2Array([
			Vector2(-Plan.HALL_X - 0.5, -0.5), Vector2(Plan.HALL_X + 0.5, -0.5),
			Vector2(Plan.HALL_X + 0.5, Plan.HALL_Y + 0.5), Vector2(-Plan.HALL_X - 0.5, Plan.HALL_Y + 0.5),
		])
		_show(hall)
	var edge := PackedVector2Array()
	for ray in RAYS:
		var angle := ray * TAU / RAYS
		var way_x := sin(angle)
		var way_y := cos(angle)
		var far := 0.0
		var wall := false
		while far < reach:
			far += STEP
			var at_x := x + way_x * far
			var at_y := y + way_y * far
			if not clear >> _plan.ground(at_x, at_y) & 1:
				wall = true
				break
			var square := _square(at_x - Plan.GRID_ORIGIN.x, at_y - Plan.GRID_ORIGIN.y)
			if _squares.has(square):
				_found[square] = true
		if wall:
			far += WALL_SHOWS
		edge.append(Vector2(x + way_x * far, y + way_y * far))
	_show(edge)
	version += 1


## How much of the floor has been seen, 0 to 1.
func share() -> float:
	return float(_found.size()) / maxf(_squares.size(), 1.0)


func shows(x: float, y: float) -> bool:
	var i := floori((x - LEFT) * PIXELS)
	var j := floori((FAR - y) * PIXELS)
	return i >= 0 and j >= 0 and i < WIDE and j < HIGH and seen[j * WIDE + i] > 0


static func _square(from_left: float, from_near: float) -> int:
	return floori(from_left / SQUARE) + 1000 * floori(from_near / SQUARE)


## Fills a shape seen from one point into the picture, row by row.
func _show(shape: PackedVector2Array) -> void:
	var points := PackedVector2Array()
	var top := INF
	var bottom := -INF
	for point in shape:
		var on_picture := Vector2((point.x - LEFT) * PIXELS, (FAR - point.y) * PIXELS)
		points.append(on_picture)
		top = minf(top, on_picture.y)
		bottom = maxf(bottom, on_picture.y)
	for row in range(maxi(0, floori(top)), mini(HIGH, ceili(bottom))):
		var middle := row + 0.5
		var crossings: Array[float] = []
		var before := points[points.size() - 1]
		for point in points:
			if (before.y <= middle) != (point.y <= middle):
				crossings.append(before.x + (middle - before.y) / (point.y - before.y) * (point.x - before.x))
			before = point
		crossings.sort()
		for pair in range(0, crossings.size() - 1, 2):
			for i in range(maxi(0, roundi(crossings[pair])), mini(WIDE, roundi(crossings[pair + 1]))):
				seen[row * WIDE + i] = 255
