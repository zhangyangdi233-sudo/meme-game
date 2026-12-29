extends Node3D
## Shows on any Node3D what words have made of it, without anything made for it: it grows, floats, falls, turns over,
## leans, glows, goes dark, is painted, is there many times over, breathes, moves while nobody looks, or is gone. What
## the axes mean stands in `word_thing.gd`. Everything is worked out from how the thing stood when it was first touched,
## so any state follows any other and an empty one brings it back exactly.
##
## Nobody is ever shut in: what grows or multiplies has no more to bump into than before, what goes away takes its
## collider along, and a collider comes back only once the player has stepped out of it.

const Thing = preload("res://scripts/words/word_thing.gd")
const Sounds = preload("res://scripts/words/word_sounds.gd")
const OVERLAY := preload("res://shaders/words_overlay.gdshader")
const PAINT := preload("res://shaders/words_paint.gdshader")
const SHINE := preload("res://shaders/words_shine.gdshader")
const HEAL := preload("res://shaders/words_heal.gdshader")
## The meta of a mesh that is light and nothing else, a flame and the air round it: it has no surface to be painted or to glow from inside.
const BARE := &"bare"

const AXES := [&"there", &"light", &"open", &"size", &"tall", &"up", &"turned", &"sound", &"moves", &"near", &"right", &"alive"]
const COLOURS := {
	"red": Color(0.58, 0.012, 0.012), "white": Color(0.88, 0.86, 0.82), "black": Color(0.006, 0.006, 0.007),
	"green": Color(0.03, 0.27, 0.07), "blue": Color(0.025, 0.09, 0.42), "yellow": Color(0.74, 0.47, 0.035),
}
## Whole walls, carpets and waters are dyed: in the paint a cup is painted with they would look like plastic. What is dark by
## itself takes so much of it.
const DYES := {
	"red": Color(0.36, 0.026, 0.022), "white": Color(0.80, 0.78, 0.74), "black": Color(0.010, 0.0095, 0.010),
	"green": Color(0.040, 0.165, 0.068), "blue": Color(0.034, 0.080, 0.235), "yellow": Color(0.60, 0.40, 0.085),
}
const DARK := 0.1
## A dark surface gets no lighter than this by dye: its wear would come out as blotches.
const TAKES := {"white": 0.66, "yellow": 0.66}
const SIZES := {-2: 0.22, -1: 0.5, 0: 1.0, 1: 1.7, 2: 2.6}
const HEIGHTS := {-2: 0.3, -1: 0.55, 0: 1.0, 1: 1.6, 2: 2.3}
## No thing grows past this (metres, along its longest side), unless it was longer before; it always grows a little.
const LONGEST := 2.5
const LEAST_GROWTH := 1.3
const CEILING := 2.68
const LEAN := deg_to_rad(15.0)
const FALLEN := deg_to_rad(84.0)
## How far it wanders from its place, and how near it comes.
const WANDER := 0.42
const NEAREST := 1.35
const UNSEEN_SECONDS := 0.55
## The ear for things that are heard; everything else hums (`HUM`).
const SOUNDS := {
	"door": "res://assets/audio/sfx/sealed_door_knock_altfuture.ogg",
	"tv": "res://assets/audio/sfx/tv_static_diarchangeli.ogg",
	"clock": "tick",
	"phone": "ring",
}
const HUM := "breath"
## How loud that is, a few steps away (dB): softer than what the game itself lets be heard. The knock has hardly any treble.
const HEARD := -12.0
const HEARD_KNOCK := -4.0
const COPIES_AT_MOST := 12
## With fewer than so many beside it on its own wall, the others go to other walls.
const LEAST_BESIDE := 4
## So many times as many places are looked at, for some to be before the player's eyes (radians from the middle of the picture).
const LOOKS_ON := 3
const IN_THE_PICTURE := 0.80
## So far off that wall lies their middle at most: a door's far handle goes into it.
const FLUSH := 0.045
## So far round a thing its shadow lies on the wall and the floor: a low one, a high one.
const SHADOWS := Vector2(0.24, 0.45)
## So far above a thing its shadow lies on the wall; further than this from its back there is no wall behind it. The walls are known to a
## hand's breadth: so far a patch goes into them.
const SHADOWS_ABOVE := 0.42
const BY_THE_WALL := 0.30
const INTO_THE_WALL := 0.08
const BEFORE_THE_WALL := 0.11
const GAP := 0.15
const TOUCHING := 0.04
const BESIDE_OTHERS := 0.08
## What is higher than this over the floor stands on something.
const OFF_THE_FLOOR := 0.05
## What hangs on a wall but comes down as far as that stands on the floor as well: a door.
const ON_THE_FLOOR := 0.12


## One thing as it was found, as it stands, and where it is going.
class Shape:
	var thing: Thing
	var parts: Array[Node3D] = []
	var bases: Array[Transform3D] = []
	## Which part it was found as, if it is in several places by turns (`word_thing.gd`: `by_turns`).
	var first := 0
	## How each was left, in what it hangs in: by the difference one sees that the level has moved it since.
	var left: Array[Transform3D] = []
	var meshes: Array[GeometryInstance3D] = []
	var lamps: Array[Light3D] = []
	var energies: Array[float] = []
	var bodies: Array[CollisionObject3D] = []
	var layers: Array[Vector2i] = []
	var box := AABB()
	var fixed := "floor"
	## The level axis it leans and turns over about: the way it is thinnest.
	var axis := Vector3.BACK
	var state := {}
	var now := {}
	var goal := {}
	var speed := {}
	var overlay: ShaderMaterial
	var glow: OmniLight3D
	var voice: AudioStreamPlayer3D
	var copies: Array[Node3D] = []
	var places: Array[Transform3D] = []
	## What is drawn over its shadows once it has left its place, and where.
	var patches: Array[MeshInstance3D] = []
	var laid: Array[Transform3D] = []
	var looked_behind := false
	var age := 0.0
	var unseen := 0.0
	var walk := Vector3.ZERO
	var walk_goal := Vector3.ZERO
	var facing := 0.0
	var floor_y := 0.0
	var solid := true
	## What it stands on, once that has been changed too: it goes along.
	var carrier: Shape
	## What it hangs in, and where that was: whole parts of a level may be moved about.
	var ground: Node3D
	var ground_was := Transform3D.IDENTITY
	## By what that has been moved since: all that is written down here is as it was before.
	var shift := Transform3D.IDENTITY
	var moved := Transform3D.IDENTITY
	var turned := Basis.IDENTITY


const REST := {&"wide": 1.0, &"tall": 1.0, &"lift": 0.0, &"roll": 0.0, &"lean": 0.0, &"yaw": 0.0, &"there": 1.0, &"glow": 0.0, &"tint": 0.0, &"way": 0.0, &"lamp": 1.0}
## Springs: the first two swing past their goal a little, the rest settle.
const LIVELY := [&"wide", &"tall", &"lift", &"roll", &"lean"]

var eye: Camera3D
## Whether a point lies where a thing can stand; the level may narrow it (`func(point: Vector3) -> bool`).
var stands_at := Callable()
## thing id -> the things that stand on it.
var riders := Callable()
## In a level whose light is baked for a lens of its own: how much light there is on white paper, in that lens's measure.
## White: the level is lit and shown the plain way.
var measure := Color.WHITE
## How high a thing can reach.
var ceiling := CEILING
## When its paint is laid on (`render_priority`): below 0 where water lies over some of it, or the water would be painted too.
var paint_goes := 0
## The number (`instance uniform`) by which such a level says to each mesh how bright it is: the others of a thing get it from the first.
var light_number := &""
## In a level whose walls are no bodies: `func(from: Vector3, to: Vector3) -> Vector3`, where that way ends at a wall or the
## floor, INF if nothing is in it.
var blocked := Callable()
## In a level whose light is baked: a thing that goes leaves its shadow on the wall and on the floor, and they have to be healed.
var heals := false
## Told of every paint that is made: where something else cuts things open (the frames of floor two), the paint has to end there too.
var ends := Callable()
var _shapes := {}


## The colour for a whole surface that is so light by itself (0 to 1).
static func dye(colour: String, typical: float) -> Color:
	return (DYES.get(colour, Color.BLACK) as Color) * (float(TAKES.get(colour, 1.0)) if typical < DARK else 1.0)


func change(thing: Thing, state: Dictionary, sudden := false) -> void:
	if thing.nodes.is_empty():
		return
	var shape: Shape = _shapes.get(thing.id)
	if shape == null or shape.thing != thing and not _same_nodes(shape.thing, thing):
		if shape != null:
			_drop(shape)
		if state.is_empty():
			_shapes.erase(thing.id)
			return
		shape = _take_up(thing)
		_shapes[thing.id] = shape
		_take_along(shape)
	shape.thing = thing
	shape.state = state.duplicate(true)
	_aim(shape, sudden)


## What stands on a thing moves with it, whether anything was said about it or not. It is taken up now, before its ground
## moves away under it.
func _take_along(shape: Shape) -> void:
	if not riders.is_valid():
		return
	for rider: Thing in riders.call(shape.thing.id):
		var on_top: Shape = _shapes.get(rider.id)
		if on_top == null:
			if rider.nodes.is_empty():
				continue
			on_top = _take_up(rider)
			_shapes[rider.id] = on_top
		on_top.carrier = shape
	if shape.thing.on != &"" and _shapes.has(shape.thing.on):
		shape.carrier = _shapes[shape.thing.on]


func forget() -> void:
	for shape: Shape in _shapes.values():
		_drop(shape)
	_shapes.clear()


func _enter_tree() -> void:
	get_tree().node_added.connect(_takes_in)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_takes_in)


## A level may add to a thing while it is changed (a machine lets its bottles fall): what comes to it later is as gone and as coloured as
## the rest.
func _takes_in(node: Node) -> void:
	if _shapes.is_empty() or not node is GeometryInstance3D:
		return
	for shape: Shape in _shapes.values():
		if shape.parts.any(func(part: Variant) -> bool: return is_instance_valid(part) and (part as Node).is_ancestor_of(node)):
			shape.meshes.append(node)
			if shape.overlay != null:
				_dress(node, shape.overlay)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	var step := minf(delta, 0.05)
	for shape: Shape in _shapes.values():
		if not _still_there(shape):
			_shapes.erase(shape.thing.id)
			_drop(shape)
			continue
		shape.age += step
		shape.shift = shape.ground.global_transform * shape.ground_was.affine_inverse() if shape.ground != null and is_instance_valid(shape.ground) and shape.ground.is_inside_tree() else Transform3D.IDENTITY
		_spring(shape, step)
		_live(shape, step)
		if shape.carrier == null:
			_pose(shape)
			_sync_bodies(shape)
	for shape: Shape in _shapes.values():
		if shape.carrier != null:
			_pose(shape)
			_sync_bodies(shape)


# --- taking a thing up ----------------------------------------------------------------------------------------------


func _same_nodes(one: Thing, other: Thing) -> bool:
	return one.nodes == other.nodes


func _still_there(shape: Shape) -> bool:
	for part in shape.parts:
		if not is_instance_valid(part) or not part.is_inside_tree():
			return false
	return true


func _take_up(thing: Thing) -> Shape:
	var shape := Shape.new()
	shape.thing = thing
	var first := true
	var found := _is_there_as(thing)
	for node in thing.nodes:
		if not is_instance_valid(node) or thing.nodes.any(func(other: Variant) -> bool: return is_instance_valid(other) and other != node and (other as Node).is_ancestor_of(node)):
			continue
		if node == found:
			shape.first = shape.parts.size()
		shape.parts.append(node)
		shape.bases.append(node.global_transform)
		for child: Node in [node] + node.find_children("*", "Node3D", true, false):
			if child is GeometryInstance3D:
				var mesh := child as GeometryInstance3D
				shape.meshes.append(mesh)
				var bounds := mesh.global_transform * mesh.get_aabb()
				if mesh.is_visible_in_tree() and bounds.size.length() < 20.0 and not mesh.has_meta(BARE) and (found == null or node == found):
					shape.box = bounds if first else shape.box.merge(bounds)
					first = false
			elif child is Light3D:
				shape.lamps.append(child)
				shape.energies.append((child as Light3D).light_energy)
			elif child is CollisionObject3D:
				_add_body(shape, child)
	for body in thing.bodies:
		if is_instance_valid(body):
			_add_body(shape, body)
	if first:
		# Nothing of it is to be seen, and what is only where one looks (`word_thing.gd`: `yields`) may be nowhere just now.
		var middle := thing.at()
		if not middle.is_finite():
			middle = shape.parts[shape.first].global_position if not shape.parts.is_empty() else Vector3.ZERO
		shape.box = AABB(middle - Vector3.ONE * 0.2, Vector3.ONE * 0.4)
	var size := shape.box.size
	shape.axis = Vector3.RIGHT if size.x < size.z else Vector3.BACK
	shape.fixed = thing.fixed
	if shape.fixed.is_empty():
		var bottom := shape.box.position.y
		shape.fixed = "ceiling" if shape.box.end.y > 2.2 and bottom > 1.7 else ("wall" if bottom > 0.55 and minf(size.x, size.z) < 0.25 else "floor")
	shape.floor_y = _floor_under(shape)
	shape.ground = shape.parts[0].get_parent() as Node3D if not shape.parts.is_empty() else null
	shape.ground_was = shape.ground.global_transform if shape.ground != null else Transform3D.IDENTITY
	shape.now = REST.duplicate()
	shape.goal = REST.duplicate()
	for name: StringName in REST:
		shape.speed[name] = 0.0
	return shape


## Of a thing that is in several places by turns: the one it is in now.
static func _is_there_as(thing: Thing) -> Node3D:
	var best: Node3D = null
	var least := INF
	if thing.by_turns:
		var at := thing.at()
		for node in thing.nodes:
			if is_instance_valid(node) and node.is_inside_tree():
				var far := (node.global_position.distance_to(at) if at.is_finite() else 0.0) + (0.0 if node.is_visible_in_tree() else 1000.0)
				if far < least:
					best = node
					least = far
	return best


## How far from where the thing was found a part is that stands for it by turns.
static func _aside(shape: Shape, index: int) -> Vector3:
	return shape.bases[index].origin - shape.bases[shape.first].origin if shape.thing.by_turns and index >= 0 else Vector3.ZERO


## What was done to a part: the same as to the others, but each about its own middle if it is one of several places.
static func _done_to(shape: Shape, index: int) -> Transform3D:
	var aside := _aside(shape, index)
	return shape.moved if aside == Vector3.ZERO else shape.moved.translated(aside) * Transform3D(Basis.IDENTITY, -aside)


func _add_body(shape: Shape, body: CollisionObject3D) -> void:
	if body not in shape.bodies:
		shape.bodies.append(body)
		shape.layers.append(Vector2i(body.collision_layer, body.collision_mask))


func _floor_under(shape: Shape) -> float:
	var centre := shape.box.get_center()
	var hit := _ray(centre, centre + Vector3.DOWN * 4.0, shape)
	return (hit["position"] as Vector3).y if not hit.is_empty() else minf(0.0, shape.box.position.y)


func _ray(from: Vector3, to: Vector3, shape: Shape) -> Dictionary:
	if not is_inside_tree():
		return {}
	if blocked.is_valid():
		var end: Vector3 = blocked.call(from, to)
		return {} if end == Vector3.INF else {"position": end}
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var skipped: Array[RID] = []
	for body in shape.bodies:
		if is_instance_valid(body):
			skipped.append(body.get_rid())
	query.exclude = skipped
	return get_world_3d().direct_space_state.intersect_ray(query)


## Puts a thing back exactly as it was found.
func _drop(shape: Shape) -> void:
	if _still_there(shape):
		_follow(shape)
	for index in shape.parts.size():
		var part := shape.parts[index]
		if is_instance_valid(part) and part.is_inside_tree():
			part.global_transform = shape.shift * shape.bases[index]
	for mesh in shape.meshes:
		if is_instance_valid(mesh):
			mesh.transparency = 0.0
			_put_out_of_sight(mesh, false)
			if mesh.material_overlay == shape.overlay:
				mesh.material_overlay = null
	for index in shape.lamps.size():
		if is_instance_valid(shape.lamps[index]) and not shape.thing.lit_by_level:
			shape.lamps[index].light_energy = shape.energies[index]
	for index in shape.bodies.size():
		if is_instance_valid(shape.bodies[index]):
			shape.bodies[index].collision_layer = shape.layers[index].x
			shape.bodies[index].collision_mask = shape.layers[index].y
	for node: Node in [shape.glow, shape.voice] + shape.patches:
		if is_instance_valid(node):
			node.queue_free()
	_clear_copies(shape)


# --- what it goes to ------------------------------------------------------------------------------------------------


func _stand(shape: Shape, axis: StringName) -> int:
	return shape.thing.shown(axis, shape.state)


func _aim(shape: Shape, sudden: bool) -> void:
	var goal: Dictionary = REST.duplicate()
	var size := shape.box.size
	var longest := maxf(size.x, maxf(size.y, size.z))
	var most := maxf(LEAST_GROWTH, LONGEST / maxf(longest, 0.05))
	goal[&"wide"] = minf(SIZES[clampi(_stand(shape, &"size"), -2, 2)], most)
	goal[&"tall"] = HEIGHTS[clampi(_stand(shape, &"tall"), -2, 2)]
	if shape.fixed == "floor":
		goal[&"tall"] = minf(goal[&"tall"], maxf(1.0, (ceiling - shape.floor_y) / maxf(size.y * goal[&"wide"], 0.05)))
	var up := _stand(shape, &"up")
	if up > 0:
		var room: float = ceiling - shape.floor_y - size.y * goal[&"wide"] * goal[&"tall"] - (shape.box.position.y - shape.floor_y)
		goal[&"lift"] = clampf(0.55 * up, 0.12, maxf(0.12, room))
	elif up < 0:
		if shape.fixed == "floor":
			goal[&"lean"] = FALLEN
		else:
			goal[&"lift"] = shape.floor_y - shape.box.position.y
			goal[&"lean"] = deg_to_rad(11.0)
	if _stand(shape, &"turned") != 0:
		goal[&"roll"] = PI
	if _stand(shape, &"right") < 0:
		goal[&"lean"] += LEAN
	goal[&"there"] = 0.0 if int(shape.state.get(&"there", 1)) < 0 else 1.0
	var light := _stand(shape, &"light")
	if shape.lamps.is_empty():
		goal[&"glow"] = maxf(0.0, light)
	else:
		goal[&"lamp"] = 0.0 if light < 0 else (1.6 if light > 0 else 1.0)
	var painted: String = shape.state.get(&"colour", "black" if light < 0 and shape.lamps.is_empty() else "")
	goal[&"tint"] = 0.0 if painted.is_empty() else (0.94 if shape.state.has(&"colour") else 0.9)
	goal[&"way"] = 1.0 if &"exit" in (shape.state.get(&"roles", []) as Array) else 0.0
	shape.goal = goal
	# What can be taken along is small, and its level puts its shadow away with it.
	if heals and not shape.looked_behind and shape.thing.sunk == 0.0 and shape.thing.takes.is_empty() and _leaves_its_place(shape):
		_heal(shape)
	if goal[&"glow"] > 0.0 or goal[&"tint"] > 0.0 or goal[&"way"] > 0.0:
		_wear_overlay(shape)
	if not painted.is_empty():
		var paint: Color = COLOURS[painted]
		shape.overlay.set_shader_parameter(&"tint", Color(paint.r, paint.g, paint.b, 0.0))
		shape.overlay.set_meta(&"paint", paint)
	if goal[&"glow"] > 0.0 or goal[&"way"] > 0.0:
		_light_up(shape)
	_give_voice(shape, _stand(shape, &"sound"))
	_multiply(shape, int(shape.state.get(&"many", 1)), sudden)
	if _stand(shape, &"moves") <= 0 and _stand(shape, &"near") == 0:
		shape.walk_goal = Vector3.ZERO
	if sudden:
		for name: StringName in REST:
			shape.now[name] = goal[name]
			shape.speed[name] = 0.0
		shape.walk = shape.walk_goal
		if _stand(shape, &"moves") <= 0 and _stand(shape, &"near") == 0 and _stand(shape, &"alive") <= 0:
			shape.facing = 0.0
		_pose(shape)
		_sync_bodies(shape)


func _spring(shape: Shape, step: float) -> void:
	for name: StringName in REST:
		var gap: float = shape.goal[name] - shape.now[name]
		if name in LIVELY:
			var pull := gap * 62.0 - float(shape.speed[name]) * 9.5
			shape.speed[name] += pull * step
			shape.now[name] += float(shape.speed[name]) * step
			if absf(gap) < 0.0004 and absf(shape.speed[name]) < 0.002:
				shape.now[name] = shape.goal[name]
				shape.speed[name] = 0.0
		else:
			shape.now[name] = move_toward(shape.now[name], shape.goal[name], step * 1.7)


## What it does by itself: wanders and comes nearer while nobody looks.
func _live(shape: Shape, step: float) -> void:
	var moves := _stand(shape, &"moves") > 0
	var near := _stand(shape, &"near")
	var alive := _stand(shape, &"alive") > 0
	if eye != null and is_instance_valid(eye) and eye.is_inside_tree() and (moves or near != 0 or alive):
		var centre := shape.shift * (shape.box.get_center() + shape.walk)
		var seen := eye.is_position_in_frustum(centre) and eye.global_position.distance_to(centre) < 16.0
		shape.unseen = 0.0 if seen else shape.unseen + step
		if shape.unseen > UNSEEN_SECONDS:
			shape.unseen = 0.0
			_step_unseen(shape, moves, near, alive)
	if not (moves or near != 0 or alive):
		shape.facing = move_toward(wrapf(shape.facing, -PI, PI), 0.0, step * 1.2)
	# While it is looked at it stands still; the change was made behind the player's back.
	shape.walk = shape.walk.move_toward(shape.walk_goal, step * (30.0 if shape.unseen > 0.0 else 0.9))


func _step_unseen(shape: Shape, moves: bool, near: int, alive: bool) -> void:
	var home := shape.box.get_center()
	var player := _player_from(shape)
	var flat := Vector3(player.x - home.x, 0.0, player.z - home.z)
	if alive or near > 0:
		shape.facing = _turn_towards(shape, player)
	if shape.fixed == "ceiling" or shape.fixed == "wall" and near == 0:
		if moves:
			shape.facing = randf_range(-0.12, 0.12)
		return
	var goal := shape.walk_goal
	if near > 0:
		var left := flat - goal
		var reach := maxf(0.0, left.length() - NEAREST - maxf(shape.box.size.x, shape.box.size.z) * 0.5)
		goal += left.normalized() * minf(reach, 0.45 * near)
	elif near < 0:
		goal -= flat.normalized() * minf(0.4, maxf(0.0, 1.8 - goal.length()))
	elif moves:
		goal = Vector3(randf_range(-WANDER, WANDER), 0.0, randf_range(-WANDER, WANDER))
		shape.facing += randf_range(-0.5, 0.5)
		if (flat - goal).length() < NEAREST:
			return
	if (not stands_at.is_valid() or stands_at.call(shape.shift * (home + goal))) and _ray(shape.shift * (home + shape.walk_goal), shape.shift * (home + goal), shape).is_empty():
		shape.walk_goal = goal


## Where the player is, seen from where the thing was found.
func _player_from(shape: Shape) -> Vector3:
	return shape.shift.affine_inverse() * eye.global_position


func _turn_towards(shape: Shape, player: Vector3) -> float:
	var home := shape.box.get_center()
	var flat := Vector2(player.x - home.x, player.z - home.z)
	if flat.length() < 0.2 or shape.fixed != "floor":
		return shape.facing
	return wrapf(atan2(flat.x, flat.y) - atan2(shape.axis.x, shape.axis.z), -PI, PI)


# --- how it looks ---------------------------------------------------------------------------------------------------


## A level goes on moving what is its own: a leaf swings, a cart is pushed away, a ball rolls. Where that has brought it is where it was
## found, from then on, and what words did to it comes on top.
func _follow(shape: Shape) -> void:
	for index in shape.left.size():
		var part := shape.parts[index]
		if part.transform == shape.left[index]:
			continue
		var stands := shape.shift.affine_inverse() * part.global_transform
		var was := shape.bases[index]
		var done := _done_to(shape, index)
		if _goes_on_from(stands, done * was, was):
			stands = done.affine_inverse() * stands
		shape.bases[index] = stands
		if index == shape.first:
			shape.box.position += stands.origin - was.origin
			shape.floor_y += stands.origin.y - was.origin.y


## Whether the level has turned or shifted a thing on from where words `had` it (a hinge is given its angle and nothing else), and not put it
## somewhere as if nothing had ever been said of it: then its size or its place is still the one words gave it, or it is only a little further.
static func _goes_on_from(stands: Transform3D, had: Transform3D, was: Transform3D) -> bool:
	var size := had.basis.get_scale()
	var keeps_size := size.distance_to(was.basis.get_scale()) > 0.01 and size.distance_to(stands.basis.get_scale()) < 0.001
	var keeps_place := had.origin.distance_to(was.origin) > 0.01 and had.origin.distance_to(stands.origin) < 0.001
	return keeps_size or keeps_place or _apart(stands, had) < _apart(was, had) * 0.5


static func _apart(one: Transform3D, other: Transform3D) -> float:
	return one.origin.distance_to(other.origin) + one.basis.x.distance_to(other.basis.x) + one.basis.y.distance_to(other.basis.y) + one.basis.z.distance_to(other.basis.z)


func _pose(shape: Shape) -> void:
	_follow(shape)
	var now := shape.now
	var wide: float = now[&"wide"]
	var tall: float = now[&"tall"]
	var lift: float = now[&"lift"]
	var yaw := lerp_angle(now[&"yaw"], shape.facing, 1.0)
	if _stand(shape, &"alive") > 0:
		var breath := sin(shape.age * TAU / 4.3)
		wide *= 1.0 + 0.012 * breath
		tall *= 1.0 + 0.026 * sin(shape.age * TAU / 4.3 + 0.5)
	if _stand(shape, &"up") > 0:
		lift += 0.045 * sin(shape.age * 1.15) * clampf(lift * 4.0, 0.0, 1.0)
		yaw += 0.10 * sin(shape.age * 0.37)
	var centre := shape.box.get_center()
	var turn := Basis(Vector3.UP, yaw) * Basis(shape.axis, float(now[&"roll"]) + float(now[&"lean"]))
	var basis := turn * Basis.from_scale(Vector3(wide, wide * tall, wide))
	var move := Transform3D(basis, centre) * Transform3D(Basis.IDENTITY, -centre)
	# It stands on what it stood on and hangs from where it hung, however it is turned.
	var moved := move * shape.box
	if shape.fixed == "floor" or shape.fixed == "wall" and shape.box.position.y - shape.floor_y < ON_THE_FLOOR:
		move.origin.y += shape.box.position.y - moved.position.y
	elif shape.fixed == "ceiling":
		move.origin.y += shape.box.end.y - moved.end.y
	move.origin += shape.walk + Vector3.UP * lift
	if shape.thing.sunk > 0.0:
		# What no longer fits its hole in the wall stands before it.
		var out_of_it := maxf(maxf(wide, wide * tall) - 1.0, maxf(absf(sin(float(now[&"roll"]) + float(now[&"lean"]))), maxf(absf(lift), shape.walk.length())))
		move.origin += _forth(shape) * shape.thing.sunk * smoothstep(0.01, 0.16, out_of_it)
	var ride := _ride(shape)
	move = ride * move
	shape.moved = move
	shape.turned = ride.basis * turn
	var at_home := move
	move = shape.shift * move
	var there: float = now[&"there"]
	for index in shape.parts.size():
		shape.parts[index].global_transform = shape.shift * _done_to(shape, index) * shape.bases[index]
	shape.left.assign(shape.parts.map(func(part: Node3D) -> Transform3D: return part.transform))
	for mesh in shape.meshes:
		if is_instance_valid(mesh):
			mesh.transparency = clampf(1.0 - there, 0.0, 1.0)
			_put_out_of_sight(mesh, there < 0.02)
	if not shape.thing.lit_by_level:
		for index in shape.lamps.size():
			if is_instance_valid(shape.lamps[index]):
				shape.lamps[index].light_energy = shape.energies[index] * float(now[&"lamp"]) * there
	for index in shape.copies.size():
		var pop := clampf((shape.age - float(shape.copies[index].get_meta(&"born"))) * 3.2, 0.0, 1.0)
		var grown := 1.0 - pow(1.0 - pop, 3.0)
		shape.copies[index].global_transform = shape.shift * shape.places[index] * Transform3D(Basis.IDENTITY, centre) * Transform3D(Basis.from_scale(Vector3.ONE * maxf(grown, 0.001)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -centre) * at_home
		shape.copies[index].visible = there > 0.02
	var away := maxf(maxf(1.0 - there, 1.0 - minf(wide, wide * tall)), maxf(absf(lift), shape.walk.length()) * 2.0)
	away = clampf(maxf(away, absf(sin(float(now[&"lean"])))) * 1.4, 0.0, 1.0)
	for index in shape.patches.size():
		shape.patches[index].global_transform = shape.shift * shape.laid[index]
		shape.patches[index].visible = away > 0.004
		(shape.patches[index].material_override as ShaderMaterial).set_shader_parameter(&"over", away)
	if light_number != &"" and not shape.copies.is_empty():
		_hand_light_on(shape)
	if shape.overlay != null:
		var paint: Color = shape.overlay.get_meta(&"paint", Color.BLACK)
		shape.overlay.set_shader_parameter(&"tint", Color(paint.r, paint.g, paint.b, float(now[&"tint"]) * there))
		var shines := shape.overlay if shape.overlay.next_pass == null else shape.overlay.next_pass as ShaderMaterial
		shines.set_shader_parameter(&"glow", float(now[&"glow"]) * there)
		shines.set_shader_parameter(&"leads_out", now[&"way"])
	var here := shape.shift * (at_home * centre + _aside(shape, shape.parts.find(_is_there_as(shape.thing))))
	if shape.glow != null:
		shape.glow.global_position = here
		var most := maxf(measure.r, maxf(measure.g, measure.b))
		shape.glow.light_color = Color(1.0, 0.82, 0.55).lerp(Color(0.90, 0.95, 1.0), now[&"way"]) * (measure / most)
		shape.glow.light_energy = (1.1 * float(now[&"glow"]) * there + 0.75 * float(now[&"way"])) * most
		shape.glow.visible = shape.glow.light_energy > 0.01
	if shape.voice != null:
		shape.voice.global_position = here


## Glass and smoke have a transparency of their own and heed no other: what is gone is on no layer. Whether a part is shown is the
## level's business.
static func _put_out_of_sight(mesh: GeometryInstance3D, gone: bool) -> void:
	if gone and mesh.layers != 0:
		mesh.set_meta(&"layers", mesh.layers)
		mesh.layers = 0
	elif not gone and mesh.has_meta(&"layers"):
		mesh.layers = mesh.get_meta(&"layers")
		mesh.remove_meta(&"layers")


func _hand_light_on(shape: Shape) -> void:
	var first := _meshes_under(shape.parts)
	for copy in shape.copies:
		var own := _meshes_under(copy.get_children())
		for index in mini(first.size(), own.size()):
			var level: Variant = first[index].get_instance_shader_parameter(light_number)
			if level != null and level != own[index].get_instance_shader_parameter(light_number):
				own[index].set_instance_shader_parameter(light_number, level)


static func _meshes_under(nodes: Array) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for node: Node in nodes:
		if node is GeometryInstance3D:
			out.append(node)
		for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
			out.append(child)
	return out


## Where the thing under it takes it: along and round with it, at its own size; down to the floor when that is gone.
func _ride(shape: Shape) -> Transform3D:
	var under := shape.carrier
	if under == null:
		return Transform3D.IDENTITY
	var middle := shape.box.get_center()
	var foot := Vector3(middle.x, shape.box.position.y, middle.z)
	var to := under.moved * foot
	to.y -= maxf(0.0, foot.y - under.floor_y) * (1.0 - float(under.now[&"there"]))
	return Transform3D(under.turned, to) * Transform3D(Basis.IDENTITY, -foot)


func _wear_overlay(shape: Shape) -> void:
	if shape.overlay == null:
		shape.overlay = ShaderMaterial.new()
		shape.overlay.shader = OVERLAY if measure == Color.WHITE else PAINT
		if measure != Color.WHITE:
			# Paint on baked light is laid over it; what shines comes on top, in the lens's own measure.
			var shine := ShaderMaterial.new()
			shine.shader = SHINE
			shine.set_shader_parameter(&"measure", Vector3(measure.r, measure.g, measure.b))
			shape.overlay.next_pass = shine
			shine.render_priority = paint_goes
			if ends.is_valid():
				ends.call(shine)
		shape.overlay.render_priority = paint_goes
		if ends.is_valid():
			ends.call(shape.overlay)
	for mesh in shape.meshes:
		if is_instance_valid(mesh):
			_dress(mesh, shape.overlay)


static func _dress(mesh: GeometryInstance3D, overlay: Material) -> void:
	if not mesh.has_meta(BARE):
		mesh.material_overlay = overlay


func _light_up(shape: Shape) -> void:
	if shape.glow == null:
		shape.glow = OmniLight3D.new()
		shape.glow.omni_range = 4.2
		shape.glow.omni_attenuation = 1.6
		shape.glow.light_specular = 0.3
		add_child(shape.glow)


func _give_voice(shape: Shape, sound: int) -> void:
	if sound <= 0:
		if shape.voice != null:
			shape.voice.queue_free()
			shape.voice = null
		for part in shape.parts:
			for player: Node in part.find_children("*", "AudioStreamPlayer3D", true, false):
				(player as AudioStreamPlayer3D).volume_db = -80.0 if sound < 0 else float(player.get_meta(&"loud", (player as AudioStreamPlayer3D).volume_db))
		return
	if shape.voice != null:
		return
	var path := HUM
	var loud := HEARD
	for kind in shape.thing.kinds + (shape.state.get(&"roles", []) as Array):
		if SOUNDS.has(str(kind)):
			path = SOUNDS[str(kind)]
			loud = HEARD_KNOCK if str(kind) == "door" else HEARD
			break
	var stream := Sounds.stream(path)
	if stream == null and path.begins_with("res://") and ResourceLoader.exists(path):
		stream = load(path)
	if stream == null:
		return
	shape.voice = AudioStreamPlayer3D.new()
	shape.voice.stream = stream
	shape.voice.unit_size = 2.4
	shape.voice.max_distance = 14.0
	shape.voice.volume_db = loud
	add_child(shape.voice)
	shape.voice.finished.connect(shape.voice.play)
	shape.voice.play()


func _sync_bodies(shape: Shape) -> void:
	var solid: bool = float(shape.goal[&"there"]) > 0.5 and _stand(shape, &"up") == 0 and _stand(shape, &"size") >= -1 and shape.walk.length() < 0.25
	if solid and not shape.solid and eye != null and is_instance_valid(eye) and eye.is_inside_tree():
		var away := _player_from(shape) - shape.box.get_center()
		var reach := maxf(shape.box.size.x, shape.box.size.z) * 0.5 + 0.45
		solid = absf(away.x) > reach or absf(away.z) > reach
	if solid == shape.solid:
		return
	shape.solid = solid
	for index in shape.bodies.size():
		if is_instance_valid(shape.bodies[index]):
			shape.bodies[index].collision_layer = shape.layers[index].x if solid else 0
			shape.bodies[index].collision_mask = shape.layers[index].y if solid else 0


# --- what it leaves behind ------------------------------------------------------------------------------------------


func _leaves_its_place(shape: Shape) -> bool:
	return float(shape.goal[&"there"]) < 1.0 or minf(shape.goal[&"wide"], shape.goal[&"tall"]) < 0.99 or absf(shape.goal[&"lift"]) > 0.01 or absf(shape.goal[&"lean"]) > 0.01 \
			or _stand(shape, &"moves") > 0 or _stand(shape, &"near") != 0


## Looks for the wall behind it, for others it stands close against, and for the floor under it, and lays a patch on each.
func _heal(shape: Shape) -> void:
	shape.looked_behind = true
	# It must not find itself.
	var layers := shape.bodies.map(func(body: Variant) -> int: return (body as CollisionObject3D).collision_layer if is_instance_valid(body) else 0)
	for body in shape.bodies:
		if is_instance_valid(body):
			body.collision_layer = 0
	_lay_patches(shape)
	for index in shape.bodies.size():
		if is_instance_valid(shape.bodies[index]):
			shape.bodies[index].collision_layer = layers[index]


func _lay_patches(shape: Shape) -> void:
	if shape.fixed == "ceiling":
		return
	var centre := shape.box.get_center()
	var forth := _forth(shape)
	var side := Vector3.UP.cross(forth).normalized()
	var stands := shape.fixed == "floor"
	# What stands on a table leaves its shadow there, and has nothing to do with the walls.
	var is_on_top := stands and shape.box.position.y - shape.floor_y > OFF_THE_FLOOR
	var foot := shape.box.position.y if is_on_top else shape.floor_y
	# How far it is to the wall on each side, if there is one.
	var walls := {}
	if not is_on_top:
		for way: Vector3 in [-forth, forth]:
			if walls.is_empty():
				_look_for_wall(shape, way, BY_THE_WALL, walls)
		for way: Vector3 in [-side, side]:
			_look_for_wall(shape, way, _shadows(shape), walls)
	for way: Vector3 in walls:
		# On the walls beside it there is nothing of it to be seen, unless it touches them.
		if absf(way.dot(side)) > 0.5 and (not stands or float(walls[way]) > absf(shape.box.size.dot(way)) * 0.5 + TOUCHING):
			continue
		var low := foot if stands else shape.box.position.y - _shadows(shape)
		_lay_patch(shape, centre + way * float(walls[way]), -way, Vector3.UP, low - centre.y, shape.box.end.y + SHADOWS_ABOVE - centre.y, walls, stands)
	if stands:
		var from := _reach(shape, -forth, walls)
		var to := _reach(shape, forth, walls)
		_lay_patch(shape, Vector3(centre.x, foot, centre.z), Vector3.UP, forth, -from, to, walls, false, is_on_top)


func _look_for_wall(shape: Shape, way: Vector3, within: float, walls: Dictionary) -> void:
	var centre := shape.box.get_center()
	var met := _ray(shape.shift * centre, shape.shift * (centre + way * (absf(shape.box.size.dot(way)) * 0.5 + within)), shape)
	if not met.is_empty():
		walls[way] = (shape.shift.affine_inverse() * (met["position"] as Vector3) - centre).dot(way)


## How far to this side a patch goes from the middle of the thing: to the wall, and a little into it, or as far as the shadow lies. Where a
## gap is left before the wall, the patch ends in that, for there one sees how it goes on.
static func _reach(shape: Shape, way: Vector3, walls: Dictionary) -> float:
	var half := absf(shape.box.size.dot(way)) * 0.5
	for wall: Vector3 in walls:
		if wall.dot(way) > 0.9:
			return float(walls[wall]) + (INTO_THE_WALL if float(walls[wall]) - half < GAP else -BEFORE_THE_WALL)
	return half + _shadows(shape)


static func _ends_at_a_wall(shape: Shape, way: Vector3, walls: Dictionary) -> bool:
	return walls.keys().any(func(wall: Vector3) -> bool: return wall.dot(way) > 0.9 and float(walls[wall]) - absf(shape.box.size.dot(way)) * 0.5 < GAP)


## How far round it its shadow lies: the lamps hang above it.
static func _shadows(shape: Shape) -> float:
	if shape.thing.shadows > 0.0:
		return shape.thing.shadows
	return clampf(shape.box.size.y * 0.5, SHADOWS.x, SHADOWS.y) if shape.fixed == "floor" else SHADOWS.x


## A patch in the plane through `middle` that looks along `out`, from `low` to `high` along `up` and as far to its sides as `_reach` says.
func _lay_patch(shape: Shape, middle: Vector3, out: Vector3, up: Vector3, low: float, high: float, walls: Dictionary, foot_ends: bool, on_top := false) -> void:
	var right := up.cross(out)
	var half := Vector2(absf(shape.box.size.dot(right)), absf(shape.box.size.dot(up))) * 0.5
	var ways: Array[Vector3] = [-right, right, -up, up]
	var reaches := [_reach(shape, -right, walls), _reach(shape, right, walls), -low, high]
	# On each side there has to be the same wall, or the same floor, for some way yet.
	var sides := Vector4.ZERO
	for side in 4:
		if side == 2 and foot_ends or _ends_at_a_wall(shape, ways[side], walls):
			continue
		# Nothing is known of tables. The patch itself sees where they end.
		var goes_on := on_top
		if not on_top:
			var across: Vector3 = right * (float(reaches[1]) - float(reaches[0])) * 0.5 if side > 1 else up * (float(reaches[3]) - float(reaches[2])) * 0.5
			var edge := middle + across + ways[side] * (float(reaches[side]) + 0.05)
			var before := edge + out * 0.3
			var met := _ray(shape.shift * before, shape.shift * (edge - out * 0.12), shape)
			goes_on = not met.is_empty() and absf((shape.shift * edge - (met["position"] as Vector3)).dot(shape.shift.basis * out)) < 0.06 and _ray(shape.shift * (middle + across + out * 0.3), shape.shift * before, shape).is_empty()
		if goes_on:
			sides[side] = 1.0
		elif side != 2:
			# Something else stands there: its own shadow is none of this.
			reaches[side] = minf(reaches[side], (half.x if side < 2 else half.y) + BESIDE_OTHERS)
	var size := Vector2(float(reaches[0]) + float(reaches[1]), float(reaches[2]) + float(reaches[3]))
	var off := Vector2(float(reaches[1]) - float(reaches[0]), float(reaches[3]) - float(reaches[2])) * 0.5
	var place := Transform3D(Basis(right, up, out), middle + right * off.x + up * off.y)
	if sides == Vector4.ZERO:
		return
	var patch := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	patch.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = HEAL
	paint.render_priority = -3
	paint.set_shader_parameter(&"size", size)
	paint.set_shader_parameter(&"sides", sides)
	paint.set_shader_parameter(&"stood", Vector4(-half.x - off.x, -half.y - off.y, half.x - off.x, half.y - off.y))
	paint.set_shader_parameter(&"hole", shape.thing.fills_a_hole and not is_zero_approx(place.basis.y.y))
	patch.material_override = paint
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not shape.meshes.is_empty() and is_instance_valid(shape.meshes[0]):
		patch.layers = shape.meshes[0].layers
	patch.visible = false
	add_child(patch)
	shape.patches.append(patch)
	shape.laid.append(place)


# --- many of it -----------------------------------------------------------------------------------------------------


func _clear_copies(shape: Shape) -> void:
	var leaves := shape.copies.filter(func(copy: Variant) -> bool: return is_instance_valid(copy))
	shape.meshes = shape.meshes.filter(func(mesh: Variant) -> bool:
		return is_instance_valid(mesh) and not leaves.any(func(copy: Node3D) -> bool: return copy.is_ancestor_of(mesh)))
	for copy in shape.copies:
		if is_instance_valid(copy):
			copy.queue_free()
	shape.copies.clear()
	shape.places.clear()


func _multiply(shape: Shape, count: int, sudden: bool) -> void:
	var wanted := clampi(count, 1, COPIES_AT_MOST) - 1
	if wanted == shape.copies.size():
		return
	_clear_copies(shape)
	if wanted <= 0:
		return
	for place in _places_for(shape, wanted):
		var copy := Node3D.new()
		add_child(copy)
		for index in shape.parts.size():
			var twin := shape.parts[index].duplicate(0) as Node3D
			for child: Variant in twin.find_children("*", "Node", true, false):
				# One inside another has gone with it.
				if not is_instance_valid(child):
					continue
				if child is CollisionObject3D or child is Light3D or child is AudioStreamPlayer3D or child is AnimationPlayer:
					child.get_parent().remove_child(child)
					child.free()
			copy.add_child(twin)
			twin.transform = shape.bases[index].translated(-_aside(shape, index))
			for child: Node in [twin] + twin.find_children("*", "GeometryInstance3D", true, false):
				if child is GeometryInstance3D:
					shape.meshes.append(child)
					_dress(child, shape.overlay)
		copy.set_meta(&"born", shape.age + (-1.0 if sudden else 0.07 * shape.copies.size()))
		shape.copies.append(copy)
		shape.places.append(place)
	shape.meshes = shape.meshes.filter(func(mesh: Variant) -> bool: return is_instance_valid(mesh))


## Out of the wall it is let into.
func _forth(shape: Shape) -> Vector3:
	if shape.thing.faces != Vector3.ZERO:
		return shape.shift.basis.inverse() * shape.thing.faces
	return shape.axis * (signf((_player_from(shape) - shape.box.get_center()).dot(shape.axis)) if eye != null and is_instance_valid(eye) and eye.is_inside_tree() else 1.0)


## Where the others stand: round it on the floor, beside it on the wall, along the ceiling; never on the player, never
## through a wall.
func _places_for(shape: Shape, wanted: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var centre := shape.box.get_center()
	var size := shape.box.size
	var side := Vector3.UP.cross(shape.axis).normalized()
	var width := absf(size.dot(side))
	var gap := maxf(width, minf(size.x, size.z)) + 0.14
	var spreads := shape.thing.spreads if not shape.thing.spreads.is_empty() else shape.fixed
	var player := _player_from(shape) if eye != null and is_instance_valid(eye) and eye.is_inside_tree() else Vector3.INF
	for index in range(1, 160):
		if out.size() >= wanted * LOOKS_ON:
			break
		var offset := Vector3.ZERO
		var turn := 0.0
		if spreads == "wall":
			var column := ((index + 1) / 2) * (1 if index % 2 == 1 else -1)
			var row := (index / 9) % 3 - 1 if index > 8 and shape.fixed == "wall" else 0
			offset = side * (column % 9) * (width + 0.12) + Vector3.UP * row * (size.y + 0.12)
			if offset.length() < 0.05:
				continue
			# Where it is by turns there is no room for another.
			if shape.thing.by_turns and range(shape.parts.size()).any(func(part: int) -> bool: return _aside(shape, part).distance_to(offset) < width + 0.05):
				continue
			var there := centre + offset
			if shape.fixed != "wall" and not _has_room(shape, there, side, width * 0.5):
				continue
			var forth := _forth(shape)
			# Behind a corner or behind the stairs they are of no use to anybody.
			if not _ray(shape.shift * (centre + forth * 0.25), shape.shift * (there + forth * 0.25), shape).is_empty():
				continue
			# There has to be a wall behind it.
			if shape.thing.sunk > 0.0:
				if _ray(shape.shift * (there + forth * 0.7), shape.shift * (there - forth * 0.4), shape).is_empty():
					continue
				offset += forth * shape.thing.sunk
			elif _ray(shape.shift * there, shape.shift * (there + shape.axis * 0.5), shape).is_empty() and _ray(shape.shift * there, shape.shift * (there - shape.axis * 0.5), shape).is_empty():
				continue
		else:
			var angle := index * 2.39996
			offset = Vector3(cos(angle), 0.0, sin(angle)) * gap * 0.86 * sqrt(float(index))
			turn = angle * 1.7
			if offset.length() > 4.5:
				break
		var at := centre + offset
		if player != Vector3.INF and Vector2(at.x - player.x, at.z - player.z).length() < 0.85 + width * 0.5:
			continue
		if spreads != "wall" and (stands_at.is_valid() and not stands_at.call(shape.shift * at) or not _ray(shape.shift * centre, shape.shift * (at + offset.normalized() * width * 0.5), shape).is_empty()):
			continue
		if spreads == "floor":
			# It comes to stand on whatever is under it there: on the floor beside the table, or on the table.
			var under := _ray(shape.shift * at, shape.shift * (at + Vector3.DOWN * 4.0), shape)
			if not under.is_empty():
				offset.y = (shape.shift.affine_inverse() * (under["position"] as Vector3)).y - shape.box.position.y
		if out.any(func(other: Transform3D) -> bool: return other.origin.distance_to(offset) < 0.05):
			continue
		out.append(_turned_there(centre, turn, offset))
	if spreads == "wall" and _in_the_picture(shape, out).size() < mini(wanted, LEAST_BESIDE):
		_go_to_other_walls(shape, wanted * LOOKS_ON, out)
	# What is said to be many has to be seen to be: first those before the player's eyes.
	var first := _in_the_picture(shape, out)
	first.append_array(out.filter(func(place: Transform3D) -> bool: return place not in first))
	return first.slice(0, wanted)


## Those of these places that can be seen from where the player looks now.
func _in_the_picture(shape: Shape, places: Array[Transform3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if eye == null or not is_instance_valid(eye) or not eye.is_inside_tree():
		return out
	for place in places:
		var middle := shape.shift * (place * shape.box.get_center())
		var to := middle - eye.global_position
		if to.length() > 0.05 and (-eye.global_basis.z).angle_to(to) < IN_THE_PICTURE and _ray(eye.global_position, middle - to.normalized() * 0.25, shape).is_empty():
			out.append(place)
	return out


## Whether there is a place for it, all along its width.
func _has_room(shape: Shape, at: Vector3, along: Vector3, half: float) -> bool:
	return not stands_at.is_valid() or [0.0, -half, half].all(func(aside: float) -> bool: return stands_at.call(shape.shift * (at + along * aside)))


static func _turned_there(centre: Vector3, turn: float, offset: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, centre + offset) * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -centre)


## Where its own wall has no room for them the others have: as high as it hangs or stands, looking into the room, and only
## where the wall is flat as wide and as tall as it is.
func _go_to_other_walls(shape: Shape, wanted: int, out: Array[Transform3D]) -> void:
	var centre := shape.box.get_center()
	var forth := _forth(shape)
	var half := Vector2(absf(shape.box.size.dot(Vector3.UP.cross(shape.axis).normalized())), shape.box.size.y) * 0.5
	# What stands has its back to the wall, and room before it.
	var deep := shape.box.size.dot(shape.axis.abs())
	var flat := shape.fixed == "wall" or shape.thing.sunk > 0.0
	var off := minf(deep * 0.5, FLUSH) if flat else deep * 0.5 + 0.01
	var player := _player_from(shape) if eye != null and is_instance_valid(eye) and eye.is_inside_tree() else Vector3.INF
	var from := Vector3(player.x, centre.y, player.z) if player != Vector3.INF else centre + forth
	var back := shape.shift.affine_inverse()
	var meets := func(a: Vector3, b: Vector3) -> Vector3:
		var met := _ray(shape.shift * a, shape.shift * b, shape)
		return back * (met["position"] as Vector3) if not met.is_empty() else Vector3.INF
	for index in 72:
		if out.size() >= wanted:
			return
		var look := Vector3.FORWARD.rotated(Vector3.UP, index * 2.39996)
		var here: Vector3 = meets.call(from, from + look * 7.0)
		var beside: Vector3 = meets.call(from, from + look.rotated(Vector3.UP, 0.03) * 7.0)
		if here == Vector3.INF or beside == Vector3.INF:
			continue
		var along := Vector3(beside.x - here.x, 0.0, beside.z - here.z).normalized()
		var inward := along.cross(Vector3.UP)
		inward *= -signf(inward.dot(look))
		if along == Vector3.ZERO or inward.dot(look) > -0.3 or player != Vector3.INF and here.distance_to(from) < 0.86 + off:
			continue
		if not flat and (meets.call(here + inward * 0.05, here + inward * (deep + 0.3)) != Vector3.INF or not _has_room(shape, here + inward * off, along, half.x)):
			continue
		var offset := here + inward * off - centre
		if offset.length() < half.x * 2.0 + 0.12 or out.any(func(other: Transform3D) -> bool: return (other * centre - centre).distance_to(offset) < half.x * 2.0 + 0.12):
			continue
		var fits := true
		for corner: Vector2 in [Vector2(-1.0, 0.9), Vector2(1.0, 0.9), Vector2(-1.0, -0.9), Vector2(1.0, -0.9)]:
			var before := here + inward * 0.3 + along * corner.x * half.x + Vector3.UP * corner.y * half.y
			var there: Vector3 = meets.call(before, before - inward * 0.6)
			if there == Vector3.INF or absf(before.distance_to(there) - 0.3) > 0.05 or meets.call(here + inward * 0.3, before) != Vector3.INF:
				fits = false
				break
		if fits:
			out.append(_turned_there(centre, forth.signed_angle_to(inward, Vector3.UP), offset))
