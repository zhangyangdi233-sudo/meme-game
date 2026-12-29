extends SceneTree
## A piece of floor two with baked light: to dim it is to dim every mesh of it, the maze draws only what can be seen from
## where one stands, a material shared by many meshes is told things once, of a piece that holds two things one can be
## left out, and one that is there in some looks only wears materials that end where a look does.

const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")

const SHADER := "shader_type spatial; instance uniform vec4 lm_shift = vec4(0.0, 0.0, 0.0, 1.0); void fragment() { ALBEDO = vec3(lm_shift.w); }"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_the_light_goes_to_every_mesh()
	_test_only_what_is_in_sight_is_drawn()
	_test_a_piece_without_places_is_always_whole()
	_test_materials_are_told_once()
	_test_a_part_of_it_can_be_kept()
	_test_it_can_be_left_out_of_a_look()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two real piece tests passed")
	quit(0 if _failures.is_empty() else 1)


## Three lengths of one corridor, five metres each: from an end one does not see the other.
func _corridor() -> RealPiece:
	var piece := RealPiece.new()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = SHADER
	for index in 3:
		var part := MeshInstance3D.new()
		part.name = ["first", "middle", "last"][index]
		part.mesh = BoxMesh.new()
		part.mesh.surface_set_material(0, material)
		part.set_instance_shader_parameter(RealPiece.SHIFT, Vector4(index, 0.25, 0.5, 1.0))
		piece.add_child(part)
	piece.set_meta(RealPiece.PLACES, {"first": Rect2(0.0, 0.0, 5.0, 1.6), "middle": Rect2(5.0, 0.0, 5.0, 1.6), "last": Rect2(10.0, 0.0, 5.0, 1.6)})
	piece.set_meta(RealPiece.SIGHT, {
		"first": PackedStringArray(["first", "middle"]), "middle": PackedStringArray(["first", "middle", "last"]),
		"last": PackedStringArray(["middle", "last"]),
	})
	root.add_child(piece)
	return piece


## Two boxes in one mesh, five metres apart, with a number of their own at every corner as the baked pieces have.
func _test_a_part_of_it_can_be_kept() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(3, SurfaceTool.CUSTOM_RG_FLOAT)
	for x: float in [0.0, 5.0]:
		for corner: Vector3 in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)]:
			tool.set_custom(3, Color(x + 0.25, 7.0, 0.0))
			tool.add_vertex(corner + Vector3(x, 0.0, 0.0))
	tool.index()
	var mesh := tool.commit()
	var material := ShaderMaterial.new()
	mesh.surface_set_material(0, material)
	var whole := RealPiece.new()
	var cell := MeshInstance3D.new()
	cell.name = "cell"
	cell.mesh = mesh
	cell.set_instance_shader_parameter(RealPiece.SHIFT, Vector4(3.0, 0.25, 0.5, 1.0))
	whole.add_child(cell)
	root.add_child(whole)
	var apart := whole.set_apart("cell", Rect2(4.0, -1.0, 3.0, 3.0))
	_assert(whole.set_apart("nowhere", Rect2()) == null, "nothing can be taken out of what is not there")
	whole.set_light(0.5)
	for one: MeshInstance3D in [cell, apart]:
		_assert((one.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() == 6, "each has a box of its own")
		_assert(one.get_instance_shader_parameter(RealPiece.SHIFT) == Vector4(3.0, 0.25, 0.5, 0.5), "and the same light: %s" % one.get_instance_shader_parameter(RealPiece.SHIFT))
	_assert(apart.get_parent() == cell and apart.name == cell.name, "what is taken out is drawn with what it belongs to")
	whole.free()
	_test_a_material_is_left_out()
	var cut := {}
	var kept: Array[Mesh] = []
	for turn in 2:
		var piece := RealPiece.new()
		var part := MeshInstance3D.new()
		part.mesh = mesh
		piece.add_child(part)
		piece.keep_only(Rect2(4.0, -1.0, 3.0, 3.0), cut)
		kept.append(piece.parts()[0].mesh)
		piece.free()
	var arrays := kept[0].surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var numbers: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM3]
	var seen: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_assert(seen.size() == 6, "one box should be left, not %d corners" % seen.size())
	for index in seen:
		_assert(points[index].x > 4.0 and is_equal_approx(numbers[index * 2], 5.25) and is_equal_approx(numbers[index * 2 + 1], 7.0), "every corner keeps its own numbers: %s" % points[index])
	_assert(kept[0].surface_get_material(0) == material and (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() == 12, "with its material, and the whole one stays whole")
	_assert(kept[0] == kept[1], "and it is cut once")


func _test_a_material_is_left_out() -> void:
	var mesh := ArrayMesh.new()
	for made_of: String in ["paper", "digits"]:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
		mesh.surface_set_name(mesh.get_surface_count() - 1, made_of)
	var piece := RealPiece.new()
	for id: String in ["wall", "other"]:
		var part := MeshInstance3D.new()
		part.name = id
		part.mesh = mesh
		piece.add_child(part)
	piece.leave_out("wall", "digits")
	piece.leave_out("other", "glass")
	piece.leave_out("nowhere", "paper")
	var left: Array = piece.parts().map(func(part: MeshInstance3D) -> int: return part.mesh.get_surface_count())
	_assert(left == [1, 2] and piece.parts()[0].mesh.surface_get_name(0) == "paper", "only what is made of it should be gone, and only there: %s" % [left])
	_assert(mesh.get_surface_count() == 2, "the mesh others share stays whole")
	piece.free()


func _drawn(piece: RealPiece) -> Array:
	return piece.parts().filter(func(part: MeshInstance3D) -> bool: return part.visible).map(func(part: MeshInstance3D) -> String: return part.name)


func _test_the_light_goes_to_every_mesh() -> void:
	var piece := _corridor()
	piece.set_light(0.5)
	for index in 3:
		var shift: Vector4 = piece.parts()[index].get_instance_shader_parameter(RealPiece.SHIFT)
		_assert(shift.is_equal_approx(Vector4(index, 0.25, 0.5, 0.5)), "a dimmed mesh should keep its page of light and its place there, not %s" % shift)
	piece.free()


func _test_only_what_is_in_sight_is_drawn() -> void:
	var piece := _corridor()
	piece.look_from(Vector2(2.0, 9.0))
	_assert(_drawn(piece).size() == 3, "from a place the plan does not know everything should be drawn")
	piece.look_from(Vector2(2.0, 0.8))
	_assert(_drawn(piece) == ["first", "middle"], "from the first length the last should not be drawn: %s" % [_drawn(piece)])
	piece.look_from(Vector2(2.0, 9.0))
	_assert(_drawn(piece) == ["first", "middle"], "off the plan what was seen last should stay: %s" % [_drawn(piece)])
	piece.look_from(Vector2(12.0, 0.8))
	_assert(_drawn(piece) == ["middle", "last"], "from the last length the first should not be drawn: %s" % [_drawn(piece)])
	piece.free()


func _test_a_piece_without_places_is_always_whole() -> void:
	var piece := _corridor()
	piece.remove_meta(RealPiece.PLACES)
	piece.look_from(Vector2(2.0, 0.8))
	_assert(_drawn(piece).size() == 3, "a piece that knows no places should be drawn whole")
	piece.free()


func _test_it_can_be_left_out_of_a_look() -> void:
	var piece := _corridor()
	var ends := ShaderMaterial.new()
	piece.wear(func(_own: ShaderMaterial) -> ShaderMaterial: return ends)
	piece.be_seen(5)
	for part in piece.parts():
		_assert(part.get_active_material(0) == ends, "every mesh of it should wear a material that ends with the look")
		_assert(part.get_instance_shader_parameter(RealPiece.CUT) == 5.0, "and know in which looks it is: %s" % part.get_instance_shader_parameter(RealPiece.CUT))
	piece.free()


func _test_materials_are_told_once() -> void:
	var piece := _corridor()
	_assert(piece.materials().size() == 1, "three meshes of one material should name it once, not %d times" % piece.materials().size())
	piece.free()


func _assert(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
