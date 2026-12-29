extends Node3D
## Floor two with its elevator alone. You come to it in the yellow elevator and are seen by its security camera, as in the game, until you have taken that off
## its wall and walk out into the hotel: the hall round the well, the corridors, the room with the window in the rain. WASD to walk, Shift to run, the mouse to look; hold Space to
## skip the ride, R starts over, V puts the camera's lens away and takes it up again, F fills the screen, Escape frees the mouse.
## Not part of the game: scenes/tools/hotel_viewer.tscn.

const HotelVisitScript = preload("res://scripts/world/hotel_visit.gd")
const CrossingScript = preload("res://scripts/world/elevator_ride_crossing.gd")

## The player's body as the game moves it (reality_scene_adapter.gd). Written down again, because that script brings the whole basement along;
## tests/test_hotel_visit.gd sees to it that they stay the same.
const MOVE_SPEED := 3.3
const SPRINT_MULTIPLIER := 1.85
const ACCELERATION := 14.0
const MIN_PITCH := -68.0
const MAX_PITCH := 72.0
const EYE_HEIGHT := 1.56
const BODY_RADIUS := 0.34
const BODY_HEIGHT := 1.72
const FLOOR_TWO_PITCH := -2.0
const LOOK_SENSITIVITY := 0.064
const HELP := "W A S D 走動　Shift 跑　滑鼠 轉視角\n按住空白鍵 跳過電梯　R 從電梯重來　V 開 / 關鏡頭效果　F 全螢幕　Esc 放開滑鼠"
const HELP_SECONDS := 12.0
const LIGHT_UP_SECONDS := 1.4
## The help lies over the security camera's picture.
const HELP_LAYER := CrossingScript.PICTURE_LAYER + 1
## Below this the player has fallen out of the world.
const LOST := -4.0

var visit: HotelVisit
var crossing: ElevatorRideCrossing
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
## A recorder's hands: called every physics tick, it answers {"walk": Vector2, "sprint": bool, "yaw": float, "pitch": float, "skip": bool}.
var hands := Callable()

var _time := 0.0
var _arrived_at := Vector3.ZERO
var _before_doors := false
var _dark: ColorRect
var _help: Label


func _ready() -> void:
	visit = HotelVisitScript.new()
	visit.keeps_pace = not hands.is_valid()
	visit.stays_read = true
	visit.build()
	player = CharacterBody3D.new()
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	body.shape = capsule
	body.position.y = 0.88
	player.add_child(body)
	player.wall_min_slide_angle = 0.0
	add_child(player)
	camera = Camera3D.new()
	camera.fov = HotelVisitScript.BARE_FOV
	camera.near = HotelVisitScript.SIGHT.x
	camera.far = HotelVisitScript.SIGHT.y
	add_child(camera)
	camera.make_current()
	crossing = CrossingScript.new()
	add_child(crossing)
	if not crossing.build():
		push_error("The ride cannot be taken")
		return
	crossing.crossed.connect(_on_crossed)
	crossing.go_on()
	_stand(crossing.place())
	_build_screen()
	if not hands.is_valid() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = HELP_LAYER
	add_child(layer)
	_dark = ColorRect.new()
	_dark.color = Color.BLACK
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_dark)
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


## The player has walked out of the elevator, and the camera is on its way into their eyes or there.
func arrived() -> bool:
	return visit.is_filmed() and not crossing.riding()


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if arrived():
			var turns := motion.relative * LOOK_SENSITIVITY * crossing.hands()
			yaw = wrapf(yaw - turns.x, -180.0, 180.0)
			pitch = clampf(pitch - turns.y, MIN_PITCH, MAX_PITCH)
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
			if arrived():
				visit.wear_lens(not visit.filming.is_worn())
		KEY_F:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_time += delta
	visit.look(yaw, pitch)
	if not visit.is_filmed():
		camera.position = player.position + Vector3(0.0, EYE_HEIGHT, 0.0)
		camera.rotation_degrees = Vector3(pitch, yaw, 0.0)
	_dark.color.a = 1.0 - smoothstep(0.0, LIGHT_UP_SECONDS, _time)
	_help.modulate.a = 1.0 - smoothstep(HELP_SECONDS - 1.0, HELP_SECONDS, _time)


func _physics_process(delta: float) -> void:
	if not _before_doors and visit.is_built():
		_before_doors = true
		crossing.arrive_at(visit)
	var keys := _keys(delta)
	var walk: Vector2 = keys["walk"]
	crossing.advance(delta, Vector2(walk.x, -walk.y), keys["skip"])
	if crossing.riding():
		_stand(crossing.place())
		return
	var faster: float = SPRINT_MULTIPLIER if keys["sprint"] else 1.0
	var target := crossing.steer((Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(walk.x, 0.0, walk.y)).limit_length(1.0) * MOVE_SPEED * faster)
	player.velocity.x = move_toward(player.velocity.x, target.x, ACCELERATION * faster * delta)
	player.velocity.z = move_toward(player.velocity.z, target.z, ACCELERATION * faster * delta)
	player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y - 18.0 * delta
	player.move_and_slide()
	if player.position.y < LOST:
		player.position = _arrived_at
		player.velocity = Vector3.ZERO
	crossing.track(player.position)
	visit.walked(player.position, player.is_on_floor(), delta)


func _keys(delta: float) -> Dictionary:
	if hands.is_valid():
		var hand: Dictionary = hands.call(delta)
		if arrived():
			yaw = hand["yaw"]
			pitch = hand["pitch"]
		return hand
	return {
		"walk": Vector2(
			float(_down(KEY_D) or _down(KEY_RIGHT)) - float(_down(KEY_A) or _down(KEY_LEFT)),
			float(_down(KEY_S) or _down(KEY_DOWN)) - float(_down(KEY_W) or _down(KEY_UP))),
		"sprint": _down(KEY_SHIFT),
		"skip": _down(KEY_SPACE),
	}


func _on_crossed(place: Transform3D, velocity: Vector3, _wish: Vector2) -> void:
	_stand(place)
	_arrived_at = place.origin
	player.velocity = velocity
	visit.receive(player, camera, crossing.car)


func _stand(place: Transform3D) -> void:
	player.position = place.origin
	yaw = rad_to_deg(place.basis.get_euler().y)
	pitch = FLOOR_TWO_PITCH


func _down(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)
