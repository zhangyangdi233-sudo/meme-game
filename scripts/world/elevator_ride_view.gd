class_name ElevatorRideView
extends Node
## Shows an `ElevatorRide` as the car's security camera takes it: him, the hand on the lens, the eyes on the walls, and the
## camera's own poor picture of them. `build` makes all of it, `enter` puts it into a car; `screen` is the picture, 4:3 on
## black, for whoever owns this to lay over the game's view. The world outside the doors is the one the car stands in.
## Once the camera is off its wall (`carry`) the picture is taken from wherever the hand holds it by then, and clears up.
## A picture is made in three steps, each drawn only when the ride takes one, or in every frame while it is carried:
##   `_raw`: the car's light, uncurved, with the hand marked in its red (`shaders/elevator_ride.gdshaderinc`).
##   `_eyes`: nothing but the eyes. Everything that stands before them is black in it.
##   `_print`: one tall canvas. `elevator_ride_develop.gdshader` lays the picture in it and, below, what is seen blurred; a
##   copy of it with all its smaller sizes is what `elevator_ride_camera.gdshader` makes the final picture of.

const RideScript := preload("res://scripts/world/elevator_ride.gd")
const EyesScript := preload("res://scripts/world/elevator_ride_eyes.gd")
const BODY_PATH := "res://assets/elevator_ride/elevator_ride_body.glb"
const BODY_SKINS := {"face": "res://assets/elevator_ride/body_face.png", "": "res://assets/elevator_ride/body_atlas.png"}
const HAND_PATH := "res://assets/elevator_ride/elevator_ride_hand.glb"
const PALM_PATH := "res://assets/elevator_ride/palm.png"
const GLYPHS_PATH := "res://assets/elevator_ride/eye_glyphs.png"
const FILM_PATH := "res://assets/elevator_ride/print_film.png"
const FILM_SOFT_PATH := "res://assets/elevator_ride/print_soft.png"
const BODY_SHADER := preload("res://shaders/elevator_ride_body.gdshader")
const HAND_SHADER := preload("res://shaders/elevator_ride_hand.gdshader")
const EYE_SHADER := preload("res://shaders/elevator_ride_eye.gdshader")
const DEVELOP_SHADER := preload("res://shaders/elevator_ride_develop.gdshader")
const CAMERA_SHADER := preload("res://shaders/elevator_ride_camera.gdshader")
const TakingScript := preload("res://scripts/world/elevator_ride_taking.gd")
const SCREEN_SHADER := preload("res://shaders/elevator_ride_screen.gdshader")

## What only the security camera sees, the car with it, and what only its picture of the eyes has (EYES_LAYER in the
## shaders).
const RIDE_LAYER := ElevatorCar.OWN_LAYER
const EYES_LAYER := 1 << 24
const EVERYTHING_ELSE := (1 << 20) - 1

## The picture's lines: as many as it is shown with, between these. The eyes are taken with more.
const LINES_MIN := 540
const LINES_MAX := 1200
const EYES_FINER := 1.34
const EYES_LINES_MAX := 1600
## So long into the first black the hand and the eyes are drawn for the first time (seconds).
const REHEARSES_AFTER := 0.4
## Between the picture and what lies below it in the canvas, in lines of 900.
const GAP := 192

## The parts of his arm that the hand on the lens stands for.
const REACHING_ARM := ["sleeve_R", "cuff_R", "button_cuff_R", "hand_R"]
## The hand's sleeve is his own, taken off where the hand model ends (metres from its wrist).
const SLEEVE_AT := Vector3(0.0, -0.047, -0.0165)
## How little light reaches the sleeve's far end.
const DEEP_IN_SLEEVE := Color(0.5, 0.5, 0.5)
## His head: always a little down, and the more so the more he faces the lens, so that the beret hides his face.
const BOW := 24.0
const HEAD_DOWN := 3.0
## His shadow in the car's light: how far it reaches, and how far out of the doors it ends.
const SHADOW_REACH := 0.25
const SHADOW_ENDS := 0.1
const GLYPH_CELL := Vector2i(40, 60)
const GLYPH_COUNT := 59
const EYE_HALVES := Vector2i(24, 18)
## In the hand its pictures come this much faster (1/s2), and in every frame from this moment on (seconds).
const QUICKENS := 9.0
const EVERY_FRAME_FROM := 0.45

var screen: Control

var _car: ElevatorCar
var _stage: Node3D
var _body: Node3D
var _skeleton: Skeleton3D
var _body_materials: Array[ShaderMaterial] = []
var _arm: Array[MeshInstance3D] = []
var _screen_material: ShaderMaterial
var _clips: Dictionary = {}
var _hand: Node3D
var _hand_skeleton: Skeleton3D
var _hand_material: ShaderMaterial
var _slap: Clip
var _sleeve: MeshInstance3D
var _sleeve_material: ShaderMaterial
var _sleeve_rest := Transform3D.IDENTITY
var _wrist := -1
var _eye_list: Array[Dictionary] = []
var _eye_nodes: Array[MeshInstance3D] = []
var _eye_materials: Array[ShaderMaterial] = []
var _raw: SubViewport
var _raw_camera: Camera3D
var _eyes: SubViewport
var _eyes_camera: Camera3D
var _print: SubViewport
var _develop: ColorRect
var _develop_material: ShaderMaterial
var _camera: ColorRect
var _camera_material: ShaderMaterial
var _lines := 0
var _due := -1
## The sheets have been given a new size, or are new: there is no picture in them yet.
var _resized := true
var _rehearsed := false
var _world: Environment


## One of a model's clips, asked for a bone at a moment.
class Clip:
	var animation: Animation
	## Bone -> track, or no entry where the clip leaves it at rest.
	var turns: Dictionary = {}
	var moves: Dictionary = {}

	func _init(from: Animation, skeleton: Skeleton3D) -> void:
		animation = from
		for track in from.get_track_count():
			var bone := skeleton.find_bone(from.track_get_path(track).get_concatenated_subnames())
			if bone < 0:
				continue
			if from.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				turns[bone] = track
			elif from.track_get_type(track) == Animation.TYPE_POSITION_3D:
				moves[bone] = track

	func turn(bone: int, at: float, rest: Quaternion) -> Quaternion:
		return animation.rotation_track_interpolate(turns[bone], at) if turns.has(bone) else rest

	func move(bone: int, at: float, rest: Vector3) -> Vector3:
		return animation.position_track_interpolate(moves[bone], at) if moves.has(bone) else rest


## What `build` loads.
static func files() -> PackedStringArray:
	return PackedStringArray(BODY_SKINS.values() + [BODY_PATH, HAND_PATH, PALM_PATH, GLYPHS_PATH, FILM_PATH, FILM_SOFT_PATH])


## Makes him, the hand, the eyes and the camera. False when a file is missing.
func build() -> bool:
	_stage = Node3D.new()
	_stage.name = "ElevatorRideStage"
	if not _build_body() or not _build_hand():
		return false
	_build_eyes()
	_build_cameras()
	_build_screen()
	_resize(LINES_MIN)
	return true


## Puts them into `car`: from now on it is seen as its own camera sees it.
func enter(car: ElevatorCar) -> void:
	_car = car
	car.add_child(_stage)
	car.watch_from_inside(true)


## The picture itself, for whoever shows it otherwise than on `screen`.
func picture() -> Texture2D:
	return _print.get_texture()


## Where it lies on the screen (left, top, width, height; 0 to 1), and how much of the texture it takes, from its left upper corner.
func picture_lies_at() -> Vector4:
	var shown := _shown_size() / screen.size.max(Vector2.ONE)
	return Vector4((1.0 - shown.x) * 0.5, (1.0 - shown.y) * 0.5, shown.x, shown.y)


func picture_share() -> Vector2:
	return Vector2(_picture_size()) / Vector2(_print.size)


## The screen's way of letting go of the picture has to have been drawn before anybody sees it: a first time is slow.
func rehearse_letting_go() -> void:
	if screen.has_node("LetsGo"):
		return
	var tried := ColorRect.new()
	tried.name = "LetsGo"
	tried.size = Vector2.ONE
	tried.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tried.material = _letting_go(1.0, 1.0)
	screen.add_child(tried)


func _letting_go(cleared: float, opened: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SCREEN_SHADER
	material.set_shader_parameter("cleared", cleared)
	material.set_shader_parameter("opened", opened)
	return material


## A frame of the way from the wall into the player's hand: the camera is at `from` (in the world) by the moment `now` of `taking`. As long as anything of its
## own picture is to be seen, that is taken from there; the palm goes with the glass until it lets go. He himself is behind it.
func carry(ride: ElevatorRide, taking: TakingScript, now: float, from: Transform3D) -> void:
	if _screen_material == null:
		_screen_material = _letting_go(0.0, 0.0)
		screen.material = _screen_material
		screen.queue_redraw()
	var cleared := TakingScript.cleared(now)
	var opened := TakingScript.opened(now)
	_screen_material.set_shader_parameter("cleared", cleared)
	_screen_material.set_shader_parameter("opened", opened)
	screen.visible = opened < 1.0
	_body.visible = false
	if cleared >= 1.0:
		_hand.visible = false
		_sleeve.visible = false
		return
	# Its pictures come faster and faster, and in every frame before it clears up: from one frame to the next it would no longer look like its own.
	var due := floori(RideScript.PICTURES_PER_SECOND * (ride.time + now + QUICKENS * pow(now, 3.0)))
	if now < EVERY_FRAME_FROM and due == _due:
		return
	_due = due
	var palm := taking.palm(now)
	var near := clampf(palm / RideScript.HIT, 0.0, 1.0)
	var in_car := _car.global_transform.affine_inverse()
	var reached := _pose_hand(palm, lerpf(1.0, ride.lit, near), 0.0, 1.0, Projection(in_car), in_car * from.translated_local(TakingScript.palm_sinks(now)))
	_car.set_light_level(lerpf(1.0, ride.lamp, near))
	_develop_material.set_shader_parameter("has_hand", palm > 0.0)
	_develop_material.set_shader_parameter("hand_blur", reached.get("blur", 0.0))
	_camera_material.set_shader_parameter("frame", float((ride.picture + due) % 977))
	_camera_material.set_shader_parameter("glitch", TakingScript.glitch(now))
	_camera_material.set_shader_parameter("print_strength", 0.0 if near >= 1.0 else ride.smudge)
	_raw_camera.global_transform = from
	_raw.render_target_update_mode = SubViewport.UPDATE_ONCE
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE


## Leaves the car to the player's own eyes again.
func leave() -> void:
	if is_instance_valid(_car):
		_car.watch_from_inside(false)
		_car.set_light_level(1.0)
	_car = null
	if is_instance_valid(_stage):
		_stage.visible = false


## Draws the hand, the eyes and what stands outside the doors once behind the ride's first black: a graphics card stumbles
## over what it has never drawn, and that must not be the moment the hand hits the lens or the doors open.
func _rehearse(ride: ElevatorRide) -> void:
	var dark := RideScript.new()
	dark.doors = ride.doors
	dark.palm = RideScript.HIT
	dark.eyes = RideScript.LOCK
	dark.smudge = 1.0
	_take(dark, true)
	_camera_material.set_shader_parameter("black", 1.0)


## Takes the ride's picture, if it is one that has not been taken yet.
func show_ride(ride: ElevatorRide) -> void:
	var fits := clampi(roundi(_window_lines()), LINES_MIN, LINES_MAX) if screen.is_inside_tree() else _lines
	# The sheets have their new size only in the next frame: the picture is taken once more then.
	var again := _resized
	_resized = absi(fits - _lines) > 8
	if _resized:
		_resize(fits)
	if not _rehearsed and ride.black_for() > REHEARSES_AFTER:
		_rehearsed = true
		_rehearse(ride)
	elif ride.fresh or _resized or again:
		_take(ride, ride.doors > 0.0)


func _exit_tree() -> void:
	leave()
	if is_instance_valid(_stage):
		_stage.queue_free()
	if is_instance_valid(screen) and screen.get_parent() == null:
		screen.queue_free()


## `outside`: what stands before the doors is in the picture too. Behind shut doors it is not drawn for nothing, and not
## for the first time in the middle of a picture.
func _take(ride: ElevatorRide, outside: bool) -> void:
	_look_out()
	_raw_camera.cull_mask = RIDE_LAYER | EVERYTHING_ELSE if outside else RIDE_LAYER
	_car.set_doors_open(ride.doors)
	_car.set_light_level(ride.lamp)
	if ride.floor_number > 0:
		_car.light_floor(ride.floor_number)
	_car.shade(Vector4(ride.x, ride.z, SHADOW_REACH, 1.0 if ride.z <= SHADOW_ENDS else 0.0))
	var to_car := Projection(_car.global_transform.affine_inverse())
	_pose_body(ride, to_car)
	var reached := _pose_hand(ride.palm, ride.lit, ride.infrared, ride.lamp, to_car, ride.camera_place())
	_pose_eyes(ride)

	_develop_material.set_shader_parameter("has_hand", ride.palm > 0.0)
	_develop_material.set_shader_parameter("hand_blur", reached.get("blur", 0.0))
	_develop_material.set_shader_parameter("has_eyes", ride.eyes > 0.0)
	var given := {
		"has_eyes": ride.eyes > 0.0 and not ride.black, "frame": float(ride.picture % 977), "black": 1.0 if ride.black else 0.0,
		"glitch": ride.glitch, "gain": ride.gain, "night": ride.night,
		"print_strength": ride.trail if ride.palm > 0.0 else ride.smudge,
		"print_dried": ride.raised if ride.palm > 0.0 else 0.0,
		"print_place": print_place(ride.raised if ride.palm > 0.0 else 0.0),
	}
	for key: String in given:
		_camera_material.set_shader_parameter(key, given[key])
	var place := _car.global_transform * ride.camera_place()
	_raw_camera.global_transform = place
	_eyes_camera.global_transform = place
	if not ride.black:
		_raw.render_target_update_mode = SubViewport.UPDATE_ONCE
		if ride.eyes > 0.0:
			_eyes.render_target_update_mode = SubViewport.UPDATE_ONCE
	_print.render_target_update_mode = SubViewport.UPDATE_ONCE


## Where the print lies on the glass, `raised` above its last place, for the print's shaders.
static func print_place(raised: float = 0.0) -> Vector4:
	return Vector4(RideScript.REST_PLACE.x, RideScript.REST_PLACE.y + raised, deg_to_rad(RideScript.REST_ROLL), RideScript.REST_SIZE)


## Half the height of the glass that the camera sees through, in metres.
static func print_reach() -> float:
	return tan(deg_to_rad(RideScript.LOOK_FOV * 0.5)) * RideScript.GLASS


# --- him

func _build_body() -> bool:
	var scene := load(BODY_PATH) as PackedScene
	if scene == null:
		push_error("The elevator ride's body did not load: %s" % BODY_PATH)
		return false
	_body = scene.instantiate() as Node3D
	_body.name = "Emida"
	_stage.add_child(_body)
	_skeleton = _body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := _body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip_name: String in ["idle", "look_up", "walk"]:
		_clips[clip_name] = Clip.new(player.get_animation(clip_name), _skeleton)
	player.active = false
	var materials: Dictionary = {}
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.layers = RIDE_LAYER
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface)
			var kind := source.resource_name if source != null and BODY_SKINS.has(source.resource_name) else ""
			if not materials.has(kind):
				materials[kind] = _body_material(BODY_SKINS[kind])
				_body_materials.append(materials[kind])
			part.set_surface_override_material(surface, materials[kind])
		if String(part.name) in REACHING_ARM:
			_arm.append(part)
		if part.name == "sleeve_R":
			_build_sleeve(part)
	return true


func _body_material(picture_path: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BODY_SHADER
	material.set_shader_parameter("skin", load(picture_path) as Texture2D)
	return material


func _pose_body(ride: ElevatorRide, to_car: Projection) -> void:
	_body.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(ride.heading)), Vector3(ride.x, RideScript.FLOOR_Y + ride.rise, ride.z)) \
			* Transform3D(Basis(Vector3.RIGHT, deg_to_rad(ride.lean.x)) * Basis(Vector3.BACK, deg_to_rad(-ride.lean.y)), Vector3.ZERO)
	var to_lens := Vector2(RideScript.LENS.x - ride.x, RideScript.LENS.z - ride.z)
	var heading := deg_to_rad(ride.heading)
	var facing := (sin(heading) * to_lens.x + cos(heading) * to_lens.y) / to_lens.length()
	var bow := BOW * RideScript.ease_between(facing + 0.55)
	pose(ride.still_at if ride.still_at >= 0.0 else ride.time, ride.lifted, ride.walked, ride.gait, bow)
	for part in _arm:
		part.visible = ride.palm <= 0.0
	for material in _body_materials:
		material.set_shader_parameter("to_car", to_car)
		material.set_shader_parameter("light", ride.lamp)


## His pose: he stands, breathing at `standing` seconds, his head thrown back by `lifted` (0 to 1), and over it as much of
## his walk as `gait` says, at `walked` half turns of it. `bow` is how far his head is down, in degrees.
func pose(standing: float, lifted: float, walked: float, gait: float, bow: float) -> void:
	var idle: Clip = _clips["idle"]
	var look_up: Clip = _clips["look_up"]
	var walk: Clip = _clips["walk"]
	var idle_at := fposmod(standing, idle.animation.length)
	var up_at := fposmod(standing, look_up.animation.length)
	var walk_at := fposmod(walked / TAU + 0.25, 1.0) * walk.animation.length
	# His neck is a mesh of its own as well, so the import has given the bone another name than the model has.
	var head := _skeleton.find_bone("head")
	var bowed := {_skeleton.get_bone_parent(head): bow * 0.5, head: HEAD_DOWN + bow}
	for bone in _skeleton.get_bone_count():
		var rest := _skeleton.get_bone_rest(bone)
		var rest_turn := rest.basis.get_rotation_quaternion()
		var turn := idle.turn(bone, idle_at, rest_turn)
		var move := idle.move(bone, idle_at, rest.origin)
		if lifted > 0.0:
			turn = _between(turn, look_up.turn(bone, up_at, rest_turn), lifted)
			move = move.lerp(look_up.move(bone, up_at, rest.origin), lifted)
		if gait > 0.0:
			turn = _between(turn, walk.turn(bone, walk_at, rest_turn), gait)
			move = move.lerp(walk.move(bone, walk_at, rest.origin), gait)
		if bowed.has(bone):
			turn *= Quaternion(Vector3.RIGHT, deg_to_rad(bowed[bone]))
		_skeleton.set_bone_pose_rotation(bone, turn)
		_skeleton.set_bone_pose_position(bone, move)


static func _between(from: Quaternion, to: Quaternion, share: float) -> Quaternion:
	return (from * (1.0 - share) + to * (share if from.dot(to) >= 0.0 else -share)).normalized()


# --- the hand on the lens

func _build_hand() -> bool:
	var scene := load(HAND_PATH) as PackedScene
	if scene == null:
		push_error("The hand of the elevator ride did not load: %s" % HAND_PATH)
		return false
	_hand = scene.instantiate() as Node3D
	_hand.name = "HandOnLens"
	_stage.add_child(_hand)
	_hand_skeleton = _hand.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := _hand.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_slap = Clip.new(player.get_animation("slap"), _hand_skeleton)
	player.active = false
	_wrist = _hand_skeleton.find_bone("arm")
	_hand_material = ShaderMaterial.new()
	_hand_material.shader = HAND_SHADER
	_hand_material.set_shader_parameter("palm", load(PALM_PATH) as Texture2D)
	for node: Node in _hand.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.layers = RIDE_LAYER
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.material_override = _hand_material
	return true


## The sleeve behind the hand: his own, as it hangs in the model at rest, turned to run on from the hand's wrist.
func _build_sleeve(own: MeshInstance3D) -> void:
	var wrist := _rest_place("wrist_R")
	var upward := wrist - _rest_place("forearm_R")
	var along := Vector2(upward.x, upward.y).normalized()
	_sleeve_rest = Transform3D(Basis(Vector3(0.0, along.x, along.y), Vector3(0.0, along.y, -along.x), Vector3(-1.0, 0.0, 0.0)), Vector3.ZERO) \
			* Transform3D(Basis.IDENTITY, -wrist)
	_sleeve_material = _body_material(BODY_SKINS[""])
	_sleeve_material.set_shader_parameter("before_lens", true)
	_sleeve = MeshInstance3D.new()
	_sleeve.name = "SleeveOnLens"
	_sleeve.mesh = own.mesh
	_sleeve.layers = RIDE_LAYER
	_sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sleeve.extra_cull_margin = 2.0
	_sleeve.material_override = _sleeve_material
	_stage.add_child(_sleeve)
	var end := _sleeve.duplicate() as MeshInstance3D
	end.mesh = _far_end(own.mesh, wrist)
	_sleeve.add_child(end)


## What shuts the sleeve's far end. It is a tube, and between the heel of the hand and the cuff one looks down into it:
## the car's floor would show through.
func _far_end(tube: Mesh, wrist: Vector3) -> ArrayMesh:
	var arrays := tube.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# A side that no second triangle runs along the other way lies on one of the tube's two rims.
	var rims: Dictionary = {}
	for i in order.size():
		var from := corners[order[i]].snappedf(0.0001)
		var to := corners[order[i - 2 if i % 3 == 2 else i + 1]].snappedf(0.0001)
		if not rims.erase([to, from]):
			rims[[from, to]] = true
	var half := tube.get_aabb().size.length() * 0.5
	var rim: Array = rims.keys().filter(func(side: Array) -> bool: return wrist.distance_to(side[0]) > half)
	var middle := Vector3.ZERO
	for side: Array in rim:
		middle += (side[0] as Vector3) / rim.size()
	var cloth: Vector2 = (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[order[0]]
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet.set_normal(wrist.direction_to(middle))
	sheet.set_uv(cloth)
	sheet.set_color(DEEP_IN_SLEEVE)
	for side: Array in rim:
		sheet.add_vertex(side[1])
		sheet.add_vertex(side[0])
		sheet.add_vertex(middle)
	return sheet.commit()


func _rest_place(bone_name: String) -> Vector3:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone_name)).origin


## The hand `palm` seconds after it reached (`ElevatorRide.reach`), before the glass of the camera at `camera` in the car. `lit` is the lamp's light on it,
## `infrared` the camera's own, `lamp` the light in the car. Answers `reach` of the moment, or nothing when no hand is there.
func _pose_hand(palm: float, lit: float, infrared: float, lamp: float, to_car: Projection, camera: Transform3D) -> Dictionary:
	_hand.visible = palm > 0.0
	_sleeve.visible = _hand.visible
	if not _hand.visible:
		return {}
	var reached := RideScript.reach(palm)
	var at := minf(palm, _slap.animation.length)
	for bone in _hand_skeleton.get_bone_count():
		var rest := _hand_skeleton.get_bone_rest(bone)
		_hand_skeleton.set_bone_pose_rotation(bone, _slap.turn(bone, at, rest.basis.get_rotation_quaternion()))
		_hand_skeleton.set_bone_pose_position(bone, _slap.move(bone, at, rest.origin))
	# The glass gives way a little under the blow.
	var glass := Transform3D(camera.basis, camera.origin - camera.basis.z * RideScript.GLASS * (1.0 - 0.14 * float(reached["flex"])))
	_hand.transform = glass
	var on_glass := _hand_skeleton.transform * _hand_skeleton.get_bone_global_pose(0)
	_sleeve.transform = glass * _hand_skeleton.transform * _hand_skeleton.get_bone_global_pose(_wrist) \
			* _hand_skeleton.get_bone_global_rest(_wrist).affine_inverse() * _hand_skeleton.get_bone_global_rest(0) \
			* Transform3D(Basis.from_scale(Vector3.ONE / RideScript.REST_SIZE), SLEEVE_AT) * _sleeve_rest
	var given := {
		"to_car": to_car, "middle": glass * on_glass * Vector3(0.0, 0.050, 0.0), "light": lit, "infrared": infrared,
		"at_rest": RideScript.ease_between(float(reached["near"]) * 2.0 - 1.0), "held": reached["held"],
	}
	for key: String in given:
		_hand_material.set_shader_parameter(key, given[key])
	_sleeve_material.set_shader_parameter("to_car", to_car)
	_sleeve_material.set_shader_parameter("light", 0.92 * lerpf(lamp, lit, 0.4) + 0.05 * infrared)
	_sleeve_material.set_shader_parameter("glass", Vector4(glass.basis.z.x, glass.basis.z.y, glass.basis.z.z, glass.origin.dot(glass.basis.z) - 0.0012))
	return reached


# --- the eyes

func _build_eyes() -> void:
	var sheet := (load(GLYPHS_PATH) as Texture2D).get_image()
	var layers: Array[Image] = []
	for index in GLYPH_COUNT:
		var glyph := sheet.get_region(Rect2i(Vector2i(index % 10, floori(index / 10.0)) * GLYPH_CELL, GLYPH_CELL))
		glyph.generate_mipmaps()
		layers.append(glyph)
	var glyphs := Texture2DArray.new()
	glyphs.create_from_images(layers)
	var card := PlaneMesh.new()
	card.orientation = PlaneMesh.FACE_Z
	card.size = Vector2(2.0, 2.0)
	card.subdivide_width = EYE_HALVES.x - 1
	card.subdivide_depth = EYE_HALVES.y - 1
	_eye_list = EyesScript.laid()
	for index in _eye_list.size():
		var eye := _eye_list[index]
		var material := ShaderMaterial.new()
		material.shader = EYE_SHADER
		# The largest lie undermost.
		material.render_priority = index
		var given := {
			"glyphs": glyphs, "lens": EyesScript.frame(), "centre": eye["centre"], "right": eye["right"], "down": eye["down"],
			"spot": eye["spot"], "axes": eye["axes"], "wall": eye["wall"], "flat_on_wall": eye["flat"], "columns": eye["columns"],
			"mirrored": float(eye["mirrored"]), "large": eye["large"], "seed": float(eye["seed"]),
		}
		for key: String in given:
			material.set_shader_parameter(key, given[key])
		var node := MeshInstance3D.new()
		node.name = "Eye%d" % index
		node.mesh = card
		node.material_override = material
		node.layers = EYES_LAYER
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-3.0, -1.0, -4.0), Vector3(6.0, 6.0, 8.0))
		node.visible = false
		_stage.add_child(node)
		_eye_nodes.append(node)
		_eye_materials.append(material)


func _pose_eyes(ride: ElevatorRide) -> void:
	for index in _eye_nodes.size():
		var now := EyesScript.seen(_eye_list[index], ride.eyes, ride.picture) if ride.eyes > 0.0 else {}
		_eye_nodes[index].visible = not now.is_empty()
		for key: String in now:
			_eye_materials[index].set_shader_parameter(key, now[key])
		if not now.is_empty():
			_eye_materials[index].set_shader_parameter("tick", float(ride.picture % 977))
			_eye_materials[index].set_shader_parameter("tear", ride.tear)


# --- the camera

func _build_cameras() -> void:
	_print = SubViewport.new()
	_print.name = "SecurityCameraPicture"
	_print.disable_3d = true
	_print.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_print)
	_raw = _viewport("Raw")
	_raw_camera = _lens(_raw, EVERYTHING_ELSE | RIDE_LAYER)
	_eyes = _viewport("Eyes")
	# The doors leave a joint open over them: the eyes' picture, where all but the eyes has to be black, sees no level.
	_eyes_camera = _lens(_eyes, RIDE_LAYER | EYES_LAYER)
	_develop_material = ShaderMaterial.new()
	_develop_material.shader = DEVELOP_SHADER
	_develop_material.set_shader_parameter("raw", _raw.get_texture())
	_develop_material.set_shader_parameter("eyes", _eyes.get_texture())
	_develop = _sheet(_develop_material)
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_print.add_child(copy)
	_camera_material = ShaderMaterial.new()
	_camera_material.shader = CAMERA_SHADER
	_camera_material.set_shader_parameter("eyes", _eyes.get_texture())
	_camera_material.set_shader_parameter("film", load(FILM_PATH) as Texture2D)
	_camera_material.set_shader_parameter("film_soft", load(FILM_SOFT_PATH) as Texture2D)
	_camera_material.set_shader_parameter("print_reach", print_reach())
	_camera = _sheet(_camera_material)


## A viewport inside the picture's own, so that it is drawn just before it, into numbers that may be larger than 1.
func _viewport(viewport_name: String) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.name = viewport_name
	viewport.use_hdr_2d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_print.add_child(viewport)
	return viewport


func _lens(viewport: SubViewport, sees: int) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = RideScript.LOOK_FOV
	camera.near = 0.01
	camera.far = 60.0
	camera.cull_mask = sees
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	plain.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camera.environment = plain
	viewport.add_child(camera)
	camera.current = true
	return camera


## The level outside the doors brings its own air and its own light from everywhere. The camera takes them over, but not
## what is laid over the player's view of it: the curve is its own.
func _look_out() -> void:
	var world := _car.get_world_3d().environment if _car.is_inside_tree() else null
	if world == _world:
		return
	_world = world
	var seen := world.duplicate() as Environment if world != null else Environment.new()
	if world == null:
		seen.background_mode = Environment.BG_COLOR
		seen.background_color = Color.BLACK
		seen.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
		seen.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	seen.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	seen.tonemap_exposure = 1.0
	seen.ssao_enabled = false
	seen.ssil_enabled = false
	seen.ssr_enabled = false
	seen.glow_enabled = false
	seen.adjustment_enabled = false
	seen.volumetric_fog_enabled = false
	_raw_camera.environment = seen


func _sheet(material: ShaderMaterial) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.material = material
	_print.add_child(sheet)
	return sheet


func _build_screen() -> void:
	screen = Control.new()
	screen.name = "SecurityCameraScreen"
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	screen.draw.connect(_draw_screen)
	screen.resized.connect(screen.queue_redraw)


func _draw_screen() -> void:
	var shown := _shown_size()
	if _screen_material != null:
		# One sheet over all of the screen, the picture in its middle (`shaders/elevator_ride_screen.gdshader`).
		var beside := (screen.size - shown) * 0.5
		var texels := Vector2(_picture_size()) / shown
		_screen_material.set_shader_parameter("picture_share", Vector2(_picture_size()) / Vector2(_print.size))
		_screen_material.set_shader_parameter("beyond", beside * 2.0 / shown.y)
		screen.draw_texture_rect_region(_print.get_texture(), Rect2(Vector2.ZERO, screen.size), Rect2(-beside * texels, screen.size * texels), Color.WHITE, false, false)
		return
	screen.draw_rect(Rect2(Vector2.ZERO, screen.size), Color.BLACK)
	screen.draw_texture_rect_region(_print.get_texture(), Rect2((screen.size - shown) * 0.5, shown), Rect2(Vector2.ZERO, _picture_size()))


## How many of the window's lines the picture is shown with. (`get_screen_transform` leaves the window's own stretch out.)
func _window_lines() -> float:
	return screen.get_viewport().get_final_transform().get_scale().y * screen.get_global_transform_with_canvas().get_scale().y * _shown_size().y


## The largest 4:3 picture the screen has room for.
func _shown_size() -> Vector2:
	var high := minf(screen.size.y, screen.size.x * 0.75)
	return Vector2(high * 4.0 / 3.0, high)


func _picture_size() -> Vector2i:
	return Vector2i(roundi(_lines * 4.0 / 3.0), _lines)


func _resize(to_lines: int) -> void:
	_lines = to_lines
	var picture := _picture_size()
	var half := Vector2i(picture.x / 2, picture.y / 2)
	var gap := roundi(GAP * _lines / 900.0)
	var canvas := Vector2i(picture.x, picture.y + gap + half.y + gap / 2)
	var half_from := Vector2(roundi((picture.x - half.x) * 0.5), picture.y + gap)
	_raw.size = picture
	var finer := mini(roundi(_lines * EYES_FINER), EYES_LINES_MAX)
	_eyes.size = Vector2i(roundi(finer * 4.0 / 3.0), finer)
	_print.size = canvas
	_develop.size = canvas
	_camera.size = picture
	for material: ShaderMaterial in [_develop_material, _camera_material]:
		material.set_shader_parameter("picture_size", Vector2(picture))
		material.set_shader_parameter("half_from", half_from)
	_camera_material.set_shader_parameter("canvas_size", Vector2(canvas))
	if screen != null:
		screen.queue_redraw()
