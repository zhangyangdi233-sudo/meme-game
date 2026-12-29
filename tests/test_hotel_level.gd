extends SceneTree
## What the baked hotel holds (`assets/floor_two_hotel/`), without running it.
## - The guest room as the planner wants it (2026-12-26): it looks like a room, and nobody has ever been in it. No bag on the stool or on a door, no paper
##   carrier, no bottle, no cable; the quilt lies flat over the whole bed. The empty folding stool stays.
## - From afar the wallpaper still consists of the same strips: a simpler version of a wall that mixes two of them is drawn with dark blotches.

const FOLDER := "res://assets/floor_two_hotel/"
## Materials that only somebody's things are made of.
const SOMEBODYS: Array[String] = ["bag_green", "room_bag", "room_paper", "room_bottle", "room_label", "room_cable"]
const FURNITURE: Array[String] = ["room_duvet", "room_cotton", "room_canvas", "room_shade", "room_curtain", "room_oak"]
## The top of a bed that is made, and how much of it the quilt covers (metres).
const BED_TOP := 0.60
const QUILT := Vector2(1.3, 1.5)
const WALLPAPERS: Array[String] = ["paper", "room_wall"]

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_nobody_was_in_the_room()
	_test_the_wallpaper_from_afar()
	if _failures.is_empty():
		print("hotel level tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_nobody_was_in_the_room() -> void:
	var level := (load(FOLDER + "level.scn") as PackedScene).instantiate()
	var found := {}
	var quilt := AABB()
	for piece: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			var material := _material_of(piece.mesh, i)
			found[material] = true
			if material == "room_duvet":
				var points: PackedVector3Array = piece.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				quilt = AABB(points[0], Vector3.ZERO)
				for point in points:
					quilt = quilt.expand(point)
	for material in SOMEBODYS:
		_assert_true(not found.has(material), "nobody's things should be in the hotel: %s" % material)
	for material in FURNITURE:
		_assert_true(found.has(material), "the room should still have its %s" % material)
	_assert_true(quilt.end.y < BED_TOP, "the quilt should lie flat, it is %.2f m high" % quilt.end.y)
	_assert_true(quilt.size.x > QUILT.x and quilt.size.z > QUILT.y, "the quilt should cover the bed, it covers %.2f x %.2f m" % [quilt.size.x, quilt.size.z])
	_assert_true((load(FOLDER + "collision.res") as ConcavePolygonShape3D).get_faces().size() > 0, "one should bump into the walls")
	level.free()


## Every corner of a wall carries which strip it belongs to (y of CUSTOM0).
func _test_the_wallpaper_from_afar() -> void:
	var walls := 0
	for file in DirAccess.get_files_at(FOLDER + "meshes"):
		if not file.trim_suffix(".remap").ends_with(".res"):
			continue
		var mesh: ArrayMesh = load(FOLDER + "meshes/" + file.trim_suffix(".remap"))
		for i in mesh.get_surface_count():
			if _material_of(mesh, i) not in WALLPAPERS:
				continue
			walls += 1
			var arrays := mesh.surface_get_arrays(i)
			var strips: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
			_assert_true(_mixed(arrays[Mesh.ARRAY_INDEX], strips) == 0, "setup: no triangle of %s should lie on two strips" % file)
			var wide := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 65535
			for simpler: Dictionary in RenderingServer.mesh_get_surface(mesh.get_rid(), i).get("lods", []):
				var mixed := _mixed(_corners(simpler["index_data"], wide), strips)
				_assert_true(mixed == 0, "%s from afar: %d triangles lie on two strips of wallpaper" % [file, mixed])
	_assert_true(walls >= 7, "setup: the room and six pieces of corridor should have wallpaper, %d have" % walls)


func _corners(bytes: PackedByteArray, wide: bool) -> PackedInt32Array:
	if wide:
		return bytes.to_int32_array()
	var corners := PackedInt32Array()
	corners.resize(bytes.size() / 2)
	for i in corners.size():
		corners[i] = bytes.decode_u16(i * 2)
	return corners


func _mixed(corners: PackedInt32Array, strips: PackedFloat32Array) -> int:
	var mixed := 0
	for i in range(0, corners.size(), 3):
		var strip := strips[corners[i] * 4 + 1]
		if absf(strips[corners[i + 1] * 4 + 1] - strip) > 0.001 or absf(strips[corners[i + 2] * 4 + 1] - strip) > 0.001:
			mixed += 1
	return mixed


func _material_of(mesh: Mesh, surface: int) -> String:
	return mesh.surface_get_material(surface).resource_path.get_file().get_basename()


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)
