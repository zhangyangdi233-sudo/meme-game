extends Node3D
## Opens the ride to floor two alone, a few steps before the dream's last elevator. The nearer you come, the darker it gets. Walk
## in: you turn round, its doors shut before your eyes, the picture tears, and from there on it is seen as the car's security
## camera sees it, until you have taken that off its wall on floor two and see for yourself again. A plain room
## stands for floor two here; hotel_viewer.tscn has the hotel. WASD, Shift to sprint, the mouse to look; hold Space to skip
## the ride, P holds it, R starts over, V switches the game's camera filter, Escape frees the mouse. Not part of the game:
## scenes/tools/elevator_ride_viewer.tscn.

const DreamEndingScript = preload("res://scripts/world/dream_ending.gd")
const DreamPassageScript = preload("res://scripts/world/dream_passage.gd")
const CrossingScript = preload("res://scripts/world/elevator_ride_crossing.gd")
const StandInScript = preload("res://scripts/world/elevator_ride_stand_in.gd")
const PlayerScript = preload("res://scripts/world/reality_scene_adapter.gd")
const WalkSwayScript = preload("res://scripts/world/walk_sway.gd")
const CarpetFootstepsScript = preload("res://scripts/world/carpet_footsteps.gd")
const FILTER := preload("res://shaders/vhs_screen.gdshader")

const LOOK_SENSITIVITY := 0.064
const CAMERA_PULL := 7.0
const VIEW_SCALE := 0.8
## Where the player sets out, in the dream's great hall with both shows over, and how long after the second.
const SETS_OUT := Vector3(0.25, 0.03, -60.6)
const SHOWS_OVER := 4.0
## How far down they look when they come out of the elevator (degrees).
const OUT_PITCH := -2.0
const HELP := "W A S D 走动　Shift 加速　鼠标 转视角　往前走进电梯\n按住空格 跳过这段　P 暂停　R 从头开始　V 开 / 关镜头滤镜　Esc 放开鼠标"
const HELP_SECONDS := 9.0

var ending: DreamEnding
var crossing: ElevatorRideCrossing
var stand_in: ElevatorRideStandIn
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var sway := WalkSwayScript.new()
## A recorder's hands: called every physics tick, it answers {"walk": Vector2, "sprint": bool, "yaw": float, "pitch": float,
## "skip": bool}; `walk` is x to the right, y back, as the keys have it.
var hands := Callable()

var _turned := Vector3.ZERO
var _time := 0.0
var _arrived := false
var _held := false
var _filter: ColorRect
var _filtered := true
var _help: Label


func _ready() -> void:
	var view := get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	view.scaling_3d_scale = VIEW_SCALE
	view.positional_shadow_atlas_size = 4096
	player = _body()
	add_child(player)
	ending = DreamEndingScript.new()
	add_child(ending)
	ending.build()
	_play_shows()
	player.position = SETS_OUT
	ending.start(player)
	ending.leads_on()
	# The shows' own sounds are over; what they have left behind goes on.
	for cue: String in ["gather", "room_whole", "away", "lamp", "fails", "burst"]:
		ending.sound._at[cue] = -SHOWS_OVER * 2.0
	ending.entered.connect(_on_entered)
	crossing = CrossingScript.new()
	add_child(crossing)
	if not crossing.build():
		push_error("The ride cannot be taken")
	crossing.sealed.connect(_on_sealed)
	crossing.crossed.connect(_on_crossed)
	stand_in = StandInScript.new()
	stand_in.build()
	crossing.arrive_at(stand_in)
	camera = Camera3D.new()
	camera.fov = DreamPassageScript.VIEW_FOV
	camera.near = 0.04
	camera.far = 160.0
	add_child(camera)
	camera.make_current()
	camera.position = _eye()
	_build_screen()


## Both of the dream's shows, over in a moment: the hall stands, the elevator is open and the water runs.
func _play_shows() -> void:
	var passage := ending.passage
	passage.track_player(DreamPassageScript.START)
	for show: Vector2 in [Vector2(DreamPassageScript.LINE_ONE, DreamPassageScript.SHOW_ONE + 1.0), Vector2(DreamPassageScript.LINE_TWO, DreamPassageScript.SHOW_TWO + SHOWS_OVER)]:
		passage.track_player(Vector3(0.0, 0.0, show.x - 0.1))
		for tick in roundi(show.y * 10.0):
			passage.advance(0.1)


func _body() -> CharacterBody3D:
	var walker := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	shape.shape = capsule
	shape.position.y = 0.88
	walker.add_child(shape)
	return walker


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_filter = ColorRect.new()
	_filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = FILTER
	_filter.material = material
	layer.add_child(_filter)
	_help = Label.new()
	_help.text = HELP
	_help.add_theme_font_override("font", LocaleFont.font("zh"))
	_help.add_theme_font_size_override("font_size", 18)
	_help.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 0.75))
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(_help)


func show_help(shown: bool) -> void:
	_help.visible = shown


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not crossing.riding() and not crossing.before_own_eyes() and not _held:
			yaw = wrapf(yaw - motion.relative.x * LOOK_SENSITIVITY, -180.0, 180.0)
			pitch = clampf(pitch - motion.relative.y * LOOK_SENSITIVITY, PlayerScript.MIN_PITCH, PlayerScript.MAX_PITCH)
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode if key.physical_keycode != 0 else key.keycode:
		KEY_R:
			get_tree().reload_current_scene()
		KEY_V:
			_filtered = not _filtered
		KEY_P:
			hold(not _held)
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func hold(held: bool) -> void:
	_held = held
	crossing.set_paused(held)
	if is_instance_valid(ending):
		ending.set_paused(held)


func _process(delta: float) -> void:
	_time += delta
	# As in the game: the filter lies over what the player sees for themselves, and the print stands still under it.
	_filter.visible = _filtered and not crossing.riding()
	crossing.look_through(1.0 if _filtered else 0.0)
	_look(delta)
	_help.modulate.a = 1.0 - smoothstep(HELP_SECONDS - 1.0, HELP_SECONDS, _time)


func _look(delta: float) -> void:
	if crossing.riding():
		# Behind the camera's picture their own eyes go along with them.
		_stand_view(crossing.place())
		return
	var look := Vector2(yaw, pitch)
	var view := {"yaw": yaw, "pitch": pitch, "fov": DreamPassageScript.VIEW_FOV, "shake_turn": Vector3.ZERO, "shake_offset": Vector2.ZERO}
	if not _arrived:
		view = ending.view(look)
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


## The view stands at once where the player does.
func _stand_view(place: Transform3D) -> void:
	yaw = rad_to_deg(place.basis.get_euler().y)
	pitch = OUT_PITCH
	camera.position = place.origin + Vector3(0.0, PlayerScript.EYE_HEIGHT, 0.0)
	camera.rotation_degrees = Vector3(pitch, yaw, 0.0)
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	camera.fov = DreamPassageScript.VIEW_FOV
	_turned = Vector3.ZERO


func _physics_process(delta: float) -> void:
	var keys := _keys(delta)
	if crossing.car != null:
		crossing.advance(delta, Vector2(keys["walk"].x, -keys["walk"].y), keys["skip"])
	if crossing.riding() or _held:
		return
	if crossing.before_own_eyes():
		_shut_before_eyes(delta)
		return
	var faster: float = PlayerScript.SPRINT_MULTIPLIER if keys["sprint"] else 1.0
	var target := (Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(keys["walk"].x, 0.0, keys["walk"].y)).limit_length(1.0) * PlayerScript.MOVE_SPEED * faster
	player.velocity.x = move_toward(player.velocity.x, target.x, PlayerScript.ACCELERATION * faster * delta)
	player.velocity.z = move_toward(player.velocity.z, target.z, PlayerScript.ACCELERATION * faster * delta)
	player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y - 18.0 * delta
	player.move_and_slide()
	sway.advance(player.position, player.is_on_floor(), CarpetFootstepsScript.STRIDE_METERS, delta, -1.0, yaw)
	if _arrived:
		crossing.track(player.position)
	else:
		ending.walked(sway.contacts())


## The player is in the elevator: they turn round and step back, and none of it is theirs to steer.
func _shut_before_eyes(delta: float) -> void:
	var look := crossing.own_look()
	yaw = wrapf(look.x, -180.0, 180.0)
	pitch = look.y
	player.velocity = crossing.steps(player.position)
	player.move_and_slide()
	sway.advance(player.position, player.is_on_floor(), CarpetFootstepsScript.STRIDE_METERS, delta, -1.0, yaw)
	crossing.track(player.position)


func _keys(delta: float) -> Dictionary:
	if hands.is_valid():
		var hand: Dictionary = hands.call(delta)
		if not crossing.riding():
			yaw = hand.get("yaw", yaw)
			pitch = hand.get("pitch", pitch)
		return {"walk": hand.get("walk", Vector2.ZERO), "sprint": hand.get("sprint", false), "skip": hand.get("skip", false)}
	return {
		"walk": Vector2(
			float(_down(KEY_D) or _down(KEY_RIGHT)) - float(_down(KEY_A) or _down(KEY_LEFT)),
			float(_down(KEY_S) or _down(KEY_DOWN)) - float(_down(KEY_W) or _down(KEY_UP))),
		"sprint": _down(KEY_SHIFT),
		"skip": _down(KEY_SPACE),
	}


## The player has just set foot in the elevator.
func _on_entered() -> void:
	crossing.begin(ending.ride_on(), Vector2(yaw, pitch))


## The doors are shut, and the dream before them goes; the car stands in floor two's doorway now, with the player in it.
func _on_sealed() -> void:
	ending.queue_free()
	player.position = crossing.place().origin


func _on_crossed(place: Transform3D, velocity: Vector3, _wish: Vector2) -> void:
	_arrived = true
	player.position = place.origin
	player.velocity = velocity
	sway.reset()
	_stand_view(place)
	get_viewport().scaling_3d_scale = 1.0


func _down(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)


func _eye() -> Vector3:
	return player.position + Vector3(0.0, PlayerScript.EYE_HEIGHT, 0.0)
