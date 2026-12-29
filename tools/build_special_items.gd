extends SceneTree
## Makes what the game reads of the special items out of their models (`source_assets/special_items/SOURCE.md`): one mesh each, in the pose it lies in, and its
## pictures packed for the graphics card. It needs one, so no `--headless`:
##   godot --path . --script res://tools/build_special_items.gd -- from=DIRECTORY [items=logos,red_post] [size=2048]

const HOME := "res://assets/special_items/"
const PICTURES := {"base": BaseMaterial3D.TEXTURE_ALBEDO, "normal": BaseMaterial3D.TEXTURE_NORMAL, "orm": BaseMaterial3D.TEXTURE_ORM}

var _size := 2048


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var given := {}
	for argument in OS.get_cmdline_user_args():
		given[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	_size = int(given.get("size", "2048"))
	for item: String in str(given.get("items", "logos")).split(","):
		_make(str(given["from"]), item)
	quit()


func _make(from: String, item: String) -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file("%s/%s.glb" % [from, item], state) != OK:
		push_error("%s cannot be read" % item)
		return
	var scene := document.generate_scene(state) as Node3D
	# By material: the item itself, and what is cut out by its picture (the fluff along a torn edge).
	var tools := {}
	for found: Node in scene.find_children("*", "", true, false):
		var mesh := _mesh_of(found)
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
			(tools[material] as SurfaceTool).append_from(mesh, surface, _place_in(found as Node3D, scene))
	var made := ArrayMesh.new()
	var names := PackedStringArray()
	for material: BaseMaterial3D in tools:
		var tool := tools[material] as SurfaceTool
		tool.index()
		tool.commit(made)
		names.append(material.resource_name)
		for picture: String in PICTURES:
			_pack(material, picture, "%s%s_%s.res" % [HOME, material.resource_name, picture])
	made.set_meta(&"materials", names)
	made.regen_normal_maps()
	print("%s: %d surfaces %s, %s, saved %s" % [item, made.get_surface_count(), names, made.get_aabb(), error_string(ResourceSaver.save(made, "%s%s.res" % [HOME, item], ResourceSaver.FLAG_COMPRESS))])
	scene.free()


func _pack(material: BaseMaterial3D, picture: String, to: String) -> void:
	var texture := material.get_texture(PICTURES[picture])
	if texture == null and picture == "orm":
		texture = material.get_texture(BaseMaterial3D.TEXTURE_ROUGHNESS)
	if texture == null:
		return
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	if image.get_width() > _size:
		image.resize(_size, _size, Image.INTERPOLATE_LANCZOS)
	if picture == "base" and image.detect_alpha() == Image.ALPHA_NONE:
		image.convert(Image.FORMAT_RGB8)
	image.generate_mipmaps(picture == "normal")
	# The colours are read as colours by the shader (`source_color`).
	image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_NORMAL if picture == "normal" else Image.COMPRESS_SOURCE_GENERIC)
	print("  %s %s %s" % [to.get_file(), image.get_size(), error_string(ResourceSaver.save(ImageTexture.create_from_image(image), to, ResourceSaver.FLAG_COMPRESS))])


static func _mesh_of(node: Node) -> Mesh:
	if node is MeshInstance3D:
		return (node as MeshInstance3D).mesh
	if node is ImporterMeshInstance3D:
		return (node as ImporterMeshInstance3D).mesh.get_mesh()
	return null


static func _place_in(node: Node3D, root_of_it: Node3D) -> Transform3D:
	var place := Transform3D.IDENTITY
	while node != null and node != root_of_it:
		place = node.transform * place
		node = node.get_parent() as Node3D
	return place
