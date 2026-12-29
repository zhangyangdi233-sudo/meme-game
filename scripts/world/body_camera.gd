class_name BodyCamera
extends Node
## Floor two is filmed by the one who walks through it. This puts a `Camera3D` into that person's hands: its picture goes
## through `MotionBlur` and `BodyLens`, its movement through `BodyShake`. Whoever moves the player says where the body is
## each physics tick (`moved`) and where the player looks each frame (`follow`); neither is ever changed here, so walking,
## aiming and touching things stay exact while the picture shakes.
##
##     var filming := BodyCamera.new()
##     add_child(filming)
##     filming.wear(camera, environment)
##     filming.moved(player.position, player.is_on_floor(), delta)      # _physics_process, after move_and_slide
##     filming.follow(yaw, pitch, delta)                                # _process
##
## A camera somebody else moves is worn with `carries` off and takes `sway` on top of the player's own eye and look
## (`FloorTwoFilm`). The lens bows the picture, so a point on the screen is not where the engine thinks it is: ask
## `on_screen` and `ray`.

## A foot has come down: how hard (1 on average), and how much of a run it is (0 to 1).
signal stepped(weight: float, running: float)
## The player has run into something: 1 is a wall at full speed.
signal struck(strength: float)
## The hands have taken a new hold of the camera: how rough (0 to 1).
signal handled(strength: float)

const Shake = preload("res://scripts/world/body_shake.gd")
const Pace = preload("res://scripts/world/steady_pace.gd")
const Lens = preload("res://scripts/world/body_lens.gd")
const Blur = preload("res://scripts/world/motion_blur.gd")
const Edges = preload("res://scripts/world/smooth_edges.gd")

const EYE_HEIGHT := 1.56
const STRIDE_METERS := 1.95
const RUN_STRIDE_METERS := 1.90
## A body that moves further than this in one tick was put there.
const FARTHEST_STEP := 0.6
## A change of speed within one tick (m/s) that only a wall can cause; one that shakes the camera with full strength; and
## how long the next one is not felt (seconds).
const BLOW_FROM := 1.2
const BLOW_FULL := 6.0
const BLOW_PAUSE := 0.35
## The hands shift on the camera every so often while its owner walks (seconds), and how far that throws the picture.
const HOLD_SECONDS := Vector2(7.0, 15.0)
const HOLD_STRENGTH := Vector2(0.06, 0.20)
## The most lines the scene is drawn with, whatever the screen has: the lens is not sharper than that.
const LINES := 1264.0

var shake := Shake.new()
var lens := Lens.new()
## Metres from the floor to the lens.
var eye_height := EYE_HEIGHT
## Whether the camera is put where the hands hold it; off, whoever moves it asks for `sway`.
var carries := true
## `moved` is told every frame, not every physics tick.
var every_frame := false
## How far the step has gone that somebody else shows of this player (0 to 1), below 0 when nobody does: their feet fall with it.
var seen_step := -1.0

var _camera: Camera3D
var _environment: Environment
var _kept: Kept
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _has_body := false
var _walking := false
var _velocity := Vector2.ZERO
var _since_blow := BLOW_PAUSE
## The speed before a blow whose first tick has just passed.
var _before_blow := Vector2.INF
var _until_hold := HOLD_SECONDS.y
var _yaw := 0.0
var _pitch := 0.0
var _random := RandomNumberGenerator.new()


## How the camera, its viewport and the environment were before.
class Kept extends RefCounted:
	var compositor: Compositor
	var fov: float
	var keep_aspect: Camera3D.KeepAspect
	var offset: Vector2
	var scale := 1.0
	var environment: Environment


func _init() -> void:
	name = "BodyCamera"
	_random.seed = 1010


func _exit_tree() -> void:
	take_off()


## Takes `camera` into the hands. `environment` is the one the scene is drawn with: it must hand its light over as it is.
## `before_lens` are effects that belong to what is filmed: they come after the motion blur and before the lens.
func wear(camera: Camera3D, environment: Environment = null, before_lens: Array[CompositorEffect] = []) -> void:
	take_off()
	_camera = camera
	_environment = environment
	_kept = Kept.new()
	_kept.compositor = camera.compositor
	_kept.fov = camera.fov
	_kept.keep_aspect = camera.keep_aspect
	_kept.offset = Vector2(camera.h_offset, camera.v_offset)
	if environment != null:
		_kept.environment = environment.duplicate() as Environment
		Lens.leave_picture_alone(environment)
	if RenderingServer.get_rendering_device() != null:
		var worn := Compositor.new()
		var blur := Blur.new()
		blur.fine = true
		var effects: Array[CompositorEffect] = [Edges.new(lens), blur]
		effects.append_array(before_lens)
		effects.append(lens)
		worn.compositor_effects = effects
		camera.compositor = worn
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	var view := camera.get_viewport()
	if view != null:
		_kept.scale = view.scaling_3d_scale
		view.size_changed.connect(_fit)
	_fit()
	lens.settle()
	_has_body = false


## Gives the camera, its viewport and the environment back as they were.
func take_off() -> void:
	if _kept == null:
		return
	if is_instance_valid(_camera):
		_camera.compositor = _kept.compositor
		_camera.fov = _kept.fov
		_camera.keep_aspect = _kept.keep_aspect
		_camera.h_offset = _kept.offset.x
		_camera.v_offset = _kept.offset.y
		var view := _camera.get_viewport()
		if view != null:
			view.scaling_3d_scale = _kept.scale
			view.size_changed.disconnect(_fit)
	if _environment != null:
		_environment.tonemap_mode = _kept.environment.tonemap_mode
		_environment.tonemap_exposure = _kept.environment.tonemap_exposure
		_environment.tonemap_white = _kept.environment.tonemap_white
		_environment.glow_enabled = _kept.environment.glow_enabled
		_environment.adjustment_enabled = _kept.environment.adjustment_enabled
	_camera = null
	_environment = null
	_kept = null


func is_worn() -> bool:
	return _kept != null


## The body after one physics tick of `delta` seconds: where its feet are, and whether the player walks on them.
func moved(feet: Vector3, walking: bool, delta: float) -> void:
	if not _has_body or _to.distance_to(feet) > FARTHEST_STEP:
		put(feet)
	_from = _to
	_to = feet
	_walking = walking
	_since_blow += delta
	var speed := Vector2(_to.x - _from.x, _to.z - _from.z) / maxf(delta, 0.0001)
	if _before_blow != Vector2.INF:
		_run_into(speed - _before_blow)
	elif (walking and _since_blow > BLOW_PAUSE and speed.length() < _velocity.length()
			and speed.distance_to(_velocity) > BLOW_FROM):
		_before_blow = _velocity
	_velocity = speed


## Something solid has changed the speed by `change` (m/s): the body needs two ticks to stop, so this is known one tick late.
func _run_into(change: Vector2) -> void:
	var facing := deg_to_rad(_yaw)
	_before_blow = Vector2.INF
	_since_blow = 0.0
	strike(minf(change.length() / BLOW_FULL, 1.0), -change.normalized().dot(Vector2(cos(facing), -sin(facing))))


## The body has been put somewhere else: nothing swings over from where it was.
func put(feet: Vector3) -> void:
	_from = feet
	_to = feet
	_velocity = Vector2.ZERO
	_before_blow = Vector2.INF
	_has_body = true
	shake.reset()


## The body and everything round it have been carried off, as in an elevator.
func carry(by: Transform3D) -> void:
	_from = by * _from
	_to = by * _to
	shake.carry(by)


## The same hands go on with another camera in the middle of a step: all that swings goes on swinging. `by` leads from the
## other's axes into this one's.
func take_over(other: BodyCamera, by: Transform3D) -> void:
	shake = other.shake
	_from = other._from
	_to = other._to
	_velocity = Vector2.ZERO
	_walking = other._walking
	_has_body = other._has_body
	_until_hold = other._until_hold
	carry(by)


## A blow against the camera: `strength` 1 is running into a wall; `aside` -1 from the left to 1 from the right.
func strike(strength: float, aside := 0.0) -> void:
	shake.strike(strength, aside)
	struck.emit(strength)


## One frame of `delta` seconds: the player looks to `yaw` and `pitch` (degrees), and the camera goes along in their hands.
func follow(yaw: float, pitch: float, delta: float) -> void:
	_yaw = yaw
	_pitch = pitch
	var feet := _to if every_frame or Engine.is_in_physics_frame() else _from.lerp(_to, Engine.get_physics_interpolation_fraction())
	var stride := lerpf(STRIDE_METERS, RUN_STRIDE_METERS, shake.running())
	var steps := shake.contacts()
	shake.advance(feet, _walking, stride, delta, seen_step, yaw, pitch)
	if shake.contacts() != steps and shake.gait() > 0.08:
		stepped.emit(shake.step_weight(), shake.running())
	_until_hold -= delta * shake.gait()
	if _until_hold <= 0.0:
		_until_hold = _random.randf_range(HOLD_SECONDS.x, HOLD_SECONDS.y)
		var strength := _random.randf_range(HOLD_STRENGTH.x, HOLD_STRENGTH.y)
		shake.strike(strength, _random.randf_range(-1.0, 1.0))
		handled.emit(strength / HOLD_STRENGTH.y)
	Blur.frame_seconds = delta
	lens.frame_seconds = delta
	if _camera != null and carries:
		_camera.global_transform = Transform3D(_own_look(), feet + Vector3(0.0, eye_height, 0.0)) * sway()


## How far the hands hold the camera from the player's own eye and look, in that look's axes (x right, y up, z back).
func sway() -> Transform3D:
	var look := shake.look()
	var turn := shake.turn()
	var aim := Basis.from_euler(Vector3(deg_to_rad(look.x + turn.x), deg_to_rad(look.y + turn.y), deg_to_rad(turn.z)))
	var back := _own_look().inverse()
	return Transform3D(back * aim, back * Basis(Vector3.UP, deg_to_rad(look.y)) * shake.offset())


func _own_look() -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(_pitch), deg_to_rad(_yaw), 0.0))


## Where a point of the world is in the finished picture: 0 to 1 from its left upper corner, `Vector2.INF` behind the camera.
func on_screen(point: Vector3) -> Vector2:
	if _camera == null or _camera.is_position_behind(point):
		return Vector2.INF
	var size := _camera.get_viewport().get_visible_rect().size
	return Lens.flat_to_picture(_camera.unproject_position(point) / size, size.x / size.y, lens.bow)


## The way (a direction in the world) that a point of the finished picture, 0 to 1 from its left upper corner, looks.
func ray(at: Vector2) -> Vector3:
	var size := _camera.get_viewport().get_visible_rect().size
	return _camera.project_ray_normal(Lens.picture_to_flat(at, size.x / size.y, lens.bow) * size)


## The field of view the flat picture needs, and as many lines as the lens can show.
func _fit() -> void:
	if not is_instance_valid(_camera) or _camera.get_viewport() == null:
		return
	var view := _camera.get_viewport()
	var seen := view.get_visible_rect().size
	_camera.fov = Lens.flat_fov(seen.x / maxf(seen.y, 1.0), lens.focal, lens.bowing)
	view.scaling_3d_scale = clampf(LINES / maxf(Pace.picture_of(view).y, 1.0), 0.5, 1.0)
