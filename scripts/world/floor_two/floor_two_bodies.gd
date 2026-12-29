extends Node
## Whatever of floor two is one with the walls it is in: guest-room doors by the hundred, beds, railings, boxes on the wall. Each
## gets a body of its own (`scripts/words/thing_cutter.gd`) only when words change it. The doors are found by their number plates,
## as the level stands: no list of them is kept anywhere, and a new model needs nothing done for it.

const Cutter = preload("res://scripts/words/thing_cutter.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const Changer = preload("res://scripts/words/thing_changer.gd")

## A door by the names of its materials, and what of them stays with the wall.
const DOOR := ["door_", "led_", "black"]
const FRAME := ["door_film_frame", "door_sill", "door_seal", "door_plate"]
const PLATE := ["door_plate", "number_atlas", "plate_blank"]
## The black back of a plate has the name of the frame's seal: it is known by lying there (metres round the plate's middle).
const BACK := ["door_seal"]
const BACK_HALF := 0.10
## What is looked for in the walls, by the names of the materials: how far apart the points of one may lie (metres).
const LOOKED_FOR := {"number_atlas": 0.17, "lamp_lit": 0.4, "hydrant_paint": 1.0, "digits": 0.5, "bulb": 0.12, "ringlight": 0.5, "amber": 0.5}
## A door from the middle of its plate, for whoever faces it: half its width, the floor under it, what is above it, behind it and before
## its handle (metres).
const HALF := 0.47
const PLATE_AT := 1.59
const HIGH := 0.56
const BEHIND := 0.16
const BEFORE := 0.14
const LEAF := 0.42
## What is behind a door that is open or gone: nothing, so deep.
const DEEP := 0.9
const THICK := 0.05
## A door stands so far back in its wall that others beside it have to stand this much further out.
const SUNK := 0.13
## How far a door that words opened stands open, how long that takes, and how the leaf hangs.
const OPEN := deg_to_rad(64.0)
const SWINGS_FOR := 1.3
const LOOKS_FOR := 1500

## All the doors of a part have been found.
signal found(part: String)
## Something is heard: "door_opens" or "door_shuts", and where.
signal sounded(what: StringName, at: Vector3)

## The words' general changer, for all that is not a matter of hinges.
var general: Changer
## What was changed further away than this gets its body when the player comes nearer.
var near_enough := 15.0
var cutter := Cutter.new()
## part of the floor -> its doors, the other things found in its walls, and the lamps that are lit there (in the world's axes).
var doors := {}
var others := {}
var lamps := {}
## A mesh of a part that does not stand in one place for ever: its things are called by where they are in the axes of that.
var grounds := {}

var _bodies := {}
var _to_look_at: Array[Dictionary] = []
var _far: Array[Body] = []
var _swinging: Array[Body] = []
var _until_looked := 0.0


## A thing, or a door with its plate, that is still one with a wall.
class Body:
	var things: Array[Thing] = []
	var wanted: Array = []
	var stands: MeshInstance3D
	## Where it is, in its wall's axes.
	var at := Vector3.ZERO
	var asked := false
	var loose := false
	## What was said about its things before it was loose: thing -> whether to show it at once.
	var waiting := {}
	var hinge: Node3D
	var open := 0.0
	var goal := 0.0
	var leaves: Array[Node3D] = []
	var plates: Array[Node3D] = []

	func here() -> Vector3:
		return stands.global_transform * at if is_instance_valid(stands) and stands.is_visible_in_tree() else Vector3.INF


func _init() -> void:
	name = "Bodies"
	cutter.name = "Cutter"
	add_child(cutter)


# --- finding them -------------------------------------------------------------------------------------------------------


## Looks for doors, lit lamps, hose boxes and the storey's painted number in these walls, a few in each frame. `accepts` is asked
## about each place (`func(at: Vector3) -> bool`, `at` in the world): whether the player can come there at all.
func look_through(walls: Array[MeshInstance3D], part: String, accepts := Callable()) -> void:
	doors[part] = [] as Array[Body]
	others[part] = [] as Array[Thing]
	lamps[part] = [] as Array[Vector3]
	var with_doors: Array[MeshInstance3D] = []
	for wall in walls:
		for number in wall.mesh.get_surface_count():
			var called := Cutter.name_of(wall.mesh, number)
			if called.begins_with("door_film") and not called.begins_with("door_film_frame") and wall not in with_doors:
				with_doors.append(wall)
			for what: String in LOOKED_FOR:
				if called.begins_with(what):
					_to_look_at.append({"wall": wall, "number": number, "part": part, "accepts": accepts, "doors": with_doors, "what": what})
	_to_look_at.append({"part": part, "over": true})


func is_looking() -> bool:
	return not _to_look_at.is_empty()


## Whether all of a part has been looked through: `things_of` has everything then, and `found` has been told.
func has_found(part: String) -> bool:
	return doors.has(part) and not _to_look_at.any(func(next: Dictionary) -> bool: return next["part"] == part)


func _look(for_long: float) -> void:
	var until := Time.get_ticks_usec() + for_long
	while not _to_look_at.is_empty():
		var next: Dictionary = _to_look_at.pop_front()
		if next.has("over"):
			found.emit(next["part"])
		elif is_instance_valid(next["wall"]) and not _look_at(next, for_long != INF):
			_to_look_at.push_front(next)
			return
		if Time.get_ticks_usec() > until:
			return


## False if the graphics card did not hand it over: it is asked again in the next frame.
func _look_at(next: Dictionary, may_wait: bool) -> bool:
	var wall: MeshInstance3D = next["wall"]
	var raw := RenderingServer.mesh_get_surface(wall.mesh.get_rid(), next["number"])
	next["asked"] = int(next.get("asked", 0)) + 1
	if may_wait and not Cutter.has_arrived(raw) and int(next["asked"]) < Cutter.ASKS:
		return false
	var points := Cutter.points_of(raw)
	for box in _together(points, LOOKED_FOR[next["what"]]):
		var middle := box.get_center()
		if (next["accepts"] as Callable).is_valid() and not (next["accepts"] as Callable).call(wall.global_transform * middle):
			continue
		match next["what"]:
			"lamp_lit", "bulb", "ringlight", "amber":
				(lamps[next["part"]] as Array).append(wall.global_transform * middle)
			"number_atlas":
				_add_door(next["part"], wall, next["doors"], middle, _faces(raw, points, box))
			"hydrant_paint":
				_add_other(next, box, "hose_box", [&"hose_box"], ["hydrant_"], 0.55)
			"digits":
				_add_other(next, box, "storey_number", [&"number", &"storey"], ["digits"], 0.3)
	return true


## The way the surface looks where these points are, level.
static func _faces(raw: Dictionary, points: PackedVector3Array, box: AABB) -> Vector3:
	var ways: PackedByteArray = raw["vertex_data"]
	var near := box.grow(0.001)
	for index in points.size():
		if near.has_point(points[index]):
			var at := points.size() * Cutter.POINT + index * 8
			var out := Vector3.octahedron_decode(Vector2(ways.decode_u16(at), ways.decode_u16(at + 2)) / 65535.0)
			return Vector3(out.x, 0.0, out.z).normalized()
	return Vector3.BACK


## What lies together among these points.
static func _together(points: PackedVector3Array, reach: float) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for point in points:
		var known := -1
		for index in boxes.size():
			if boxes[index].grow(reach).has_point(point):
				known = index
				break
		if known < 0:
			boxes.append(AABB(point, Vector3.ZERO))
		else:
			boxes[known] = boxes[known].expand(point)
	# Two halves of one thing that were met one after the other.
	var index := 0
	while index < boxes.size():
		for other in range(boxes.size() - 1, index, -1):
			if boxes[index].grow(reach).intersects(boxes[other]):
				boxes[index] = boxes[index].merge(boxes[other])
				boxes.remove_at(other)
		index += 1
	return boxes


## `at` and `out` are in the axes of the wall the plate is on.
func _add_door(part: String, wall: MeshInstance3D, with_doors: Array[MeshInstance3D], at: Vector3, out: Vector3) -> void:
	var here := wall.global_transform * at
	# Two corridors' meshes meet here, and both have it.
	if is_door_at(part, here, 0.3):
		return
	var body := Body.new()
	body.stands = wall
	body.at = at + Vector3(0.0, -0.44, 0.0) + out * 0.02
	var side := Vector3.UP.cross(out)
	var box := AABB(at - side * HALF - out * BEHIND + Vector3.DOWN * (PLATE_AT + 0.05), Vector3.ZERO).expand(at + side * HALF + out * BEFORE + Vector3.UP * HIGH)
	# Its hinge is at the left of whoever faces it.
	body.hinge = Node3D.new()
	body.hinge.transform = Transform3D(Basis(side, Vector3.UP, out), at - side * LEAF - Vector3.UP * PLATE_AT - out * 0.03)
	var leaf := Node3D.new()
	var plate := Node3D.new()
	body.hinge.add_child(leaf)
	leaf.add_child(plate)
	body.leaves.assign([leaf])
	body.plates.assign([plate])
	var back := AABB(at, Vector3.ZERO).grow(BACK_HALF)
	for other in with_doors:
		var into := other.global_transform.affine_inverse() * wall.global_transform
		if other == wall or other.mesh.get_aabb().grow(0.05).has_point(into * at):
			var its := into * box
			body.wanted.append({"wall": other, "box": into * back, "called": BACK, "into": plate})
			body.wanted.append({"wall": other, "box": its, "called": DOOR, "not": FRAME, "into": leaf})
			body.wanted.append({"wall": other, "box": its, "called": PLATE, "into": plate})
	if body.wanted.is_empty():
		body.hinge.free()
		return
	if wall not in with_doors:
		body.wanted.append({"wall": wall, "box": box, "called": PLATE, "into": plate})
		body.wanted.append({"wall": wall, "box": back, "called": BACK, "into": plate})
	var name_of_it := _called_by(part, here)
	var door := _thing("door_" + name_of_it, [&"door"], "door", body.here, 2.2, 0.5, {&"open": -1}, body.leaves)
	door.faces = (wall.global_basis * out).normalized()
	body.things.append(door)
	var number := _thing("plate_" + name_of_it, [&"number"], "plate", func() -> Vector3:
		return wall.global_transform * at if is_instance_valid(wall) and wall.is_visible_in_tree() and door.stands(&"there") >= 0 else Vector3.INF, 1.5, 0.10, {}, body.plates)
	number.fixed = "wall"
	body.things.append(number)
	(doors[part] as Array).append(body)
	_keep(body)


## Another thing out of a wall, by what lies together there.
func _add_other(next: Dictionary, box: AABB, line: String, kinds: Array, called: Array, wide: float) -> void:
	var wall: MeshInstance3D = next["wall"]
	var middle := box.get_center()
	var here := wall.global_transform * middle
	var id := "%s_%s" % [line, _called_by(next["part"], here)]
	var want := {"wall": wall, "box": box.grow(0.12 if line == "hose_box" else 0.03), "called": called}
	# The same thing once more, in the mesh of the corridor next to it.
	if _bodies.has(StringName(id)):
		var known: Body = _bodies[StringName(id)]
		want["into"] = known.hinge
		known.wanted.append(want)
		return
	var thing := _thing(id, kinds, line if line != "storey_number" else "number", func() -> Vector3:
		return wall.global_transform * middle if is_instance_valid(wall) and wall.is_visible_in_tree() else Vector3.INF, 2.4, wide, {}, [] as Array[Node3D])
	thing.fixed = "wall"
	thing.fills_a_hole = line == "hose_box"
	(others[next["part"]] as Array).append(thing)
	add(thing, wall, [want])


func _called_by(part: String, here: Vector3) -> String:
	var ground := grounds.get(part) as Node3D
	var at := here if ground == null else ground.global_transform.affine_inverse() * here
	return "%s_%d_%d" % [part, roundi(at.x * 10.0), roundi(at.z * 10.0)]


## What a part stands on has been moved by this: what is written down of it in the world's axes goes along.
func carry(part: String, by: Transform3D) -> void:
	var lit: Array = lamps.get(part, [])
	for index in lit.size():
		lit[index] = by * (lit[index] as Vector3)
	for thing in things_of(part):
		thing.faces = by.basis * thing.faces


static func _thing(id: String, kinds: Array, line: String, place: Callable, near: float, wide: float, nature: Dictionary, nodes: Array[Node3D]) -> Thing:
	var thing := Thing.new()
	thing.id = StringName(id)
	thing.kinds.assign(kinds)
	thing.line = line
	thing.place_now = place
	thing.near = near
	thing.wide = wide
	thing.by_nature = nature
	thing.nodes = nodes
	thing.fixed = "floor"
	thing.spreads = "wall"
	thing.sunk = SUNK if kinds[0] == &"door" else 0.0
	thing.unmarked = true
	return thing


func things_of(part: String) -> Array[Thing]:
	var out: Array[Thing] = []
	for body: Body in doors.get(part, []):
		out.append_array(body.things)
	out.append_array(others.get(part, []))
	return out


## Whether there is a door within so many metres (level) of a place in the world, shown or not.
func is_door_at(part: String, point: Vector3, within: float) -> bool:
	return (doors.get(part, []) as Array).any(func(body: Body) -> bool:
		if not is_instance_valid(body.stands):
			return false
		var here := body.stands.global_transform * body.at
		return Vector2(here.x - point.x, here.z - point.z).length() < within)


## Another thing that is one with the walls: what of which wall it is made of (`thing_cutter.gd`: "wall", "box", "called", "not"
## and, where a part of it is wanted by itself, "into": a node of the caller's, which is hung under it).
func add(thing: Thing, wall: MeshInstance3D, wanted: Array, at := thing.at()) -> void:
	var body := Body.new()
	body.stands = wall
	body.at = wall.global_transform.affine_inverse() * at
	body.things.append(thing)
	var holder := Node3D.new()
	body.leaves.assign([holder])
	body.hinge = holder
	thing.nodes = body.leaves
	for want: Dictionary in wanted:
		if want.has("into"):
			holder.add_child(want["into"])
		else:
			want["into"] = holder
	body.wanted = wanted
	_keep(body)


## Something that stands on such a thing and is spoken of by itself; `nodes` are the "into" of what it is made of.
func add_on(under: Thing, thing: Thing, nodes: Array) -> void:
	var body: Body = _bodies[under.id]
	thing.nodes.assign(nodes)
	body.things.append(thing)
	_bodies[thing.id] = body


## What nobody can walk through may be one outline round the whole ground, furniture and all. This is the same outline with the ground
## free in these rectangles (x and z of its own axes): what stands there gets a body of its own, which goes when it goes.
static func with_free_ground(outline: ConcavePolygonShape3D, rects: Array[Rect2]) -> ConcavePolygonShape3D:
	var faces := outline.get_faces()
	var kept := PackedVector3Array()
	# Each wall once, by its two ends, and those of them that a rectangle cuts: how low and how high they go.
	var walls: Dictionary[Vector4, bool] = {}
	var cut: Dictionary[Vector4, Vector2] = {}
	for at in range(0, faces.size(), 3):
		var points := [faces[at], faces[at + 1], faces[at + 2]]
		if absf((points[1] - points[0]).cross(points[2] - points[0]).normalized().y) > 0.1:
			kept.append_array(points)
			continue
		var ends := points.map(func(point: Vector3) -> Vector2: return Vector2(point.x, point.z))
		ends.sort()
		var wall := Vector4(ends[0].x, ends[0].y, ends[2].x, ends[2].y)
		walls[wall] = true
		if rects.any(func(rect: Rect2) -> bool: return rect.grow(0.01).intersects(Rect2(ends[0], Vector2.ZERO).expand(ends[2]).grow(0.001))):
			var heights: Vector2 = cut.get(wall, Vector2(INF, -INF))
			for point: Vector3 in points:
				heights = Vector2(minf(heights.x, point.y), maxf(heights.y, point.y))
			cut[wall] = heights
		else:
			kept.append_array(points)
	var reaches := Vector2(INF, -INF)
	for wall in cut:
		reaches = Vector2(minf(reaches.x, cut[wall].x), maxf(reaches.y, cut[wall].y))
		var left: Array = [PackedVector2Array([Vector2(wall.x, wall.y), Vector2(wall.z, wall.w)])]
		for rect in rects:
			var over := []
			for piece: PackedVector2Array in left:
				over.append_array(Geometry2D.clip_polyline_with_polygon(piece, _corners(rect)))
			left = over
		for piece: PackedVector2Array in left:
			for index in piece.size() - 1:
				_put_up(kept, piece[index], piece[index + 1], cut[wall])
	# The rectangles' own edges become walls wherever there was no ground before.
	for rect in rects:
		var corners := _corners(rect)
		for side in 4:
			var from := corners[side]
			var to := corners[(side + 1) % 4]
			var stops := [0.0, 1.0]
			for wall in walls:
				var met: Variant = Geometry2D.segment_intersects_segment(from, to, Vector2(wall.x, wall.y), Vector2(wall.z, wall.w))
				if met != null:
					stops.append(from.distance_to(met) / from.distance_to(to))
			for other in rects:
				if other != rect:
					var others := _corners(other)
					for index in 4:
						var met: Variant = Geometry2D.segment_intersects_segment(from, to, others[index], others[(index + 1) % 4])
						if met != null:
							stops.append(from.distance_to(met) / from.distance_to(to))
			stops.sort()
			for index in stops.size() - 1:
				var middle := from.lerp(to, (stops[index] + stops[index + 1]) * 0.5)
				if stops[index + 1] - stops[index] > 0.0001 and not _is_ground(middle, walls) and not rects.any(func(other: Rect2) -> bool: return other != rect and other.has_point(middle)):
					_put_up(kept, from.lerp(to, stops[index]), from.lerp(to, stops[index + 1]), reaches)
	var made := ConcavePolygonShape3D.new()
	made.backface_collision = outline.backface_collision
	made.set_faces(kept)
	return made


static func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


static func _put_up(faces: PackedVector3Array, from: Vector2, to: Vector2, heights: Vector2) -> void:
	var low := [Vector3(from.x, heights.x, from.y), Vector3(to.x, heights.x, to.y)]
	var high := [Vector3(from.x, heights.y, from.y), Vector3(to.x, heights.y, to.y)]
	faces.append_array([low[0], low[1], high[1], low[0], high[1], high[0]])


## Whether a point lies within the outline: a way out of it from there crosses it an odd number of times.
static func _is_ground(point: Vector2, walls: Dictionary[Vector4, bool]) -> bool:
	var crossed := 0
	for wall in walls:
		if Geometry2D.segment_intersects_segment(point, point + Vector2(911.0, 0.7137), Vector2(wall.x, wall.y), Vector2(wall.z, wall.w)) != null:
			crossed += 1
	return crossed % 2 == 1


func is_loose(thing: Thing) -> bool:
	var body: Body = _bodies.get(thing.id)
	return body != null and body.loose


func _keep(body: Body) -> void:
	for thing in body.things:
		_bodies[thing.id] = body


# --- changing them ------------------------------------------------------------------------------------------------------


## True if the thing is one of these; it changes as soon as it has a body.
func change(thing: Thing, sudden: bool) -> bool:
	var body: Body = _bodies.get(thing.id)
	if body == null:
		return false
	if body.loose:
		_show(body, thing, sudden)
	elif thing.state.is_empty():
		body.waiting.erase(thing)
	else:
		body.waiting[thing] = sudden
		_ask(body)
	return true


## A sentence that is being read will change these.
func will_change(things: Array[Thing]) -> void:
	for thing in things:
		var body: Body = _bodies.get(thing.id)
		if body != null:
			_ask(body)


func _ask(body: Body) -> void:
	if body.asked:
		return
	if not _is_near(body):
		if body not in _far:
			_far.append(body)
		return
	body.asked = true
	_far.erase(body)
	body.stands.add_child(body.hinge)
	cutter.cut(body.wanted, _on_loose.bind(body))


func _is_near(body: Body) -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var here := body.here()
	return camera != null and here != Vector3.INF and camera.global_position.distance_to(here) < near_enough


func _on_loose(body: Body) -> void:
	if not is_instance_valid(body.stands):
		return
	body.loose = true
	if not body.plates.is_empty():
		_darken_behind(body)
	for thing: Thing in body.waiting:
		_show(body, thing, body.waiting[thing])
	body.waiting.clear()


## Behind a door there is no room: a black one, so that nobody sees through the house.
func _darken_behind(body: Body) -> void:
	var dark := MeshInstance3D.new()
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := HALF - 0.02
	var high := PLATE_AT + HIGH - 0.06
	var corners := [Vector3(-half, 0.0, 0.0), Vector3(half, 0.0, 0.0), Vector3(half, high, 0.0), Vector3(-half, high, 0.0)]
	var back := Vector3(0.0, 0.0, -DEEP)
	for face: Array in [[corners[0] + back, corners[1] + back, corners[2] + back, corners[3] + back], [corners[0], corners[1], corners[1] + back, corners[0] + back],
			[corners[3], corners[2], corners[2] + back, corners[3] + back], [corners[0], corners[3], corners[3] + back, corners[0] + back], [corners[1], corners[2], corners[2] + back, corners[1] + back]]:
		for index: int in [0, 1, 2, 0, 2, 3]:
			made.add_vertex(face[index])
	dark.mesh = made.commit()
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color.BLACK
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.material_override = skin
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dark.layers = body.stands.layers
	body.stands.add_child(dark)
	dark.transform = body.hinge.transform * Transform3D(Basis.IDENTITY, Vector3(LEAF, 0.0, 0.03 - THICK))


func _show(body: Body, thing: Thing, sudden: bool) -> void:
	var state := thing.state.duplicate(true)
	if thing.by_nature.has(&"open"):
		var goal := OPEN if thing.stands(&"open") > 0 or thing.shown(&"open") > 0 else 0.0
		state.erase(&"open")
		if goal != body.goal:
			body.goal = goal
			if sudden:
				body.open = goal
				body.hinge.rotation.y = _angle_of(body, goal)
			else:
				sounded.emit(&"door_opens" if goal > 0.0 else &"door_shuts", body.here())
				if body not in _swinging:
					_swinging.append(body)
	general.change(thing, state, sudden)


static func _angle_of(body: Body, open: float) -> float:
	if not body.hinge.has_meta(&"shut"):
		body.hinge.set_meta(&"shut", body.hinge.rotation.y)
	return float(body.hinge.get_meta(&"shut")) + open


func _process(delta: float) -> void:
	if not _to_look_at.is_empty():
		_look(LOOKS_FOR)
	for body: Body in _swinging.duplicate():
		if not is_instance_valid(body.hinge):
			_swinging.erase(body)
			continue
		var shut := _angle_of(body, 0.0)
		# It gives way slowly, and slows down again before it stands.
		var share := absf(body.goal - body.open) / OPEN
		body.open = move_toward(body.open, body.goal, delta * OPEN / SWINGS_FOR * clampf(0.25 + 2.2 * minf(share, 1.0 - share), 0.25, 1.35))
		body.hinge.rotation.y = shut + body.open
		if is_equal_approx(body.open, body.goal):
			_swinging.erase(body)
	_until_looked -= delta
	if _until_looked <= 0.0:
		_until_looked = 0.4
		for body: Body in _far.duplicate():
			_ask(body)


func _exit_tree() -> void:
	for body: Body in _bodies.values():
		if is_instance_valid(body.hinge) and body.hinge.get_parent() == null:
			body.hinge.free()
