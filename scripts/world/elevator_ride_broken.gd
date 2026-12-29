extends Control
## The page under the stare, when the diary's first day cannot be read any more (planner, 2026-12-27, after two posters of his): the one sentence that was
## true in it is said in every language, opened with the wrong key, printed large and small, over itself and over the edges, with a crossed box wherever
## nobody has the character. What looks like nonsense is what these very lines turn into: "我不是！" as UTF-8 read as GBK, or as GBK read as Big5.
## The type is `source_assets/elevator_ride_v1/broken_type.py`, which prints every character of the strings in here.

const TYPE_PATH := "res://assets/elevator_ride/broken_type.res"
const PRINT := preload("res://shaders/elevator_ride_type.gdshader")
const LINES_HIGH := 1080.0
const BOX := "⊠"

enum {RED, WHITE, DARK, BEHIND}
const INKS: Array[Color] = [Color(0.90, 0.020, 0.035), Color(0.93, 0.92, 0.90), Color(0.40, 0.070, 0.080), Color(0.34, 0.012, 0.022, 0.62)]
## [seconds after the eyes lock, what, its left edge and its middle from the middle of the picture, how high a character is, what is between two of
## them (in characters), ink, worn]. The two large eyes are left alone.
const LINES: Array[Array] = [
	[0.00, "锟斤拷！", -270, -14, 150, 0.00, RED, 0],
	[0.34, "锟斤拷锟斤拷锟", -1010, -452, 214, 0.06, RED, 0],
	[0.50, "Ich bin es nicht", -912, -318, 92, 0.10, WHITE, 0],
	[0.62, "鎴戜笉鏄⊠锛⊠", -300, -334, 124, 0.24, DARK, 0],
	[0.74, "⊠⊠⊠⊠⊠⊠⊠ ⊠⊠⊠⊠", 84, -300, 62, 0.02, WHITE, 0],
	[0.84, "锟斤拷！锟斤拷！", 336, 58, 138, 0.10, RED, 1],
	[0.94, "Non sum", -985, 34, 150, 0.14, WHITE, 1],
	[1.02, "烫烫烫烫烫烫烫烫屯屯屯屯屯屯", -968, 134, 80, 0.03, DARK, 0],
	[1.10, "I am not", -66, 186, 164, 0.16, WHITE, 0],
	[1.18, "瀹冧滑璇存⊠", -352, -138, 82, 0.32, RED, 1],
	[1.26, "Ben de⊠ilim", 516, -462, 108, 0.18, WHITE, 1],
	[1.34, "锟斤拷锟斤拷锟斤拷锟斤拷锟斤拷锟斤拷锟斤拷锟", -975, 436, 58, 0.62, RED, 0],
	[1.40, "扂祥岆ㄐ", 590, 236, 168, 0.12, DARK, 0],
	[1.46, "T⊠i kh⊠ng ph⊠i", -1000, 356, 128, 0.12, WHITE, 0],
	[1.54, "锟斤拷！！", 334, 338, 226, 0.04, RED, 0],
	[1.62, "我不是我不是我不", -318, -224, 50, 0.46, WHITE, 1],
	[1.70, "Nem ⊠n vagyok", -420, 478, 138, 0.16, DARK, 0],
	[1.76, "锘挎垜涓嶆", -1000, -66, 112, 0.20, RED, 1],
	[1.84, "⊠⊠⊠⊠⊠⊠⊠⊠⊠", -1000, 490, 84, 0.02, DARK, 0],
	[2.00, "锟斤拷", -960, 6, 640, 0.00, BEHIND, 1],
]
## Small print beside it, a line every so often: [seconds, left edge, first line, how wide, how high, what]; what stands between * is larger there.
const COLUMN_EVERY := 0.055
const LARGER := 1.85
const COLUMNS: Array[Array] = [
	[0.56, 738, -398, 214, 22, "它们好吵。它们说我是*疯子*、原始人。我不是。它们甚至*没有了解我*。就说我是。我不是！我⊠是！我⊠⊠！瀹冧滑濂藉惖銆⊠它们说我*鐤⊠瀛愩*原始⊠。鎴戜笉鏄⊠*它们*甚至没⊠了解⊠。锟斤拷说我是。我不*锟斤拷*！"],
	[0.80, -944, 196, 280, 21, "它们⊠吵。*它们*说⊠是疯子、原始⊠。我不⊠。坳蠅佽扂岆*瑁赽*﹜它们甚至没有*了解*⊠。就说⊠是。"],
	[1.00, 336, 146, 226, 20, "*原始人*。我不是。瀹冧滑鐢氳嚦*娌℃湁*浜嗚В鎴戙⊠⊠它们好⊠。灏辫⊠存垜*鏄⊠*銆⊠"],
	[1.22, -336, 238, 236, 22, "Je ne le *suis* pas. No lo soy. Nie *jestem*. Det ⊠r jag inte. *Nejsem*. Ik ben het *niet*."],
]
## A hand that cannot stop: characters a second; and the camera's pictures a second, in whose beat all of it trembles: how far, in characters.
const TYPES := 58.0
const BEATS := 12.5
const TREMBLES := 0.020
const TREMBLES_LATE := 0.034
## From here on characters fall out of it for a beat, so many of a hundred.
const FALLS_OUT := 1.3
const FALLEN := 4.5
## The picture behind it goes down so far, that it can be seen at all.
const DIMS := 0.16

var time := -1.0

var _type: Texture2D
var _cells := {}
var _cell := 1.0
var _across := 1
var _em := 1.0
## [when, character, left edge, middle, how high, ink, worn]
var _all: Array[Array] = []


static func files() -> PackedStringArray:
	return PackedStringArray([TYPE_PATH])


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	var print_of_it := ShaderMaterial.new()
	print_of_it.shader = PRINT
	material = print_of_it
	_type = load(TYPE_PATH) as Texture2D
	_cells = _type.get_meta(&"cells")
	_cell = float(_type.get_meta(&"cell"))
	_across = int(_type.get_meta(&"across"))
	_em = float(_type.get_meta(&"em"))
	for line: Array in LINES:
		_set_line(line)
	for column: Array in COLUMNS:
		_set_column(column)
	# What comes later is printed over it, but for the largest, which comes through from behind.
	_all.sort_custom(func(a: Array, b: Array) -> bool: return (a[5] == BEHIND) > (b[5] == BEHIND) or (a[5] == BEHIND) == (b[5] == BEHIND) and a[0] < b[0])


## `seconds` after the eyes locked; before that nothing.
func show_now(seconds: float) -> void:
	time = seconds
	visible = seconds >= 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var unit := size.y / LINES_HIGH
	var middle := size * 0.5
	var late := smoothstep(0.8, 2.6, time)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, DIMS * smoothstep(0.2, 1.6, time)))
	var beat := floori(time * BEATS)
	var trembles := lerpf(TREMBLES, TREMBLES_LATE, late)
	for index in _all.size():
		var one := _all[index]
		if time < float(one[0]):
			continue
		var high: float = one[4]
		var what: String = one[1]
		if time > FALLS_OUT and absf(_dice(index, beat, 71.7)) * 100.0 < FALLEN * late:
			what = BOX
		var at := Vector2(one[2], one[3]) + Vector2(_dice(index, beat, 127.1), _dice(index, beat, 269.5)) * trembles * high
		_put(what, middle + at * unit, high * unit, INKS[one[5]], one[6])


func _put(character: String, at: Vector2, high: float, ink: Color, worn: int) -> void:
	var cell: Array = _cells.get(character, _cells[BOX])
	var number := int(cell[0]) + worn
	var square := high / _em
	draw_texture_rect_region(_type, Rect2(at - Vector2(square * 0.5 - high * 0.5 * float(cell[1]), square * 0.5), Vector2(square, square)),
			Rect2(Vector2(number % _across, number / _across) * _cell, Vector2(_cell, _cell)), ink)


func _set_line(line: Array) -> void:
	var left: float = line[2]
	var characters := String(line[1]).split("")
	for index in characters.size():
		var wide := _wide(characters[index])
		if characters[index] != " ":
			_all.append([float(line[0]) + index / TYPES, characters[index], left, line[3], float(line[4]), line[6], line[7]])
		left += (wide + float(line[5])) * float(line[4])


## Set as somebody would whose words come out larger when they matter: each line of the column as high as the highest in it.
func _set_column(column: Array) -> void:
	var left: float = column[1]
	var foot: float = column[2]
	var wide: float = column[3]
	var small: float = column[4]
	var row: Array[Array] = []
	var x := 0.0
	var rows := 0
	for word in _words(String(column[5])):
		var goes_on := 0.0
		for letter: Array in word:
			goes_on += _wide(letter[0]) * small * float(letter[1]) * 1.06
		if x + goes_on > wide and not row.is_empty():
			foot = _set_row(row, foot, small, float(column[0]) + rows * COLUMN_EVERY)
			row = []
			x = 0.0
			rows += 1
		for letter: Array in word:
			var high := small * float(letter[1])
			if letter[0] != " ":
				row.append([0.0, letter[0], left + x, 0.0, high, WHITE, 0 if letter[1] == 1.0 else 1])
			if letter[0] != " " or not row.is_empty():
				x += _wide(letter[0]) * high * 1.06
	_set_row(row, foot, small, float(column[0]) + rows * COLUMN_EVERY)


func _set_row(row: Array[Array], foot: float, small: float, comes: float) -> float:
	var highest := small
	for one in row:
		highest = maxf(highest, one[4])
	for one in row:
		one[0] = comes
		one[3] = foot + highest * 0.62 + (highest - float(one[4])) * 0.36
		_all.append(one)
	return foot + highest * 1.24


## The text in what cannot be broken over two lines: Latin words with what follows them, everything else by itself. Each is [[character, how large], ...].
static func _words(text: String) -> Array[Array]:
	var words: Array[Array] = []
	var larger := false
	var in_word := false
	for character in text:
		if character == "*":
			larger = not larger
			continue
		var latin := character.unicode_at(0) < 128 or character == BOX
		if not in_word or not latin:
			words.append([])
		words[-1].append([character, LARGER if larger else 1.0])
		in_word = latin and character != " "
	return words


func _wide(character: String) -> float:
	return float((_cells[character] as Array)[1]) if _cells.has(character) else (0.62 if character == " " else 1.0)


static func _dice(which: int, beat: int, salt: float) -> float:
	return fposmod(sin(which * salt + beat * 311.7) * 43758.5453, 1.0) * 2.0 - 1.0
