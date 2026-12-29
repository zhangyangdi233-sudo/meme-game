extends Control
## The black at the sides of a film's picture, or over and under it, where it is another shape than the screen.
## (No class_name: whoever wants it preloads it.)

## Shapes nearer than this to the screen's own have no bars.
const NEAR_ENOUGH := 0.005

## How wide the picture is for its height; 0 as the screen.
var shape := 0.0:
	set(value):
		if value != shape:
			shape = value
			queue_redraw()


func _init() -> void:
	name = "Bars"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	for bar in bars(size, shape):
		draw_rect(bar, Color.BLACK)


## Where the bars lie on a screen of this size.
static func bars(screen: Vector2, shape_of: float) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var own := screen.x / maxf(screen.y, 1.0)
	if shape_of <= 0.0 or absf(shape_of - own) < NEAR_ENOUGH:
		return found
	if shape_of < own:
		var side := (screen.x - screen.y * shape_of) * 0.5
		found.append(Rect2(-1.0, -1.0, side + 1.0, screen.y + 2.0))
		found.append(Rect2(screen.x - side, -1.0, side + 1.0, screen.y + 2.0))
	else:
		var high := (screen.y - screen.x / shape_of) * 0.5
		found.append(Rect2(-1.0, -1.0, screen.x + 2.0, high + 1.0))
		found.append(Rect2(-1.0, screen.y - high, screen.x + 2.0, high + 1.0))
	return found
