extends SceneTree
## Turns the files of pack_level.py into resources of the game: a mesh per piece, a material per Blender material, the pages of baked
## light as images, the shape one bumps into, and a scene with all of it.
##   godot --headless --path PROJECT --script res://tools/hotel/build_level.gd -- --src DIR --materials FILE [--out res://assets/floor_two_hotel]
## Textures must have been imported before (textures.py, then godot --headless --import).

var out := "res://assets/floor_two_hotel"
var src := ""
var materials_file := ""
var level: Dictionary
var recipes: Dictionary
var materials := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1):
		match args[i]:
			"--src": src = args[i + 1]
			"--out": out = args[i + 1]
			"--materials": materials_file = args[i + 1]
	level = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("level.json")))
	recipes = JSON.parse_string(FileAccess.get_file_as_string(materials_file))
	for d in ["meshes", "materials", "light"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.path_join(d)))
	var t := Time.get_ticks_msec()
	if not args.has("--no-mesh"):
		_build_materials()
		_build_scene(_build_meshes())
		_build_collision()
	if not args.has("--no-light"):
		_build_light()
	print("built in ", (Time.get_ticks_msec() - t) / 1000.0, " s")
	quit()


func _keep(resource: Resource, path: String, packed := true) -> Resource:
	var err := ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS if packed else ResourceSaver.FLAG_NONE)
	if err != OK:
		push_error("cannot save %s: %d" % [path, err])
	resource.take_over_path(path)
	return resource


func _build_materials() -> void:
	var soil := PackedVector4Array()
	var pairs = JSON.parse_string(level["scene"].get("tile_soil", "[]"))
	for i in 8:
		soil.append(Vector4(pairs[i][0], pairs[i][1], 0, 0) if i < pairs.size() else Vector4(-9, 99, 0, 0))
	for name: String in recipes:
		var r: Dictionary = recipes[name]
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/hotel/%s.gdshader" % r["shader"])
		if m.shader == null:
			push_error("no shader for " + name)
			continue
		for key: String in r["textures"]:
			var tex: Dictionary = r["textures"][key]
			if tex.has("res"):
				m.set_shader_parameter("t_" + key, load(tex["res"]))
		for key: String in r["numbers"]:
			var v = r["numbers"][key]
			m.set_shader_parameter(key, Vector3(v[0], v[1], v[2]) if v is Array else v)
		if r["shader"] == "hotel_hall_tile":
			m.set_shader_parameter("soil", soil)
		if name == "carpet":
			m.set_shader_parameter("is_floor", 1.0)
		materials[name] = _keep(m, out.path_join("materials/%s.tres" % name), false)
	print(materials.size(), " materials")


func _build_meshes() -> Dictionary:
	var f := FileAccess.open(src.path_join("meshes.bin"), FileAccess.READ)
	var meshes := {}
	for rec: Dictionary in level["meshes"]:
		var mesh := ArrayMesh.new()
		for s: Dictionary in rec["surfaces"]:
			f.seek(int(s["at"]))
			var n := int(s["vertices"])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
			a[Mesh.ARRAY_TANGENT] = f.get_buffer(n * 16).to_float32_array()
			a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
			a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n * 8).to_vector2_array()
			a[Mesh.ARRAY_CUSTOM3] = f.get_buffer(n * 8).to_float32_array()			# the patch of light the vertex belongs to
			var flags := Mesh.ARRAY_CUSTOM_RG_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + 3 * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
			for i in s["attrs"].size():
				a[Mesh.ARRAY_CUSTOM0 + i] = f.get_buffer(n * 16).to_float32_array()
				flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + i * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
			a[Mesh.ARRAY_INDEX] = f.get_buffer(int(s["indices"]) * 4).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], _simpler(a, s["attrs"].size()), flags)
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials.get(s["material"]))
			mesh.surface_set_name(mesh.get_surface_count() - 1, s["material"])
		meshes[rec["name"]] = _keep(mesh, out.path_join("meshes/%s.res" % rec["name"]))
	print(meshes.size(), " meshes")
	return meshes


## Simpler versions of a surface for seeing it from afar, by the size of what they leave out. To make them the importer joins corners of one place that have the
## same UV, UV2 and normal, whatever else they carry (`carried`: how many of CUSTOM0 to CUSTOM2). The two sides of a joint in the wallpaper became one that
## way, and from afar a whole wall was drawn as if it were a joint: darker, with blotches. So here such corners get a UV2 of their own for as long as it works.
func _simpler(arrays: Array, carried: int) -> Dictionary:
	var a := arrays
	if carried > 0:
		a = arrays.duplicate()
		var places: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var apart: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate()			# the surface itself keeps its own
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
	a = a.duplicate()
	a[Mesh.ARRAY_CUSTOM3] = null
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var simpler := {}
	for k in im.get_surface_lod_count(0):
		simpler[im.get_surface_lod_size(0, k)] = im.get_surface_lod_indices(0, k)
	return simpler


func _build_scene(meshes: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "HotelLevel"
	for i: Dictionary in level["instances"]:
		var q := MeshInstance3D.new()
		q.name = "%s_%d" % [i["piece"], i["storey"]]
		q.mesh = meshes[i["mesh"]]
		q.position = Vector3(0, i["lift"], 0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var s: Array = i["shift"]
		q.set_meta("light_at", Vector4(s[0], s[1], s[2], 1.0))			# lm_shift of the shaders; without a screen a scene cannot store it itself
		q.set_meta("piece", i["piece"])
		q.set_meta("storey", int(i["storey"]))
		# Where storeys were cut apart (slabs.py): whose lamps light a piece if not its own storey's, which storey a closed end faces, and where the light lies that
		# is left when those lamps are out.
		for key: String in ["lit_by", "over"]:
			if i.has(key):
				q.set_meta(key, int(i[key]))
		for key: String in ["rest", "lack"]:												# other sheets of light of the same place
			if i.has(key):
				var sheet: Array = i[key]
				q.set_meta(key + "_at", Vector4(sheet[0], sheet[1], sheet[2], 0.0))
		root.add_child(q)
		q.owner = root
	root.set_meta("lamps", _lamps())
	root.set_meta("pages", int(level["pages"]))
	root.set_meta("page_size", Vector2i(level["page"][0], level["page"][1]))
	var scene := PackedScene.new()
	scene.pack(root)
	_keep(scene, out.path_join("level.scn"))
	root.free()


## The level's lamps in Godot's axes.
func _lamps() -> Array:
	var lamps := []
	for l: Dictionary in level["lamps"]:
		lamps.append({"at": Vector3(l["at"][0], l["at"][2], -l["at"][1]), "down": Vector3(l["down"][0], l["down"][2], -l["down"][1]), "watts": l["watts"],
				"colour": Color(l["colour"][0], l["colour"][1], l["colour"][2]), "size": l["size"], "spread": l["spread"], "storey": int(l["storey"]), "piece": l["piece"], "seen": l["seen"],
				"name": l["name"]})
	return lamps


func _build_collision() -> void:
	var path := src.path_join("collision.bin")
	if not FileAccess.file_exists(path):
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(FileAccess.get_file_as_bytes(path).to_vector3_array())
	_keep(shape, out.path_join("collision.res"))


func _build_light() -> void:
	var w := int(level["page"][0])
	var h := int(level["page"][1])
	var fl := FileAccess.open(src.path_join("light.bin"), FileAccess.READ)
	var fd := FileAccess.open(src.path_join("direction.bin"), FileAccess.READ)
	var pages := int(level["pages"])
	for p in pages:
		_keep(Image.create_from_data(w, h, false, Image.FORMAT_RGBE9995, fl.get_buffer(w * h * 4)), out.path_join("light/light_%d.res" % p))
	_drop_pages("light", pages)
	# Only what one gets close to was baked with its directions and with how open it is. After the last page that has them comes an empty one, and every
	# page beyond reads that: a layer that is not there counts as the last.
	var nothing := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	nothing.fill(Color8(128, 128, 128, 255))
	var none := nothing.get_data()
	var directions: Array[PackedByteArray] = []
	for p in mini(int(level.get("near_pages", pages)), pages):
		directions.append(fd.get_buffer(w * h * 4))
	directions.append(none)
	for p in directions.size():
		_keep(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, directions[p]), out.path_join("light/direction_%d.res" % p))
	_drop_pages("direction", directions.size())
	var noise := src.path_join("noise.bin")
	if FileAccess.file_exists(noise):
		_keep(Image.create_from_data(128, 128 * 128, false, Image.FORMAT_R8, FileAccess.get_file_as_bytes(noise)), out.path_join("light/noise_box.res"))
	print(pages, " pages of light, ", directions.size(), " of directions")


## Pages left over from a bake that had more of them would be loaded as well.
func _drop_pages(kind: String, from: int) -> void:
	var p := from
	while FileAccess.file_exists(out.path_join("light/%s_%d.res" % [kind, p])):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(out.path_join("light/%s_%d.res" % [kind, p])))
		p += 1
