class_name FloorTwoKeys
extends RefCounted
## The keys floor two asks for, drawn as lines so that they are sharp at any size: a cap that sinks when it is pressed,
## the mouse, two hands that make a frame, and the tick once all is done. Whoever draws gives the upper left corner and the
## height.

## Not a letter on a cap but a picture.
const MOUSE := "mouse"
const HANDS := "hands"
const DONE := "done"

const PALE := Color(0.96, 0.95, 0.90)
const DARK := Color(0.055, 0.050, 0.045)
## In heights of the cap.
const LETTER := 0.58
const BESIDE_LETTER := 0.72
const LIP := 0.10
const ROUND := 0.20
const LINE := 0.045
const GLOW := 0.30


static func wide(key: String, high: float, font: Font) -> float:
	match key:
		MOUSE:
			return high * 1.60
		HANDS:
			return high * 1.75
		DONE:
			return high
	return maxf(high, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(high * LETTER)).x + high * BESIDE_LETTER)


## `down` is how far it is pressed, or the tick drawn, 0 to 1; `moves` -1 to 1 is where the mouse or the hands are on their little way, and
## `side` which way they should go: -1 left, 1 right, 0 either.
static func draw(on: CanvasItem, key: String, at: Vector2, high: float, shows: float, down: float, moves: float, side: float, font: Font) -> void:
	match key:
		MOUSE:
			_draw_mouse(on, at, high, shows, moves, side)
		HANDS:
			_draw_hands(on, at, high, shows, down, moves, side)
		DONE:
			_draw_tick(on, at, high, shows, down)
		_:
			_draw_cap(on, key, at, high, shows, down, font)


static func _draw_cap(on: CanvasItem, key: String, at: Vector2, high: float, shows: float, down: float, font: Font) -> void:
	var lip := high * LIP
	var size := Vector2(wide(key, high, font), high - lip)
	var top := Rect2(at + Vector2(0.0, lip * down), size)
	# The key's side shows below its top for as long as it is up.
	on.draw_style_box(_box(high, Color(PALE.darkened(0.55), shows), Color(PALE.darkened(0.55), shows)), Rect2(at + Vector2(0.0, lip), size))
	var face := _box(high, Color(DARK.lerp(PALE, down), shows), Color(PALE, shows))
	face.shadow_color = Color(PALE, 0.28 * down * shows)
	face.shadow_size = roundi(high * GLOW * down)
	on.draw_style_box(face, top)
	var points := roundi(high * LETTER)
	var letter := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var line := top.get_center() + Vector2(-letter * 0.5, points * 0.36)
	on.draw_string(font, line, key, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(PALE.lerp(DARK, down), shows))


static func _box(high: float, inside: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = inside
	box.border_color = border
	box.set_corner_radius_all(roundi(high * ROUND))
	box.set_border_width_all(maxi(1, roundi(high * LINE)))
	box.anti_aliasing_size = 0.8
	return box


## The mouse goes a little to and fro between two arrows, or towards the one that counts.
static func _draw_mouse(on: CanvasItem, at: Vector2, high: float, shows: float, moves: float, way: float) -> void:
	var paint := Color(PALE, shows)
	var line := maxf(1.0, high * LINE)
	var size := Vector2(high * 0.62, high * 0.94)
	var middle := at + Vector2(wide(MOUSE, high, null) * 0.5, high * 0.5)
	var body := Rect2(middle - size * 0.5 + Vector2(moves * high * 0.10, 0.0), size)
	var box := _box(high, Color(DARK, shows), paint)
	box.set_corner_radius_all(roundi(size.x * 0.5))
	on.draw_style_box(box, body)
	var wheel := body.position + Vector2(size.x * 0.5, size.y * 0.22)
	on.draw_line(wheel, wheel + Vector2(0.0, size.y * 0.18), paint, line * 1.4, true)
	for side: float in [-1.0, 1.0]:
		var tip := middle + Vector2(side * high * 0.72, 0.0)
		var arm := Vector2(-side * high * 0.14, high * 0.17)
		var lit := clampf(0.55 + 0.45 * side * moves, 0.3, 1.0) if way == 0.0 else (1.0 if side == way else 0.14)
		on.draw_polyline(PackedVector2Array([tip + arm, tip, tip + arm * Vector2(1.0, -1.0)]), Color(PALE, shows * lit), line * 1.7, true)


static func _draw_tick(on: CanvasItem, at: Vector2, high: float, shows: float, down: float) -> void:
	var line := maxf(1.0, high * LINE)
	var middle := at + Vector2(high, high) * 0.5
	on.draw_circle(middle, high * 0.46, Color(DARK, 0.55 * shows), true, -1.0, true)
	on.draw_arc(middle, high * 0.46, -PI * 0.5, -PI * 0.5 + TAU * clampf(down * 1.6, 0.0, 1.0), 48, Color(PALE, shows), line * 1.3, true)
	var points: Array[Vector2] = [middle + Vector2(-0.20, 0.02) * high, middle + Vector2(-0.05, 0.17) * high, middle + Vector2(0.22, -0.15) * high]
	var drawn := clampf(down * 1.6 - 0.6, 0.0, 1.0)
	if drawn <= 0.0:
		return
	var tick := PackedVector2Array([points[0], points[0].lerp(points[1], minf(1.0, drawn * 3.0))])
	if drawn > 1.0 / 3.0:
		tick.append(points[1].lerp(points[2], (drawn - 1.0 / 3.0) * 1.5))
	on.draw_polyline(tick, Color(PALE, shows), line * 2.4, true)


## Thumb and forefinger of both hands, held against each other so that they leave a frame between them.
static func _draw_hands(on: CanvasItem, at: Vector2, high: float, shows: float, down: float, moves: float, way: float) -> void:
	var paint := Color(PALE, shows)
	var thick := high * 0.14
	var middle := at + Vector2(wide(HANDS, high, null) * 0.5, high * 0.5)
	middle += Vector2(moves * high * 0.12, 0.0) if way != 0.0 else Vector2(0.0, -moves * high * 0.05)
	var half := Vector2(high * 0.52, high * 0.34)
	on.draw_rect(Rect2(middle - half * 0.74, half * 1.48), Color(PALE, shows * lerpf(0.12, 0.5, down)), true)
	for side: float in [-1.0, 1.0]:
		# The hand comes in from one corner; its forefinger goes along the long side of the frame, its thumb up the short one.
		var knuckle := middle + half * Vector2(side, side)
		var hand := PackedVector2Array([
			knuckle + Vector2(-side * half.x * 1.62, 0.0), knuckle, knuckle + Vector2(0.0, -side * half.y * 1.5),
		])
		on.draw_polyline(hand, paint, thick, true)
		on.draw_circle(hand[0], thick * 0.5, paint, true, -1.0, true)
		on.draw_circle(hand[2], thick * 0.5, paint, true, -1.0, true)
		# The other fingers lie folded behind it, and the wrist goes out of the picture.
		var palm := knuckle + Vector2(side, side) * thick * 0.7
		on.draw_circle(palm, thick * 1.2, paint, true, -1.0, true)
		on.draw_circle(palm + Vector2(-side * 0.9, side * 0.25) * thick, thick * 0.85, paint, true, -1.0, true)
		on.draw_line(palm, palm + Vector2(side * 2.2, side * 0.9) * thick, paint, thick * 1.75, true)
