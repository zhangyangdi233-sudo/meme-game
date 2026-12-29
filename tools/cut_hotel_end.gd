extends SceneTree
## Takes the end wall out of the hotel's long corridor, for the way that goes on there (`FloorTwoWay`). Run it again whenever
## `assets/floor_two_hotel/level.scn` or `collision.res` was made anew:
##   Godot --headless --path . --script res://tools/cut_hotel_end.gd
## What it keeps has no materials: `FloorTwoWay` gives it those of the corridor that stands there.

const HOME := "res://assets/floor_two_hotel"
const OUT := "res://assets/floor_two_way"
const PIECES := ["branch_far", "plates_far"]
## Everything that lies wholly beyond this belongs to the end wall.
const END := -39.30


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var level := (load(HOME + "/level.scn") as PackedScene).instantiate()
	var opened := Resource.new()
	var meshes := {}
	for part: MeshInstance3D in level.get_children():
		if int(part.get_meta("storey")) == 0 and PIECES.has(part.get_meta("piece")):
			var cut := _cut(part)
			if cut != null:
				meshes[String(part.name)] = cut
	opened.set_meta("meshes", meshes)
	var shape: ConcavePolygonShape3D = load(HOME + "/collision.res")
	var kept := PackedVector3Array()
	var faces := shape.get_faces()
	for index in range(0, faces.size(), 3):
		if faces[index].z > END or faces[index + 1].z > END or faces[index + 2].z > END:
			kept.append_array(faces.slice(index, index + 3))
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(kept)
	ground.backface_collision = shape.backface_collision
	opened.set_meta("shape", ground)
	print("ground: %d of %d faces kept" % [kept.size() / 3, faces.size() / 3])
	var err := ResourceSaver.save(opened, OUT + "/opened.res", ResourceSaver.FLAG_COMPRESS)
	print("saved" if err == OK else "cannot save: %d" % err)
	level.free()
	quit(0 if err == OK else 1)


## The mesh without the faces of the end wall, or null if it has none there. Its buffers stay as they are packed.
func _cut(part: MeshInstance3D) -> ArrayMesh:
	var mesh := part.mesh as ArrayMesh
	var surfaces: Array = mesh.get("_surfaces")
	var kept: Array = []
	var from := PackedInt32Array()
	var gone := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var beyond := PackedByteArray()
		beyond.resize(points.size())
		for index in points.size():
			beyond[index] = 1 if (part.transform * points[index]).z < END else 0
		var left := PackedInt32Array()
		for index in range(0, indices.size(), 3):
			if beyond[indices[index]] + beyond[indices[index + 1]] + beyond[indices[index + 2]] < 3:
				left.append_array(indices.slice(index, index + 3))
		gone += (indices.size() - left.size()) / 3
		if left.is_empty():
			continue
		var data: Dictionary = (surfaces[surface] as Dictionary).duplicate()
		data["index_count"] = left.size()
		var bytes := PackedByteArray()
		if points.size() <= 65536:
			bytes.resize(left.size() * 2)
			for index in left.size():
				bytes.encode_u16(index * 2, left[index])
		else:
			bytes = left.to_byte_array()
		data["index_data"] = bytes
		data.erase("lods")
		data.erase("material")
		kept.append(data)
		from.append(surface)
	if gone == 0:
		return null
	var cut := ArrayMesh.new()
	cut.set("_surfaces", kept)
	cut.set_meta("from", from)
	print("%s: %d faces of the end wall taken out, %d of %d surfaces left" % [part.name, gone, kept.size(), mesh.get_surface_count()])
	return cut
