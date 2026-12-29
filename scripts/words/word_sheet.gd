extends MeshInstance3D
## A printed page lying about in a room, for any floor: what is seen of it is the very print she will hold in her hands
## (`word_paper.gd`), so a newspaper on a table costs neither a picture nor a model.
##
## Its middle is on the ground it lies on, +Y is up and the head of the page is at -Z.

const Paper = preload("res://scripts/words/word_paper.gd")
## A pixel of the page in metres, as a newspaper is about a foot wide.
const UNIT := {"news": 0.00034, "chart": 0.00021, "leaflet": 0.00016, "notice": 0.00021, "book": 0.00020}
const SHARP := 0.62

var reads := ""
var _paper: Paper
var _ink := StandardMaterial3D.new()
var _folded := false
var _asked := false


func _init() -> void:
	name = "WordSheet"
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_ink.roughness = 0.94
	_ink.metallic_specular = 0.12
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_ink.albedo_color = Color(0.70, 0.66, 0.57)


## `folded`: across the middle, as a newspaper is put down; otherwise one leaf.
func lay(id: String, folded := false, unit := 0.0) -> bool:
	reads = id
	_folded = folded
	var entry := Paper.readable(id)
	if entry.is_empty():
		return false
	var area: Array = entry.get("size", [1000, 1300])
	var scaled: float = unit if unit > 0.0 else UNIT.get(entry.get("look", "news"), 0.0003)
	var size := Vector2(area[0], area[1]) * scaled
	mesh = _folded_mesh(Vector2(size.x, size.y * 0.5)) if folded else _leaf_mesh(size)
	material_override = _ink
	return true


## Prints it, with the words of `gone` torn out of it. Without a picture (headless) it stays a blank paper.
func print_it(locale: String, gone: Array) -> void:
	if reads.is_empty() or DisplayServer.get_name() == "headless":
		return
	if _paper == null:
		_paper = Paper.new()
		add_child(_paper)
	if not _paper.lay_out(reads, 0, locale, SHARP, gone) or _asked:
		return
	_asked = true
	# Two pictures later the print is there; then it is kept as a picture of its own, with smaller copies for a distance.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_asked = false
	if not is_instance_valid(_paper):
		return
	var picture := _paper.texture().get_image()
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps()
	_ink.albedo_texture = ImageTexture.create_from_image(picture)
	_ink.albedo_color = Color(0.92, 0.92, 0.92)
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_ink.alpha_scissor_threshold = 0.5


# --- how it lies ------------------------------------------------------------------------------------------------------------


func _leaf_mesh(size: Vector2) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sheet(made, size, Rect2(0.0, 0.0, 1.0, 1.0), func(at: Vector2) -> Vector3:
		var corner := pow(clampf((at.x + at.y) - 1.35, 0.0, 1.0) / 0.65, 2.0)
		return Vector3(0.0, 0.0012 + 0.0016 * sin(at.x * 5.0 + 1.0) * sin(at.y * 4.0) + 0.012 * corner, 0.0))
	made.generate_normals()
	made.generate_tangents()
	return made.commit()


## Three double sheets on each other, the fold towards the reader.
func _folded_mesh(size: Vector2) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := 0.0085
	_sheet(made, size, Rect2(0.0, 0.0, 1.0, 0.5), func(at: Vector2) -> Vector3:
		var toward := clampf((at.y - 0.93) / 0.07, 0.0, 1.0)
		var belly := 0.0032 * sin(at.x * PI) * sin(at.y * PI * 0.92) + 0.0012 * sin(at.x * 9.0 + at.y * 5.0)
		return Vector3(0.0, thick * sqrt(maxf(0.0, 1.0 - toward * toward)) + belly * (1.0 - toward), 0.0))
	# The sheets below look out a little on the three open sides.
	for under in 3:
		var out := 0.0015 + 0.0016 * under
		var high := thick * (0.74 - 0.27 * under)
		_sheet(made, size + Vector2(out * 1.4, out), Rect2(0.02, 0.965, 0.90, 0.02), func(_at: Vector2) -> Vector3:
			return Vector3((0.0012 if under % 2 == 0 else -0.0010), high, -out * 0.55))
	made.generate_normals()
	made.generate_tangents()
	return made.commit()


## A grid over `size`, its picture from `part` of the page, pushed about by `lies` (which gets 0..1 across and down).
func _sheet(made: SurfaceTool, size: Vector2, part: Rect2, lies: Callable) -> void:
	const ACROSS := 18
	const DOWN := 22
	var spot := func(x: int, y: int) -> Array:
		var at := Vector2(x / float(ACROSS), y / float(DOWN))
		return [part.position + at * part.size, Vector3((at.x - 0.5) * size.x, 0.0, (at.y - 0.5) * size.y) + (lies.call(at) as Vector3)]
	for y in DOWN:
		for x in ACROSS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var point: Array = spot.call(x + corner.x, y + corner.y)
				made.set_uv(point[0])
				made.add_vertex(point[1])
