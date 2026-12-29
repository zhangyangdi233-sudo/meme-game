extends SceneTree
## Two more leaves for the guest rooms' doors, made of the one that was modelled and lit (`room_door`: the side with the number lit by the corridor, the one
## with the escape plan by the room). Run it after `build_floor_two_models.gd`, with a graphics card (without one a scene forgets the numbers of its meshes):
##     godot --path . --script tools/build_floor_two_leaves.gd
## - `room_door_left`: hinged where that one is, but with its sides changed over, for doorways one looks at from the other side. What is written on it is not mirrored.
## - `room_door_lit`: lit by the corridor on both sides, for as long as it stands open there.

const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const MODEL := "res://assets/floor_two/models/%s.scn"
const MESH := "res://assets/floor_two/real/meshes/%s.res"
const OF := "room_door"
## The leaf lies in the plan with its hinge at x 14.805 and its middle at this y; whatever lies beyond that is on the room's side.
const MIDDLE := 8.706
## Surfaces with something to read on them: their picture is turned over again.
const WRITTEN := ["number_atlas", "rm_plan"]
const OWN_NUMBERS := [
	Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT,
]
## The leaf's wood, and the two corners of its corridor side by which its patch of light is told: x, height.
const WOOD := "door_film"
## Which of a mesh's own numbers say where its patch of light begins and ends (`w_rect` in `hotel_surface.gdshaderinc`).
const PATCH := Mesh.ARRAY_CUSTOM3


func _initialize() -> void:
	var leaf := load(MESH % OF) as ArrayMesh
	await _keep(_made(leaf, _turned_over), OF + "_left")
	var corridor := _patch_of_corridor(leaf)
	await _keep(_made(leaf, _lit.bind(corridor)), OF + "_lit")
	quit()


func _made(leaf: ArrayMesh, changed: Callable) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface in leaf.get_surface_count():
		var arrays := leaf.surface_get_arrays(surface)
		var name := leaf.surface_get_name(surface)
		changed.call(arrays, name)
		var kinds := 0
		for shift: int in OWN_NUMBERS:
			kinds |= leaf.surface_get_format(surface) & Mesh.ARRAY_FORMAT_CUSTOM_MASK << shift
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, kinds)
		made.surface_set_name(surface, name)
		made.surface_set_material(surface, leaf.surface_get_material(surface))
	return made


## Mirrored through the leaf's own middle. A mesh has the plan's y as its z, negated.
func _turned_over(arrays: Array, name: String) -> void:
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in places.size():
		places[i].z = -2.0 * MIDDLE - places[i].z
	arrays[Mesh.ARRAY_VERTEX] = places
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in normals.size():
		normals[i].z = -normals[i].z
	arrays[Mesh.ARRAY_NORMAL] = normals
	var written := WRITTEN.has(name)
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		for i in range(0, tangents.size(), 4):
			var turned := -1.0 if written else 1.0
			tangents[i] *= turned
			tangents[i + 1] *= turned
			tangents[i + 2] *= -turned
			tangents[i + 3] *= 1.0 if written else -1.0
		arrays[Mesh.ARRAY_TANGENT] = tangents
	if written:
		var picture: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var least := INF
		var most := -INF
		for uv in picture:
			least = minf(least, uv.x)
			most = maxf(most, uv.x)
		for i in picture.size():
			picture[i].x = least + most - picture[i].x
		arrays[Mesh.ARRAY_TEX_UV] = picture
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, corners.size(), 3):
		var second := corners[i + 1]
		corners[i + 1] = corners[i + 2]
		corners[i + 2] = second
	arrays[Mesh.ARRAY_INDEX] = corners


## Where the light of the corridor side is kept: the page's place as a function of x and height, and the numbers that say which texels belong to it.
func _patch_of_corridor(leaf: ArrayMesh) -> Dictionary:
	var arrays := leaf.surface_get_arrays(range(leaf.get_surface_count()).filter(func(i: int) -> bool: return leaf.surface_get_name(i) == WOOD)[0])
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var light: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var found := []
	for i in places.size():
		if normals[i].z > 0.9 and -places[i].z < MIDDLE:
			found.append(i)
	var low: int = found.reduce(func(a: int, b: int) -> int: return b if places[b].x + places[b].y < places[a].x + places[a].y else a)
	var high: int = found.reduce(func(a: int, b: int) -> int: return b if places[b].x + places[b].y > places[a].x + places[a].y else a)
	var numbers := {}
	for kind: int in [PATCH]:
		var each: int = arrays[kind].size() / places.size()
		numbers[kind] = arrays[kind].slice(low * each, (low + 1) * each)
	print("corridor side: ", found.size(), " corners, light ", light[low], " to ", light[high], ", own numbers ", numbers)
	return {"low": places[low], "high": places[high], "light_low": light[low], "light_high": light[high], "numbers": numbers}


## On the room's side everything gets the light that falls on the same place of the corridor side.
func _lit(arrays: Array, _name: String, corridor: Dictionary) -> void:
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var light: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var low: Vector3 = corridor.low
	var high: Vector3 = corridor.high
	for i in places.size():
		if -places[i].z < MIDDLE + 0.008:
			continue
		# The page's u runs down the leaf and its v along it.
		var down := clampf(inverse_lerp(low.y, high.y, places[i].y), 0.0, 1.0)
		var along := clampf(inverse_lerp(low.x, high.x, places[i].x), 0.0, 1.0)
		light[i] = Vector2(lerpf(corridor.light_low.x, corridor.light_high.x, down), lerpf(corridor.light_low.y, corridor.light_high.y, along))
		for kind: int in corridor.numbers:
			if arrays[kind] == null:
				continue
			var each: int = corridor.numbers[kind].size()
			for number in each:
				arrays[kind][i * each + number] = corridor.numbers[kind][number]
	arrays[Mesh.ARRAY_TEX_UV2] = light


func _keep(mesh: ArrayMesh, name: String) -> void:
	var path := MESH % name
	var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	var model := (load(MODEL % OF) as PackedScene).instantiate() as RealPiece
	model.name = name
	root.add_child(model)
	for part in model.parts():
		var told := RealPiece.BAKED.map(func(number: String) -> Variant: return part.get_instance_shader_parameter(number))
		part.mesh = mesh
		for number in told.size():
			if told[number] != null:
				part.set_instance_shader_parameter(RealPiece.BAKED[number], told[number])
	await process_frame
	var scene := PackedScene.new()
	err = maxi(err, scene.pack(model))
	err = maxi(err, ResourceSaver.save(scene, MODEL % name, ResourceSaver.FLAG_COMPRESS))
	print("%s: %d surfaces, %s" % [name, mesh.get_surface_count(), error_string(err)])
	model.free()
