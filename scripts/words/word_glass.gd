extends Control
## What lies on the picture besides the line and the hand: the key beside the thing that can be asked about, one short
## hint while something is new, the little book that takes a word in, the jump of the picture when a sentence comes true.

const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")

const INK := Color(0.945, 0.935, 0.895)
const RIM := Color(0.012, 0.012, 0.014, 0.85)
const KEY_SIZE := 24
const HINT_SIZE := 27
## The dot on a thing that can be asked about, and how far beside it the key stands.
const DOT := 4.6
const BESIDE_DOT := 34.0
const HINT_AT := Vector2(800.0, 138.0)
## Beside a page that is held up, not over it.
const HINT_BESIDE := Vector2(1420.0, 84.0)
## The jump: how dark the picture is at each moment (seconds, darkness).
const FLICKER := [Vector2(0.0, 0.0), Vector2(0.03, 0.96), Vector2(0.085, 0.92), Vector2(0.10, 0.10), Vector2(0.16, 0.0), Vector2(0.19, 0.78), Vector2(0.225, 0.70), Vector2(0.25, 0.0)]

var locale := "zh"
## 0..1: the picture is dark at its edges (somebody is listening at a door).
var closing_in := 0.0
## Something is held up in the middle of the picture; and how dark its foot is, for his line to be read there (0..1).
var beside := false
var foot := 0.0
## How much lower the hints stand: a film's picture may begin below the screen's upper edge.
var lower := 0.0

var _font: Font
var _prompt_at := Vector2.INF
var _prompt: Array = []
var _prompt_shown := 0.0
## By the thing's id: {"at", "goal": how clearly it is to be seen (0..1; over 1 it calls), "shown"}.
var _dots := {}
var _age := 0.0
var _hint: Array = []
var _hint_next: Array = []
var _hint_shown := 0.0
var _hint_age := 0.0
var _flicker := INF
var _book_age := INF
var _count := 0
var _edges: ColorRect


func _init() -> void:
	name = "WordGlass"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ready() -> void:
	_edges = ColorRect.new()
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.show_behind_parent = true
	_edges.visible = false
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/words_edges.gdshader")
	_edges.material = shade
	add_child(_edges)


## The key by a thing, at `point` of the canvas; `Vector2.INF` takes it away.
func prompt(point: Vector2, words: Array) -> void:
	if words.is_empty() or point == Vector2.INF:
		_prompt = []
		return
	_prompt = words
	_prompt_at = point if _prompt_at == Vector2.INF or _prompt_shown <= 0.01 else _prompt_at.lerp(point, 0.35)


## A small dot on each thing that is near enough to be asked about: by its id [where on the canvas, how clearly (0..1; more: it calls)].
func mark(things: Dictionary) -> void:
	for id: Variant in _dots:
		if not things.has(id):
			_dots[id]["goal"] = 0.0
	for id: Variant in things:
		var row: Array = things[id]
		if not _dots.has(id):
			_dots[id] = {"at": row[0], "goal": 0.0, "shown": 0.0}
		_dots[id]["at"] = row[0]
		_dots[id]["goal"] = row[1]


## [key, what it does]; empty takes it away.
func hint(words: Array) -> void:
	_hint_next = words


func hide_hints() -> void:
	_hint_next = []
	_prompt = []
	mark({})


func flicker() -> void:
	_flicker = 0.0


func flash_book(count: int) -> void:
	_book_age = 0.0
	_count = count


func clear() -> void:
	hide_hints()
	_hint = []
	_hint_shown = 0.0
	_prompt_shown = 0.0
	_dots.clear()
	_flicker = INF
	_book_age = INF
	closing_in = 0.0
	foot = 0.0
	beside = false
	queue_redraw()


func advance(delta: float) -> void:
	_age += delta
	for id: Variant in _dots.keys():
		var dot: Dictionary = _dots[id]
		dot["shown"] = move_toward(dot["shown"], dot["goal"], delta * 3.5)
		if float(dot["shown"]) <= 0.0 and float(dot["goal"]) <= 0.0:
			_dots.erase(id)
	_prompt_shown = move_toward(_prompt_shown, 0.0 if _prompt.is_empty() else 1.0, delta * 6.0)
	if _hint != _hint_next:
		_hint_shown = move_toward(_hint_shown, 0.0, delta * 5.0)
		if _hint_shown <= 0.0:
			_hint = _hint_next
			_hint_age = 0.0
	else:
		_hint_age += delta
		_hint_shown = move_toward(_hint_shown, 0.0 if _hint.is_empty() else 1.0, delta * 3.0)
	_flicker += delta
	_book_age += delta
	_edges.visible = closing_in > 0.004
	if _edges.visible:
		(_edges.material as ShaderMaterial).set_shader_parameter(&"closing", closing_in)
	queue_redraw()


func _draw() -> void:
	_font = LocaleFontScript.font(locale)
	if _flicker < 0.3:
		draw_rect(Rect2(Vector2(-50.0, -50.0), Vector2(3000.0, 2000.0)), Color(0.0, 0.0, 0.0, _darkness(_flicker)))
	if foot > 0.0:
		var dark := Color(0.01, 0.01, 0.012, 0.80 * foot)
		draw_polygon(PackedVector2Array([Vector2(0.0, 650.0), Vector2(1600.0, 650.0), Vector2(1600.0, 800.0), Vector2(0.0, 800.0)]), PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark]))
		draw_rect(Rect2(0.0, 800.0, 1600.0, 100.0), dark)
	for id: Variant in _dots:
		_draw_dot(_dots[id]["at"], _dots[id]["shown"])
	if _prompt_shown > 0.0 and _prompt_at != Vector2.INF:
		var words := _prompt if not _prompt.is_empty() else ["F", ""]
		var beside_it := BESIDE_DOT if str(words[1] if words.size() > 1 else "").is_empty() else 0.0
		_draw_key((_prompt_at + (Vector2(beside_it, 0.0) if beside_it > 0.0 else Vector2(0.0, 36.0))).clamp(Vector2(60.0, 60.0), Vector2(1540.0, 700.0)), words, KEY_SIZE, _prompt_shown)
	if _hint_shown > 0.0 and not _hint.is_empty():
		if beside:
			_draw_shade(HINT_BESIDE, 0.72 * _hint_shown)
		_draw_key(HINT_BESIDE if beside else HINT_AT + Vector2(0.0, lower), _hint, HINT_SIZE, _hint_shown * (0.86 + 0.14 * sin(_hint_age * 2.2)))
	if _book_age < 1.6:
		_draw_book(minf(1.0, minf(_book_age / 0.12, (1.6 - _book_age) / 0.4)))


## Small, with a dark rim, so that it is seen on a white wall too. One that calls is larger, and a ring goes out from it now and then.
func _draw_dot(at: Vector2, shown: float) -> void:
	if shown <= 0.0 or not Rect2(20.0, 20.0, 1560.0, 860.0).has_point(at):
		return
	var calls := maxf(0.0, shown - 1.0)
	var here := minf(1.0, shown)
	var round_it := DOT * (0.7 + 0.3 * here) * (1.0 + 0.35 * calls + 0.12 * calls * sin(_age * 3.4))
	draw_circle(at, round_it + 2.2, Color(RIM, 0.50 * here), true, -1.0, true)
	draw_circle(at, round_it, Color(INK, (0.72 + 0.28 * calls) * here), true, -1.0, true)
	if calls > 0.0:
		var ring := fposmod(_age * 0.55, 1.0)
		draw_arc(at, round_it + 26.0 * ring, 0.0, TAU, 40, Color(INK, 0.55 * calls * (1.0 - ring)), 1.8, true)


static func _darkness(age: float) -> float:
	for index in range(1, FLICKER.size()):
		var after: Vector2 = FLICKER[index]
		if age < after.x:
			var before: Vector2 = FLICKER[index - 1]
			return lerpf(before.y, after.y, (age - before.x) / (after.x - before.x))
	return 0.0


## Something dark and soft behind it, where the picture is bright.
func _draw_shade(at: Vector2, amount: float) -> void:
	const ROUND := 28
	var half := Vector2(290.0, 84.0)
	var ring := PackedVector2Array()
	for index in ROUND:
		var angle := TAU * index / ROUND
		ring.append(at + Vector2(cos(angle), sin(angle)) * half)
	for index in ROUND:
		draw_polygon(PackedVector2Array([at, ring[index], ring[(index + 1) % ROUND]]), PackedColorArray([Color(0.0, 0.0, 0.0, amount), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0)]))


## A key cap and the few words behind it, centred on `at`.
func _draw_key(at: Vector2, words: Array, letters: int, shown: float) -> void:
	var key := str(words[0])
	var meaning := str(words[1]) if words.size() > 1 else ""
	var key_width := maxf(_font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + letters * 0.75, letters * 1.5)
	var meaning_width := _font.get_string_size(meaning, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x if not meaning.is_empty() else 0.0
	var gap := letters * 0.5 if not meaning.is_empty() else 0.0
	var left := at.x - (key_width + gap + meaning_width) * 0.5
	var cap := Rect2(left, at.y - letters * 0.75, key_width, letters * 1.5)
	var base := at.y + _font.get_ascent(letters) * 0.5 - _font.get_descent(letters) * 0.5
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.03, 0.035, 0.62 * shown)
	box.border_color = Color(INK, 0.80 * shown)
	box.set_border_width_all(2)
	box.set_corner_radius_all(roundi(letters * 0.26))
	box.anti_aliasing = true
	draw_style_box(box, cap)
	var key_at := Vector2(left + (key_width - _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x) * 0.5, base)
	draw_string(_font, key_at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(INK, shown))
	if not meaning.is_empty():
		var meaning_at := Vector2(left + key_width + gap, base)
		draw_string_outline(_font, meaning_at, meaning, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 7, Color(RIM, RIM.a * shown))
		draw_string(_font, meaning_at, meaning, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(INK, shown))


## A word went into the notebook: the corner of it, and how many are inside.
func _draw_book(shown: float) -> void:
	var at := Vector2(1512.0, 838.0 + 14.0 * (1.0 - shown))
	var bump := 1.0 + 0.10 * exp(-_book_age * 9.0) * cos(_book_age * 26.0)
	draw_set_transform(at, -0.10, Vector2.ONE * bump)
	draw_rect(Rect2(-23.0, -29.0, 50.0, 62.0), Color(0.0, 0.0, 0.0, 0.35 * shown))
	draw_rect(Rect2(-26.0, -32.0, 50.0, 62.0), Color(0.17, 0.115, 0.075, shown))
	draw_rect(Rect2(-20.0, -29.0, 42.0, 56.0), Color(0.80, 0.745, 0.61, shown))
	draw_rect(Rect2(-26.0, -32.0, 9.0, 62.0), Color(0.12, 0.08, 0.055, shown))
	var number := str(_count)
	var width := _font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(_font, Vector2(2.0 - width * 0.5, 9.0), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.16, 0.12, 0.09, shown))
	draw_set_transform(Vector2.ZERO)
