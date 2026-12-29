extends Control
## What the narrator says, at the foot of the picture in his own letters: word by word, so that each can be looked at,
## pulled at and be gone. A word that was taken leaves its place empty.

const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const BlipsScript = preload("res://scripts/audio/narration_blips.gd")
const Reader = preload("res://scripts/words/word_reader.gd")

## The last letter stands there.
signal said()

const FONT_SIZE := 46
const INK := Color(0.945, 0.935, 0.895)
const RIM := Color(0.012, 0.012, 0.014, 0.92)
const RIM_WIDTH := 9
const WIDEST := 1180.0
const FOOT := 132.0
## The line comes up by this much while a hand is at it.
const LIFT := 128.0
const LINE_HEIGHT := 66.0
## Seconds a letter takes to be there; with the voice it goes at the voice's pace.
const LETTER_SECONDS := {"zh": 0.115, "ja": 0.095, "en": 0.042}
const FADE_SECONDS := 0.45
## Said for itself, in a show, a line takes its time: how long he stays at each dot, and after a comma or a stop.
const DOT_SECONDS := 0.44
const STOP_SECONDS := 0.42

## Each word: text, sense, at (its middle, while nothing moves it), size, first (letters before it), taken, push
## (moved aside by this much), tremble, ember (0..1: burnt away).
var words: Array[Dictionary] = []
var locale := "zh"
## How the narrator himself stands (`word_world.gd`, "you"): his letters show it.
var manner := {}
var blips: Node
## Whether somebody is at the line with their hand.
var held_up := false
## The picture may end above the screen's lower edge, or be narrower than the screen: how much higher the line stands then, and how
## long it may be.
var rise := 0.0
var widest := WIDEST

var _typed := 0.0
var _letters := 0
var _shown := 0.0
var _leaving := false
var _said := false
var _age := 0.0
var _raised := 0.0
## Seconds each letter takes, where that is not the same for all; and what is still to be spoken aloud: [from which letter, what].
var _paces := PackedFloat32Array()
var _aloud: Array[Array] = []


func _init() -> void:
	name = "NarratorLine"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ready() -> void:
	blips = BlipsScript.new()
	add_child(blips)


## Begins a line. `gone` are the numbers of the words that were taken from it before. `slowly`: he says it for himself, and stops at his dots.
func say(tokens: PackedStringArray, in_locale: String, gone: Array = [], slowly := false) -> void:
	locale = in_locale
	words.clear()
	for token in tokens:
		words.append({"text": token, "sense": Reader.sense(token, locale), "taken": false, "push": Vector2.ZERO, "tremble": 0.0, "ember": 0.0, "turn": 0.0})
	for index: Variant in gone:
		if int(index) < words.size():
			words[int(index)]["taken"] = true
	_lay_out()
	_typed = 0.0
	_said = false
	_leaving = false
	_age = 0.0
	_paces.clear()
	_aloud.clear()
	if slowly:
		_take_time()
	elif not is_silent():
		blips.speak(spoken_text())
	queue_redraw()


## Every dot is a while, and the voice is only heard between them.
func _take_time() -> void:
	var plain: float = LETTER_SECONDS.get(Reader._language(locale), 0.1)
	var part := ""
	var from := 0
	for word in words:
		for letter: String in (word["text"] as String):
			var waits := letter in "…‥."
			_paces.append(DOT_SECONDS if waits else (STOP_SECONDS if letter in "，。？！、,?!" else plain))
			if waits or letter in "，。？！、,?!":
				if not part.strip_edges().is_empty():
					_aloud.append([from, part])
				part = ""
				from = _paces.size()
			else:
				part += letter
		if locale == "en":
			part += " "
	if not part.strip_edges().is_empty():
		_aloud.append([from, part])


func is_silent() -> bool:
	return int(manner.get(&"sound", 0)) < 0


func is_up() -> bool:
	return not words.is_empty() and not _leaving


func has_been_said() -> bool:
	return _said


func finish_typing() -> void:
	_typed = _letters


## The words still there, put together.
func spoken_text() -> String:
	var out := ""
	for word in words:
		if not word["taken"]:
			out += word["text"] + (" " if locale == "en" else "")
	return out


func left() -> Array:
	return words.filter(func(word: Dictionary) -> bool: return not word["taken"]).map(func(word: Dictionary) -> String: return word["text"])


## The words left over come together over the holes: it is a new sentence.
func close_gaps() -> void:
	var before := {}
	for index in words.size():
		before[index] = words[index]["at"]
	var kept: Array[Dictionary] = []
	var from: Array[Vector2] = []
	for index in words.size():
		if not words[index]["taken"]:
			kept.append(words[index])
			from.append(before[index])
	if kept.is_empty():
		return
	words = kept
	_lay_out()
	for index in words.size():
		words[index]["push"] = from[index] - (words[index]["at"] as Vector2)
	_typed = _letters


func leave() -> void:
	_aloud.clear()
	_leaving = true
	blips.stop()


## The same at once: nothing is left on the screen.
func clear() -> void:
	_aloud.clear()
	words.clear()
	_shown = 0.0
	blips.stop()
	queue_redraw()


## Whether a word can be taken: it means something and is still there.
func can_take(index: int) -> bool:
	return index >= 0 and index < words.size() and not words[index]["taken"] and not (words[index]["sense"] as Dictionary).is_empty() \
			and words[index]["sense"]["id"] not in ["stop"] and float(words[index]["first"]) < _typed


## The nearest word that can be taken, or -1.
func nearest(point: Vector2, reach := INF) -> int:
	var best := -1
	var best_distance := reach
	for index in words.size():
		if not can_take(index):
			continue
		var rect := rect_of(index)
		var distance := point.distance_to(point.clamp(rect.position, rect.end))
		if distance < best_distance:
			best = index
			best_distance = distance
	return best


func rect_of(index: int) -> Rect2:
	var word := words[index]
	var at := _placed(word["at"])
	var size: Vector2 = word["size"] * _scale_of_manner()
	return Rect2(at - size * 0.5, size)


func font() -> Font:
	return LocaleFontScript.font(locale)


func font_size() -> int:
	return roundi(FONT_SIZE * _scale_of_manner())


func take(index: int) -> void:
	words[index]["taken"] = true
	queue_redraw()


## The words on both sides give way while one is pulled.
func tug(index: int, pull: Vector2) -> void:
	for other in words.size():
		if other == index:
			continue
		var apart: float = absf(words[other]["at"].x - words[index]["at"].x) + 2.0 * absf(words[other]["at"].y - words[index]["at"].y)
		words[other]["push"] = pull * 0.24 * exp(-apart / 190.0)
		words[other]["turn"] = clampf(pull.x * 0.0009 + pull.y * 0.0012 * signf(words[index]["at"].x - words[other]["at"].x), -0.2, 0.2) * exp(-apart / 170.0)


func advance(delta: float) -> void:
	if words.is_empty():
		return
	_age += delta
	_raised = lerpf(_raised, 1.0 if held_up else 0.0, 1.0 - exp(-delta * 7.0))
	_shown = move_toward(_shown, 0.0 if _leaving else 1.0, delta / FADE_SECONDS * (1.0 if _leaving else 3.0))
	if _leaving and _shown <= 0.0:
		clear()
		return
	if _typed < _letters:
		var pace: float = LETTER_SECONDS.get(Reader._language(locale), 0.1)
		if not _paces.is_empty():
			pace = _paces[mini(int(_typed), _paces.size() - 1)]
		_typed += delta / pace
		while not _aloud.is_empty() and _typed >= float(_aloud[0][0]):
			var part: Array = _aloud.pop_front()
			if not is_silent():
				blips.speak(part[1])
	elif not _said:
		_said = true
		said.emit()
	for word in words:
		word["push"] = (word["push"] as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-delta * 9.0))
		word["turn"] = lerpf(word["turn"], 0.0, 1.0 - exp(-delta * 9.0))
		word["tremble"] = move_toward(word["tremble"], 0.0, delta * 4.0)
	queue_redraw()


func _lay_out() -> void:
	var face := font()
	var gap := FONT_SIZE * 0.27 if Reader._language(locale) == "en" else FONT_SIZE * 0.045
	var rows: Array[Array] = [[]]
	var width := 0.0
	_letters = 0
	for index in words.size():
		var word := words[index]
		var text: String = word["text"]
		var size := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		word["size"] = Vector2(size.x, FONT_SIZE * 1.12)
		word["first"] = _letters
		_letters += text.length()
		var closes: bool = not (word["sense"] as Dictionary).is_empty() and word["sense"]["id"] == "stop"
		var lead := 0.0 if (rows[-1] as Array).is_empty() or closes else gap
		if width + lead + size.x > widest and not closes:
			rows.append([])
			width = 0.0
			lead = 0.0
		word["x"] = width + lead
		width += lead + size.x
		(rows[-1] as Array).append(index)
	var bounds := _canvas_size()
	for row in rows.size():
		var last := words[rows[row][-1]]
		var row_width: float = float(last["x"]) + (last["size"] as Vector2).x
		var y := bounds.y - FOOT - (rows.size() - 1 - row) * LINE_HEIGHT
		for index: int in rows[row]:
			var word := words[index]
			word["at"] = Vector2(bounds.x * 0.5 - row_width * 0.5 + float(word["x"]) + (word["size"] as Vector2).x * 0.5, y)


func _canvas_size() -> Vector2:
	return size if size.x > 1.0 else Vector2(1600.0, 900.0)


func _scale_of_manner() -> float:
	return {-2: 0.38, -1: 0.62, 0: 1.0, 1: 1.45, 2: 1.9}.get(int(manner.get(&"size", 0)), 1.0)


## Where a point of the line is once the narrator's manner has moved the line.
func _placed(point: Vector2) -> Vector2:
	var bounds := _canvas_size()
	var middle := Vector2(bounds.x * 0.5, bounds.y - FOOT)
	var from := (point - middle) * _scale_of_manner()
	if int(manner.get(&"turned", 0)) != 0:
		from = -from
	if int(manner.get(&"right", 0)) < 0:
		from = from.rotated(-0.07)
	var lift := -rise - LIFT * _raised
	if int(manner.get(&"up", 0)) > 0:
		lift += -250.0 - 9.0 * sin(_age * 1.2)
	elif int(manner.get(&"up", 0)) < 0:
		lift += 62.0
	return middle + from + Vector2(0.0, lift)


func _ink() -> Color:
	var paint: String = manner.get(&"colour", "")
	return {"red": Color(0.86, 0.07, 0.05), "black": Color(0.05, 0.05, 0.05), "green": Color(0.35, 0.85, 0.42), "blue": Color(0.42, 0.62, 1.0),
			"yellow": Color(0.98, 0.83, 0.30)}.get(paint, INK)


func _draw() -> void:
	if words.is_empty() or int(manner.get(&"there", 1)) < 0 and _said:
		return
	var face := font()
	var scaled := _scale_of_manner()
	var ink := _ink()
	var rim := RIM if manner.get(&"colour", "") != "black" else Color(0.8, 0.8, 0.8, 0.75)
	var rise := face.get_ascent(FONT_SIZE) * 0.5 - face.get_descent(FONT_SIZE) * 0.5
	var flip := PI if int(manner.get(&"turned", 0)) != 0 else (-0.07 if int(manner.get(&"right", 0)) < 0 else 0.0)
	for index in words.size():
		var word := words[index]
		var shown := clampi(floori(_typed) - int(word["first"]), 0, (word["text"] as String).length())
		if shown <= 0:
			continue
		var at := _placed(word["at"]) + (word["push"] as Vector2)
		var alpha := _shown
		if word["taken"]:
			_draw_hole(word, at, alpha * 0.5, scaled)
			continue
		if float(word["ember"]) >= 1.0:
			continue
		var tremble: float = word["tremble"]
		if tremble > 0.0:
			at += Vector2(sin(_age * 71.0 + index), cos(_age * 83.0 + index * 2.0)) * 2.6 * tremble
		draw_set_transform(at, flip + float(word["turn"]) + 0.02 * tremble * sin(_age * 47.0), Vector2.ONE * scaled)
		var text := (word["text"] as String).substr(0, shown)
		var corner := Vector2(-(word["size"] as Vector2).x * 0.5, rise)
		draw_string_outline(face, corner + Vector2(0.0, 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, RIM_WIDTH + 7, Color(0.0, 0.0, 0.0, 0.26 * alpha))
		draw_string_outline(face, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, RIM_WIDTH, Color(rim, rim.a * alpha))
		draw_string(face, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(ink, alpha))
	draw_set_transform(Vector2.ZERO)


## What stays where a word was: a few specks of it.
func _draw_hole(word: Dictionary, at: Vector2, alpha: float, scaled: float) -> void:
	var size: Vector2 = word["size"] * scaled
	var random := RandomNumberGenerator.new()
	random.seed = hash(word["text"]) + int(word["first"]) * 77
	for speck in 5 + int(size.x / 26.0):
		var side := -1.0 if speck % 2 == 0 else 1.0
		var from := at + Vector2(side * size.x * random.randf_range(0.36, 0.52), random.randf_range(-0.34, 0.34) * size.y)
		draw_rect(Rect2(from, Vector2(random.randf_range(1.2, 4.2), random.randf_range(1.0, 2.6)) * scaled), Color(INK, alpha * random.randf_range(0.25, 0.8)))
