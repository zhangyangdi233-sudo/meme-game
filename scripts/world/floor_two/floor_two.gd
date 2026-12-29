class_name FloorTwo
extends Node3D
## Floor two, to be walked: its rules (`rules`) and the floor itself (`outside`), which stands there in all of its looks at once.
## Which of them one sees where, through which portals, is what `FloorTwoLooks` tells the materials.
##
## Whoever owns it calls `advance` once a frame, `look_by` as the view turns, `hold_xray` and `use`. Everything that can be
## asked about the floor is on `rules` (where the player is, how far the hold has got, what has been put right), and what
## happens there is told by its signals. A body camera adds its shake through `sway`.

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Side = preload("res://scripts/world/floor_two/floor_two_side.gd")
const Picture = preload("res://scripts/world/floor_two/floor_two_picture.gd")
const Xray = preload("res://scripts/world/floor_two/floor_two_xray.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Portal = preload("res://scripts/world/floor_two/floor_two_portal.gd")
const Pace = preload("res://scripts/world/steady_pace.gd")
const Mirror = preload("res://scripts/world/floor_two/floor_two_mirror.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Car = preload("res://scripts/world/elevator_car.gd")
const FilmedCar = preload("res://scripts/world/film_floors/film_car.gd")

## The player is where this frame has them and nothing is drawn yet: a body camera sets `sway` now.
signal moved(delta: float)

const LOOK_UP := 1.25
const LOOK_DOWN := -1.18
const NEAR := 0.05
const FAR := 90.0
## The picture is drawn under everything else on the screen.
const PICTURE_LAYER := -100
## How far one sees that a crossing's lamps flicker (metres).
const FLICKER_REACH := 4.2
const BACKDROP := Color(0.0205, 0.0190, 0.0180)
## How the maze's elevators turn their own picture into light: the one that leaves keeps it.
const GRADED: Array[String] = ["grade", "grade_reach", "grade_in", "grade_out"]

var rules: Rules
## What is something else for a moment here, to the player's eyes only.
var slips: Slips
var camera := Camera3D.new()
## What a body camera adds to the eye's place and look, in the camera's own axes.
var sway := Transform3D.IDENTITY
## What words have done to whoever looks, laid over that in the same axes: a lower eye, a picture that leans. And how bright they
## have made all the lamps (1: as they are).
var by_words := Transform3D.IDENTITY
var lamps := 1.0
var outside := Side.new()
## Whoever begins at one of these places has the machines and the cart behind them.
const BEHIND_THE_SLIPS := ["turning", "exit"]

## Less motion: no blinks, no rests.
var calm := false:
	set(value):
		calm = value
		if rules != null:
			rules.calm = value

## The great lights at the ends of the blue corridors make the air before them glow: so near, this fast (1/s), out of so many.
const GLOWS := "ds"
const GLOWS_FROM := 34.0
const GLOW_FADES := 3.5

var _pieces: Pieces
var _looks: Looks
## Those lights, a place and what it sends out each, and how far each has come up.
var _glows: Array[PackedVector4Array] = []
var _glow_shares: Array[float] = []
var _mirror: Mirror
var _picture := Picture.new()
## Where somebody else holds the camera, in this node's own axes.
var _carried := Transform3D.IDENTITY
var _is_carried := false


## Builds it. `environment` is what they stand in; without one it is the white box's plain dark. With one, the
## white box leaves the picture's curve to it, so that its pieces can stand next to modelled ones.
func build(environment: Environment = null, pieces: Pieces = null) -> void:
	name = "FloorTwo"
	var plan := Plan.new()
	rules = Rules.new(plan)
	rules.calm = calm
	slips = Slips.new(plan)
	_pieces = pieces if pieces != null else Pieces.new()
	_pieces.set_own_curve(environment == null)
	_looks = Looks.new(_pieces.looks.get_meta("pages") if _pieces.looks != null else PackedInt32Array())
	_pieces.set_looks(_looks.table, false)
	_find_glows()
	outside.build(plan, _pieces)
	add_child(outside)
	slips.hits = outside.hits()
	add_child(camera)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = rules.fov
	camera.near = NEAR
	camera.far = FAR
	camera.environment = environment if environment != null else whitebox_environment()
	var layer := CanvasLayer.new()
	layer.name = "PictureLayer"
	layer.layer = PICTURE_LAYER
	add_child(layer)
	layer.add_child(_picture)


## The white box brings its light and its curve with it: nothing here may add to them.
static func whitebox_environment() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKDROP
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return environment


## It is filmed: `xray` gives the frame and what is round it their colours while everything is still light. The environment
## has to hand its light over as it is.
func film_through(xray: Xray) -> void:
	_picture.film = xray


## Begins the floor anew: in the lobby, or from one of Rules.STARTS with everything before it done. Whoever skips on from
## here knows what they have learnt here; from the lobby all is new, but for what a save gives `rules.recall` afterwards.
func begin(from: String = "") -> void:
	var learnt := [] if from.is_empty() else rules.learnt.keys()
	rules.begin(from)
	rules.recall(learnt)
	slips.begin(from in BEHIND_THE_SLIPS)
	show_now()


func look_by(yaw: float, pitch: float) -> void:
	if not rules.done:
		rules.yaw += yaw
		rules.pitch = clampf(rules.pitch + pitch, LOOK_DOWN, LOOK_UP)


func hold_xray(held: bool) -> void:
	rules.holding = held and not rules.done


## The player leaves in the exit's elevator, which this hands over: it stands for itself from now on, solid, and its light falls out of its doors. The rest is
## not drawn any more; the camera stays.
func finish() -> Car:
	var car := outside.exit_car
	var graded := {}
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		for index in part.get_surface_override_material_count():
			var material := part.get_active_material(index) as ShaderMaterial
			if material != null:
				graded[material] = GRADED.map(func(key: String) -> Variant: return material.get_shader_parameter(key))
	car.stand_in_building()
	FilmedCar.film(car)
	FilmedCar.soften(car)
	for material: ShaderMaterial in graded:
		for index in GRADED.size():
			material.set_shader_parameter(GRADED[index], graded[material][index])
	_picture.visible = false
	outside.visible = false
	if _mirror != null:
		_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return car


## After `finish`: the maze will not be drawn again. The steps in which its shapes and pictures are given back; its rules and the camera stay.
func let_go() -> Array[Callable]:
	if _mirror != null:
		_mirror.queue_free()
		_mirror = null
	return Pieces.bare(outside) + _pieces.let_go()


## The one thing there is to pick up here: the ringing phone.
func use() -> bool:
	return rules.take_phone()


## One frame. `wish` is where the player wants to go: x to the right, y ahead, each -1 to 1.
func advance(delta: float, wish: Vector2 = Vector2.ZERO, running: bool = false) -> void:
	var size := _screen()
	rules.aspect = size.x / maxf(size.y, 1.0)
	rules.advance(delta, wish, running)
	slips.advance(delta, rules)
	_advance_glows(delta)
	moved.emit(delta)
	show_now()


## How bright the first corridor is, 0 to 1: its lamps strike while the player still stands behind the glass of its door.
func light_first_corridor(level: float) -> void:
	outside.first_light = level


## Paint that ends where the piece it lies on does.
func let_end(paint: ShaderMaterial) -> void:
	_pieces.let_end(paint)


## Shows the floor as the rules have it now.
func show_now() -> void:
	rules.sway = sway * by_words
	_pieces.set_lit(rules.lit * lamps)
	var eye := eye_on_plan()
	var here := global_transform if is_inside_tree() else transform
	camera.transform = Transform3D(Pieces.PLAN) * eye
	camera.fov = rules.fov
	for car: Car in [outside.arrival_car, outside.exit_car]:
		car.track_player(here * camera.transform.origin)
	outside.show_slips(slips)
	outside.show_floor(rules)
	var portals := rules.portals_shown()
	# The eye sways ahead of the body: it may be through a portal already, or not yet.
	var look := rules.look if _is_carried else Portal.look_after(rules.look, portals, rules.eye(), eye.origin)
	_looks.tell(look, portals, _glows_now(), eye.origin, here * Transform3D(Pieces.PLAN), outside.grows, Side.wrong_looks(rules, "upside"))
	_pieces.set_looks(_looks.table, rules.looks_in_sight() != 1 or look != Looks.NOW)
	_let_flicker()
	if _mirror == null and is_inside_tree() and outside.mirror is RealPiece:
		_mirror = Mirror.of((outside.mirror as RealPiece).parts(), camera.environment)
		outside.mirror = null
		if _mirror != null:
			add_child(_mirror)
	if _mirror != null:
		_mirror.look(camera)
	_picture.show_rules(rules)


func _find_glows() -> void:
	var shines: Dictionary = _pieces.looks.get_meta("shines") if _pieces.looks != null else {}
	for row: Array in shines.get(GLOWS, []):
		var n: PackedFloat32Array = row[1]
		# From before its sheet, a hand's breadth into the corridor.
		var at := Vector3(n[0], n[1], n[2]) + Vector3(n[3], n[4], n[5]) * 0.12
		var strong := n[12] * n[13]
		_glows.append(PackedVector4Array([Vector4(at.x, at.y, at.z, 1.0), Vector4(n[9] * strong, n[10] * strong, n[11] * strong, maxf(n[12], n[13]) * 0.42)]))
		_glow_shares.append(0.0)


func _advance_glows(delta: float) -> void:
	var asked := (rules.looks_in_sight() >> Looks.DS) & 1 == 1
	var from := Vector2(rules.x, rules.y)
	for index in _glows.size():
		var at := Vector2(_glows[index][0].x, _glows[index][0].y)
		var shines := asked and rules.room.is_empty() and at.distance_to(from) < GLOWS_FROM and rules.has_sight_of(at.move_toward(from, 0.3))
		_glow_shares[index] = move_toward(_glow_shares[index], 1.0 if shines else 0.0, delta * GLOW_FADES)


## The nearest of those lights that are to be seen, as many as the materials can be told of.
func _glows_now() -> PackedVector4Array:
	var from := Vector2(rules.x, rules.y)
	var near := range(_glows.size()).filter(func(index: int) -> bool: return _glow_shares[index] > 0.0)
	near.sort_custom(func(a: int, b: int) -> bool:
		return Vector2(_glows[a][0].x, _glows[a][0].y).distance_squared_to(from) < Vector2(_glows[b][0].x, _glows[b][0].y).distance_squared_to(from))
	var told := PackedVector4Array()
	for index: int in near.slice(0, Looks.LIGHTS):
		var light := _glows[index][1] * _glow_shares[index]
		light.w = _glows[index][1].w
		told.append_array([_glows[index][0], light])
	return told


## The crossing whose lamps flicker now: a drinks machine's, or the cart's.
func _let_flicker() -> void:
	var place := Vector2.ZERO
	var level := 1.0
	for machine in slips.machines:
		if machine.light < 1.0:
			place = machine.at
			level = machine.light
	if slips.cart_light < 1.0:
		place = Plan.at(Slips.CART[0])
		level = slips.cart_light
	_pieces.set_flicker(place, FLICKER_REACH, level)


## Somebody else holds the camera: the ride that brings the player here, on its way into their eyes. The floor is seen from
## `place`, in this node's own axes, until `give_camera_back`.
func carry_camera(place: Transform3D) -> void:
	_carried = place
	_is_carried = true


func give_camera_back() -> void:
	_is_carried = false


## Where the camera is and how it looks, in the plan's axes.
func eye_on_plan() -> Transform3D:
	return Transform3D(Pieces.PLAN.inverse()) * _carried if _is_carried else _players_eye()


## Where the player's own eyes are, whoever holds the camera, in this node's own axes.
func own_eye() -> Transform3D:
	return Transform3D(Pieces.PLAN) * _players_eye()


func _players_eye() -> Transform3D:
	var view := rules.view()
	return Transform3D(Basis(view.x, view.y, -view.z), rules.eye()) * sway * by_words


func _screen() -> Vector2:
	if not is_inside_tree():
		return Vector2(1600.0, 900.0)
	return Pace.picture_of(get_viewport())
