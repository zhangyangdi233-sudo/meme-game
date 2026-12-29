extends Node3D
## Opens floor two alone, to be walked from the lobby on: WASD and the mouse, Shift to run, X held for the X-ray, F for
## the ringing phone. For trying things out: 1 to 9 and 0 begin before each of its places with everything before it done,
## R begins again in the lobby, H shows these keys (they show by themselves until its door opens, and at the end), Escape
## frees the mouse. `-- --plain` shows the floor without the camera that films it.
## Not part of the game: scenes/tools/floor_two_viewer.tscn.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Hud = preload("res://scripts/ui/floor_two_hud.gd")
const MazeSounds = preload("res://scripts/world/floor_two/floor_two_maze_sounds.gd")
const PlainSounds = preload("res://scripts/world/floor_two/floor_two_whitebox_sounds.gd")
const Film = preload("res://scripts/world/floor_two/floor_two_film.gd")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")

## The game's own feel of the mouse, in degrees to the pixel.
const LOOK_SENSITIVITY := 0.064
const LONGEST_FRAME := 0.05
const NUMBERS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BRACKETLEFT]
## The end has been read by now.
const HELP_AFTER_END := 7.5
const HELP := "1 歪走廊　2 窄走廊　3 拉长的房间　4 会不见的路　5 上下颠倒　6 迷宫中段　7 挡路的墙　8 沉下去的门\n9 变大的房间　0 两道墙　- 全是门　= 会转的走廊　[ 出口\nR 从头开始　H 收起这几行　Esc 放开鼠标"

var floor_two := Floor.new()
var hud := Hud.new()
var _sounds: MazeSounds
var film := Film.new()
var _help := Label.new()


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	# The camera is in the tree before the lens is put on it.
	add_child(floor_two)
	add_child(film)
	var plain := "--plain" in OS.get_cmdline_user_args()
	if plain:
		floor_two.build()
	else:
		film.build(floor_two)
		hud.bend = film.on_glass
	floor_two.camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(_help)
	_help.text = HELP
	_help.add_theme_font_override("font", LocaleFontScript.font("zh"))
	_help.add_theme_font_size_override("font_size", 17)
	_help.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90, 0.85))
	_help.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
	_help.add_theme_constant_override("outline_size", 6)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	floor_two.rules.sounded.connect(_on_sounded)
	floor_two.rules.reached_exit.connect(_on_reached_exit)
	if plain:
		var plain_sounds := PlainSounds.new()
		add_child(plain_sounds)
		plain_sounds.listen(floor_two)
	else:
		_sounds = MazeSounds.new()
		add_child(_sounds)
		_sounds.listen(floor_two, &"Master")
	floor_two.begin()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	var wish := Vector2(
		_pressed(KEY_D, KEY_RIGHT) - _pressed(KEY_A, KEY_LEFT), _pressed(KEY_W, KEY_UP) - _pressed(KEY_S, KEY_DOWN)
	)
	floor_two.advance(minf(delta, LONGEST_FRAME), wish, Input.is_physical_key_pressed(KEY_SHIFT))
	hud.show_rules(floor_two.rules, delta)
	if _sounds != null:
		_sounds.hear(delta)


func _on_sounded(what: StringName, _how: float) -> void:
	if what == &"lobby_opens":
		_help.hide()


func _on_reached_exit() -> void:
	await get_tree().create_timer(HELP_AFTER_END).timeout
	_help.visible = _help.visible or floor_two.rules.done


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and floor_two.rules != null:
		floor_two.hold_xray(false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			floor_two.look_by(-deg_to_rad(motion.relative.x * LOOK_SENSITIVITY), -deg_to_rad(motion.relative.y * LOOK_SENSITIVITY))
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	press(key.physical_keycode if key.physical_keycode != 0 else key.keycode, key.pressed)


func press(key: Key, down: bool) -> void:
	if key == KEY_X:
		floor_two.hold_xray(down)
	if not down:
		return
	if key in NUMBERS:
		floor_two.begin(Rules.STARTS.keys()[NUMBERS.find(key)])
		_help.hide()
	match key:
		KEY_F:
			floor_two.use()
		KEY_R:
			floor_two.begin()
			_help.hide()
		KEY_H:
			_help.visible = not _help.visible
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _pressed(key: Key, other: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(key) or Input.is_physical_key_pressed(other) else 0.0
