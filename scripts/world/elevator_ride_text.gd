class_name ElevatorRideText
extends Control
## Draws what is written in the ride's blacks (`ElevatorRidePage`) and what is told over its pictures (`ElevatorRideDiary`): small, in the middle, in
## the game's own type. A character made of halves of two others is drawn as that. Where the first day breaks off the page of `ElevatorRideBroken` stands.

const Page := preload("res://scripts/world/elevator_ride_page.gd")
const Diary := preload("res://scripts/world/elevator_ride_diary.gd")
const Broken := preload("res://scripts/world/elevator_ride_broken.gd")
const FONT_PATH := "res://assets/fonts/NotoSansSC-Medium.otf"
## Sizes are for a picture this many lines high.
const LINES_HIGH := 1080.0
const SMALL := 36.0
const RED_SMALL := 64.0
## From line to line, in characters.
const APART := 2.05
const RED_APART := 1.5
const WHITE := Color(0.90, 0.90, 0.88)
const RED := Color(0.88, 0.018, 0.030)
## What is dark round a character, so that it can be read on any picture: how wide, in characters, and how dark.
const RIM := 0.22
const RIM_DARK := 0.62
const RED_RIM_DARK := 0.5
const HINT := "点击，继续"
const HINT_SIZE := 22.0
## The player is told how to go on after this long, at the foot of the picture.
const HINT_AFTER := 2.6
const HINT_AT := 0.88
## The caret goes on and off (seconds for both), and a character is gone for a moment before it is another.
const BLINKS := 1.06
const CHANGES := 0.08
## The camera takes this many pictures a second, and so often what trembles stands elsewhere; how far, in characters.
const BEATS := 12.5
const TREMBLES := 0.022
const RED_TREMBLES := 0.030
const FADES := 0.22
## Where the halves of two characters meet.
const LEFT_HALF := 0.43
const UPPER_HALF := 0.50

var page: Page
var day := &""
var said_for := 0.0
## The page waits for the player and says so.
var asks_to_turn := false

var _font: Font
var _unit := 1.0
var _broken: Broken


## What `build` loads.
static func files() -> PackedStringArray:
	return PackedStringArray([FONT_PATH]) + Broken.files()


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = load(FONT_PATH) as Font
	_broken = Broken.new()
	_broken.name = "Broken"
	add_child(_broken)
	_broken.build()
	visible = false


## Shows the page `now` or what is said on `on` after `seconds`; without either, nothing.
func show_now(now: Page, on: StringName, seconds: float) -> void:
	page = now
	day = on
	said_for = seconds
	visible = page != null or not Diary.at(day, said_for).is_empty()
	_broken.show_now(said_for if page == null and day == Diary.BROKEN else -1.0)
	if visible:
		queue_redraw()


func _draw() -> void:
	_unit = size.y / LINES_HIGH
	if roundi(HINT_SIZE * _unit) < 1:
		return
	if page != null:
		_draw_page()
	else:
		_draw_said()


func _draw_page() -> void:
	var high := roundi(SMALL * _unit)
	var top := size.y * 0.5 - (page.whole.size() - 1) * 0.5 * APART * high
	var trembles := TREMBLES * high * clampf(page.changed.size() * 0.06, 0.0, 1.0)
	for index in page.lines.size():
		var left := roundf((size.x - _width(page.whole[index], high)) * 0.5)
		var foot := top + index * APART * high
		for cell in page.lines[index].size():
			var character := page.lines[index][cell]
			var since := page.time - float(page.changed.get([index, cell], -1.0))
			if since > CHANGES:
				_put(character, Vector2(left, foot) + _off(index * 40 + cell, page.time) * trembles, high, WHITE)
			left += _wide(page.whole[index][cell], high)
		if index != page.row:
			continue
		for letter in page.letters:
			_put(letter, Vector2(left, foot), high, Color(WHITE, 0.72))
			var wide := _wide(letter, high)
			draw_rect(Rect2(left, foot + high * 0.50, wide, maxf(1.0, 2.0 * _unit)), Color(WHITE, 0.55))
			left += wide
		if not page.complete or page.waits() and fmod(page.time, BLINKS) < BLINKS * 0.5:
			draw_rect(Rect2(left + high * 0.10, foot - high * 0.46, maxf(1.0, 2.2 * _unit), high * 0.94), WHITE)
	if page.waits() and asks_to_turn:
		var shown := smoothstep(HINT_AFTER, HINT_AFTER + 0.8, page.since_complete)
		_put_line(HINT, size.y * HINT_AT, roundi(HINT_SIZE * _unit), Color(WHITE, 0.42 * shown), 0.0, 0)


func _draw_said() -> void:
	var found := Diary.at(day, said_for)
	if found.is_empty() or day == Diary.BROKEN:
		return
	var lines := String(found[0]).split("\n")
	var red := day != Diary.SECOND
	var high := roundi((RED_SMALL if red else SMALL) * _unit)
	var apart := (RED_APART if red else APART) * high
	var there := 1.0 if red else minf(smoothstep(0.0, FADES, found[1]), smoothstep(0.0, FADES, Diary.left(day, said_for)))
	var trembles := RED_TREMBLES * high if red else 0.0
	for index in lines.size():
		var foot := size.y * 0.5 + (index - (lines.size() - 1) * 0.5) * apart
		_put_line(lines[index], foot, high, Color(0.0, 0.0, 0.0, (RED_RIM_DARK if red else RIM_DARK) * there), trembles, index * 40, roundi(high * RIM))
		if red:
			# What runs out of it, behind it.
			_put_line(lines[index], foot + high * 0.035, high, Color(RED, 0.30), trembles * 1.8, 700 + index * 40)
		_put_line(lines[index], foot, high, Color(RED if red else WHITE, there), trembles, index * 40)


## A line in the middle of the picture, `middle` high; with a `rim` only what is round its characters.
func _put_line(text: String, middle: float, high: int, color: Color, trembles: float, seed_from: int, rim := 0) -> void:
	var cells := text.split("")
	var left := roundf((size.x - _width(cells, high)) * 0.5)
	for index in cells.size():
		_put(cells[index], Vector2(left, middle) + _off(seed_from + index, said_for) * trembles, high, color, rim)
		left += _wide(cells[index], high)


## One character, its left edge and its middle at `at`.
func _put(character: String, at: Vector2, high: int, color: Color, rim := 0) -> void:
	if character.is_empty() or color.a <= 0.0:
		return
	var base := at + Vector2(0.0, high * 0.36)
	if character.length() == 3:
		var upright := character[1] == "/"
		_put_part(character[0], base, high, color, 0.0, LEFT_HALF if upright else UPPER_HALF, upright)
		_put_part(character[2], base, high, color, LEFT_HALF if upright else UPPER_HALF, 1.0, upright)
	elif rim > 0:
		draw_char_outline(_font, base, character, high, rim, color)
	else:
		draw_char(_font, base, character, high, color)


## What of a character lies between two shares of its square, across it or, not `upright`, down it.
func _put_part(character: String, base: Vector2, high: int, color: Color, from: float, to: float, upright: bool) -> void:
	var writer := TextServerManager.get_primary_interface()
	var font := _font.get_rids()[0]
	# As large as it is on the screen, like all other type.
	var finer := maxf(get_viewport().get_oversampling(), 1.0)
	var large := Vector2i(roundi(high * finer), 0)
	var glyph := writer.font_get_glyph_index(font, large.x, character.unicode_at(0), 0)
	writer.font_render_glyph(font, large, glyph)
	var texture := writer.font_get_glyph_texture_rid(font, large, glyph)
	if not texture.is_valid():
		return
	var on_it := writer.font_get_glyph_uv_rect(font, large, glyph)
	var place := Rect2(writer.font_get_glyph_offset(font, large, glyph), writer.font_get_glyph_size(font, large, glyph))
	var square := Rect2(0.0, -0.88 * large.x, large.x, large.x)
	var kept := square
	if upright:
		kept = Rect2(square.position.x + from * large.x, square.position.y - large.x, (to - from) * large.x, large.x * 3.0)
	else:
		kept = Rect2(square.position.x - large.x, square.position.y + from * large.x, large.x * 3.0, (to - from) * large.x)
	var seen := place.intersection(kept)
	if not seen.has_area():
		return
	var part := Rect2(on_it.position + (seen.position - place.position) / place.size * on_it.size, seen.size / place.size * on_it.size)
	RenderingServer.canvas_item_add_texture_rect_region(get_canvas_item(), Rect2(base + seen.position / finer, seen.size / finer), texture, part, color)


func _width(cells: PackedStringArray, high: int) -> float:
	var wide := 0.0
	for cell in cells:
		wide += _wide(cell, high)
	return wide


func _wide(character: String, high: int) -> float:
	return _font.get_char_size(character.unicode_at(0), high).x if character.length() == 1 else float(high)


## Where a trembling character stands now: each on its own, in the camera's beat, -1 to 1 each way.
static func _off(which: int, time: float) -> Vector2:
	var beat := floori(time * BEATS)
	return Vector2(fposmod(sin(which * 127.1 + beat * 311.7) * 43758.5453, 1.0), fposmod(sin(which * 269.5 + beat * 183.3) * 43758.5453, 1.0)) * 2.0 - Vector2.ONE
