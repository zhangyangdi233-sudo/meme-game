extends SceneTree
## Makes the paper slips of floor two out of their three folded sheets (`source_assets/special_items/SOURCE.md`): a piece each, lying where
## `FloorTwoPlan.SLIPS` has it and lit by the carpet's own light. After the models have been built anew, or a slip has been moved, it has to run again.
## It needs a graphics card, so no `--headless`:
##   godot --path . --script res://tools/build_floor_two_papers.gd -- from=DIRECTORY_WITH_THE_SHEETS shades=DIRECTORY_WITH_THEIR_SHADES [size=1024]

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Items = preload("res://tools/build_special_items.gd")
const REAL := "res://assets/floor_two/real/"
const MODELS := "res://assets/floor_two/models/"
## Which sheet each of them is written on.
const SHEETS: Array[String] = ["slip", "slip_b", "slip_c", "slip_b", "slip", "slip_c"]
## The pieces that have a carpet to lie on.
const FLOORS := ["maze", "upside_right"]
## Any material that was made for these pages of light; only its shader and its own pictures change.
const LIKE := REAL + "materials/monkey_felt.res"
const SHADER := "res://shaders/floor_two_real/hotel_slip.gdshader"
const SHADE_SHADER := "res://shaders/floor_two_real/hotel_slip_shade.gdshader"
## So far above the carpet lie the shade and the lowest corner of the paper, in metres; and how large the picture of the shade is.
const SHADE_LIES := 0.0005
const PAPER_LIES := 0.0015
const SHADE_SIZE := Vector2(0.17, 0.21)

var _size := 1024
var _given := {}
var _packed := {}


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	for argument in OS.get_cmdline_user_args():
		_given[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	_size = int(_given.get("size", "1024"))
	DirAccess.make_dir_recursive_absolute(REAL + "slips")
	var floors: Array[RealPiece] = []
	for name: String in FLOORS:
		floors.append((load(MODELS + name + ".scn") as PackedScene).instantiate() as RealPiece)
	for index in Plan.SLIPS.size():
		_make(index, Plan.SLIPS[index], floors)
	for piece in floors:
		piece.free()
	quit()


func _make(index: int, row: Array, floors: Array[RealPiece]) -> void:
	var name := str(row[0])
	var lies := Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[3]))), Vector3(float(row[1]), 0.0, -float(row[2])))
	var under := _carpet_under(floors, lies.origin)
	if under.is_empty():
		push_error("%s lies on no carpet" % name)
		return
	var carpet := under["part"] as MeshInstance3D
	var root := RealPiece.new()
	root.name = name
	var paper := _part(root, "Model", carpet)
	paper.mesh = _paper(index, lies.translated(Vector3(0.0, PAPER_LIES, 0.0)), under)
	var shade := _part(root, "Shade", carpet)
	shade.mesh = _shade(SHEETS[index], lies.translated(Vector3(0.0, SHADE_LIES, 0.0)), under)
	var scene := PackedScene.new()
	scene.pack(root)
	print("%s on %s, %s, saved %s" % [name, carpet.name, paper.mesh.get_aabb(), error_string(ResourceSaver.save(scene, MODELS + name + ".scn", ResourceSaver.FLAG_COMPRESS))])
	root.free()


func _part(root: RealPiece, name: String, carpet: MeshInstance3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = name
	part.transform = Transform3D(Pieces.PLAN.inverse(), Vector3.ZERO)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for told: String in RealPiece.BAKED:
		part.set_instance_shader_parameter(told, carpet.get_instance_shader_parameter(told))
	root.add_child(part)
	part.owner = root
	return part


## The triangle of carpet a place is on: whose it is, how x and z lead to its light, and where that patch of light begins and ends.
func _carpet_under(floors: Array[RealPiece], at: Vector3) -> Dictionary:
	for piece in floors:
		for part in piece.parts():
			var box := part.mesh.get_aabb().grow(0.01)
			if not box.has_point(Vector3(at.x, box.get_center().y, at.z)):
				continue
			var mesh := part.mesh as ArrayMesh
			for surface in mesh.get_surface_count():
				if not mesh.surface_get_name(surface).begins_with("carpet"):
					continue
				var arrays := mesh.surface_get_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var light: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
				var patch: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM3]
				var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				for first in range(0, corners.size(), 3):
					var a := corners[first]
					var b := corners[first + 1]
					var c := corners[first + 2]
					var to_b := _flat(points[b] - points[a])
					var to_c := _flat(points[c] - points[a])
					var across := to_b.cross(to_c)
					if absf(across) < 1e-8 or absf(points[a].y) > 0.02:
						continue
					var off := _flat(at - points[a])
					var u := off.cross(to_c) / across
					var v := to_b.cross(off) / across
					if u < -0.0001 or v < -0.0001 or u + v > 1.0001:
						continue
					return {
						"part": part, "from": _flat(points[a]), "to_b": to_b, "to_c": to_c, "across": across,
						"light": light[a], "light_b": light[b] - light[a], "light_c": light[c] - light[a], "patch": Vector2(patch[a * 2], patch[a * 2 + 1]),
					}
	return {}


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _light_at(at: Vector3, under: Dictionary) -> Vector2:
	var off: Vector2 = _flat(at) - (under["from"] as Vector2)
	var u := off.cross(under["to_c"]) / float(under["across"])
	var v := (under["to_b"] as Vector2).cross(off) / float(under["across"])
	return (under["light"] as Vector2) + (under["light_b"] as Vector2) * u + (under["light_c"] as Vector2) * v


func _paper(index: int, lies: Transform3D, under: Dictionary) -> ArrayMesh:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file("%s/%s.glb" % [_given["from"], SHEETS[index]], state)
	var scene := document.generate_scene(state) as Node3D
	var made := ArrayMesh.new()
	for found: Node in scene.find_children("*", "", true, false):
		var mesh := Items._mesh_of(found)
		if mesh == null:
			continue
		var place := lies * Items._place_in(found as Node3D, scene)
		for surface in mesh.get_surface_count():
			var tool := SurfaceTool.new()
			tool.append_from(mesh, surface, place)
			var arrays := tool.commit_to_arrays()
			var threads := mesh.surface_get_material(surface).resource_name.ends_with("fibre")
			_add(made, arrays, under, _material(index, threads, mesh.surface_get_material(surface) as BaseMaterial3D), "slip_fibre" if threads else "slip")
	scene.free()
	return made


func _shade(sheet: String, lies: Transform3D, under: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var on_picture := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
	for corner in on_picture:
		points.append(lies * Vector3((corner.x - 0.5) * SHADE_SIZE.x, 0.0, (corner.y - 0.5) * SHADE_SIZE.y))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	arrays[Mesh.ARRAY_TEX_UV] = on_picture
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var material := _like(SHADE_SHADER)
	material.set_shader_parameter("shade", _pack(Image.load_from_file("%s/%s_shade.png" % [_given["shades"], sheet]), false, "%sslips/%s_shade.res" % [REAL, sheet], 0, true))
	var made := ArrayMesh.new()
	_add(made, arrays, under, _kept(material, sheet + "_shade"), "slip_shade")
	return made


func _add(made: ArrayMesh, arrays: Array, under: Dictionary, material: Material, name: String) -> void:
	var light := PackedVector2Array()
	var patch := PackedFloat32Array()
	for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		light.append(_light_at(point, under))
		patch.append_array([(under["patch"] as Vector2).x, (under["patch"] as Vector2).y])
	arrays[Mesh.ARRAY_TEX_UV2] = light
	arrays[Mesh.ARRAY_CUSTOM3] = patch
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	made.surface_set_name(made.get_surface_count() - 1, name)
	made.surface_set_material(made.get_surface_count() - 1, material)


func _material(index: int, threads: bool, sheet: BaseMaterial3D) -> Material:
	var name := "slip_%d" % (index + 1)
	var material := _like(SHADER)
	material.set_shader_parameter("threads", threads)
	material.set_shader_parameter("paper_base", _pack(Image.load_from_file("%s/slip_貼圖/%s.png" % [_given["from"], name]), false, "%sslips/%s_base.res" % [REAL, name], _size))
	var orm := sheet.get_texture(BaseMaterial3D.TEXTURE_ORM)
	if orm == null:
		orm = sheet.get_texture(BaseMaterial3D.TEXTURE_ROUGHNESS)
	material.set_shader_parameter("paper_orm", _pack(orm.get_image(), false, "%sslips/%s_orm.res" % [REAL, SHEETS[index]], _size))
	material.set_shader_parameter("paper_normal", _pack(sheet.get_texture(BaseMaterial3D.TEXTURE_NORMAL).get_image(), true, "%sslips/%s_normal.res" % [REAL, SHEETS[index]], _size))
	return _kept(material, name + ("_fibre" if threads else ""))


func _like(shader: String) -> ShaderMaterial:
	var like := load(LIKE) as ShaderMaterial
	var material := ShaderMaterial.new()
	material.shader = load(shader) as Shader
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		var known: Variant = like.get_shader_parameter(uniform["name"])
		if known != null:
			material.set_shader_parameter(uniform["name"], known)
	return material


func _kept(material: Material, name: String) -> Material:
	var path := "%smaterials/%s.res" % [REAL, name]
	ResourceSaver.save(material, path, ResourceSaver.FLAG_COMPRESS)
	material.take_over_path(path)
	return material


## One picture for all that need it.
func _pack(image: Image, is_normal: bool, to: String, size: int, plain := false) -> Texture2D:
	if _packed.has(to):
		return _packed[to]
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	if size > 0 and image.get_width() > size:
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	if plain:
		image.convert(Image.FORMAT_L8)
	else:
		image.generate_mipmaps(is_normal)
		image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_NORMAL if is_normal else Image.COMPRESS_SOURCE_GENERIC)
	var texture := ImageTexture.create_from_image(image)
	ResourceSaver.save(texture, to, ResourceSaver.FLAG_COMPRESS)
	texture.take_over_path(to)
	_packed[to] = texture
	return texture
