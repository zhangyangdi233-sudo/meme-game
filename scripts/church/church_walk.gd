extends Node3D
## Floor three by itself, to walk through: the doors have opened on nothing, a second later the sky snaps on over an island in black water.
## W A S D or the arrows, the mouse looks, R begins anew, Esc lets the mouse go and Esc again ends it.

const Church := preload("res://scripts/church/church_floor.gd")
const Pace := preload("res://scripts/church/church_pace.gd")
const Hands := preload("res://scripts/world/body_camera.gd")
const Lens := preload("res://scripts/world/body_lens.gd")

const DARK_SECONDS := 1.0
## Wading: half as fast as on a floor, and slow to begin and to end.
const PACE := 1.33
const HASTE := 1.9
const WILL := 3.2
const MOUSE := 0.10

var church: Church
var filming: Hands
var pace := Pace.new()
var body := CharacterBody3D.new()
var camera := Camera3D.new()
## For a recorder: where to go (x, z in the player's own axes) and nobody's hand on the mouse.
var led := Vector2.INF
var yaw := 0.0
var pitch := -1.0

var _dark := DARK_SECONDS
var _speed := Vector3.ZERO


func _ready() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	Lens.leave_picture_alone(air)
	world.environment = air
	add_child(world)
	church = Church.new()
	church.load_level()
	add_child(church)
	church.place()
	church.lit = 0.0
	var solid := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.7
	solid.shape = capsule
	solid.position.y = 0.85
	body.add_child(solid)
	body.floor_max_angle = deg_to_rad(50.0)
	body.floor_snap_length = 0.4
	body.collision_layer = 0																# as in the ride: nothing looks for the player here
	add_child(body)
	body.position = Church.DOORS_AT + Vector3(0.0, 0.02, 0.4)
	camera.near = 0.04
	camera.far = 160.0
	add_child(camera)
	camera.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	filming = Hands.new()
	add_child(filming)
	filming.wear(camera, air)
	filming.put(body.position)
	if led == Vector2.INF:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * MOUSE
		pitch = clampf(pitch - event.relative.y * MOUSE, -80.0, 80.0)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				get_tree().quit()
		elif event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	var want := led if led != Vector2.INF else _keys()
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var hurry := led == Vector2.INF and Input.is_physical_key_pressed(KEY_SHIFT)
	var aim := turn * Vector3(want.x, 0.0, want.y).limit_length(1.0) * (HASTE if hurry else PACE)
	_speed = _speed.lerp(aim, 1.0 - exp(-WILL * delta))
	body.velocity = Vector3(_speed.x, body.velocity.y - 9.8 * delta, _speed.z)
	body.move_and_slide()
	filming.moved(body.position, body.is_on_floor(), delta)
	church.walked(body.position, body.is_on_floor(), delta)


func _process(delta: float) -> void:
	if _dark > 0.0:
		_dark -= delta
		if _dark <= 0.0:
			church.let_light_in()
			pace.watch(get_viewport())														# before that everything is only being loaded
			add_child(pace)
	filming.follow(yaw, pitch, delta)


func _keys() -> Vector2:
	var pressed := func(a: Key, b: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	return Vector2(pressed.call(KEY_D, KEY_RIGHT) - pressed.call(KEY_A, KEY_LEFT), pressed.call(KEY_S, KEY_DOWN) - pressed.call(KEY_W, KEY_UP))
