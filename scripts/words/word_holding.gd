extends TextureRect
## Something she takes along, looked at: it comes from where it is before the eyes by itself, the mouse turns it about, and then it goes away for
## good. No hand is seen where something is looked at (planner, 2026-12-27); only what lies behind a glass her fingers have to pull out of it, and
## then they let go. Like a page (`word_reading.gd`) it stands in a small world of its own, with one lamp over her shoulder.
##
## What is held is any scene with its front at +Z, in metres. Without one it is the thing as it stands in the room; and a plain box where that
## cannot be shown either.

const Arm = preload("res://scripts/words/word_arm.gd")
const BEHIND := preload("res://shaders/words_behind.gdshader")

## It is hers: where it was, there is nothing any more.
signal fetched()
## It is put away.
signal closed()
signal sounded(what: String, loud: float, pitch: float)

const METRE := 0.00052
const EYE_DISTANCE := 0.62
const ELBOW := Vector2(2080.0, 1380.0)
const ELBOW_DEPTH := 0.17
const ELBOW_AT_GLASS := Vector2(2190.0, 1060.0)
## Everything in here is as much larger than it is as her hand.
const GROWN := Arm.SCALE
## The longer side of what is held covers about so much of the canvas, as far as an arm reaches: from here to there before the plane of the picture.
## A sheet is there to be read.
const TALL := 470.0
const SHEET_TALL := 570.0
const NEAREST := 0.27
const FARTHEST := -0.10
const HELD_AT := Vector2(790.0, 436.0)
const SHEET_AT := Vector2(790.0, 404.0)
## How long the hand is on its way to a glass, how long it feels about behind it, and how long a thing takes to come up and to go away.
const REACHES := 0.36
const GROPES := 0.92
const COMES_UP := 0.66
const GOES_AWAY := 0.44
## The hand that has pulled it out lets go so soon, and so much later it is out of the picture.
const LETS_GO := 0.20
const IS_GONE := 0.75
## Behind a glass: how deep the fingers go, and when they jerk at it (seconds after the glass).
const DEEP := -0.098
const JERKS := [0.34, 0.62, 0.90]
## A sheet can be turned so far to its side and up and down (radians), a body all round; what is long, like a pen, leans a little and rolls.
const SHEET_TURNS := Vector2(1.15, 0.85)
const BODY_TILTS := 0.95
const LONG_TURNS := 0.75
const LONG_LEANS := 0.32
## The lamp and the fill on paper and on a body, which has shadows of its own to show; a body has one more behind it, on its edges. On paper the
## lamp stands lower, so that its folds are seen.
const ON_PAPER := Vector2(1.05, 0.22)
const ON_A_BODY := Vector2(0.78, 0.30)
const BEHIND_IT := 0.9
const LAMP_AT := Vector3(-0.34, 0.60, 0.66)
const LAMP_AT_A_SHEET := Vector3(-0.58, 0.52, 0.40)
## What metal and lacquer have to mirror: a room with its lamp above, dark below.
const ROOM_ABOVE := Color(1.0, 0.94, 0.84)
const ROOM_ABOUT := Color(0.22, 0.20, 0.17)
const ROOM_BELOW := Color(0.035, 0.032, 0.030)
const MIRRORED := 1.9
const TURNS_BY := Vector2(0.0062, 0.0052)
const CLOSER := 0.13

enum {AWAY, REACHING, GROPING, COMING, HELD, GOING}

var state := AWAY
## 0..1 how bright the place is.
var daylight := 1.0

var _view: SubViewport
var _camera: Camera3D
var _behind: ColorRect
var _air: Environment
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _rim: DirectionalLight3D
var _arm: Arm
var _holder: Node3D
var _turner: Node3D
var _size := Vector3.ONE * 0.1
var _sheet := false
var _long := false
## Where the fingers have it that pulled it out, from its middle.
var _grip := Vector3.ZERO
var _glass := {}
var _out := 0.0
var _from := Vector2(800.0, 700.0)
var _time := 0.0
var _age := 0.0
var _turn := Vector2.ZERO
var _turn_speed := Vector2.ZERO
var _still := 0.0
var _closer := 0.0
var _closer_goal := 0.0
var _jerked := 0
var _start := Transform3D.IDENTITY


func _init() -> void:
	name = "WordHolding"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	visible = false


func _ready() -> void:
	_behind = ColorRect.new()
	_behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	_behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_behind.show_behind_parent = true
	_behind.material = ShaderMaterial.new()
	(_behind.material as ShaderMaterial).shader = BEHIND
	add_child(_behind)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.positional_shadow_atlas_size = 2048
	_view.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	texture = _view.get_texture()
	_air = air()
	var world := WorldEnvironment.new()
	world.environment = _air
	_view.add_child(world)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 0.0, EYE_DISTANCE)
	_camera.near = 0.03
	_camera.far = 3.0
	_view.add_child(_camera)
	_lamp = SpotLight3D.new()
	_lamp.look_at_from_position(LAMP_AT, Vector3(0.0, 0.0, 0.05))
	_lamp.light_color = Color(1.0, 0.955, 0.885)
	_lamp.spot_range = 2.4
	_lamp.spot_angle = 36.0
	_lamp.spot_angle_attenuation = 1.2
	_lamp.spot_attenuation = 0.9
	_lamp.light_size = 0.03
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.02
	_lamp.shadow_normal_bias = 0.8
	_view.add_child(_lamp)
	_fill = DirectionalLight3D.new()
	_fill.look_at_from_position(Vector3(0.75, 0.10, 0.62), Vector3.ZERO)
	_fill.light_color = Color(0.86, 0.90, 0.86)
	_view.add_child(_fill)
	_rim = DirectionalLight3D.new()
	_rim.look_at_from_position(Vector3(-0.70, 0.62, -0.42), Vector3.ZERO)
	_rim.light_color = Color(0.90, 0.95, 1.0)
	_rim.light_specular = 1.3
	_view.add_child(_rim)
	_holder = Node3D.new()
	_view.add_child(_holder)
	_turner = Node3D.new()
	_holder.add_child(_turner)
	_arm = Arm.new()
	_view.add_child(_arm)
	_size_view()
	resized.connect(_size_view)


func _size_view() -> void:
	var canvas := _canvas_size()
	var sharp := clampf(float(get_window().size.y) / canvas.y, 0.75, 1.6) if is_inside_tree() and get_window() != null else 1.0
	_view.size = Vector2i(canvas * sharp)
	_camera.fov = rad_to_deg(2.0 * atan(canvas.y * METRE * 0.5 / EYE_DISTANCE))


func _canvas_size() -> Vector2:
	return size if size.x > 1.0 else Vector2(1600.0, 900.0)


## The air round something that is looked at by itself: nothing behind it, but a room about it for metal and lacquer to mirror.
static func air() -> Environment:
	var made := Environment.new()
	made.background_mode = Environment.BG_COLOR
	made.background_color = Color(0, 0, 0, 0)
	made.background_energy_multiplier = MIRRORED
	made.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	made.ambient_light_color = Color(0.74, 0.70, 0.62)
	var room := ProceduralSkyMaterial.new()
	room.sky_top_color = ROOM_ABOVE
	room.sky_horizon_color = ROOM_ABOUT
	room.sky_curve = 0.35
	room.ground_horizon_color = ROOM_ABOUT * 0.6
	room.ground_bottom_color = ROOM_BELOW
	room.ground_curve = 0.10
	room.sun_angle_max = 0.0
	made.sky = Sky.new()
	made.sky.radiance_size = Sky.RADIANCE_SIZE_64
	made.sky.sky_material = room
	return made


# --- what it is told ------------------------------------------------------------------------------------------------------


## Fetches what `takes` says (`word_thing.gd`) from the point `from` of the canvas; `nodes` are what stands there. "glass": it lies behind one, and
## the hand is seen in there as `words_dip.gdshader` is told.
func fetch(takes: Dictionary, from: Vector2, nodes: Array[Node3D] = []) -> void:
	_set_up(model_of(takes, nodes))
	_glass = takes.get("glass", {})
	_from = from.clamp(Vector2(90.0, 90.0), _canvas_size() - Vector2(90.0, 90.0))
	_turn = Vector2.ZERO
	_turn_speed = Vector2.ZERO
	_still = 0.0
	_closer = 0.0
	_closer_goal = 0.0
	_jerked = 0
	_time = 0.0
	state = REACHING
	visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_size_view()
	_holder.visible = false
	_arm.visible = false
	if not _glass.is_empty():
		_grip = _held_by(_turner.get_child(-1) as Node3D)
		var below := _plane(Vector2(1400.0, 1130.0), 0.07)
		_arm.enter(below, _elbow_for(below), "rest")
	(_behind.material as ShaderMaterial).set_shader_parameter(&"away", 0.0)


func close() -> void:
	if state == HELD:
		state = GOING
		_time = 0.0
		_start = _holder.transform
		sounded.emit("paper" if _sheet else "reach", -4.0, 0.88)


func move(by: Vector2) -> void:
	if state == HELD:
		_turn_speed += by * TURNS_BY * 14.0
		_still = 0.0


## The wheel: nearer to her eyes, or away.
func lean_in(by: float) -> void:
	if state == HELD:
		_closer_goal = clampf(_closer_goal + by, 0.0, 1.0)


## At once, with nothing to be seen.
func vanish() -> void:
	state = AWAY
	visible = false
	_arm.behind_glass({})
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for old in _turner.get_children():
		old.queue_free()


# --- what is held ---------------------------------------------------------------------------------------------------------


## What `takes` says, made: the scene, else what stands in the room for it, else a box.
static func model_of(takes: Dictionary, nodes: Array[Node3D] = []) -> Node3D:
	if is_instance_valid(takes.get("made")):
		return (takes["made"] as Node3D).duplicate()
	var path := str(takes.get("model", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var scene := load(path)
		if scene is PackedScene:
			var made := (scene as PackedScene).instantiate()
			if made is Node3D:
				return made
			made.free()
	var front: Vector3 = takes.get("front", Vector3.BACK)
	var copy := _copy_of(nodes, front)
	if copy == null:
		copy = _out_of_its_floor(str(takes.get("stood", "")), front)
	if copy != null:
		return copy
	var stand_in := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = takes.get("size", Vector3(0.09, 0.13, 0.003))
	var card := StandardMaterial3D.new()
	card.albedo_color = takes.get("colour", Color(0.62, 0.58, 0.50))
	card.roughness = 0.92
	box.material = card
	stand_in.mesh = box
	return stand_in


## The very meshes that stand in the room, upright and with what is their `front` there turned to whoever holds them.
static func _copy_of(nodes: Array[Node3D], front: Vector3) -> Node3D:
	var copy: Node3D
	for node in nodes:
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var into := Transform3D(Basis(Vector3.UP, node.global_basis.get_euler().y + atan2(front.x, front.z)), node.global_position).affine_inverse()
		for part: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			if copy == null:
				copy = Node3D.new()
			_add_copy(copy, mesh, into * mesh.global_transform)
	return copy


## The same for what stands nowhere just now (a saved game that goes on in another place): out of the model its floor has of it. There z is up.
static func _out_of_its_floor(path: String, front: Vector3) -> Node3D:
	var scene := load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path) else null
	var whole := scene.instantiate() as Node3D if scene != null else null
	if whole == null:
		return null
	var copy := Node3D.new()
	var into := Transform3D(Basis(Vector3.UP, -atan2(front.x, front.z)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	for part: Node in whole.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var up := part as Node3D
		while up != null:
			at = up.transform * at
			up = up.get_parent() as Node3D
		_add_copy(copy, part as MeshInstance3D, into * at)
	whole.free()
	return copy


static func _add_copy(copy: Node3D, mesh: MeshInstance3D, stands: Transform3D) -> void:
	var own := MeshInstance3D.new()
	own.mesh = mesh.mesh
	copy.add_child(own)
	own.transform = stands
	for index in mesh.mesh.get_surface_count():
		own.set_surface_override_material(index, _by_day(mesh.get_active_material(index)))


## A material with the light of its room painted in, without that: just what its pictures say of the thing itself.
static func _by_day(material: Material) -> Material:
	var room := material as ShaderMaterial
	if room == null or room.shader == null:
		return material
	var pictures := {}
	for uniform: Dictionary in room.shader.get_shader_uniform_list():
		var called := str(uniform["name"])
		if called.begins_with("t_"):
			pictures[called.get_slice("_", called.get_slice_count("_") - 1)] = room.get_shader_parameter(called)
	if not pictures.get("base") is Texture2D:
		return material
	var skin := StandardMaterial3D.new()
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	skin.albedo_texture = pictures["base"]
	if pictures.get("normal") is Texture2D:
		skin.normal_enabled = true
		skin.normal_texture = pictures["normal"]
	if pictures.get("orm") is Texture2D:
		skin.ao_enabled = true
		skin.ao_texture = pictures["orm"]
		skin.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		skin.roughness_texture = pictures["orm"]
		skin.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		skin.metallic = 1.0
		skin.metallic_texture = pictures["orm"]
		skin.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	return skin


## Its middle comes to the middle, and it is as much larger as the hand.
func _set_up(model: Node3D) -> void:
	for old in _turner.get_children():
		old.queue_free()
	_turner.add_child(model)
	var all := box_of(model)
	model.position -= all.get_center()
	_size = all.size * GROWN
	_turner.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * GROWN), Vector3.ZERO)
	var sides := [_size.x, _size.y, _size.z]
	sides.sort()
	_sheet = sides[0] < 0.22 * sides[1]
	_long = not _sheet and sides[1] < 0.35 * _size.x
	_lamp.look_at_from_position(LAMP_AT_A_SHEET if _sheet else LAMP_AT, Vector3(0.0, 0.0, 0.05))
	var longer := maxf(_size.x, _size.y)
	_out = clampf(EYE_DISTANCE - longer * EYE_DISTANCE / ((SHEET_TALL if _sheet else TALL) * METRE), FARTHEST, NEAREST)


## What it takes up, as whatever it hangs in sees it.
static func box_of(model: Node3D) -> AABB:
	var all := AABB()
	var first := true
	for part: Node in [model] + model.find_children("*", "GeometryInstance3D", true, false):
		if not part is GeometryInstance3D:
			continue
		var at := Transform3D.IDENTITY
		var up := part as Node3D
		while up != null and up != model.get_parent():
			at = up.transform * at
			up = up.get_parent() as Node3D
		var own := at * (part as GeometryInstance3D).get_aabb()
		all = own if first else all.merge(own)
		first = false
	return all


## What is in the hand now; null if nothing is.
func model() -> Node3D:
	return _turner.get_child(-1) as Node3D if state != AWAY and _turner.get_child_count() > 0 else null


## Where the fingers hold it, from its middle: a sheet by its right edge, what is long by its right end, any other body by what stands out
## farthest to the right in its lower part.
func _held_by(model: Node3D) -> Vector3:
	if _long:
		return Vector3(_size.x * 0.43, 0.0, 0.0)
	var corners := _corners_of(model)
	if _sheet:
		return _corner_to_hold(corners)
	var best := Vector3(-INF, 0.0, 0.0)
	for at in corners:
		if at.y < -_size.y * 0.12 and at.x > best.x:
			best = at
	return best - Vector3(minf(0.006, _size.x * 0.05), 0.0, 0.0) if best.x > 0.0 else Vector3(_size.x * 0.40, -_size.y * 0.20, _size.z * 0.12)


## A sheet by its lower corner, where nothing is written; where that is torn off, a little further up, where its edge begins again.
func _corner_to_hold(corners: PackedVector3Array) -> Vector3:
	const BANDS := 16
	var edge: Array[Vector3] = []
	edge.resize(BANDS)
	edge.fill(Vector3(-INF, 0.0, 0.0))
	for at in corners:
		var band := clampi(int((at.y / _size.y + 0.5) * BANDS), 0, BANDS - 1)
		if at.x > edge[band].x:
			edge[band] = at
	for band in BANDS:
		if edge[band].x > _size.x * 0.46:
			return Vector3(edge[band].x - 0.005, (float(band) + 0.8) / BANDS * _size.y - _size.y * 0.5, edge[band].z)
	return Vector3(_size.x * 0.5 - 0.014, -_size.y * 0.22, 0.0)


## Every corner of its meshes, as the holder has them.
func _corners_of(model: Node3D) -> PackedVector3Array:
	var found := PackedVector3Array()
	for part: Node in [model] + model.find_children("*", "MeshInstance3D", true, false):
		var shape := (part as MeshInstance3D).mesh if part is MeshInstance3D else null
		if shape == null:
			continue
		var there := _turner.global_transform.affine_inverse() * (part as Node3D).global_transform if part.is_inside_tree() else Transform3D.IDENTITY
		for surface in shape.get_surface_count():
			for corner: Vector3 in shape.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				found.append(there * corner * GROWN)
	return found


# --- every tick -------------------------------------------------------------------------------------------------------------


func advance(delta: float) -> void:
	if state == AWAY:
		return
	var step := minf(delta, 0.04)
	_age += step
	_time += step
	match state:
		REACHING:
			if _glass.is_empty():
				sounded.emit("grip", 0.0, 1.0)
				_bring(_plane(_from, 0.012), 0.55)
			else:
				_reach(step)
		GROPING:
			_grope(step)
		COMING:
			_come_up(step)
		HELD:
			_let_go(step, COMES_UP + _time)
			_hold(step)
		GOING:
			_go_away(step)
			if state == AWAY:
				return
	var light := ON_PAPER if _sheet else ON_A_BODY
	_lamp.light_energy = light.x * daylight
	_fill.light_energy = 0.10 + light.y * daylight
	_rim.visible = not _sheet
	_air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if _sheet else Environment.REFLECTION_SOURCE_SKY
	_air.background_energy_multiplier = MIRRORED * daylight
	_rim.light_energy = BEHIND_IT * daylight
	_air.ambient_light_energy = 0.12 + 0.24 * daylight


func _reach(step: float) -> void:
	_arm.way = "dive"
	_arm.go(step, _plane(_from + Vector2(20.0, 0.0), 0.012), _elbow_for(_arm.at), 210.0, 24.0)
	if _time >= REACHES:
		_time = 0.0
		state = GROPING
		_arm.behind_glass(_glass)
		sounded.emit("fish", 0.0, 1.0)


## In there she feels for it, has it, and it will not come at first.
func _grope(step: float) -> void:
	var goal := _plane(_from, 0.0)
	goal.z = DEEP
	if _time > 0.20:
		_arm.way = "dive_grab"
	var pull := 0.0
	for index in JERKS.size():
		var since: float = _time - float(JERKS[index])
		if since > 0.0 and since < 0.24:
			pull = sin(PI * since / 0.24) * (0.6 + 0.3 * index)
		if since > 0.0 and _jerked == index:
			_jerked += 1
			sounded.emit("tug", -5.0 + 2.0 * index, 0.9 + 0.12 * index)
	goal += Vector3(0.022, 0.010, 0.040) * pull
	_arm.effort = clampf((_time - 0.3) * 1.6, 0.0, 1.0)
	_arm.go(step, goal, _elbow_for(_arm.at), 380.0, 28.0)
	if _time >= GROPES:
		_arm.speed += Vector3(0.40, 0.20, 0.95)
		sounded.emit("burst", 0.0, 1.0)
		_bring(_arm.at, 0.30)


## It is hers from here on, and comes `from` there, where it is so much smaller.
func _bring(from: Vector3, small: float) -> void:
	state = COMING
	_time = 0.0
	_holder.visible = true
	_start = Transform3D(Basis.from_euler(Vector3(-0.9, 0.35, 0.5)).scaled(Vector3.ONE * small), from)
	_holder.transform = _start
	fetched.emit()


func _come_up(step: float) -> void:
	var share := clampf(_time / COMES_UP, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - share, 3.0)
	_place_holder(eased, _start)
	_let_go(step, _time)
	(_behind.material as ShaderMaterial).set_shader_parameter(&"away", smoothstep(0.0, 1.0, share))
	if share >= 1.0:
		_arm.behind_glass({})
		state = HELD
		_time = 0.0


## Her hand, `since` it had the thing out of the glass: it goes with it for a moment, opens, and is taken back.
func _let_go(step: float, since: float) -> void:
	if not _arm.visible:
		return
	_arm.effort = 0.0
	if _arm.at.z > 0.045:
		_arm.behind_glass({})
	if since < LETS_GO:
		_arm.way = "hold" if _sheet else "show"
		_arm.go(step, _holder.transform * _grip_now(), _elbow_for(_arm.at), 300.0, 30.0)
		return
	_arm.way = "rest"
	var below := _plane(Vector2(1680.0, 1420.0), 0.10)
	_arm.go(step, below, _elbow_for(below), 90.0, 15.0)
	if since >= LETS_GO + IS_GONE:
		_arm.visible = false


func _hold(step: float) -> void:
	_still += step
	_turn += _turn_speed * step
	_turn_speed *= exp(-step * 9.0)
	if _sheet:
		_turn = _turn.clamp(-SHEET_TURNS, SHEET_TURNS)
		if _still > 2.6:
			_turn = _turn.lerp(Vector2.ZERO, 1.0 - exp(-step * 1.6))
	elif _long:
		_turn.x = clampf(_turn.x, -LONG_TURNS, LONG_TURNS)
	else:
		_turn.y = clampf(_turn.y, -BODY_TILTS, BODY_TILTS)
	_closer = lerpf(_closer, _closer_goal, 1.0 - exp(-step * 8.0))
	_place_holder(1.0, _start)


func _go_away(step: float) -> void:
	var share := clampf(_time / GOES_AWAY, 0.0, 1.0)
	var eased := share * share
	var below := Transform3D(Basis.from_euler(Vector3(-0.8, -0.3, -0.7)).scaled(Vector3.ONE * 0.6), _plane(Vector2(1420.0, 1240.0), 0.06))
	_holder.transform = _start.interpolate_with(below, eased)
	(_behind.material as ShaderMaterial).set_shader_parameter(&"away", 1.0 - smoothstep(0.0, 1.0, share))
	if share >= 1.0:
		vanish()
		closed.emit()


## `share` of the way from `start` to where it is looked at.
func _place_holder(share: float, start: Transform3D) -> void:
	var sway := Vector3(0.012 * sin(_age * 0.9), 0.016 * sin(_age * 0.7 + 1.0), 0.010 * sin(_age * 0.55))
	var at := _plane((SHEET_AT if _sheet else HELD_AT) + Vector2(sin(_age * 0.8) * 3.0, cos(_age * 1.1) * 3.0), _out + CLOSER * _closer)
	if _sheet:
		var there := Transform3D(Basis.from_euler(Vector3(_turn.y, _turn.x, 0.0) + sway + Vector3(-0.10, 0.10, 0.02)), at)
		_turner.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * GROWN), Vector3.ZERO)
		_holder.transform = start.interpolate_with(there, share)
		return
	# What is long rolls about itself and leans a little; any other body turns.
	var turned := Basis(Vector3.UP, _turn.x) * Basis(Vector3.BACK, LONG_LEANS) * Basis(Vector3.RIGHT, _turn.y) if _long else Basis(Vector3.RIGHT, _turn.y) * Basis(Vector3.UP, _turn.x)
	_turner.transform = Transform3D(turned.scaled(Vector3.ONE * GROWN), Vector3.ZERO)
	_holder.transform = start.interpolate_with(Transform3D(Basis.from_euler(sway), at), share)


func _grip_now() -> Vector3:
	return Basis(Vector3.UP, _turn.x) * Basis(Vector3.BACK, LONG_LEANS) * _grip if _long else _grip


func _plane(point: Vector2, out: float) -> Vector3:
	var canvas := _canvas_size()
	var flat := Vector2(point.x - canvas.x * 0.5, canvas.y * 0.5 - point.y) * METRE * (EYE_DISTANCE - out) / EYE_DISTANCE
	return Vector3(flat.x, flat.y, out)


func _elbow_for(at: Vector3) -> Vector3:
	var base := _plane(ELBOW, ELBOW_DEPTH) if state == HELD else _plane(ELBOW_AT_GLASS, 0.21)
	return Vector3(base.x + (at.x - base.x) * 0.26, base.y + (at.y - base.y) * 0.22, base.z)
