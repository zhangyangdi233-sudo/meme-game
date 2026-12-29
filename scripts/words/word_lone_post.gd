extends Control
## One post in red that stands still on a screen while everything else on it runs by: laid over whatever the screen shows, in the same
## picture. It stays until it is torn out; then there is a hole for a moment, and then the screen is like the others.

const CARD := Vector2(126.0, 158.0)
const RED := Color(0.86, 0.075, 0.050)
const DEEP := Color(0.42, 0.018, 0.014)
const PALE := Color(1.0, 0.80, 0.72)
## How long each line of it is (share of its width): nobody can read it from out here.
const LINES := [0.62, 0.94, 0.88, 0.97, 0.71, 0.90, 0.34]
const HOLE_SECONDS := 0.9
const SLICES := 9

var _age := 0.0
var _gone_for := -1.0


func _init() -> void:
	name = "LonePost"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func tear_out() -> void:
	_gone_for = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _gone_for >= 0.0:
		_gone_for += delta
		if _gone_for > HOLE_SECONDS:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var corner := (size - CARD) * 0.5 + Vector2(0.0, 2.0 * sin(_age * 0.9))
	if _gone_for >= 0.0:
		_draw_hole(corner)
		return
	# Now and then a tape's fault runs through it: its slices do not meet.
	var fault := smoothstep(0.86, 1.0, sin(_age * 1.3) * sin(_age * 3.7 + 1.0)) * 9.0
	for slice in SLICES:
		var top := CARD.y / SLICES * slice
		var aside := fault * sin(slice * 2.3 + floorf(_age * 14.0) * 1.7)
		_draw_slice(corner + Vector2(aside, 0.0), top, CARD.y / SLICES)


func _draw_slice(corner: Vector2, top: float, tall: float) -> void:
	var part := Rect2(corner + Vector2(0.0, top), Vector2(CARD.x, tall + 0.5))
	draw_rect(part, RED)
	draw_rect(Rect2(part.position, Vector2(4.0, part.size.y)), DEEP)
	draw_rect(Rect2(part.position + Vector2(CARD.x - 4.0, 0.0), Vector2(4.0, part.size.y)), DEEP)
	var draws := func(area: Rect2, ink: Color) -> void:
		var cut := Rect2(area.position + corner, area.size).intersection(part)
		if cut.has_area():
			draw_rect(cut, ink)
	draws.call(Rect2(0.0, 0.0, CARD.x, 4.0), DEEP)
	draws.call(Rect2(0.0, CARD.y - 4.0, CARD.x, 4.0), DEEP)
	draws.call(Rect2(12.0, 13.0, 20.0, 20.0), DEEP)
	draws.call(Rect2(39.0, 15.0, 52.0, 6.0), PALE)
	draws.call(Rect2(39.0, 26.0, 30.0, 4.0), Color(PALE, 0.55))
	for index in LINES.size():
		draws.call(Rect2(12.0, 47.0 + index * 13.5, (CARD.x - 24.0) * float(LINES[index]), 6.5), Color(PALE, 0.90))


## Black where it was, and the lines about it are thrown aside until the picture has closed over it.
func _draw_hole(corner: Vector2) -> void:
	var left := 1.0 - _gone_for / HOLE_SECONDS
	var random := RandomNumberGenerator.new()
	random.seed = int(_age * 24.0)
	for row in 40:
		var y := CARD.y / 40.0 * row
		if random.randf() > left * 1.25:
			continue
		var aside := random.randf_range(-22.0, 22.0) * left
		draw_rect(Rect2(corner + Vector2(aside, y), Vector2(CARD.x * random.randf_range(0.82, 1.06), CARD.y / 40.0 + 0.5)), Color(0.004, 0.008, 0.006, minf(1.0, left * 1.8)))
