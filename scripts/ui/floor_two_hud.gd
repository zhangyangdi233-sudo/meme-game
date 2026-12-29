class_name FloorTwoHud
extends Control
## What lies over floor two's picture: the X-ray frame's marks and how far the hold has got, the lesson at the first place
## that needs it (`FloorTwoLessonPanel`), the key that is due, the line that is said, the phone in the corner, and how the
## floor was walked once the exit is reached.
## It asks the rules every frame and decides nothing.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Phone = preload("res://scripts/ui/floor_two_phone.gd")
const LessonPanel = preload("res://scripts/ui/floor_two_lesson_panel.gd")
const Keys = preload("res://scripts/ui/floor_two_keys.gd")
const Words = preload("res://scripts/ui/floor_two_words.gd")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")

## Drawn for a screen this high; everything grows with it.
const HEIGHT := 900.0
const FADE_SECONDS := 0.4
## So long the phone takes to be put away, and to be taken out again (seconds).
const PHONE_GOES := 0.5
const FRAME_MARKS := Color(0.839, 0.941, 0.871, 0.75)
const PHONE_WIDE := 236.0
const PHONE_OFF := Vector2(26.0, 28.0)
const HINT_UP := 0.15
const LINE_DOWN := 52.0
const HINT_POINTS := 24
const LINE_POINTS := 26
const KEY_HIGH := 38.0
const GAP := 9.0
const END_AFTER := 5.4
## What is drawn round the frame follows the lens in pieces this long, in pixels.
const BEND_STEP := 24.0

## Where a point of the engine's own picture lies on the screen (both 0 to 1), if a lens stands between them.
var bend := Callable()
## The X-ray's lesson; `takes_keys` and `makes_sounds` are there to be turned off.
var lesson := LessonPanel.new()
## The player's hands are full: the phone is put away until they are free again.
var aside := false

var _rules: Rules
var _phone := Phone.new()
var _hint: StringName = &""
var _hint_shows := 0.0
var _line: StringName = &""
var _line_shows := 0.0
var _end_shows := 0.0
var _away := 0.0


func _init() -> void:
	name = "FloorTwoHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(lesson)
	add_child(_phone)


## One frame. While the lift is still riding (`quiet`) nothing is said.
func show_rules(rules: Rules, delta: float, quiet: bool = false) -> void:
	if _rules != rules:
		_rules = rules
		rules.buzzed.connect(_phone.buzz)
	if not rules.done:
		_end_shows = 0.0
	var hint: StringName = &"" if quiet else rules.hint()
	var line: StringName = &"" if quiet else rules.line()
	_hint_shows = move_toward(_hint_shows, 1.0 if hint == _hint and not hint.is_empty() else 0.0, delta / FADE_SECONDS)
	if hint != _hint and (_hint_shows <= 0.0 or not hint.is_empty()):
		_hint = hint
	_line_shows = move_toward(_line_shows, 1.0 if line == _line and not line.is_empty() else 0.0, delta / FADE_SECONDS)
	if line != _line and _line_shows <= 0.0:
		_line = line
	if rules.done and rules.end_time > END_AFTER:
		_end_shows = move_toward(_end_shows, 1.0, delta / 1.2)
	lesson.show_rules(rules, delta, quiet, bend)
	_phone.show_rules(rules, delta)
	_phone.modulate.a = 1.0 - _end_shows
	var scale_now := size.y / HEIGHT
	_phone.scale = Vector2.ONE * PHONE_WIDE * scale_now / _phone.size.x
	_phone.position = size - _phone.size - PHONE_OFF * scale_now + _phone.offset() * scale_now
	# It is lowered for the lesson: what that is about may lie behind it. And there is no map of a film.
	_away = move_toward(_away, 1.0 if quiet or aside else 0.0, delta / PHONE_GOES)
	var lowered := maxf(lesson.leads(), smoothstep(0.0, 1.0, _away))
	_phone.position.y = lerpf(_phone.position.y, maxf(_phone.position.y, size.y + PHONE_OFF.y * scale_now), lowered)
	queue_redraw()


func _draw() -> void:
	if _rules == null:
		return
	# What is held up has an edge of its own.
	if _rules.holding and _rules.held_up == null:
		_draw_frame()
	if _hint_shows > 0.0 and Words.HINTS.has(_hint):
		_draw_hint(Words.HINTS_BY_HAND.get(_hint, Words.HINTS[_hint]) if _rules.by_hand else Words.HINTS[_hint], _hint_shows)
	var middle := size.x * 0.5
	var grown := size.y / HEIGHT
	if _line_shows > 0.0 and Words.LINES.has(_line):
		_write(Words.said(Words.LINES[_line]), Vector2(middle, LINE_DOWN * grown), roundi(LINE_POINTS * grown), Color(0.96, 0.95, 0.90, _line_shows))
	if _end_shows > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.72 * _end_shows))
		var seconds := int(_rules.time)
		var words := Words.said(Words.ENDED) % [seconds / 60, seconds % 60, roundi(_rules.walked), roundi(_rules.map.share() * 100.0)]
		_write(words, Vector2(middle, size.y * 0.5), roundi(LINE_POINTS * grown), Color(0.96, 0.95, 0.90, _end_shows))


## Four corner marks. How far the hold has got one sees in the floor itself: the frame's paper goes round it there.
func _draw_frame() -> void:
	var box := Rect2(_rules.frame.position * size, _rules.frame.size * size)
	var grown := size.y / 540.0
	var mark := minf(box.size.x, box.size.y) * 0.09
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	for index in 4:
		var corner := corners[index]
		var along := (corners[(index + 1) % 4] - corner).normalized() * mark
		var back := (corners[(index + 3) % 4] - corner).normalized() * mark
		draw_polyline(_on_glass([corner + back, corner, corner + along]), FRAME_MARKS, 2.0 * grown, true)


## A line of the engine's picture as the lens shows it.
func _on_glass(line: PackedVector2Array) -> PackedVector2Array:
	if not bend.is_valid():
		return line
	var bent := PackedVector2Array([Vector2(bend.call(line[0] / size)) * size])
	for index in range(1, line.size()):
		var steps := ceili(line[index].distance_to(line[index - 1]) / BEND_STEP)
		for step in range(1, steps + 1):
			bent.append(Vector2(bend.call(line[index - 1].lerp(line[index], float(step) / steps) / size)) * size)
	return bent


## Keys as caps, then what they do, in one row.
func _draw_hint(row: Array, shows: float) -> void:
	var grown := size.y / HEIGHT
	var font := LocaleFontScript.font(Words.language())
	var points := roundi(HINT_POINTS * grown)
	var high := KEY_HIGH * grown
	var gap := GAP * grown
	var keys: Array = row[0]
	var words := Words.said(row[2])
	var wide := keys.size() * (high + gap) + gap + font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var at := Vector2((size.x - wide) * 0.5, size.y * (1.0 - HINT_UP) - high)
	var pale := Color(0.96, 0.95, 0.90, shows)
	for key: String in keys:
		Keys.draw(self, key, at, high, shows, 1.0 if row[1] else 0.0, 0.0, 0.0, font)
		at.x += high + gap
	var place := at + Vector2(gap, high * 0.5 + points * 0.36)
	draw_string_outline(font, place, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, roundi(7.0 * grown), Color(0.0, 0.0, 0.0, 0.55 * shows))
	draw_string(font, place, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, pale)


## A line round a middle, with a soft dark edge so that it reads on anything.
func _write(words: String, middle: Vector2, points: int, paint: Color) -> void:
	var font := LocaleFontScript.font(Words.language())
	var at := middle - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x * 0.5, 0.0)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, roundi(points * 0.32), Color(0.0, 0.0, 0.0, 0.55 * paint.a))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, paint)
