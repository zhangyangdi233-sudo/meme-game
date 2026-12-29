extends SceneTree
## The lamps with 出口 and an arrow, as they are on the wall: a little above the skirting. They were modelled and lit as boards under the ceiling; this
## takes their rods off, makes them as small as such a lamp is and lays the light they throw on the carpet before them. Where a model has a lamp of its
## own under the ceiling, that goes. It also puts the picture of the four number plates into the game. After the models have been built anew it has to
## run again; it needs a graphics card, so no `--headless`:
##   godot --path . --script res://tools/build_floor_two_wall_lamps.gd -- [plates=PICTURE_OF_THE_NUMBER_PLATES]

const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const GLOW := preload("res://shaders/floor_two_real/hotel_lamp_glow.gdshader")
const MODELS := "res://assets/floor_two/models/"
const PLATES := "res://assets/floor_two/real/pictures/plates.res"
const SKIN := "res://assets/floor_two/real/materials/lamp_glow.res"
const LAMPS: Array[String] = ["sign_left", "sign_right", "sign_ahead"]
const FACE := "res://assets/floor_two/real/materials/signboard_face.res"
## The board in its own frame (metres): it looks to -y, its back is at y = 0.030, its lower and its upper edge.
const BACK := 0.030
const EDGES := Vector2(-0.020, 0.270)
const SMALLER := 0.46
## It was lit close under a lamp, and is far from it now.
const DARKER := 0.45
## Models with an exit lamp of their own under the ceiling, and what those are made of. A green light that belongs to one lies right at it.
const HAVE_THEIR_OWN: Array[String] = ["road_2", "turning_12", "hall", "tower", "storey_tower"]
const OWN: Array[String] = ["exit_housing", "exit_long", "exit_seam", "sign_exit_face"]
const ITS_LIGHT := "led_green"
## How far the light is laid out on the carpet, across and out.
const ON_THE_CARPET := Vector2(1.7, 1.2)


func _init() -> void:
	var given := {}
	for word in OS.get_cmdline_user_args():
		var pair := word.split("=", true, 1)
		if pair.size() == 2:
			given[pair[0]] = pair[1]
	if given.has("plates"):
		_put_in(Image.load_from_file(given["plates"]))
	var skin := ShaderMaterial.new()
	skin.shader = GLOW
	ResourceSaver.save(skin, SKIN)
	skin.take_over_path(SKIN)
	var face := load(FACE) as ShaderMaterial
	face.set_shader_parameter(&"glow_follows", -1.0)
	print("face ", error_string(ResourceSaver.save(face, FACE)))
	for name in LAMPS:
		_make(name, skin)
	for name in HAVE_THEIR_OWN:
		_take_off(name)
	quit()


func _make(name: String, skin: ShaderMaterial) -> void:
	var piece := (load(MODELS + name + ".scn") as PackedScene).instantiate() as RealPiece
	var part := piece.parts()[0]
	if piece.get_node_or_null("OnTheCarpet") != null:
		print(name, " is on the wall already")
		piece.free()
		return
	var had := part.mesh as ArrayMesh
	var mesh := ArrayMesh.new()
	for index in had.get_surface_count():
		var arrays := had.surface_get_arrays(index)
		if not _is_the_board(arrays, part.transform):
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, had.surface_get_format(index))
		mesh.surface_set_name(mesh.get_surface_count() - 1, had.surface_get_name(index))
		mesh.surface_set_material(mesh.get_surface_count() - 1, had.surface_get_material(index))
	part.mesh = mesh
	part.transform = _smaller() * part.transform
	var shift: Vector4 = part.get_instance_shader_parameter(RealPiece.SHIFT)
	shift.w = DARKER
	part.set_instance_shader_parameter(RealPiece.SHIFT, shift)
	_lay(piece, "OnTheCarpet", ON_THE_CARPET, Transform3D(Basis.IDENTITY, Vector3(0.0, -ON_THE_CARPET.y * 0.5, 0.004 - Plan.SIGN_HEIGHT)), skin)
	var scene := PackedScene.new()
	scene.pack(piece)
	print(name, " ", error_string(ResourceSaver.save(scene, MODELS + name + ".scn", ResourceSaver.FLAG_COMPRESS)), " ", mesh.get_surface_count(), " surfaces")
	piece.free()


## A model without the lamp that hangs in it.
func _take_off(name: String) -> void:
	var piece := (load(MODELS + name + ".scn") as PackedScene).instantiate() as RealPiece
	var gone := 0
	for part in piece.parts():
		var had := part.mesh as ArrayMesh
		var lamp := AABB()
		for index in had.get_surface_count():
			if had.surface_get_name(index) in OWN:
				var box := _extent(had.surface_get_arrays(index)[Mesh.ARRAY_VERTEX])
				lamp = lamp.merge(box) if lamp.has_surface() else box
		if not lamp.has_surface():
			continue
		var mesh := ArrayMesh.new()
		for index in had.get_surface_count():
			var called := had.surface_get_name(index)
			var arrays := had.surface_get_arrays(index)
			if called in OWN or called == ITS_LIGHT and lamp.grow(0.05).encloses(_extent(arrays[Mesh.ARRAY_VERTEX])):
				gone += 1
				continue
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, had.surface_get_format(index))
			mesh.surface_set_name(mesh.get_surface_count() - 1, called)
			mesh.surface_set_material(mesh.get_surface_count() - 1, had.surface_get_material(index))
		part.mesh = mesh
	if gone == 0:
		print(name, " has no lamp of its own any more")
	else:
		var scene := PackedScene.new()
		scene.pack(piece)
		print(name, " ", error_string(ResourceSaver.save(scene, MODELS + name + ".scn", ResourceSaver.FLAG_COMPRESS)), ": without ", gone, " surfaces of a lamp")
	piece.free()


static func _extent(places: PackedVector3Array) -> AABB:
	var box := AABB(places[0], Vector3.ZERO)
	for place in places:
		box = box.expand(place)
	return box


## Takes everything out of a surface that is above the board: the rods and the cups they hung from. Whether anything is left.
func _is_the_board(arrays: Array, stands: Transform3D) -> bool:
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		corners = arrays[Mesh.ARRAY_INDEX]
	else:
		corners.resize(places.size())
		for corner in places.size():
			corners[corner] = corner
	var left := PackedInt32Array()
	for first in range(0, corners.size(), 3):
		var three := corners.slice(first, first + 3)
		if Array(three).all(func(corner: int) -> bool: return (stands * places[corner]).z < EDGES.y + 0.0015):
			left.append_array(three)
	arrays[Mesh.ARRAY_INDEX] = left
	return not left.is_empty()


## From the board's own frame to that of the lamp: the middle of its back is where it is screwed on.
static func _smaller() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * SMALLER), Vector3(0.0, -BACK * SMALLER, -(EDGES.x + EDGES.y) * 0.5 * SMALLER))


## A sheet of light in the lamp's own frame: x to the right, y into the wall, z up. `stands`: the frame of the sheet, which lies in its x and y.
func _lay(piece: RealPiece, name: String, size: Vector2, stands: Transform3D, skin: ShaderMaterial) -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := stands * Vector3(corner.x * size.x * 0.5, corner.y * size.y * 0.5, 0.0)
		made.set_normal(stands.basis.z)
		made.set_uv(corner * 0.5 + Vector2.ONE * 0.5)
		made.add_vertex(at)
	var sheet := MeshInstance3D.new()
	sheet.name = name
	sheet.mesh = made.commit()
	sheet.material_override = skin
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.add_child(sheet)
	sheet.owner = piece


func _put_in(image: Image) -> void:
	image.resize(image.get_width(), (image.get_height() + 3) / 4 * 4, Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	print("plates ", error_string(ResourceSaver.save(ImageTexture.create_from_image(image), PLATES, ResourceSaver.FLAG_COMPRESS)))
