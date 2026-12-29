extends RefCounted
## Where one can walk on the film floors. Each storey of the hotel and each film is a small world of its own (`World`), drawn round an origin of its own; put
## together one behind the other (`placed`) they climb as the player does, and two of them may lie in the same place, because one is only ever in one of them.
## Everything here is in the axes of a plan: x to the right, y ahead, z up, metres; a turn is counter-clockwise.
## (No class_name: whoever wants it preloads it.)

const FILE := "res://assets/film_floors/plan.res"
const KEPT_AS := "worlds"
## So far above the feet a floor may begin and still be stepped on, and so far below.
const STEP_UP := 0.42
const STEP_DOWN := 0.9
## A wall does not stop whoever stands this much lower or higher.
const OTHER_STOREY := 1.6

## The worlds by name: s1 to s4 the hotel's storeys, and the films.
var worlds := {}


class World extends RefCounted:
	var name: StringName
	## A triangle each: three corners.
	var floors: Array[PackedVector3Array] = []
	## Where a wall begins and ends on the floor, and how high it is.
	var walls: Array[PackedVector3Array] = []
	var heights := PackedFloat32Array()
	## Openings into other worlds by name: a place whose y looks where one goes, and its width and height.
	var gates := {}
	var sizes := {}
	## Where this world stands now.
	var place := Transform3D.IDENTITY

	func gate(which: StringName) -> Transform3D:
		return place * (gates[which] as Transform3D)


func _init(known: Dictionary = {}) -> void:
	var told := known if not known.is_empty() else (load(FILE) as Resource).get_meta(KEPT_AS) as Dictionary
	for name: String in told:
		var world := World.new()
		world.name = StringName(name)
		for corners: Array in told[name]["floor"]:
			var points := PackedVector3Array()
			for corner: Array in corners:
				points.append(Vector3(corner[0], corner[1], corner[2]))
			for index in range(1, points.size() - 1):
				world.floors.append(PackedVector3Array([points[0], points[index], points[index + 1]]))
		for wall: Array in told[name]["wall"]:
			world.walls.append(PackedVector3Array([Vector3(wall[0], wall[1], wall[2]), Vector3(wall[3], wall[4], wall[5])]))
			world.heights.append(wall[6])
		for gate: String in told[name]["gates"]:
			var is_told: Dictionary = told[name]["gates"][gate]
			world.gates[StringName(gate)] = turned(Vector3(is_told["at"][0], is_told["at"][1], is_told["at"][2]), is_told["turn"])
			world.sizes[StringName(gate)] = Vector2(is_told["size"][0], is_told["size"][1])
		worlds[world.name] = world


func world(name: StringName) -> World:
	return worlds[name]


static func turned(at: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0.0, 0.0, 1.0), turn), at)


## Puts a world so that its gate lies where `at` is, both looking the same way.
func put(name: StringName, gate: StringName, at: Transform3D) -> void:
	var here := world(name)
	here.place = at * (here.gates[gate] as Transform3D).affine_inverse()


## How high the floor is under a place of these worlds, or `INF` where there is none.
func ground(at: Vector3, where: Array[StringName]) -> float:
	var best := INF
	for name in where:
		var here := world(name)
		var p := here.place.affine_inverse() * at
		for corners in here.floors:
			var high := _on_triangle(p, corners)
			if high == INF or high > p.z + STEP_UP or high < p.z - STEP_DOWN:
				continue
			var found := (here.place * Vector3(p.x, p.y, high)).z
			if best == INF or found > best:
				best = found
	return best


static func _on_triangle(p: Vector3, corners: PackedVector3Array) -> float:
	const EDGE := -0.002
	var a := corners[0]
	var ab := corners[1] - a
	var ac := corners[2] - a
	var whole := ab.x * ac.y - ab.y * ac.x
	if absf(whole) < 1e-7:
		return INF
	var d := p - a
	var u := (d.x * ac.y - d.y * ac.x) / whole
	var v := (ab.x * d.y - ab.y * d.x) / whole
	if u < EDGE or v < EDGE or u + v > 1.0 - EDGE:
		return INF
	return a.z + ab.z * u + ac.z * v


## Somebody of this girth goes from one place to another: where the walls of these worlds let them end up. `shut` are gates closed to them, as walls.
func walk(from: Vector3, to: Vector3, girth: float, where: Array[StringName], shut: Array[PackedVector3Array] = []) -> Vector3:
	const SHORT := 0.08
	var way := Vector2(to.x - from.x, to.y - from.y)
	var steps := maxi(1, ceili(way.length() / SHORT))
	var at := from
	for step in steps:
		at += Vector3(way.x, way.y, 0.0) / steps
		at = _pushed_out(at, girth, where, shut)
		var high := ground(at, where)
		if high != INF:
			at.z = high
	return at


func _pushed_out(at: Vector3, girth: float, where: Array[StringName], shut: Array[PackedVector3Array]) -> Vector3:
	const ROUNDS := 4
	for round in ROUNDS:
		var push := Vector2.ZERO
		var deepest := 0.0
		for name in where:
			var here := world(name)
			var p := here.place.affine_inverse() * at
			for index in here.walls.size():
				var wall := here.walls[index]
				if p.z > maxf(wall[0].z, wall[1].z) + OTHER_STOREY or p.z < minf(wall[0].z, wall[1].z) - OTHER_STOREY:
					continue
				var out := _out_of(p, wall[0], wall[1], girth)
				if out.length_squared() > deepest:
					deepest = out.length_squared()
					var turned_out := here.place.basis * Vector3(out.x, out.y, 0.0)
					push = Vector2(turned_out.x, turned_out.y)
		for wall in shut:
			if absf(at.z - wall[0].z) > OTHER_STOREY:
				continue
			var out := _out_of(at, wall[0], wall[1], girth)
			if out.length_squared() > deepest:
				deepest = out.length_squared()
				push = out
		if deepest < 1e-10:
			break
		at += Vector3(push.x, push.y, 0.0)
	return at


static func _out_of(p: Vector3, a: Vector3, b: Vector3, girth: float) -> Vector2:
	var from := Vector2(a.x, a.y)
	var along := Vector2(b.x, b.y) - from
	var at := Vector2(p.x, p.y)
	var share := clampf((at - from).dot(along) / maxf(along.length_squared(), 1e-9), 0.0, 1.0)
	var away := at - (from + along * share)
	var far := away.length()
	if far >= girth:
		return Vector2.ZERO
	if far < 1e-5:
		away = Vector2(along.y, -along.x).normalized()
		return away * girth
	return away / far * (girth - far)


## Whether nothing of this world stands between two places at the height of an eye.
func sees(from: Vector3, to: Vector3, name: StringName) -> bool:
	const SHORT_OF := 0.06
	var here := world(name)
	var back := here.place.affine_inverse()
	var a := back * from
	var b := back * to
	var way := Vector2(b.x - a.x, b.y - a.y)
	var far := way.length()
	if far < SHORT_OF:
		return true
	b = a + (b - a) * ((far - SHORT_OF) / far)
	for index in here.walls.size():
		var wall := here.walls[index]
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(wall[0].x, wall[0].y), Vector2(wall[1].x, wall[1].y))
		if hit == null:
			continue
		var met: Vector2 = hit
		var share := Vector2(a.x, a.y).distance_to(met) / maxf(far - SHORT_OF, 1e-6)
		var high := lerpf(a.z, b.z, share)
		if high > minf(wall[0].z, wall[1].z) - 0.1 and high < maxf(wall[0].z, wall[1].z) + here.heights[index]:
			return false
	return true
