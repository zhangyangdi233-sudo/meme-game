class_name ElevatorRideKeys
extends CenterContainer
## The keys that move him, at the foot of the security camera's picture, for a player who has not moved him yet: the
## opening's grey, half see-through keycaps on their dark backing (`scenes/ui/movement_hint.tscn`), without its words.

const KEY_PATH := "res://assets/ui/input_prompts/keyboard_%s_outline.svg"
const KEYS: Array[String] = ["w", "a", "s", "d"]
const KEY_SIZE := Vector2(60.0, 60.0)
const APART := 10
const BACKING := Color(0.03, 0.035, 0.04, 0.62)
const GREY := Color(0.8, 0.8, 0.8, 0.0)
const OPACITY := 0.72
const FADE_SECONDS := 0.4
## Their middle is this far above the picture's foot, as a share of its height.
const ABOVE := 0.19


## What `build` loads.
static func files() -> PackedStringArray:
	var paths := PackedStringArray()
	for key in KEYS:
		paths.append(KEY_PATH % key)
	return paths


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_top = 1.0 - ABOVE * 2.0
	anchor_bottom = 1.0
	modulate = GREY
	var backing := StyleBoxFlat.new()
	backing.bg_color = BACKING
	backing.set_corner_radius_all(12)
	backing.set_content_margin_all(12.0)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", backing)
	add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", APART)
	panel.add_child(row)
	for path in files():
		var key := TextureRect.new()
		key.texture = load(path) as Texture2D
		key.custom_minimum_size = KEY_SIZE
		key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		key.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(key)


## Fades them in or out.
func advance(delta: float, shown: bool) -> void:
	modulate.a = move_toward(modulate.a, OPACITY if shown else 0.0, OPACITY * delta / FADE_SECONDS)
	visible = modulate.a > 0.0
