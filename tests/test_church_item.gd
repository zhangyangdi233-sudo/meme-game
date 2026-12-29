extends SceneTree
## What lies on the church's altar for whoever has brought the three monkeys (`scripts/church/church_item.gd`): it lies on the cloth, neither in it nor
## above it, and only they see it.

const Church = preload("res://scripts/church/church_floor.gd")
const Item = preload("res://scripts/church/church_item.gd")
const Ride = preload("res://scripts/church/church_ride.gd")
const BodyCamera = preload("res://scripts/world/body_camera.gd")
const ElevatorCar = preload("res://scripts/world/elevator_car.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")

## So far it may be over the cloth where it touches it, and so far in it, metres.
const LOOSE := 0.004
const SUNK := 0.002
## So much of the altar round it is looked at, and so much of its underside, metres.
const NEAR := 0.12
const UNDERSIDE := 0.002

var _failures: Array[String] = []


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	if not Church.is_here() or not Item.is_here():
		print("church item tests skipped: the level is not in this copy")
		quit(0)
		return
	_test_only_all_three_earn_it()
	for brought in [false, true]:
		await _test_who_sees_it(brought)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("church item tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_only_all_three_earn_it() -> void:
	var rules := Rules.new(Plan.new())
	rules.begin("maze")
	for row: Array in Plan.STATUES:
		_check(not rules.has_all_monkeys(), "it is not earned with %s" % [rules.taken])
		rules.take(StringName(row[0]))
	_check(rules.has_all_monkeys(), "all three earn it")


func _test_who_sees_it(brought: bool) -> void:
	var church := Church.new()
	church.load_level()
	var ride := Ride.new()
	root.add_child(ride)
	ride.church = church
	ride.car = ElevatorCar.new()
	ride._filming = BodyCamera.new()
	ride.earned = brought
	ride._put_church_up()
	await process_frame
	_check(church.item.is_visible_in_tree() == brought, "it is %s for who %s all three" % ["there" if church.item.visible else "not there", "has" if brought else "has not"])
	if brought:
		_test_it_lies_on_the_cloth(church)
	ride.car.free()
	ride.queue_free()
	await process_frame


func _test_it_lies_on_the_cloth(church: Church) -> void:
	var cloth := PackedVector3Array()
	var round_it := AABB(Item.LIES, Vector3.ZERO).grow(NEAR)
	for part: Node in church.find_children("*", "MeshInstance3D", true, false):
		var shown := part as MeshInstance3D
		if part == church.item or church.item.is_ancestor_of(part) or shown.mesh == null:
			continue
		if not (shown.global_transform * shown.mesh.get_aabb()).grow(0.01).has_point(church.to_global(Item.LIES)):
			continue
		var faces := shown.mesh.get_faces()
		for index in range(0, faces.size(), 3):
			var a := church.to_local(shown.to_global(faces[index]))
			var b := church.to_local(shown.to_global(faces[index + 1]))
			var c := church.to_local(shown.to_global(faces[index + 2]))
			if AABB(a, Vector3.ZERO).expand(b).expand(c).intersects(round_it):
				cloth.append_array([a, b, c])
	_check(not cloth.is_empty(), "there is a cloth under it")
	var thing := church.item.get_node("Thing") as MeshInstance3D
	var lowest := INF
	# Only what is near its underside can touch the cloth, and no corner needs to be looked at twice.
	var under := thing.mesh.get_aabb().position.y + UNDERSIDE
	var corners := {}
	for corner in thing.mesh.get_faces():
		if corner.y < under:
			corners[corner.snappedf(0.0005)] = corner
	for corner: Vector3 in corners.values():
		var at := church.to_local(thing.to_global(corner))
		lowest = minf(lowest, at.y - _height(cloth, at))
	_check(lowest > -SUNK and lowest < LOOSE, "it touches the cloth: %.1f mm above it" % (lowest * 1000.0))


## How high the cloth is under a place.
func _height(cloth: PackedVector3Array, at: Vector3) -> float:
	var highest := -INF
	for index in range(0, cloth.size(), 3):
		var a := cloth[index]
		var b := cloth[index + 1]
		var c := cloth[index + 2]
		if at.x < minf(a.x, minf(b.x, c.x)) or at.x > maxf(a.x, maxf(b.x, c.x)) or at.z < minf(a.z, minf(b.z, c.z)) or at.z > maxf(a.z, maxf(b.z, c.z)):
			continue
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, 2.0, at.z), Vector3.DOWN, a, b, c)
		if hit != null and (hit as Vector3).y < at.y + 0.05:
			highest = maxf(highest, (hit as Vector3).y)
	return highest


func _check(right: bool, what: String) -> void:
	if not right and not _failures.has(what):
		_failures.append(what)
