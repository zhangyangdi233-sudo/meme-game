extends Node
## One page of something Emida reads: a newspaper, a book, a form. It is set in type while the game runs, from
## `content/words/readables.json` -- so a page costs a few lines of text and no picture, stands in all three languages,
## and knows where each of its words is. The typefaces of print and handwriting are the ones the player's own computer
## has; where it has none, the game's own stand in.

const Reader = preload("res://scripts/words/word_reader.gd")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const PRINT := preload("res://shaders/words_print.gdshader")
const INK := preload("res://shaders/words_ink.gdshader")
const HOLE := preload("res://shaders/words_hole.gdshader")
const FILE := "res://content/words/readables.json"

## What each kind of thing is made of. `from` is what a scrap of it is in the notebook (`word_piece.gd`).
const LOOKS := {
	"news": {"from": "paper", "stock": Color(0.775, 0.735, 0.625), "aged": Color(0.60, 0.46, 0.27), "pulp": 1.5, "age": 0.62, "spots": 0.35, "ink": Color(0.105, 0.098, 0.092), "worn": 0.50, "through": 0.055, "body": "serif"},
	"book": {"from": "book", "stock": Color(0.865, 0.815, 0.665), "aged": Color(0.60, 0.45, 0.25), "pulp": 0.75, "age": 0.75, "spots": 0.7, "ink": Color(0.13, 0.10, 0.085), "worn": 0.24, "through": 0.028, "body": "serif"},
	"chart": {"from": "chart", "stock": Color(0.835, 0.85, 0.815), "aged": Color(0.66, 0.58, 0.42), "pulp": 0.6, "age": 0.35, "spots": 0.2, "ink": Color(0.17, 0.27, 0.36), "worn": 0.30, "through": 0.02, "body": "serif"},
	"leaflet": {"from": "leaflet", "stock": Color(0.86, 0.87, 0.875), "aged": Color(0.70, 0.66, 0.56), "pulp": 0.35, "age": 0.22, "spots": 0.1, "ink": Color(0.15, 0.17, 0.21), "worn": 0.18, "through": 0.055, "body": "sans"},
	"notice": {"from": "leaflet", "stock": Color(0.87, 0.85, 0.79), "aged": Color(0.62, 0.52, 0.36), "pulp": 0.5, "age": 0.45, "spots": 0.25, "ink": Color(0.12, 0.11, 0.11), "worn": 0.26, "through": 0.0, "body": "sans"},
}
const FACES := {
	"serif": {"zh": ["Songti SC", "STSong", "SimSun", "NSimSun", "Source Han Serif SC", "Noto Serif CJK SC"], "ja": ["Hiragino Mincho ProN", "YuMincho", "Yu Mincho", "MS PMincho", "MS Mincho", "Source Han Serif", "Noto Serif CJK JP"], "en": ["Times New Roman", "PT Serif", "Georgia", "Liberation Serif"]},
	"hand": {"zh": ["HanziPen SC", "Kaiti SC", "STKaiti", "KaiTi", "FangSong"], "ja": ["Klee", "Klee One", "UD Digi Kyokasho N-R", "Yu Mincho", "HGKyokashotai"], "en": ["Bradley Hand", "Segoe Print", "Ink Free", "Noteworthy"]},
	"black": {"zh": ["Songti SC", "STZhongsong", "SimSun"], "ja": ["Toppan Bunkyu Midashi Mincho", "Yu Mincho Demibold", "YuMincho", "Hiragino Mincho ProN", "Yu Mincho", "MS PMincho"], "en": ["Times New Roman", "PT Serif", "Georgia"]},
	"heavy": {"zh": ["Heiti SC", "PingFang SC", "SimHei", "Microsoft YaHei"], "ja": ["Hiragino Sans", "Hiragino Kaku Gothic ProN", "Yu Gothic", "Meiryo"], "en": ["Helvetica Neue", "Arial"]},
	"kai": {"zh": ["Kaiti SC", "STKaiti", "KaiTi", "FangSong"], "ja": ["Klee", "UD Digi Kyokasho N-R", "Yu Mincho"], "en": ["Georgia", "Times New Roman"]},
	"type": {"zh": ["STFangsong", "FangSong", "Songti SC", "SimSun"], "ja": ["Hiragino Mincho ProN", "MS Mincho", "YuMincho"], "en": ["Courier New", "American Typewriter"]},
}
const WEIGHTS := {"black": 900, "heavy": 800}
const NEVER_FIRST := "。，、？！：；」』）》…—.,?!:;)”’"
## Of those, what may stand out over the edge of the column, as printers let it.
const HANGING := "。、，．,."
const NEVER_LAST := "「『（《(“‘"

static var _all := {}
static var _faces := {}

## {"text", "sense", "rect": Rect2 on the page, "number", "face" (its name), "size", "ink"}: every word that can be torn out.
var words: Array[Dictionary] = []
var size := Vector2(1000.0, 1300.0)
var look := {}
var kind := "news"

var _print: SubViewport
var _back: ColorRect
var _ink: Node2D
var _pen: Node2D
var _holes: Node2D
var _draws: Array[Dictionary] = []


static func readable(id: String) -> Dictionary:
	if _all.is_empty():
		var file := FileAccess.open(FILE, FileAccess.READ)
		_all = JSON.parse_string(file.get_as_text()) if file != null else {"_": ""}
	return _all.get(id, {})


static func page_count(id: String) -> int:
	return (readable(id).get("pages", []) as Array).size()


## A typeface of print, heavier or leaning if asked: "serif", "kai", "hand", "type", "sans", "heavy".
static func face(name_of_it: String, locale: String) -> Font:
	var language := Reader._language(locale)
	var key := name_of_it + "/" + language
	if _faces.has(key):
		return _faces[key]
	var made: Font = LocaleFontScript.font(language)
	if FACES.has(name_of_it):
		var weight: int = WEIGHTS.get(name_of_it, 400)
		for wanted: String in FACES[name_of_it][language]:
			if OS.get_system_font_path(wanted, weight).is_empty():
				continue
			var borrowed := SystemFont.new()
			borrowed.font_names = PackedStringArray([wanted])
			borrowed.font_weight = weight
			borrowed.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			borrowed.fallbacks = [made]
			made = borrowed
			break
	if WEIGHTS.has(name_of_it) and not made is SystemFont:
		var bold := FontVariation.new()
		bold.base_font = made
		bold.variation_embolden = 0.85
		made = bold
	_faces[key] = made
	return made


func _init() -> void:
	name = "WordPaper"


func _ready() -> void:
	_print = SubViewport.new()
	_print.disable_3d = true
	_print.transparent_bg = true
	_print.size_2d_override_stretch = true
	_print.msaa_2d = Viewport.MSAA_4X
	_print.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_print)
	_back = ColorRect.new()
	_back.material = ShaderMaterial.new()
	(_back.material as ShaderMaterial).shader = PRINT
	_print.add_child(_back)
	_ink = Node2D.new()
	_ink.material = ShaderMaterial.new()
	(_ink.material as ShaderMaterial).shader = INK
	_ink.draw.connect(_draw_ink.bind(false))
	_print.add_child(_ink)
	# What was written on it by hand came later, and lies even.
	_pen = Node2D.new()
	_pen.draw.connect(_draw_ink.bind(true))
	_print.add_child(_pen)
	# What was torn out of it is not there any more.
	_holes = Node2D.new()
	_print.add_child(_holes)


func texture() -> Texture2D:
	return _print.get_texture()


## Sets page `number` of a readable in type, `sharp` dots to one of its pixels; the words of `gone` are torn out of it.
func lay_out(id: String, number: int, locale: String, sharp := 1.0, gone: Array = []) -> bool:
	var entry := readable(id)
	var pages: Array = entry.get("pages", [])
	if number < 0 or number >= pages.size():
		return false
	kind = str(entry.get("look", "news"))
	look = LOOKS[kind]
	var area: Array = entry.get("size", [1000, 1300])
	size = Vector2(area[0], area[1])
	words.clear()
	_draws.clear()
	for block: Dictionary in pages[number]:
		_set_block(block, locale)
	_print.size = Vector2i(size * sharp)
	_print.size_2d_override = Vector2i(size)
	_back.size = size
	var paper := _back.material as ShaderMaterial
	paper.set_shader_parameter(&"size", size)
	for part: String in ["stock", "aged", "pulp", "age", "spots"]:
		paper.set_shader_parameter(StringName(part), look[part])
	var seed_of_it := float(absi((id + str(number)).hash()) % 89)
	paper.set_shader_parameter(&"seed", seed_of_it)
	paper.set_shader_parameter(&"gutter", 0.9 if bool(entry.get("spread", false)) else 0.0)
	var ring: Array = entry.get("ring", [0, 0, 0, 0])
	paper.set_shader_parameter(&"ring", Vector4(ring[0], ring[1], ring[2], ring[3]))
	(_ink.material as ShaderMaterial).set_shader_parameter(&"worn", look["worn"])
	(_ink.material as ShaderMaterial).set_shader_parameter(&"seed", seed_of_it)
	_ink.queue_redraw()
	_pen.queue_redraw()
	for old in _holes.get_children():
		old.free()
	for word: Variant in gone:
		if int(word) >= 0 and int(word) < words.size():
			_cut(int(word))
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true


## The outline a word comes out by, for every shader that tears it: middle and half size, how rough, and its own seed.
func outline(number: int) -> Dictionary:
	var rect: Rect2 = words[number]["rect"]
	var points := float(words[number]["size"])
	var half := rect.size * 0.5 + Vector2(minf(9.0, points * 0.20), minf(6.0, points * 0.13))
	return {"piece": Vector4(rect.get_center().x, rect.get_center().y, half.x, half.y), "rough": clampf(points / 48.0, 0.5, 1.25), "seed": float((number * 37 + 11) % 97)}


## Word `number` is torn out, for good.
func tear_out(number: int) -> void:
	_cut(number)
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE


func _cut(number: int) -> void:
	var shape := outline(number)
	var piece: Vector4 = shape["piece"]
	var area := Rect2(piece.x - piece.z, piece.y - piece.w, piece.z * 2.0, piece.w * 2.0).grow(34.0)
	var hole := ColorRect.new()
	hole.position = area.position
	hole.size = area.size
	var cut := ShaderMaterial.new()
	cut.shader = HOLE
	cut.set_shader_parameter(&"area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	cut.set_shader_parameter(&"piece", piece)
	cut.set_shader_parameter(&"piece_seed", shape["seed"])
	cut.set_shader_parameter(&"piece_rough", shape["rough"])
	hole.material = cut
	_holes.add_child(hole)


# --- setting ----------------------------------------------------------------------------------------------------------


func _set_block(block: Dictionary, locale: String) -> void:
	var at: Array = block.get("at", [0, 0, 0, 0])
	var rect := Rect2(at[0], at[1], at[2], at[3])
	var ink: Color = Color(str(block["ink"])) if block.has("ink") else look["ink"]
	var by_hand := bool(block.get("pen", false))
	if not block.has("zh"):
		_draws.append({"what": str(block["t"]), "rect": rect, "ink": ink, "block": block, "pen": by_hand})
		return
	var language := Reader._language(locale)
	var text := str(block.get(language, block["zh"]))
	var name_of_face := str(block.get("face", look["body"] if block["t"] == "text" else "heavy"))
	var type := face(name_of_face, locale)
	var asked := float(block.get("size", 30))
	var single: bool = block["t"] == "head"
	var points := asked
	var lines: Array = []
	# Another language needs more room: the type is set smaller until it fits.
	while true:
		lines = _break(text, type, int(points), rect.size.x if not single else 1.0e6, locale, bool(block.get("indent", false)))
		var high := lines.size() * points * float(block.get("lead", 1.5))
		var wide := 0.0
		for line: Dictionary in lines:
			wide = maxf(wide, float(line["width"]) - float(line["hangs"]))
		if points <= asked * 0.45 or high <= rect.size.y + 1.0 and wide <= rect.size.x + 1.0:
			break
		points -= maxf(1.0, asked * 0.03)
	var lead := points * float(block.get("lead", 1.5))
	var still := bool(block.get("still", false))
	var y := rect.position.y
	for index in lines.size():
		if y + points > rect.end.y + lead * 0.5:
			break
		_set_line(lines[index], rect, y, lead, name_of_face, int(points), ink, still, by_hand, block, locale)
		y += lead


## Text into lines: [{"tokens": [[text, width], ...], "width", "hangs": how much of that is a stop that hangs out over the edge,
## "last": the paragraph ends here}].
func _break(text: String, type: Font, points: int, wide: float, locale: String, indent: bool) -> Array:
	var spaced := Reader._language(locale) == "en"
	var gap := type.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, points).x if spaced else 0.0
	var out: Array = []
	for paragraph in text.split("\n"):
		var line := {"tokens": [], "width": 2.0 * points if indent else 0.0, "lead_in": 2.0 * points if indent else 0.0, "last": false}
		for token in _tokens(paragraph, locale):
			var width := type.get_string_size(token, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
			var before := gap if not (line["tokens"] as Array).is_empty() and not NEVER_FIRST.contains(token[0]) else 0.0
			if float(line["width"]) + before + width > wide and not (line["tokens"] as Array).is_empty() and not NEVER_FIRST.contains(token[0]):
				var carried: Array = []
				if NEVER_LAST.contains(str((line["tokens"] as Array)[-1][0])):
					carried = [(line["tokens"] as Array).pop_back()]
					line["width"] -= carried[0][1]
				out.append(_hung(line, wide))
				line = {"tokens": carried, "width": carried[0][1] if not carried.is_empty() else 0.0, "lead_in": 0.0, "last": false}
				before = 0.0
			(line["tokens"] as Array).append([token, width, before])
			line["width"] += before + width
		line["last"] = true
		out.append(_hung(line, wide))
	return out


static func _hung(line: Dictionary, wide: float) -> Dictionary:
	var tokens: Array = line["tokens"]
	line["hangs"] = float(tokens[-1][1]) if tokens.size() > 1 and float(line["width"]) > wide and HANGING.contains(str(tokens[-1][0])[0]) else 0.0
	return line


## Where the text marks its words with "/", they are cut there, else by the list the game knows.
func _tokens(text: String, locale: String) -> PackedStringArray:
	var out := PackedStringArray()
	var spaced := Reader._language(locale) == "en"
	for part in (text.split("/", false) if text.contains("/") else (PackedStringArray([text]) if not spaced else text.split(" ", false))):
		if not text.contains("/") and not spaced:
			for word in Reader.cut(part, locale):
				out.append_array(_loosen(word, locale))
		elif spaced:
			out.append_array(_loosen(part, locale))
		else:
			out.append(part)
	return out


## Stops stand by themselves; long runs the list does not know come apart by twos.
func _loosen(run: String, locale: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not Reader.sense(run, locale).is_empty():
		out.append(run)
		return out
	var piece := ""
	var spaced := Reader._language(locale) == "en"
	for letter in run:
		if NEVER_FIRST.contains(letter) or NEVER_LAST.contains(letter):
			if not piece.is_empty():
				out.append(piece)
			piece = ""
			out.append(letter)
			continue
		piece += letter
		if not spaced and piece.length() >= 2 and piece.unicode_at(0) > 0x2E80:
			out.append(piece)
			piece = ""
	if not piece.is_empty():
		out.append(piece)
	return out


func _set_line(line: Dictionary, rect: Rect2, y: float, lead: float, name_of_face: String, points: int, ink: Color, still: bool, by_hand: bool, block: Dictionary, locale: String) -> void:
	var tokens: Array = line["tokens"]
	if tokens.is_empty():
		return
	var type := face(name_of_face, locale)
	var slack: float = rect.size.x - float(line["width"]) + float(line["hangs"])
	var align := str(block.get("align", "l"))
	var x: float = rect.position.x + float(line["lead_in"])
	var share := 0.0
	if align == "c":
		x += slack * 0.5
	elif align == "r":
		x += slack
	elif bool(block.get("justify", false)) and not line["last"] and slack > 0.0 and slack < rect.size.x * 0.15:
		var gaps := tokens.slice(1).filter(func(token: Array) -> bool: return not NEVER_FIRST.contains(str(token[0])[0])).size()
		share = slack / gaps if gaps > 0 else 0.0
	var base := y + lead * 0.5 + (type.get_ascent(points) - type.get_descent(points)) * 0.5
	for index in tokens.size():
		var token: Array = tokens[index]
		if index > 0:
			x += (0.0 if NEVER_FIRST.contains(str(token[0])[0]) else share) + float(token[2])
		var text := str(token[0])
		var spot := Rect2(x, y + (lead - points * 1.16) * 0.5, token[1], points * 1.16)
		var lift := 0.0
		if by_hand:
			lift = sin(x * 0.031 + y) * points * 0.05
		_draws.append({"what": "word", "at": Vector2(x, base + lift), "text": text, "face": type, "size": points, "ink": ink, "pen": by_hand})
		if not still and not NEVER_FIRST.contains(text[0]) and not NEVER_LAST.contains(text[0]) and not text.strip_edges().is_empty():
			words.append({"text": text, "sense": Reader.sense(text, locale), "rect": spot, "number": words.size(), "face": name_of_face, "size": points, "ink": ink})
		x += token[1]


# --- printing -----------------------------------------------------------------------------------------------------------


func _draw_ink(by_hand: bool) -> void:
	var on := _pen if by_hand else _ink
	if not by_hand and float(look.get("through", 0.0)) > 0.0:
		# The other side of the sheet shines through.
		on.draw_set_transform(Vector2(size.x, 9.0), 0.0, Vector2(-1.0, 1.0))
		for item in _draws:
			if item["what"] == "word" and int(item["size"]) < 60:
				on.draw_string(item["face"], item["at"], item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, item["size"], Color(item["ink"], look["through"]))
		on.draw_set_transform(Vector2.ZERO)
	for item in _draws:
		if item["pen"] != by_hand:
			continue
		if item["what"] == "word":
			on.draw_string(item["face"], item["at"], item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, item["size"], item["ink"])
		else:
			_draw_thing(on, item)


func _draw_thing(on: Node2D, item: Dictionary) -> void:
	var rect: Rect2 = item["rect"]
	var ink: Color = item["ink"]
	var block: Dictionary = item["block"]
	var width := float(block.get("width", 2.0))
	match item["what"]:
		"rule":
			var end := rect.position + rect.size
			match str(block.get("style", "")):
				"double":
					on.draw_line(rect.position, end, ink, width * 2.2)
					on.draw_line(rect.position + Vector2(0, 7), end + Vector2(0, 7), ink, width * 0.6)
				"dots":
					on.draw_dashed_line(rect.position, end, ink, width, width * 3.0)
				_:
					on.draw_line(rect.position, end, ink, width)
		"box":
			if block.has("fill"):
				on.draw_rect(rect, Color(str(block["fill"])))
			else:
				on.draw_rect(rect, ink, false, width)
		"lines":
			var y := rect.position.y
			while y <= rect.end.y + 0.5:
				on.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(ink, ink.a * 0.6), width)
				y += float(block.get("every", 44))
		"scratch":
			# Made unreadable with a pen: loop upon loop, there and back.
			for way in 2:
				var loops := rect.size.x / (15.0 - way * 4.0)
				var coil := PackedVector2Array()
				for step in int(loops * 14.0):
					var along := step / (loops * 14.0)
					var turn := along * TAU * loops
					coil.append(rect.position + Vector2((along if way == 0 else 1.0 - along) * rect.size.x + 8.0 * cos(turn), rect.size.y * (0.5 + 0.40 * sin(turn) * (0.72 + 0.28 * sin(along * 31.0 + rect.position.y + way)) + 0.06 * sin(along * 17.0))))
				on.draw_polyline(coil, ink, width * 0.62, true)
		"strike":
			for way in 2:
				var run := PackedVector2Array()
				for step in 60:
					var along := step / 59.0
					run.append(rect.position + Vector2(along * rect.size.x, rect.size.y * (0.42 + 0.20 * way) + 4.0 * sin(along * 19.0 + way * 2.0) + 3.0 * sin(along * 47.0) + (along - 0.5) * 9.0 * (1.0 if way == 0 else -1.0)))
				on.draw_polyline(run, ink, width, true)
		"stamp":
			_draw_stamp(on, rect, ink, block)
		"photo":
			_draw_photo(on, rect, ink, block)
		"blot":
			_draw_blot(on, rect, ink)
		_:
			Pictures.put(on, str(block.get("of", "")), rect, ink, width)


func _draw_stamp(on: Node2D, rect: Rect2, ink: Color, block: Dictionary) -> void:
	var middle := rect.get_center()
	on.draw_set_transform(middle, float(block.get("turn", -0.2)))
	var reach := rect.size.x * 0.5
	on.draw_arc(Vector2.ZERO, reach, 0.0, TAU, 60, ink, 5.0, true)
	on.draw_arc(Vector2.ZERO, reach * 0.84, 0.0, TAU, 60, ink, 1.6, true)
	var type := face("heavy", "zh")
	var text := str(block.get("says", ""))
	var points := int(reach * 0.36)
	var wide := type.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	on.draw_string(type, Vector2(-wide * 0.5, points * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)
	on.draw_set_transform(Vector2.ZERO)


## What stood here has got wet: characters nobody can read any more, their ink drawn down and to the side.
func _draw_blot(on: Node2D, rect: Rect2, ink: Color) -> void:
	var type := face("black", "zh")
	var points := int(rect.size.y * 1.06)
	var foot := rect.position.y + rect.size.y * 0.90
	for letter in 2:
		var x := rect.position.x + letter * rect.size.y * 1.03
		for over: String in ["\u9f8d\u7063\u6a02", "\u6df5\u9f3b\u6a58"][letter]:
			for smear in 9:
				var off := Vector2(smear * 3.4 * (1.0 if letter == 0 else -0.8), smear * smear * 0.62)
				on.draw_string(type, Vector2(x, foot) + off, over, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(ink, 0.24 / (1.0 + smear * 0.42)))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for drop in 60:
		var spot := rect.get_center() + Vector2(dice.randfn(0.0, 0.25) * rect.size.x, dice.randfn(0.05, 0.25) * rect.size.y)
		on.draw_texture_rect(Pictures.dot(), Rect2(spot - Vector2.ONE * 20.0, Vector2(40.0, 40.0) * dice.randf_range(0.5, 1.6)), false, Color(ink, 0.055))


## A press photograph: dots of ink, big where it is dark. It comes from a few hundred grey values in the kit.
func _draw_photo(on: Node2D, rect: Rect2, ink: Color, block: Dictionary) -> void:
	var grey := Pictures.photo(str(block.get("of", "")))
	if grey == null:
		on.draw_rect(rect, Color(ink, 0.8))
		return
	var step := 4.3
	var turned := Vector2(0.7071, 0.7071)
	var rows := int(rect.size.length() / step) + 2
	for row in range(-rows, rows):
		for column in range(-rows, rows):
			var spot := rect.get_center() + Vector2(column * turned.x - row * turned.y, column * turned.y + row * turned.x) * step
			if not rect.has_point(spot):
				continue
			var uv := (spot - rect.position) / rect.size
			var dark := 1.0 - grey.get_pixel(clampi(int(uv.x * grey.get_width()), 0, grey.get_width() - 1), clampi(int(uv.y * grey.get_height()), 0, grey.get_height() - 1)).r
			var reach := sqrt(clampf(dark * 0.97 + 0.02, 0.0, 1.0)) * step * 0.60
			if reach > 0.4:
				on.draw_texture_rect(Pictures.dot(), Rect2(spot - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(ink, ink.a * 0.95))
	on.draw_rect(rect, Color(ink, 0.8), false, 1.5)


## The little drawings of a first reader, a few strokes each, and the photographs of the paper.
class Pictures:
	const KIT := "res://assets/words/photos.res"
	static var _kit: Resource
	static var _dot: Texture2D


	## One round dot of the screen a photograph is printed through.
	static func dot() -> Texture2D:
		if _dot == null:
			var made := Image.create(16, 16, false, Image.FORMAT_RGBA8)
			for y in 16:
				for x in 16:
					made.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(8.0 - Vector2(x - 7.5, y - 7.5).length(), 0.0, 1.0)))
			_dot = ImageTexture.create_from_image(made)
		return _dot


	static func photo(name_of_it: String) -> Image:
		if _kit == null and ResourceLoader.exists(KIT):
			_kit = load(KIT)
		return (_kit.get(&"photos") as Dictionary).get(name_of_it) if _kit != null else null


	static func put(on: Node2D, what: String, rect: Rect2, ink: Color, width: float) -> void:
		var at := func(x: float, y: float) -> Vector2: return rect.position + Vector2(x, y) * rect.size
		var pale := Color(ink, 0.16)
		var line := func(points: Array) -> void:
			var run := PackedVector2Array()
			for point: Vector2 in points:
				run.append(at.call(point.x, point.y))
			on.draw_polyline(run, ink, width, true)
		match what:
			"door", "door_open", "exit":
				on.draw_rect(Rect2(at.call(0.28, 0.08), rect.size * Vector2(0.44, 0.84)), pale if what != "exit" else Color(ink, 0.05))
				line.call([Vector2(0.28, 0.92), Vector2(0.28, 0.08), Vector2(0.72, 0.08), Vector2(0.72, 0.92)])
				line.call([Vector2(0.12, 0.92), Vector2(0.88, 0.92)])
				if what == "door":
					for box: Rect2 in [Rect2(0.34, 0.16, 0.14, 0.28), Rect2(0.52, 0.16, 0.14, 0.28), Rect2(0.34, 0.52, 0.14, 0.30), Rect2(0.52, 0.52, 0.14, 0.30)]:
						line.call([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y), box.position])
					on.draw_circle(at.call(0.675, 0.49), rect.size.x * 0.016, ink)
				elif what == "door_open":
					line.call([Vector2(0.28, 0.08), Vector2(0.46, 0.17), Vector2(0.46, 1.0), Vector2(0.28, 0.92)])
			"lamp":
				line.call([Vector2(0.5, 0.0), Vector2(0.5, 0.26)])
				var shade := PackedVector2Array([at.call(0.40, 0.26), at.call(0.60, 0.26), at.call(0.76, 0.54), at.call(0.24, 0.54)])
				on.draw_colored_polygon(shade, pale)
				line.call([Vector2(0.40, 0.26), Vector2(0.60, 0.26), Vector2(0.76, 0.54), Vector2(0.24, 0.54), Vector2(0.40, 0.26)])
				on.draw_arc(at.call(0.5, 0.55), rect.size.x * 0.085, 0.0, PI, 14, ink, width, true)
				for ray in 5:
					var angle := lerpf(0.55, PI - 0.55, ray / 4.0)
					on.draw_line(at.call(0.5, 0.56) + Vector2(cos(angle), sin(angle)) * rect.size.x * 0.15, at.call(0.5, 0.56) + Vector2(cos(angle), sin(angle)) * rect.size.x * 0.27, ink, width, true)
			"chair":
				line.call([Vector2(0.32, 0.08), Vector2(0.34, 0.92)])
				line.call([Vector2(0.32, 0.08), Vector2(0.62, 0.05), Vector2(0.62, 0.55)])
				for bar in 3:
					line.call([Vector2(0.325, 0.18 + bar * 0.11), Vector2(0.62, 0.15 + bar * 0.11)])
				on.draw_colored_polygon(PackedVector2Array([at.call(0.33, 0.58), at.call(0.62, 0.54), at.call(0.80, 0.63), at.call(0.50, 0.69)]), pale)
				line.call([Vector2(0.33, 0.58), Vector2(0.62, 0.54), Vector2(0.80, 0.63), Vector2(0.50, 0.69), Vector2(0.33, 0.58)])
				line.call([Vector2(0.50, 0.69), Vector2(0.50, 0.97)])
				line.call([Vector2(0.79, 0.63), Vector2(0.79, 0.90)])
				line.call([Vector2(0.62, 0.66), Vector2(0.62, 0.86)])
			"clock":
				on.draw_circle(at.call(0.5, 0.48), rect.size.x * 0.36, pale)
				on.draw_arc(at.call(0.5, 0.48), rect.size.x * 0.36, 0.0, TAU, 48, ink, width * 1.6, true)
				for hour in 12:
					var way := Vector2.from_angle(hour * TAU / 12.0)
					on.draw_line(at.call(0.5, 0.48) + way * rect.size.x * 0.30, at.call(0.5, 0.48) + way * rect.size.x * 0.34, ink, width, true)
				line.call([Vector2(0.5, 0.48), Vector2(0.5, 0.24)])
				line.call([Vector2(0.5, 0.48), Vector2(0.655, 0.56)])
			"stairs":
				var run: Array = [Vector2(0.10, 0.92)]
				for tread in 6:
					run.append(Vector2(0.10 + tread * 0.13, 0.80 - tread * 0.13))
					run.append(Vector2(0.23 + tread * 0.13, 0.80 - tread * 0.13))
				run.append(Vector2(0.88, 0.92))
				run.append(Vector2(0.10, 0.92))
				line.call(run)
			"person":
				on.draw_arc(at.call(0.5, 0.22), rect.size.x * 0.12, 0.0, TAU, 32, ink, width, true)
				line.call([Vector2(0.5, 0.36), Vector2(0.5, 0.68)])
				line.call([Vector2(0.32, 0.50), Vector2(0.5, 0.42), Vector2(0.68, 0.50)])
				line.call([Vector2(0.36, 0.94), Vector2(0.5, 0.68), Vector2(0.64, 0.94)])
