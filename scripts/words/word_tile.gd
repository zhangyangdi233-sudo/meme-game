extends RefCounted
## The small board a word of a sign is printed on: one mesh and one skin for the sign on the wall (`word_sign.gd`) and for
## the hand that has broken it off (`word_hand.gd`). Its middle is the origin, its face looks along +Z.

const CHAMFER := 0.18


## `size` and `thick` in metres. The picture goes over the face and its bevelled rim; the sides take the colour of its edge.
static func board(size: Vector2, thick: float) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := minf(thick * 0.7, minf(size.x, size.y) * CHAMFER)
	var half := size * 0.5
	var inner := half - Vector2.ONE * rim
	var front := thick * 0.5
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var point := func(corner: Vector2, reach: Vector2, z: float) -> Vector3: return Vector3(corner.x * reach.x, corner.y * reach.y, z)
	var print_at := func(at: Vector3) -> Vector2: return Vector2(at.x / size.x + 0.5, 0.5 - at.y / size.y)
	var face := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dark: float, pressed: float) -> void:
		var normal := (c - a).cross(b - a).normalized()
		for at: Vector3 in [a, c, b, a, d, c]:
			made.set_normal(normal)
			made.set_color(Color(dark, dark, dark))
			made.set_uv((print_at.call(at) as Vector2) * (1.0 - 2.0 * pressed) + Vector2.ONE * pressed)
			made.add_vertex(at)
	face.call(point.call(corners[0], inner, front), point.call(corners[3], inner, front), point.call(corners[2], inner, front), point.call(corners[1], inner, front), 1.0, 0.0)
	for index in 4:
		var a: Vector2 = corners[index]
		var b: Vector2 = corners[(index + 1) % 4]
		face.call(point.call(a, inner, front), point.call(b, inner, front), point.call(b, half, front - rim * 0.55), point.call(a, half, front - rim * 0.55), 1.0, 0.004)
		face.call(point.call(a, half, front - rim * 0.55), point.call(b, half, front - rim * 0.55), point.call(b, half, -front), point.call(a, half, -front), 0.62, 0.01)
	face.call(point.call(corners[1], half, -front), point.call(corners[2], half, -front), point.call(corners[3], half, -front), point.call(corners[0], half, -front), 0.30, 0.01)
	return made.commit()


## Solid letters, as they are glued on a plate or a board: `size` is what they cover. The typeface has to be as it was drawn:
## one that has been made bolder by calculation crosses its own outline and cannot be filled.
static func letters(text: String, font: Font, size: Vector2, thick: float) -> TextMesh:
	var made := TextMesh.new()
	made.text = text
	made.font = font
	made.font_size = 48
	made.depth = thick
	made.curve_step = 1.0
	made.pixel_size = 0.001
	made.pixel_size = 0.001 * size.x / maxf(made.get_aabb().size.x, 0.0001)
	return made


## What such letters are made of: "metal" (dark, anodised), "black" or "red" (acrylic).
static func letter_skin(made_of: String) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = {"metal": Color(0.34, 0.325, 0.30), "red": Color(0.66, 0.035, 0.028)}.get(made_of, Color(0.10, 0.10, 0.105))
	made.metallic = 0.25 if made_of == "metal" else 0.0
	made.roughness = 0.30 if made_of == "metal" else 0.17
	made.metallic_specular = 0.75
	made.rim_enabled = true
	made.rim = 0.5
	made.rim_tint = 0.3
	made.emission_enabled = true
	made.emission = made.albedo_color * 0.22
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


## The word as it is printed on a pane, drawn once into `view`.
static func print_pane(view: SubViewport, text: String, size: Vector2, font: Font, ink: Color, ground: Color, letters := 0.66) -> void:
	for old: Node in view.get_children():
		old.queue_free()
	view.size = Vector2i(size)
	var sheet := ColorRect.new()
	sheet.color = ground
	sheet.size = size
	view.add_child(sheet)
	var word := Label.new()
	word.text = text
	word.size = size
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.add_theme_font_override(&"font", font)
	var tall := minf(size.y * letters, size.y * letters * size.x * 0.92 / maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size.y * letters)).x, 1.0))
	word.add_theme_font_size_override(&"font_size", roundi(tall))
	word.add_theme_color_override(&"font_color", ink)
	view.add_child(word)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


## `glows`: how much of its light is its own (a lamp's pane).
static func skin(picture: Texture2D, glows: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = picture
	made.albedo_color = Color.WHITE if picture != null else Color(0.55, 0.52, 0.46)
	made.vertex_color_use_as_albedo = true
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made.roughness = 0.34
	made.metallic_specular = 0.45
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glows > 0.0:
		made.emission_enabled = true
		made.emission = Color.WHITE if picture != null else Color(0.1, 0.8, 0.4)
		made.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		made.emission_texture = picture
		made.emission_energy_multiplier = glows
	return made
