extends SceneTree
## What words change stays the level's: a door that has been painted still swings, a cart that has grown is still pushed away, and nothing
## runs off by being moved from two sides. Once the words are taken back everything stands where the level has it.

const Changer = preload("res://scripts/words/thing_changer.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const TICK := 1.0 / 60.0
## Everything that can be done to a thing where it stands.
const SAID := {
	"nothing but light": {&"light": 1},
	"a colour": {&"colour": "red"},
	"greater": {&"size": 1},
	"smaller": {&"size": -1},
	"higher": {&"tall": 1},
	"upside down": {&"turned": 1},
	"in the air": {&"up": 1},
}

var _failures: Array[String] = []
var _changer: Changer
var _world: Node3D


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_changer = Changer.new()
	_world.add_child(_changer)
	_changer.set_process(false)
	for what: String in SAID:
		_test_a_leaf_swings_on_its_hinge(what)
		_test_what_the_level_turns_itself(what)
		_test_what_the_level_puts_somewhere_every_frame(what)
		_test_what_the_level_carries_off(what)
		_test_a_part_of_a_part(what)
	if _failures.is_empty():
		print("words changer tests passed")
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


## The leaf hangs on a hinge that the level turns: the leaf is the thing.
func _test_a_leaf_swings_on_its_hinge(what: String) -> void:
	var hinge := Node3D.new()
	hinge.position = Vector3(-3.0, 0.0, -2.0)
	_world.add_child(hinge)
	var leaf := _box(hinge, Vector3(0.9, 2.0, 0.05), Vector3(0.45, 1.0, 0.0))
	var thing := _thing("leaf", [leaf])
	_change(thing, SAID[what])
	var before := leaf.global_transform
	_pass(60, func(t: float) -> void: hinge.rotation.y = t * PI / 2.0)
	var turned := Transform3D(Basis(Vector3.UP, PI / 2.0), hinge.position) * Transform3D(Basis.IDENTITY, -hinge.position)
	_near(leaf.global_transform, turned * before, 0.12, "%s: the leaf goes round with its hinge" % what)
	_take_back(thing, leaf, turned * Transform3D(Basis.IDENTITY, hinge.position + Vector3(0.45, 1.0, 0.0)), what)
	hinge.free()


## The level turns the thing's own node, by one angle.
func _test_what_the_level_turns_itself(what: String) -> void:
	var pivot := _pivot(Vector3(2.0, 0.0, 1.0))
	var thing := _thing("pivot", [pivot])
	_change(thing, SAID[what])
	_pass(60, func(t: float) -> void: pivot.rotation.y = t * 1.2)
	_check(absf(wrapf(pivot.rotation.y - 1.2, -PI, PI)) < 0.12 or SAID[what].has(&"turned"), "%s: it stands as the level turned it: %.2f" % [what, pivot.rotation.y])
	var size := pivot.global_transform.basis.get_scale()
	_pass(30, func(_t: float) -> void: pivot.rotation.y = -1.9)
	_check(pivot.global_transform.basis.get_scale().distance_to(size) < 0.05, "%s: given another angle at one stroke it keeps its size: %s, not %s" % [what, pivot.global_transform.basis.get_scale(), size])
	_pass(60, func(t: float) -> void: pivot.position.y = 0.3 * sin(t * TAU))
	_check(pivot.global_transform.basis.get_scale().distance_to(size) < 0.05, "%s: bobbed up and down it keeps its size: %s, not %s" % [what, pivot.global_transform.basis.get_scale(), size])
	_in_bounds(pivot, what)
	_changer.forget()
	pivot.free()


## The level writes where it is every frame, whether it moves or not.
func _test_what_the_level_puts_somewhere_every_frame(what: String) -> void:
	var node := _pivot(Vector3(0.0, 0.0, -3.0))
	var home := node.transform
	var thing := _thing("written", [node])
	_change(thing, SAID[what])
	var changed := node.global_transform
	_pass(120, func(_t: float) -> void: node.transform = home)
	_near(node.global_transform, changed, 0.12, "%s: written again and again it still looks as was said" % what)
	_pass(60, func(t: float) -> void: node.transform = Transform3D(Basis.IDENTITY, Vector3(1.5 * t, 0.0, 0.0)) * home)
	_near(node.global_transform, Transform3D(Basis.IDENTITY, Vector3(1.5, 0.0, 0.0)) * changed, 0.15, "%s: and goes where the level takes it" % what)
	_take_back(thing, node, Transform3D(Basis.IDENTITY, Vector3(1.5, 0.0, 0.0)) * home, what)
	node.free()


## The level takes it away at one stroke: a cart that is found a storey higher.
func _test_what_the_level_carries_off(what: String) -> void:
	var node := _pivot(Vector3(-1.0, 0.0, 2.0))
	var thing := _thing("cart", [node])
	_change(thing, SAID[what])
	var off := Transform3D(Basis(Vector3.UP, 0.7), Vector3(3.0, 3.2, -1.0))
	node.transform = off
	_pass(30, func(_t: float) -> void: pass)
	_check(node.global_position.distance_to(off.origin) < 1.6, "%s: it is upstairs now: %s" % [what, node.global_position])
	_in_bounds(node, what)
	_take_back(thing, node, off, what)
	node.free()


## A plate that is screwed to the leaf and named with it goes along once, not twice.
func _test_a_part_of_a_part(what: String) -> void:
	var leaf := _pivot(Vector3(0.0, 0.0, 0.0))
	var plate := _box(leaf, Vector3(0.2, 0.1, 0.02), Vector3(0.0, 1.4, 0.06))
	var on_leaf := plate.transform
	var thing := _thing("with_plate", [leaf, plate])
	_change(thing, SAID[what])
	_pass(30, func(t: float) -> void: leaf.position.x = t)
	_near(plate.transform, on_leaf, 0.01, "%s: the plate stays where it is on the leaf" % what)
	_changer.forget()
	leaf.free()


# --- helpers ------------------------------------------------------------------------------------------------------------


func _box(under: Node3D, size: Vector3, at: Vector3) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	under.add_child(box)
	box.position = at
	return box


func _pivot(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	_world.add_child(pivot)
	pivot.position = at
	_box(pivot, Vector3(0.6, 0.9, 0.4), Vector3(0.0, 0.45, 0.0))
	return pivot


func _thing(id: String, nodes: Array) -> Thing:
	var thing := Thing.new()
	thing.id = StringName(id)
	thing.nodes.assign(nodes)
	thing.fixed = "floor"
	thing.place = (nodes[0] as Node3D).global_position
	return thing


func _change(thing: Thing, said: Dictionary) -> void:
	_changer.change(thing, said, true)
	_pass(150, func(_t: float) -> void: pass)


## What the level does comes first in every frame, then the changer.
func _pass(ticks: int, level: Callable) -> void:
	for tick in ticks:
		level.call(float(tick + 1) / ticks)
		_changer.advance(TICK)


func _take_back(thing: Thing, node: Node3D, home: Transform3D, what: String) -> void:
	_changer.change(thing, {}, true)
	_pass(180, func(_t: float) -> void: pass)
	_near(node.global_transform, home, 0.03, "%s, taken back: it stands where the level has it" % what)
	_changer.forget()
	_near(node.global_transform, home, 0.03, "%s, forgotten: it stands where the level has it" % what)


func _in_bounds(node: Node3D, what: String) -> void:
	var size := node.global_transform.basis.get_scale()
	_check(size.length() < 5.0 and size.length() > 0.5 and node.global_position.length() < 8.0, "%s: it ran off: %s, %s" % [what, node.global_position, size])


func _near(is_at: Transform3D, should: Transform3D, within: float, told: String) -> void:
	var off := is_at.origin.distance_to(should.origin) + is_at.basis.x.distance_to(should.basis.x) + is_at.basis.y.distance_to(should.basis.y) + is_at.basis.z.distance_to(should.basis.z)
	_check(off < within, "%s (off by %.3f: %s, not %s)" % [told, off, is_at, should])


func _check(yes: bool, told: String) -> void:
	if not yes:
		_failures.append(told)
