extends SceneTree
## Turns what Blender made of floor two (`source_assets/floor_two_models/README.md`) into resources of the game: a scene
## per piece in `assets/floor_two/models/`, and in `assets/floor_two/real/` what the pieces share: materials, pictures,
## the pages of baked light, what shiny things mirror. Needs the renderer (it keeps pictures the graphics card packed):
##   Godot --path . --script res://tools/build_floor_two_models.gd -- pack=DIR[,DIR] materials=FILE mirror=FILE.bin noise=FILE.bin table=FILE.bin
##   more: only=piece,piece  no_light  no_pictures  small (light packed to a quarter)
##   home=res://assets/floor_two_way/ shaders=res://shaders/floor_two_way/: somewhere else, for what has a light of its own
##   (`FloorTwoPieces.set_home`). What floor two already has of its pictures and shaders is taken from there.
## Nothing here is imported, so the project need not be opened in the editor.
## Afterwards `cut_light_pages.gd` keeps of light_N.res and direction_N.res in `real/` what is not empty. The game reads only that: move the pages elsewhere.

const HOME := "res://assets/floor_two/"
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const CHUNK := "@"
const SHADERS := "res://shaders/floor_two_real/"
const PARTS := ["meshes", "materials", "pictures"]
## Lamps a mesh can know, and what is kept of each: three times four numbers.
const LAMPS := 8
const LAMP_NUMBERS := 12
const LAMP_GLASS := "lamp_lit"
const TILES := "hotel_hall_tile"
## Rain, city and fog behind the panes: the same as in the hall's rainy room.
## Surfaces with fewer corners than this have no simpler versions.
const SIMPLER_FROM := 600

var _args := {}
## What the pieces share, and the pieces.
var _out := HOME + "real/"
var _models := HOME + "models/"
var _shaders := SHADERS
var _recipes: Dictionary
var _materials := {}
var _scenes := {}
var _frames := {}
var _shared := {}
var _lamp_rows: Array[PackedFloat32Array] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1) if arg.contains("=") else "yes"
	_out = str(_args.get("home", HOME)) + "real/"
	_models = str(_args.get("home", HOME)) + "models/"
	_shaders = _args.get("shaders", _shaders)
	for folder: String in PARTS:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out + folder))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_models))
	_recipes = JSON.parse_string(FileAccess.get_file_as_string(_args["materials"]))
	var began := Time.get_ticks_msec()
	_build_shared()
	_build_materials()
	var first_page := 0
	for pack: String in str(_args["pack"]).split(","):
		var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pack.path_join("level.json")))
		_build_pieces(pack, level, first_page)
		first_page += int(level["pages"])
	_build_lamps()
	_keep_scenes()
	print("built in %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	quit()


func _keep(resource: Resource, path: String) -> Resource:
	var err := ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("cannot save %s: %d" % [path, err])
	resource.take_over_path(path)
	return resource


# ---- what all of them share ------------------------------------------------------------------------------------------

func _build_shared() -> void:
	if _args.has("no_light"):
		for part: String in ["mirror", "noise", "given_back"]:
			_shared[part] = load(_out + part + ".res")
		return
	var light: Array[Image] = []
	var direction: Array[Image] = []
	var seen: Array[Image] = []
	for pack: String in str(_args["pack"]).split(","):
		var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pack.path_join("level.json")))
		var wide := int(level["page"][0])
		var high := int(level["page"][1])
		var light_file := FileAccess.open(pack.path_join("light.bin"), FileAccess.READ)
		var direction_file := FileAccess.open(pack.path_join("direction.bin"), FileAccess.READ)
		var seen_file := FileAccess.open(pack.path_join("seen.bin"), FileAccess.READ)
		for page in int(level["pages"]):
			light.append(Image.create_from_data(wide, high, false, Image.FORMAT_RGBE9995, light_file.get_buffer(wide * high * 4)))
			direction.append(Image.create_from_data(wide, high, false, Image.FORMAT_RGB8, direction_file.get_buffer(wide * high * 3)))
			seen.append(Image.create_from_data(wide, high, false, Image.FORMAT_RG8, seen_file.get_buffer(wide * high * 2)))
			if _args.has("small"):
				light[-1].convert(Image.FORMAT_RGBH)
				light[-1].compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
				direction[-1].compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	_pages(light, "light")
	_pages(direction, "direction")
	_pages(seen, "seen")
	_shared["mirror"] = _build_mirror()
	_shared["noise"] = _build_noise()
	_shared["given_back"] = _build_table()


## The pages of light are kept one by one (`floor_two_light.gd` puts them together): so many as there are now, and no old ones.
func _pages(images: Array[Image], name: String) -> void:
	for index in images.size():
		_keep(images[index], _out + "%s_%d.res" % [name, index])
	var index := images.size()
	while FileAccess.file_exists(_out + "%s_%d.res" % [name, index]):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_out + "%s_%d.res" % [name, index]))
		index += 1
	print(name, ": ", images.size(), " of ", images[0].get_size(), " ", images[0].get_format())


func _layers(texture: ImageTextureLayered, images: Array[Image], name: String) -> Resource:
	var err := texture.create_from_images(images)
	if err != OK:
		push_error("%s: %d" % [name, err])
	print(name, ": ", images.size(), " of ", images[0].get_size(), " ", images[0].get_format())
	return _keep(texture, _out + name + ".res")


func _build_mirror() -> Resource:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(_args["mirror"]).get_basename() + ".json"))
	var size := int(info["size"])
	var file := FileAccess.open(_args["mirror"], FileAccess.READ)
	var bytes := 0
	for level in int(info["levels"]):
		bytes += (size >> level) * (size >> level) * 8
	var faces: Array[Image] = []
	for face in (info["layers"] as Array).size() * 6:
		faces.append(Image.create_from_data(size, size, true, Image.FORMAT_RGBAH, file.get_buffer(bytes)))
	return _layers(CubemapArray.new(), faces, "mirror")


## The light on white paper in the middle of those places, by the way the paper faces: nine numbers, one place in x, y, z and w each.
func _even() -> PackedVector4Array:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(_args["mirror"]).get_basename() + ".json"))
	var even := PackedVector4Array()
	even.resize(9)
	for layer in mini((info["layers"] as Array).size(), 4):
		for index in 9:
			even[index][layer] = info["layers"][layer]["even"][index]
	return even


func _build_noise() -> Resource:
	const CELLS := 128
	var file := FileAccess.open(_args["noise"], FileAccess.READ)
	var slices: Array[Image] = []
	for slice in CELLS:
		slices.append(Image.create_from_data(CELLS, CELLS, false, Image.FORMAT_R8, file.get_buffer(CELLS * CELLS)))
	var texture := ImageTexture3D.new()
	texture.create(Image.FORMAT_R8, CELLS, CELLS, CELLS, false, slices)
	return _keep(texture, _out + "noise.res")


func _build_table() -> Resource:
	const SIZE := 64
	var numbers := FileAccess.get_file_as_bytes(_args["table"])
	var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBAH, numbers)
	return _keep(ImageTexture.create_from_image(image), _out + "given_back.res")


# ---- materials -------------------------------------------------------------------------------------------------------

func _build_materials() -> void:
	var pictures := {}
	var soil := _soil()
	for name: String in _recipes:
		var recipe: Dictionary = _recipes[name]
		var material := ShaderMaterial.new()
		material.shader = _shader(recipe["shader"])
		if material.shader == null:
			push_error("no shader for " + name)
			continue
		material.set_shader_parameter("mirror_pictures", _shared["mirror"])
		material.set_shader_parameter("mirror_even", _even())
		material.set_shader_parameter("noise_box", _shared["noise"])
		material.set_shader_parameter("back_table", _shared["given_back"])
		if recipe["shader"] == TILES:
			material.set_shader_parameter("soil", soil)
		for key: String in recipe["textures"]:
			var picture: Dictionary = recipe["textures"][key]
			if not pictures.has(key):
				pictures[key] = _picture(key, picture)
			material.set_shader_parameter("t_" + key, pictures[key])
		for key: String in recipe["numbers"]:
			var number = recipe["numbers"][key]
			material.set_shader_parameter(key, Vector3(number[0], number[1], number[2]) if number is Array else number)
		_materials[name] = _keep(material, _out + "materials/%s.res" % name)
	var glass := ShaderMaterial.new()
	glass.shader = _shader("hotel_lamp")
	_materials[LAMP_GLASS] = _keep(glass, _out + "materials/%s.res" % LAMP_GLASS)
	print(_materials.size(), " materials, ", pictures.size(), " pictures")


func _shader(name: String) -> Shader:
	var own := _shaders + name + ".gdshader"
	return load(own if ResourceLoader.exists(own) else SHADERS + name + ".gdshader")


## Between which heights the walls of tiles are clean, as the hall was built with: the same list in every pack that has some.
func _soil() -> PackedVector4Array:
	var pairs: Array = []
	for pack: String in str(_args["pack"]).split(","):
		var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pack.path_join("level.json")))
		var here: Array = JSON.parse_string(level["scene"].get("tile_soil", "[]"))
		if not here.is_empty() and not pairs.is_empty() and here != pairs:
			push_error("the packs do not agree on the dirt of the tiles")
		if not here.is_empty():
			pairs = here
	var soil := PackedVector4Array()
	for index in 8:
		soil.append(Vector4(pairs[index][0], pairs[index][1], 0.0, 0.0) if index < pairs.size() else Vector4(-9.0, 99.0, 0.0, 0.0))
	return soil


func _picture(key: String, picture: Dictionary) -> Texture2D:
	var path := _out + "pictures/%s.res" % key
	# Packing a picture takes seconds: one that is as it was is taken as it is.
	for kept: String in [HOME + "real/pictures/%s.res" % key, path]:
		if ResourceLoader.exists(kept) and (_args.has("no_pictures")
				or picture.has("png") and FileAccess.get_modified_time(kept) > FileAccess.get_modified_time(picture["png"])):
			return load(kept)
	var image := Image.load_from_file(picture["png"])
	image.generate_mipmaps()
	image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB if picture["srgb"] else Image.COMPRESS_SOURCE_GENERIC)
	return _keep(ImageTexture.create_from_image(image), path) as Texture2D


# ---- pieces ----------------------------------------------------------------------------------------------------------

func _build_pieces(pack: String, level: Dictionary, first_page: int) -> void:
	var file := FileAccess.open(pack.path_join("meshes.bin"), FileAccess.READ)
	var frames: Dictionary = JSON.parse_string(level["scene"].get("frames", "{}"))
	var origins: Dictionary = JSON.parse_string(level["scene"].get("origins", "{}"))
	var only := str(_args.get("only", "")).split(",", false)
	var meshes := {}
	for record: Dictionary in level["meshes"]:
		meshes[record["name"]] = record
	var triangles := 0
	for instance: Dictionary in level["instances"]:
		var piece: String = instance["piece"]
		var whole := piece.get_slice(CHUNK, 0)
		if not only.is_empty() and not only.has(whole):
			continue
		var record: Dictionary = meshes[instance["mesh"]]
		var mesh := _mesh(file, record)
		if mesh.get_surface_count() == 0:
			continue
		triangles += mesh.get_faces().size() / 3
		_keep(mesh, _out + "meshes/%s.res" % piece.replace(CHUNK, "_"))
		var part := MeshInstance3D.new()
		part.name = piece.get_slice(CHUNK, 1) if piece.contains(CHUNK) else "Model"
		part.mesh = mesh
		part.transform = Transform3D(Pieces.PLAN.inverse(), Vector3.ZERO)
		if origins.has(piece):											# lit where it is seen, but the game carries it: back to its own origin
			var at: Array = origins[piece]
			part.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), at[3]), Vector3(at[0], at[1], at[2])).affine_inverse() * part.transform
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.set_instance_shader_parameter("lm_shift", Vector4(first_page, 0.0, 0.0, 1.0))
		var lamps: Array = record.get("lamps", [])
		part.set_instance_shader_parameter("lamps", Vector2(_lamp_rows.size(), lamps.size()))
		_lamp_rows.append(_lamp_row(lamps))
		var frame: Array = frames.get(piece, [0.0, 0.0, 0.0, 3.6])
		part.set_instance_shader_parameter("mirror_at", Vector4(frame[0], frame[1], frame[2], frame[8] if frame.size() > 8 else 0.0))
		part.set_instance_shader_parameter(
			"mirror_size", Vector4(frame[4], frame[5], frame[6], frame[7]) if frame.size() > 4 else Vector4(0.8, -frame[3], 2.18, 1.09)
		)
		if not _scenes.has(whole):
			var root := RealPiece.new()
			root.name = whole
			_scenes[whole] = root
		# A pack that comes later replaces what was baked before under the same name.
		var before: Node = _scenes[whole].get_node_or_null(NodePath(part.name))
		if before != null:
			_scenes[whole].remove_child(before)
			before.free()
		_scenes[whole].add_child(part)
		part.owner = _scenes[whole]
	print(pack.get_file(), ": ", level["instances"].size(), " meshes, ", triangles, " triangles")


func _lamp_row(lamps: Array) -> PackedFloat32Array:
	var row := PackedFloat32Array()
	for lamp: Array in lamps:
		for four: Array in lamp:
			row.append_array(PackedFloat32Array(four))
	row.resize(LAMPS * LAMP_NUMBERS)
	return row


## The materials were made before the lamps were known, so they are told here.
func _build_lamps() -> void:
	var numbers := PackedFloat32Array()
	for row in _lamp_rows:
		numbers.append_array(row)
	var image := Image.create_from_data(LAMPS * LAMP_NUMBERS / 4, _lamp_rows.size(), false, Image.FORMAT_RGBAF, numbers.to_byte_array())
	var table := _keep(ImageTexture.create_from_image(image), _out + "lamps.res")
	for name: String in _materials:
		if name == LAMP_GLASS:
			continue
		(_materials[name] as ShaderMaterial).set_shader_parameter("lamp_table", table)
		_keep(_materials[name], _out + "materials/%s.res" % name)


func _mesh(file: FileAccess, record: Dictionary) -> ArrayMesh:
	var made := ImporterMesh.new()
	for surface: Dictionary in record["surfaces"]:
		var count := int(surface["vertices"])
		file.seek(int(surface["at"]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(count * 12).to_vector3_array()
		arrays[Mesh.ARRAY_TANGENT] = file.get_buffer(count * 16).to_float32_array()
		arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(count * 8).to_vector2_array()
		arrays[Mesh.ARRAY_TEX_UV2] = file.get_buffer(count * 8).to_vector2_array()
		arrays[Mesh.ARRAY_CUSTOM3] = file.get_buffer(count * 8).to_float32_array()
		var flags := Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
		for index in surface["attrs"].size():
			arrays[Mesh.ARRAY_CUSTOM0 + index] = file.get_buffer(count * 16).to_float32_array()
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + index * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
		arrays[Mesh.ARRAY_INDEX] = file.get_buffer(int(surface["indices"]) * 4).to_int32_array()
		var simpler := _simpler(arrays, surface["attrs"].size()) if int(surface["indices"]) >= SIMPLER_FROM else {}
		made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], simpler, _materials.get(surface["material"]), surface["material"], flags)
	return made.get_mesh()


## Simpler versions of a surface for seeing it from afar, by the size of what they leave out (as `tools/hotel/build_level.gd` makes them). The importer
## joins corners of one place that have the same UV, UV2 and normal, whatever else they carry; so corners that carry something different in CUSTOM0 to
## CUSTOM2 get a UV2 of their own for as long as it works. Without that a papered wall looks like one long joint from afar: dark, with blotches.
func _simpler(arrays: Array, carried: int) -> Dictionary:
	var a := arrays.duplicate()
	if carried > 0:
		var places: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var apart: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate()
		var there := {}
		for i in places.size():
			var what := PackedFloat32Array()
			for k in carried:
				for j in 4:
					what.append(snappedf(a[Mesh.ARRAY_CUSTOM0 + k][i * 4 + j], 0.0005))
			var known: Array = there.get_or_add(places[i], [])
			var n := known.find(what)
			if n < 0:
				n = known.size()
				known.append(what)
			apart[i].x += 4.0 * n
		a[Mesh.ARRAY_TEX_UV2] = apart
		for k in carried:
			a[Mesh.ARRAY_CUSTOM0 + k] = null
	a[Mesh.ARRAY_CUSTOM3] = null
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	made.generate_lods(60.0, 25.0, [])
	var simpler := {}
	for k in made.get_surface_lod_count(0):
		simpler[made.get_surface_lod_size(0, k)] = made.get_surface_lod_indices(0, k)
	return simpler


## Which corridors are seen from which, for the one piece that has many meshes.
func _add_sight(root: Node3D) -> void:
	if not _args.has("sight"):
		return
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_args["sight"]))
	var places := {}
	var sight := {}
	for cell: String in info["cells"]:
		var at: Array = info["cells"][cell]
		places[cell] = Rect2(at[0], at[1], at[2] - at[0], at[3] - at[1])
		sight[cell] = PackedStringArray(info["sees"][cell])
	root.set_meta(RealPiece.PLACES, places)
	root.set_meta(RealPiece.SIGHT, sight)


func _keep_scenes() -> void:
	if _scenes.has("maze"):
		_add_sight(_scenes["maze"])
	for piece: String in _scenes:
		var scene := PackedScene.new()
		scene.pack(_scenes[piece])
		_keep(scene, _models + piece + ".scn")
		_scenes[piece].free()
	print(_scenes.size(), " pieces: ", ", ".join(PackedStringArray(_scenes.keys())))
