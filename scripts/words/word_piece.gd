extends RigidBody2D
## One word Emida has, as a thing: it falls onto the pile in the notebook, is picked up, and lies in the frame. The
## narrator's words are his bare letters; what was torn from something brings a bit of it along.

const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const Reader = preload("res://scripts/words/word_reader.gd")
const Paper = preload("res://scripts/words/word_paper.gd")
const SCRAP := preload("res://shaders/words_scrap.gdshader")
const DOTS := preload("res://assets/fonts/BoutiqueBitmap9x9.ttf")

const TALL := 60.0
## What a word is printed on, by where it came from. `bold`, `slant` and `wide` change the one typeface of the language;
## without a `stock` it is bare letters, dark round their edge or with the `rim` they have.
const STOCKS := {
	"voice": {"ink": Color(0.945, 0.935, 0.895), "size": 76},
	"paper": {"stock": Color(0.74, 0.69, 0.56), "ink": Color(0.10, 0.09, 0.085), "size": 60, "bold": 0.55},
	"book": {"stock": Color(0.86, 0.79, 0.58), "ink": Color(0.13, 0.09, 0.07), "size": 60, "bold": -0.28, "wide": 3},
	"chart": {"stock": Color(0.80, 0.82, 0.80), "ink": Color(0.10, 0.16, 0.42), "size": 58, "bold": -0.42, "slant": 0.20},
	"leaflet": {"stock": Color(0.83, 0.85, 0.88), "ink": Color(0.16, 0.17, 0.20), "size": 54, "bold": -0.1, "gloss": 0.5},
	"screen": {"stock": Color(0.012, 0.050, 0.026), "ink": Color(0.81, 0.93, 0.77), "size": 63, "screen": 1.0, "ragged": 1.3, "dots": true},
	"sign": {"stock": Color(0.035, 0.42, 0.20), "ink": Color(0.94, 0.97, 0.92), "size": 62, "bold": 0.35, "gloss": 0.9, "ragged": 0.0},
	"panel": {"stock": Color(0.850, 0.890, 0.905), "ink": Color(0.040, 0.45, 0.27), "size": 62, "bold": 0.35, "gloss": 0.9, "ragged": 0.0},
	"metal": {"ink": Color(0.235, 0.225, 0.21), "rim": Color(0.62, 0.59, 0.52), "size": 70, "solid": true},
	"black": {"ink": Color(0.115, 0.145, 0.185), "rim": Color(0.48, 0.51, 0.55), "size": 70, "solid": true},
	"red": {"ink": Color(0.60, 0.10, 0.135), "rim": Color(0.90, 0.50, 0.48), "size": 70, "solid": true},
	"water": {"ink": Color(0.60, 0.72, 0.76, 0.82), "rim": Color(0.13, 0.18, 0.20, 0.75), "size": 72, "bold": 0.1},
	"ear": {"ink": Color(0.70, 0.76, 0.74, 0.80), "size": 70, "bold": -0.62, "slant": 0.10, "wide": 5},
}

var word := {}
## Where it lies in the frame: it goes there and stays; empty while it is loose.
var place: Variant = null
var held := false
var area := Vector2(80.0, 60.0)

var _face: Font
var _ink := Color.WHITE
var _font_size := 46
var _bare := false
var _solid := false
var _rim := Color.TRANSPARENT
var _backing: ColorRect
## What is printed on the scrap: over it, where the shadow is under it.
var _letters: Node2D
var _burnt := 0.0
var _age := 0.0


## `made` is {"text", "sense", "from", "seed", "locale"}, and what was torn from a page has the "face" and the "ink" it was
## printed in there.
func set_up(made: Dictionary) -> void:
	word = made
	var stock: Dictionary = STOCKS.get(made.get("from", "voice"), STOCKS["voice"])
	_ink = Color.from_string(str(made.get("ink", "")), stock["ink"])
	_font_size = int(stock["size"])
	_bare = not stock.has("stock")
	_solid = stock.get("solid", false)
	_rim = stock.get("rim", Color.TRANSPARENT)
	_face = Paper.face(str(made["face"]), str(made.get("locale", "zh"))) if made.has("face") else face_for(str(made.get("from", "voice")), str(made.get("locale", "zh")))
	var text := str(made["text"])
	var width := _face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
	area = Vector2(width + (10.0 if _bare else 34.0), _font_size * (1.06 if _bare else 1.0) + (4.0 if _bare else 26.0))
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(maxf(area.x - 8.0, 20.0), area.y - 12.0)
	shape.shape = box
	add_child(shape)
	mass = clampf(area.x * area.y / 8600.0, 0.5, 4.0)
	gravity_scale = 2.1
	linear_damp = 0.35
	angular_damp = 1.6
	var skin := PhysicsMaterial.new()
	skin.friction = 0.82
	skin.bounce = 0.06
	physics_material_override = skin
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not _bare:
		_backing = ColorRect.new()
		_backing.size = area
		_backing.position = -area * 0.5
		_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material_of_it := ShaderMaterial.new()
		material_of_it.shader = SCRAP
		material_of_it.set_shader_parameter(&"size", area)
		material_of_it.set_shader_parameter(&"stock", stock["stock"])
		material_of_it.set_shader_parameter(&"seed", float(int(made.get("seed", 1)) % 97))
		material_of_it.set_shader_parameter(&"ragged", stock.get("ragged", 1.0))
		material_of_it.set_shader_parameter(&"gloss", stock.get("gloss", 0.0))
		material_of_it.set_shader_parameter(&"screen", stock.get("screen", 0.0))
		_backing.material = material_of_it
		add_child(_backing)
		_letters = Node2D.new()
		_letters.draw.connect(_print)
		add_child(_letters)


## The language's typeface, heavier, lighter or leaning, as the thing it stood on would have it.
static func face_for(from: String, locale: String) -> Font:
	var stock: Dictionary = STOCKS.get(from, STOCKS["voice"])
	if stock.get("dots", false):
		return DOTS
	var plain := LocaleFontScript.font(locale)
	if not stock.has("bold") and not stock.has("slant"):
		return plain
	var other := FontVariation.new()
	other.base_font = plain
	other.variation_embolden = stock.get("bold", 0.0)
	other.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(stock.get("slant", 0.0), 1.0), Vector2.ZERO)
	other.spacing_glyph = int(stock.get("wide", 0))
	return other


func holds(point: Vector2) -> bool:
	var at := to_local(point)
	return absf(at.x) <= area.x * 0.5 + 4.0 and absf(at.y) <= area.y * 0.5 + 4.0


## It is eaten by fire: 0 whole, 1 gone.
func burn(amount: float) -> void:
	_burnt = amount
	if _backing != null:
		(_backing.material as ShaderMaterial).set_shader_parameter(&"burnt", amount)
		_letters.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if word.get("from", "") == "ear" or held:
		queue_redraw()


func _corner() -> Vector2:
	var width := _face.get_string_size(str(word.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
	return Vector2(-width * 0.5, _face.get_ascent(_font_size) * 0.5 - _face.get_descent(_font_size) * 0.5)


func _alpha() -> float:
	return clampf(1.0 - _burnt * 1.3, 0.0, 1.0)


func _print() -> void:
	_letters.draw_string(_face, _corner(), str(word.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, Color(_ink, _ink.a * _alpha()))


func _draw() -> void:
	var text := str(word.get("text", ""))
	var corner := _corner()
	var alpha := _alpha()
	# The shadow falls away from the lamp, whichever way the word lies; the higher it is held, the further.
	var fall := (Vector2(5.0, 8.0) * (2.6 if held else 1.0)).rotated(-global_rotation)
	if not _bare:
		for step in 3:
			var grown := area * 0.5 + Vector2.ONE * (step * 3.0 - 7.0)
			draw_rect(Rect2(fall - grown, grown * 2.0), Color(0.05, 0.035, 0.015, 0.11 * alpha))
		return
	for step in 3:
		draw_string_outline(_face, corner + fall * (0.6 + 0.4 * step), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, 8 + step * 5, Color(0.05, 0.035, 0.015, 0.15 * alpha))
	if word.get("from", "") == "ear":
		corner += Vector2(sin(_age * 1.9), cos(_age * 1.4)) * 1.6
		draw_string_outline(_face, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, 5, Color(0.10, 0.12, 0.12, 0.55 * alpha))
	elif _rim != Color.TRANSPARENT:
		# Solid letters: the light runs along their upper edge.
		if _solid:
			for step in 3:
				draw_string(_face, corner + (Vector2(1.6, 2.4) * (step + 1)).rotated(-global_rotation), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, Color(_ink.darkened(0.45), alpha))
			draw_string(_face, corner + Vector2(-1.3, -1.7).rotated(-global_rotation), text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, Color(_rim, _rim.a * alpha))
		else:
			draw_string_outline(_face, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, 5, Color(_rim, _rim.a * alpha))
	else:
		draw_string_outline(_face, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, 11, Color(0.055, 0.05, 0.045, alpha))
	# An ember goes over his letters before they are gone.
	var glow := clampf(sin(clampf(_burnt, 0.0, 1.0) * PI) * 1.4, 0.0, 1.0)
	draw_string(_face, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size, Color(_ink.lerp(Color(1.0, 0.42, 0.10), glow), _ink.a * alpha))
