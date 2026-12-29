class_name TitleCard
extends Control
## The end of the demo: on black, the three stacked floors, the game's name and a small "-DEMO-". The name comes out of
## its own slipped double exposures, which drift apart and back and never quite settle. Once it stands, a click, a key or
## a pad button asks to go on (`dismissed`). Whoever owns it drives it with `advance` and, in a capture, reads `shown`.

signal dismissed

const NAME_FONT := preload("res://assets/fonts/ScanlineWide.ttf")
const THIN_FONT := preload("res://assets/fonts/RobotoCondensed-VariableFont_wght.ttf")
const NAME := "APHASiA"
const UNDER := "-DEMO-"
const INK := Color(0.94, 0.94, 0.918)
## Everything is laid out for a picture this high, the name's middle at MIDDLE of it.
const HEIGHT := 900.0
const MIDDLE := 0.54
const NAME_SIZE := 92.0
const NAME_TRACK := 14.0
const UNDER_SIZE := 25.0
const UNDER_TRACK := 9.0
## The floors' outline, one of them, in the main menu picture's own pixels, and how far apart they lie.
const FLOOR_TOP := [Vector2(600.0, 376.0), Vector2(738.0, 335.0), Vector2(867.0, 367.0), Vector2(709.0, 419.0)]
const FLOOR_FOOT := [Vector2(600.0, 408.0), Vector2(709.0, 455.0), Vector2(866.0, 404.0)]
const FLOOR_STEPS := [210.0, 110.0, 0.0]
const FLOORS_MIDDLE := Vector2(733.0, 500.0)
const FLOORS_SCALE := 0.30
const FLOORS_ABOVE := 125.0

## In seconds: the dark before anything, then the floors drawn one by one from the lowest, the name, the small line.
const DARK := 0.9
const FLOOR_EVERY := 0.35
const FLOOR_FADE := 0.8
const NAME_AT := 1.9
const NAME_FADE := 1.6
const UNDER_AT := 4.2
const UNDER_FADE := 1.2
const READY_AT := 3.6

var shown := 0.0

var _thin := FontVariation.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Nothing under the title hears the click that sends it away.
	mouse_filter = Control.MOUSE_FILTER_STOP
	_thin.base_font = THIN_FONT
	_thin.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 300}


func advance(delta: float) -> void:
	shown += delta
	queue_redraw()


func ready_for_click() -> bool:
	return shown >= READY_AT


func _gui_input(event: InputEvent) -> void:
	_go_on(event)


func _unhandled_input(event: InputEvent) -> void:
	_go_on(event)


func _go_on(event: InputEvent) -> void:
	if not is_visible_in_tree() or not ready_for_click() or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		dismissed.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var unit := size.y / HEIGHT
	var middle := Vector2(size.x * 0.5, size.y * MIDDLE)
	for k in FLOOR_STEPS.size():
		var come := smoothstep(DARK + k * FLOOR_EVERY, DARK + k * FLOOR_EVERY + FLOOR_FADE, shown)
		_draw_floor(middle - Vector2(0.0, FLOORS_ABOVE * unit), FLOOR_STEPS[k] + (1.0 - come) * 26.0, unit, come)
	_draw_name(middle, unit)
	var under := smoothstep(UNDER_AT, UNDER_AT + UNDER_FADE, shown)
	_draw_line(_thin, UNDER, middle + Vector2(0.0, 83.0 * unit), UNDER_SIZE * unit, UNDER_TRACK * unit, Color(INK, 0.62 * under), func(_i: int) -> float: return 0.0)


func _draw_floor(at: Vector2, lower: float, unit: float, come: float) -> void:
	if come <= 0.0:
		return
	var place := func(p: Vector2) -> Vector2: return at + (p + Vector2(0.0, lower) - FLOORS_MIDDLE) * FLOORS_SCALE * unit
	var top := PackedVector2Array(FLOOR_TOP.map(place))
	var foot := PackedVector2Array(FLOOR_FOOT.map(place))
	draw_colored_polygon(PackedVector2Array([top[0], top[1], top[2], foot[2], foot[1], foot[0]]), Color(0.0, 0.0, 0.0, come))
	var ink := Color(INK, 0.85 * come)
	var wide := maxf(1.0, 1.4 * unit)
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0], foot[0], foot[1], foot[2], top[2]]), ink, wide, true)
	draw_line(top[3], foot[1], ink, wide, true)


func _draw_name(middle: Vector2, unit: float) -> void:
	var come := smoothstep(NAME_AT, NAME_AT + NAME_FADE, shown)
	if come <= 0.0:
		return
	# Far apart at first, then close together, breathing; now and then a tape's slip.
	var apart := lerpf(86.0, 13.0, 1.0 - pow(1.0 - clampf((shown - NAME_AT) / 2.6, 0.0, 1.0), 3.0)) + 3.0 * sin(shown * 0.9)
	var slip := floori(shown * 12.0)
	if shown > NAME_AT + 3.0 and hash(slip / 3) % 17 == 0:
		apart += 16.0 * float(hash(slip) % 5) / 4.0
	for side: float in [-1.0, 1.0]:
		for soft in 7:
			var strength := 0.085 * come * (1.0 - absf(soft - 3.0) / 4.5)
			_draw_line(NAME_FONT, NAME, middle, NAME_SIZE * unit, NAME_TRACK * unit, Color(INK, strength), func(i: int) -> float:
				var own := 0.45 + 1.1 * float(hash(i * 7 + int(side) * 3 + 50) % 100) / 100.0
				return (side * apart * own * (1.0 + 0.25 * sin(shown * (0.5 + own * 0.4) + i)) + (soft - 3.0) * 2.4) * unit)
	_draw_line(NAME_FONT, NAME, middle, NAME_SIZE * unit, NAME_TRACK * unit, Color(INK, 0.96 * smoothstep(NAME_AT + 0.5, NAME_AT + NAME_FADE + 0.6, shown)), func(_i: int) -> float: return 0.0)


## One line of letters, `track` apart, its capitals' middle at `middle`; `off` moves each letter aside.
func _draw_line(font: Font, text: String, middle: Vector2, letters: float, track: float, color: Color, off: Callable) -> void:
	var points := maxi(1, roundi(letters))
	var widths: Array[float] = []
	var long := -track
	for letter in text:
		widths.append(font.get_char_size(letter.unicode_at(0), points).x)
		long += widths[-1] + track
	var at := Vector2(middle.x - long * 0.5, middle.y + letters * 0.35)
	for i in text.length():
		draw_char(font, at + Vector2(off.call(i), 0.0), text[i], points, color)
		at.x += widths[i] + track
