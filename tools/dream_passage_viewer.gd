extends Node3D
## Opens the way out of the last round alone, for a walk through it with the game player's own feel: WASD, Shift to sprint,
## the mouse to look; R starts over, V switches the game's camera filter, Escape frees the mouse. The passage takes the
## reins twice by itself. Inside the elevator everything goes black and the title comes; a click then opens the game's cover. Not part of the game: scenes/tools/dream_passage_viewer.tscn.

const DreamPassageScript = preload("res://scripts/world/dream_passage.gd")
const PlayerScript = preload("res://scripts/world/reality_scene_adapter.gd")
const WalkSwayScript = preload("res://scripts/world/walk_sway.gd")
const CarpetFootstepsScript = preload("res://scripts/world/carpet_footsteps.gd")
const DreamEndingScript = preload("res://scripts/world/dream_ending.gd")
const TitleCardScript = preload("res://scripts/ui/title_card.gd")
const FILTER := preload("res://shaders/vhs_screen.gdshader")
const COVER := "res://scenes/babel_meme_game.tscn"

const LOOK_SENSITIVITY := 0.064
const CAMERA_PULL := 7.0
const VIEW_SCALE := 0.8
const HELP := "W A S D 走动　Shift 加速　鼠标 转视角\nR 从头开始　V 开 / 关镜头滤镜　Esc 放开鼠标"
const HELP_SECONDS := 9.0

var ending: DreamEnding
var passage: DreamPassage
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var sway := WalkSwayScript.new()
## A recorder's hands: called every physics tick, it answers {"walk": Vector2, "sprint": bool, "yaw": float, "pitch": float}.
var hands := Callable()
## Seconds since the player has been in the elevator.
var ended := 0.0
var title: TitleCard

var _turned := Vector3.ZERO
var _time := 0.0
var _over := false
var _filter: ColorRect
var _dark: ColorRect
var _help: Label


func _ready() -> void:
	var view := get_viewport()
	# Smoothing the finished picture costs a tenth of what multisampling all the needles does.
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	# The camera filter softens the picture to a camcorder's anyway.
	view.scaling_3d_scale = VIEW_SCALE
	view.positional_shadow_atlas_size = 4096
	ending = DreamEndingScript.new()
	add_child(ending)
	ending.build()
	ending.entered.connect(func() -> void: _over = true)
	passage = ending.passage
	player = CharacterBody3D.new()
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	body.shape = capsule
	body.position.y = 0.88
	player.add_child(body)
	player.position = ending.start_position()
	add_child(player)
	ending.start(player)
	camera = Camera3D.new()
	camera.fov = DreamPassageScript.VIEW_FOV
	camera.near = 0.04
	camera.far = 160.0
	add_child(camera)
	camera.make_current()
	camera.position = _eye()
	_build_screen()


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_filter = _rect(Color.WHITE)
	var material := ShaderMaterial.new()
	material.shader = FILTER
	_filter.material = material
	layer.add_child(_filter)
	_dark = _rect(Color(0.0, 0.0, 0.0, 0.0))
	layer.add_child(_dark)
	title = TitleCardScript.new()
	title.visible = false
	title.dismissed.connect(func() -> void: get_tree().change_scene_to_file(COVER))
	layer.add_child(title)
	_help = Label.new()
	_help.text = HELP
	_help.add_theme_font_override("font", LocaleFont.font("zh"))
	_help.add_theme_font_size_override("font_size", 18)
	_help.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 0.75))
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(_help)


func _rect(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func show_help(shown: bool) -> void:
	_help.visible = shown


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - motion.relative.x * LOOK_SENSITIVITY, -180.0, 180.0)
		pitch = clampf(pitch - motion.relative.y * LOOK_SENSITIVITY, PlayerScript.MIN_PITCH, PlayerScript.MAX_PITCH)
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and not _over:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode if key.physical_keycode != 0 else key.keycode:
		KEY_R:
			get_tree().reload_current_scene()
		KEY_V:
			_filter.visible = not _filter.visible
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_time += delta
	if _over:
		ended += delta
	if is_instance_valid(ending):
		_look(delta)
	_dark.color.a = smoothstep(0.0, DreamEndingScript.DARK_SECONDS, ended)
	title.visible = ended > DreamEndingScript.TITLE_AFTER
	if title.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if not hands.is_valid() else Input.mouse_mode
		title.advance(delta)
	_help.modulate.a = 1.0 - smoothstep(HELP_SECONDS - 1.0, HELP_SECONDS, _time)


func _look(delta: float) -> void:
	var look := ending.own_look(Vector2(yaw, pitch), delta)
	yaw = look.x
	pitch = look.y
	var view := ending.view(look)
	var pull := minf(1.0, delta * CAMERA_PULL)
	camera.position = camera.position.lerp(_eye(), pull)
	camera.rotation_degrees.x = lerpf(camera.rotation_degrees.x - _turned.x, view["pitch"], pull)
	camera.rotation_degrees.y = rad_to_deg(lerp_angle(camera.rotation.y - deg_to_rad(_turned.y), deg_to_rad(view["yaw"]), pull))
	var step := sway.turn()
	var offset := sway.offset() + (view["shake_offset"] as Vector2)
	_turned = Vector3(step.x, sway.swing(), step.y) + (view["shake_turn"] as Vector3)
	camera.rotation_degrees.x += _turned.x
	camera.rotation_degrees.y += _turned.y
	camera.rotation_degrees.z = _turned.z
	camera.h_offset = offset.x
	camera.v_offset = offset.y
	camera.fov = view["fov"]


func _physics_process(delta: float) -> void:
	if not is_instance_valid(ending):
		return
	var walk := Vector2.ZERO
	var sprint := false
	if hands.is_valid():
		var hand: Dictionary = hands.call(delta)
		walk = hand["walk"]
		sprint = hand["sprint"]
		if float(passage.staging()["weight"]) <= 0.0 and not _over:
			yaw = hand["yaw"]
			pitch = hand["pitch"]
	else:
		walk.x = float(_held(KEY_D) or _held(KEY_RIGHT)) - float(_held(KEY_A) or _held(KEY_LEFT))
		walk.y = float(_held(KEY_S) or _held(KEY_DOWN)) - float(_held(KEY_W) or _held(KEY_UP))
		sprint = _held(KEY_SHIFT)
	var faster: float = PlayerScript.SPRINT_MULTIPLIER if sprint else 1.0
	var target := ending.steer((Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(walk.x, 0.0, walk.y)).limit_length(1.0) * PlayerScript.MOVE_SPEED * faster)
	player.velocity.x = move_toward(player.velocity.x, target.x, PlayerScript.ACCELERATION * faster * delta)
	player.velocity.z = move_toward(player.velocity.z, target.z, PlayerScript.ACCELERATION * faster * delta)
	player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y - 18.0 * delta
	player.move_and_slide()
	sway.advance(player.position, player.is_on_floor(), CarpetFootstepsScript.STRIDE_METERS, delta, -1.0, yaw)
	ending.walked(sway.contacts())


func _held(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)


func _eye() -> Vector3:
	return player.position + Vector3(0.0, PlayerScript.EYE_HEIGHT, 0.0)
