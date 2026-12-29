extends Node3D
## Opens the elevator alone for a walk round it with the game player's own feel: WASD, Shift to sprint, the mouse
## to look, the same speed, body, eye height and view as `RealitySceneAdapter` and the host give the player. It starts
## on the landing, where the doors open by themselves. F opens or shuts the doors, 4 plays the hidden floor's button
## coming up, R goes back to the start, Escape frees the mouse. Not part of the game: scenes/tools/elevator_viewer.tscn.

const ElevatorCarScript = preload("res://scripts/world/elevator_car.gd")
const PlayerScript = preload("res://scripts/world/reality_scene_adapter.gd")
const WalkSwayScript = preload("res://scripts/world/walk_sway.gd")
const CarpetFootstepsScript = preload("res://scripts/world/carpet_footsteps.gd")

const START := Vector3(-0.15, 0.03, 1.2)
const LOOK_SENSITIVITY := 0.064
const VIEW_FOV := 58.0
const CAMERA_PULL := 7.0
const DOORS_SECONDS := 2.2
const DOORS_OPEN_AFTER := 1.2
const BACKDROP := Color(0.13, 0.135, 0.14)
const HELP := "W A S D 走动　Shift 加速　鼠标 转视角\nF 开 / 关电梯门　4 预览 4 楼按钮显现　R 回到起点　Esc 放开鼠标"
## The landing's walls and the edges of its floor: [min, max] corners.
const LANDING := [
	[Vector3(-1.6, -0.2, -2.2), Vector3(1.6, 0.0, 2.0)],
	[Vector3(-1.6, 0.0, -0.05), Vector3(-0.56, 2.7, 0.0)],
	[Vector3(0.56, 0.0, -0.05), Vector3(1.6, 2.7, 0.0)],
	[Vector3(-1.6, 0.0, 0.0), Vector3(-1.25, 2.7, 2.0)],
	[Vector3(1.25, 0.0, 0.0), Vector3(1.6, 2.7, 2.0)],
	[Vector3(-1.6, 0.0, 1.62), Vector3(1.6, 2.7, 2.0)],
]

var car: ElevatorCar
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var sway := WalkSwayScript.new()

var _turned := Vector2.ZERO
var _doors := 0.0
var _doors_target := 0.0
var _until_open := DOORS_OPEN_AFTER


func _ready() -> void:
	# The car is all thin seams; the game itself draws without this.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKDROP
	# The opening's own grading.
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	car = ElevatorCarScript.new()
	add_child(car)
	car.build(false)
	var landing := StaticBody3D.new()
	for corners: Array in LANDING:
		var shape := BoxShape3D.new()
		shape.size = corners[1] - corners[0]
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = (corners[0] + corners[1]) * 0.5
		landing.add_child(collision)
	add_child(landing)
	player = CharacterBody3D.new()
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	body.shape = capsule
	body.position.y = 0.88
	player.add_child(body)
	add_child(player)
	camera = Camera3D.new()
	camera.fov = VIEW_FOV
	camera.near = 0.02
	add_child(camera)
	camera.make_current()
	_build_help()
	_return_to_start()


func _build_help() -> void:
	var layer := CanvasLayer.new()
	var help := Label.new()
	help.text = HELP
	help.add_theme_font_override("font", LocaleFont.font("zh"))
	help.add_theme_font_size_override("font_size", 18)
	help.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 0.75))
	help.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))
	help.add_theme_constant_override("outline_size", 5)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(help)
	add_child(layer)


func _return_to_start() -> void:
	player.position = START
	player.velocity = Vector3.ZERO
	yaw = -4.0
	pitch = -4.0
	camera.position = _eye()
	camera.rotation_degrees = Vector3(pitch, yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _look_held():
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
		KEY_F:
			toggle_doors()
		KEY_4, KEY_KP_4:
			car.preview_hidden_floor()
		KEY_R:
			_return_to_start()
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func toggle_doors() -> void:
	# Nobody is shut in the doorway.
	if _doors_target > 0.5 and player.position.z < 0.36 and player.position.z > -0.56:
		return
	_until_open = 0.0
	_doors_target = 0.0 if _doors_target > 0.5 else 1.0
	if _doors_target > 0.5:
		car.ding()
	car.sound_doors()


func _process(delta: float) -> void:
	if _until_open > 0.0:
		_until_open -= delta
		if _until_open <= 0.0 and _doors_target < 0.5:
			toggle_doors()
	if _doors != _doors_target:
		_doors = move_toward(_doors, _doors_target, delta / DOORS_SECONDS)
		car.set_doors_open(smoothstep(0.0, 1.0, _doors))
	car.advance(delta, false)
	var eye := _eye()
	var look := Vector2(yaw, pitch)
	var fov := VIEW_FOV
	if _look_held():
		var ride := car.ride()
		var weight := float(ride["weight"])
		var view: Vector3 = ride["view_position"]
		var direction := ((ride["target"] as Vector3) - view).normalized()
		look.x = rad_to_deg(lerp_angle(deg_to_rad(yaw), atan2(-direction.x, -direction.z), weight))
		look.y = lerpf(pitch, rad_to_deg(asin(direction.y)), weight)
		eye = eye.lerp(view, weight)
		fov = lerpf(VIEW_FOV, float(ride["fov"]), weight)
	# The game's camera trails the player's eyes the same way.
	var pull := minf(1.0, delta * CAMERA_PULL)
	camera.position = camera.position.lerp(eye, pull)
	camera.rotation_degrees.x = lerpf(camera.rotation_degrees.x - _turned.x, look.y, pull)
	camera.rotation_degrees.y = rad_to_deg(lerp_angle(camera.rotation.y, deg_to_rad(look.x), pull))
	camera.fov = fov
	var turned := sway.turn()
	camera.rotation_degrees.x += turned.x
	camera.rotation_degrees.z = turned.y
	_turned = turned
	camera.h_offset = sway.offset().x
	camera.v_offset = sway.offset().y


func _physics_process(delta: float) -> void:
	var walk := Vector2.ZERO
	if not _look_held():
		walk.x = float(_held(KEY_D) or _held(KEY_RIGHT)) - float(_held(KEY_A) or _held(KEY_LEFT))
		walk.y = float(_held(KEY_S) or _held(KEY_DOWN)) - float(_held(KEY_W) or _held(KEY_UP))
	var direction := (Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(walk.x, 0.0, walk.y)).normalized()
	var sprint: float = PlayerScript.SPRINT_MULTIPLIER if _held(KEY_SHIFT) else 1.0
	var target: Vector3 = direction * PlayerScript.MOVE_SPEED * sprint
	player.velocity.x = move_toward(player.velocity.x, target.x, PlayerScript.ACCELERATION * sprint * delta)
	player.velocity.z = move_toward(player.velocity.z, target.z, PlayerScript.ACCELERATION * sprint * delta)
	player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y - 18.0 * delta
	player.move_and_slide()
	sway.advance(player.position, player.is_on_floor() and not _look_held(), CarpetFootstepsScript.STRIDE_METERS, delta)


func _held(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)


func _look_held() -> bool:
	return car.ride_playing() and float(car.ride()["weight"]) > 0.0


func _eye() -> Vector3:
	return player.position + Vector3(0.0, PlayerScript.EYE_HEIGHT, 0.0)
