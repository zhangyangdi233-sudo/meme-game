extends TextureRect
## Something with words on it, before the eyes to be read. The page stands in a small world of its own with one lamp over her
## shoulder; the room behind it is out of focus. Nobody's hand is seen while it is only looked at (planner, 2026-12-27); hers comes
## when a word is pointed at. That is torn out of it for good: the fingers close on its right end, the paper gathers under them,
## gives way bite by bite, and what is left springs back.
##
## Every page is a line of `content/words/readables.json` and nothing else: any floor may have as many as it likes.

const Arm = preload("res://scripts/words/word_arm.gd")
const Paper = preload("res://scripts/words/word_paper.gd")
const LEAF := preload("res://shaders/words_leaf.gdshader")
const FLAP := preload("res://shaders/words_flap.gdshader")
const TURN := preload("res://shaders/words_turn.gdshader")
const BEHIND := preload("res://shaders/words_behind.gdshader")

## A word is off: {"text", "sense", "number", "face", "ink", "from"}. Then: it is in the notebook.
signal torn(word: Dictionary)
signal stored()
## The thing was put back.
signal closed()
signal sounded(what: String, loud: float, pitch: float)

const METRE := 0.00052
const EYE_DISTANCE := 0.62
## How large a page of each kind is held: canvas pixels to one of its own.
const SCALES := {"news": 0.82, "book": 0.74, "leaflet": 0.84, "chart": 0.72, "notice": 0.72}
const FOLDS := {"": 0, "cross": 1, "thirds": 2}
const ELBOW := Vector2(2080.0, 1380.0)
const ELBOW_DEPTH := 0.17
## Where her hand goes when no word is pointed at, and from where on it is out of the picture (canvas).
const BELOW := Vector2(1640.0, 1420.0)
const OUT_OF_IT := Vector2(1600.0, 1240.0)
const COMES_IN := 0.55
const GOES_IN := 0.34
## A word comes off by itself after this long between the fingers; pulling (canvas pixels) is quicker.
const TEAR_SECONDS := 0.95
const TEAR_LENGTH := 210.0
## Up to here the paper only gathers, and let go it lies flat again. After it nothing brings it back.
const FIRST_BITE := 0.34
## So near the word (metres) the fingers have it. Whoever presses sooner waits for them: the paper is drawn to nothing that is not there.
const HAS_IT := 0.05
const SHOWN_SECONDS := 1.0
const TURN_SECONDS := 0.62
## How far the wheel brings a page towards her eyes.
const CLOSEST := 0.21

enum {AWAY, COMING, OPEN, PULLING, SHOWING, GOING}

var state := AWAY
var id := ""
var number := 0
var locale := "zh"
## 0..1 how bright the place is.
var daylight := 1.0

var _view: SubViewport
var _camera: Camera3D
var _paper: Paper
var _behind: ColorRect
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _air: Environment
var _right: Arm
var _holder: Node3D
var _page: MeshInstance3D
var _under: MeshInstance3D
var _cover: MeshInstance3D
var _flap: MeshInstance3D
var _crumbs: CPUParticles3D
var _leaf_ink: ShaderMaterial
var _under_ink: ShaderMaterial
var _flap_ink: ShaderMaterial
var _turner: MeshInstance3D
var _turn_ink: ShaderMaterial

var _time := 0.0
var _age := 0.0
var _unit := 0.0004
var _scale := 0.8
var _fold := 0
var _from := Vector2(800.0, 700.0)
var _pointer := Vector2(800.0, 450.0)
var _still := 0.0
var _place := Vector2(800.0, 450.0)
var _at_word := -1
var _looked := Vector4.ZERO
var _looking := 0.0
var _pressed := false
var _drag := 0.0
var _amount := 0.0
var _bites: Array[Vector2] = []
var _bitten := 0
var _front := 0.0
var _front_goal := 0.0
var _piece := Vector4.ZERO
var _pinched := Vector2.ZERO
var _loose := 0.0
var _flutter := 0.0
var _limp := 1.0
var _grip := Vector2.ZERO
var _pull := Vector3.ZERO
var _reach := 150.0
var _wrinkle := 0.0
var _tilt := Vector3.ZERO
var _tilt_speed := Vector3.ZERO
var _trail := Vector3.ZERO
var _trail_speed := Vector3.ZERO
var _grows := 1.0
## 0..1: she brings it nearer to her eyes, to tear at `_near_at` (canvas).
var _near := 0.0
var _near_at := Vector2(760.0, 470.0)
var _hurry := 1.0
## 0..1 on that way, and where she wants it.
var _closer := 0.0
var _closer_goal := 0.0
var _word := {}
## A leaf goes over: seconds since, and which way.
var _turning := -1.0
var _turns_back := false


func _init() -> void:
	name = "WordReading"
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
	_view.positional_shadow_atlas_size = 4096
	_view.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	texture = _view.get_texture()
	# Inside the view, so that it is printed before the view is drawn.
	_paper = Paper.new()
	_view.add_child(_paper)
	_air = Environment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color(0, 0, 0, 0)
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = Color(0.74, 0.70, 0.62)
	var world := WorldEnvironment.new()
	world.environment = _air
	_view.add_child(world)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 0.0, EYE_DISTANCE)
	_camera.near = 0.03
	_camera.far = 3.0
	_view.add_child(_camera)
	_lamp = SpotLight3D.new()
	_lamp.look_at_from_position(Vector3(-0.30, 0.56, 0.60), Vector3(0.03, -0.03, 0.0))
	_lamp.light_color = Color(1.0, 0.955, 0.885)
	_lamp.spot_range = 2.2
	_lamp.spot_angle = 38.0
	_lamp.spot_angle_attenuation = 1.25
	_lamp.spot_attenuation = 0.9
	_lamp.light_size = 0.022
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.02
	_lamp.shadow_normal_bias = 0.6
	_view.add_child(_lamp)
	_fill = DirectionalLight3D.new()
	# The paper has the lamp alone; the back of her hand is turned away from it and needs a little of its own.
	_fill.look_at_from_position(Vector3(0.55, 0.35, 0.9), Vector3.ZERO)
	_fill.light_color = Color(1.0, 0.93, 0.84)
	_fill.light_cull_mask = Arm.SKIN_LAYER
	_view.add_child(_fill)
	_holder = Node3D.new()
	_view.add_child(_holder)
	_cover = MeshInstance3D.new()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.16, 0.075, 0.06)
	cloth.roughness = 0.85
	_cover.material_override = cloth
	_holder.add_child(_cover)
	_under_ink = _ink_of(LEAF)
	_under = _part(_under_ink)
	_leaf_ink = _ink_of(LEAF)
	_page = _part(_leaf_ink)
	_flap_ink = _ink_of(FLAP)
	_flap = _part(_flap_ink)
	_turn_ink = _ink_of(TURN)
	_turner = _part(_turn_ink)
	_turner.visible = false
	_right = Arm.new()
	_view.add_child(_right)
	_crumbs = CPUParticles3D.new()
	_crumbs.emitting = false
	_crumbs.one_shot = true
	_crumbs.amount = 16
	_crumbs.lifetime = 1.1
	_crumbs.explosiveness = 0.92
	_crumbs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_crumbs.direction = Vector3(0.1, 0.1, 1.0)
	_crumbs.spread = 65.0
	_crumbs.initial_velocity_min = 0.02
	_crumbs.initial_velocity_max = 0.17
	_crumbs.gravity = Vector3(0.0, -0.55, 0.0)
	_crumbs.damping_min = 0.10
	_crumbs.damping_max = 0.25
	_crumbs.angular_velocity_min = -500.0
	_crumbs.angular_velocity_max = 500.0
	_crumbs.particle_flag_rotate_y = true
	_crumbs.scale_amount_min = 0.25
	_crumbs.scale_amount_max = 1.0
	var crumb := QuadMesh.new()
	crumb.size = Vector2(0.0016, 0.0011)
	var dust := StandardMaterial3D.new()
	dust.albedo_color = Color(0.93, 0.91, 0.85)
	dust.cull_mode = BaseMaterial3D.CULL_DISABLED
	crumb.material = dust
	_crumbs.mesh = crumb
	_view.add_child(_crumbs)
	_size_view()
	resized.connect(_size_view)


## Whether anything on this page can be torn out at all.
func has_words() -> bool:
	return _paper != null and not _paper.words.is_empty()


func _ink_of(shader: Shader) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	return made


func _part(ink: ShaderMaterial) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.material_override = ink
	made.custom_aabb = AABB(Vector3(-0.7, -0.7, -0.3), Vector3(1.4, 1.4, 0.9))
	_holder.add_child(made)
	return made


func _size_view() -> void:
	var canvas := _canvas_size()
	_view.size = Vector2i(canvas * _sharp())
	_camera.fov = rad_to_deg(2.0 * atan(canvas.y * METRE * 0.5 / EYE_DISTANCE))


func _sharp() -> float:
	return clampf(float(get_window().size.y) / _canvas_size().y, 0.75, 1.6) if is_inside_tree() and get_window() != null else 1.0


func _canvas_size() -> Vector2:
	return size if size.x > 1.0 else Vector2(1600.0, 900.0)


# --- what it is told ------------------------------------------------------------------------------------------------------


func is_up() -> bool:
	return state != AWAY


## Whether the fingers are at a word just now.
func is_tearing() -> bool:
	return state in [PULLING, SHOWING]


## Takes up `of` and holds its page `at_page` before the eyes; it comes from `from` on the canvas. `gone` are the words that
## are torn out of it already.
func open(of: String, at_page: int, in_locale: String, from: Vector2, gone: Array) -> bool:
	id = of
	locale = in_locale
	_from = from
	if not _show_page(at_page, gone):
		return false
	state = COMING
	_pressed = false
	_time = 0.0
	# Until the mouse moves nothing is pointed at.
	_still = INF
	_pointer = Vector2(860.0, 330.0)
	_at_word = -1
	_looking = 0.0
	_flutter = 1.0
	_loose = 0.0
	_place = _place_for(_pointer)
	visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_size_view()
	_right.visible = false
	_stand_page(0.0)
	sounded.emit("paper", 0.0, 0.94)
	return true


## The wheel: nearer to her eyes, or away.
func lean_in(by: float) -> void:
	if state == OPEN:
		_closer_goal = clampf(_closer_goal + by, 0.0, 1.0)


func page_count() -> int:
	return Paper.page_count(id)


## Another page of the same thing.
func turn_to(at_page: int, gone: Array) -> bool:
	if state != OPEN or _turning >= 0.0 or at_page < 0 or at_page >= page_count() or at_page == number:
		return false
	_turns_back = at_page < number
	var before := ImageTexture.create_from_image(_paper.texture().get_image())
	_show_page(at_page, gone)
	_at_word = -1
	_looking = 0.0
	_flutter = 0.4
	_turning = 0.0
	var half := PlaneMesh.new()
	half.orientation = PlaneMesh.FACE_Z
	half.size = Vector2(0.1, 0.1)
	half.subdivide_width = 40
	half.subdivide_depth = 12
	_turner.mesh = half
	_turner.visible = true
	_turn_ink.set_shader_parameter(&"before", before)
	_turn_ink.set_shader_parameter(&"back_again", 1.0 if _turns_back else 0.0)
	_leaf_ink.set_shader_parameter(&"before", before)
	_turn_page(0.0)
	_tilt_speed += Vector3(0.0, 0.9 if _turns_back else -0.9, 0.0)
	sounded.emit("paper", -2.0, 1.12)
	return true


func _turn_page(step: float) -> void:
	_turning += step
	var share := clampf(_turning / TURN_SECONDS, 0.0, 1.0)
	share = share * share * (3.0 - 2.0 * share)
	_turn_ink.set_shader_parameter(&"turned", 1.0 - share if _turns_back else share)
	_leaf_ink.set_shader_parameter(&"half_before", 1.0 if _turns_back else -1.0)
	if _turning >= TURN_SECONDS:
		_turning = -1.0
		_turner.visible = false
		_leaf_ink.set_shader_parameter(&"half_before", 0.0)
		_flutter = maxf(_flutter, 0.35)


func close() -> void:
	if state in [AWAY, GOING]:
		return
	# What has begun to tear is hers.
	if state == PULLING and _bitten > 0:
		_come_off()
	if state == SHOWING:
		_finish_piece()
	state = GOING
	_time = 0.0
	_pressed = false
	_let_paper_go()
	sounded.emit("paper", -4.0, 0.86)


## At once, with nothing to be seen.
func vanish() -> void:
	state = AWAY
	visible = false
	_pressed = false
	_flap.visible = false
	_turner.visible = false
	_turning = -1.0
	_leaf_ink.set_shader_parameter(&"half_before", 0.0)
	_word = {}
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func move(by: Vector2) -> void:
	if state == PULLING:
		_drag += by.length()
		return
	_still = 0.0
	_pointer = (_pointer + by).clamp(Vector2(30.0, 30.0), _canvas_size() - Vector2(30.0, 30.0))


## The fingers close on the word they are at.
func press() -> bool:
	_pressed = true
	if state == SHOWING:
		_hurry = 2.6
		return false
	if state != OPEN or _at_word < 0 or _turning >= 0.0:
		return false
	if is_inf(_still):
		# The page has only just been opened and nobody has pointed at anything: first it is shown which word is meant.
		_still = 0.0
		return false
	_begin()
	return true


func release() -> void:
	_pressed = false
	if state == PULLING and _bitten == 0:
		_let_paper_go()
		state = OPEN
		sounded.emit("paper", -12.0, 1.35)


# --- the page ---------------------------------------------------------------------------------------------------------------


func _show_page(at_page: int, gone: Array) -> bool:
	var entry := Paper.readable(id)
	_scale = SCALES.get(entry.get("look", "news"), 0.8)
	if not _paper.lay_out(id, at_page, locale, clampf(_scale * _sharp() * 1.5, 1.0, 1.8), gone):
		return false
	number = at_page
	_unit = _scale * METRE
	var spread := bool(entry.get("spread", false))
	_fold = 3 if spread else int(FOLDS.get(str(entry.get("fold", "")), 0))
	var page: Vector2 = _paper.size
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = page * _unit
	sheet.subdivide_width = int(page.x / 11.0)
	sheet.subdivide_depth = int(page.y / 11.0)
	_page.mesh = sheet
	_under.mesh = sheet
	_under.visible = spread
	_cover.visible = spread
	if spread:
		var board := BoxMesh.new()
		board.size = Vector3((page.x * 1.03 + 44.0) * _unit, (page.y * 1.03 + 40.0) * _unit, 0.005)
		_cover.mesh = board
		_cover.position = Vector3(0.0, -3.0 * _unit, -0.0225)
		_under.position = Vector3(0.0, -3.0 * _unit, -0.0024)
		_under.scale = Vector3(1.007, 1.006, 1.0)
	for ink: ShaderMaterial in [_leaf_ink, _under_ink, _flap_ink, _turn_ink]:
		ink.set_shader_parameter(&"print", _paper.texture())
		ink.set_shader_parameter(&"page", page)
		ink.set_shader_parameter(&"unit", _unit)
		ink.set_shader_parameter(&"fold", _fold)
		ink.set_shader_parameter(&"stock", _paper.look["stock"])
		ink.set_shader_parameter(&"seed", float(absi(id.hash()) % 61))
		ink.set_shader_parameter(&"creased", {"news": 0.85, "leaflet": 0.6, "chart": 0.42, "notice": 0.5, "book": 0.22}.get(_paper.kind, 0.5))
		ink.set_shader_parameter(&"sheen", {"leaflet": 0.5, "notice": 0.25}.get(_paper.kind, 0.0))
		ink.set_shader_parameter(&"open", 0.0)
	_leaf_ink.set_shader_parameter(&"deckle", 1.0 if _paper.kind == "news" else 0.25)
	_under_ink.set_shader_parameter(&"beneath", 1.0)
	_limp = {"news": 1.15, "leaflet": 0.75, "chart": 0.55, "notice": 0.5, "book": 0.35}.get(_paper.kind, 0.8)
	_flap.visible = false
	_word = {}
	return true


## Where the middle of the page is on the canvas while the pointer is at `at`: what is taller than the picture goes by.
func _place_for(at: Vector2) -> Vector2:
	var canvas := _canvas_size()
	var half := _paper.size * _seen_scale() * 0.5
	var middle := canvas.x * 0.5 - (30.0 if _fold != 3 else 0.0)
	if half.x * 2.0 > canvas.x - 160.0:
		middle = lerpf(80.0 + half.x, canvas.x - 80.0 - half.x, smoothstep(0.12, 0.88, at.x / canvas.x))
	var top := 42.0 + half.y
	var foot := canvas.y - 74.0 - half.y
	if foot >= top:
		return Vector2(middle, canvas.y * 0.5 - 14.0)
	return Vector2(middle, lerpf(top, foot, smoothstep(0.16, 0.84, at.y / canvas.y)))


## Dots of the canvas to a pixel of the page.
func _seen_scale() -> float:
	return _scale * EYE_DISTANCE / (EYE_DISTANCE - CLOSEST * _closer)


## How a sheet of paper stands: the same as `words_leaf.gdshaderinc`, to know where the fingers have to be.
func _leaf(at: Vector2, pulled := true) -> Vector3:
	var page: Vector2 = _paper.size
	var c := at - page * 0.5
	var f := c / (page * 0.5)
	var p := Vector3(c.x, -c.y, 0.0) * _unit
	match _fold:
		1:
			p.z += -0.020 * _soft(f.x, 0.02) + 0.013 * _soft(f.y, 0.02) + 0.006 * f.x * f.y
		2:
			var t := at.y / page.y * 3.0
			p.z += 0.013 * (_soft(t - 1.0, 0.03) - _soft(t - 2.0, 0.03)) - 0.008 * (t - 1.5)
		3:
			var a := absf(f.x)
			p.z += 0.034 * (1.0 - exp(-a * 7.0)) - 0.020 * a * a - 0.016
			p.x *= 1.0 - 0.012 * exp(-a * 5.0)
	var free := 0.35 + 0.65 * smoothstep(-0.8, 1.0, f.x)
	p.z += _limp * free * (0.0040 * sin(at.x * 0.0058 + _age * 0.9 + 1.3 * sin(at.y * 0.0041)) + 0.0030 * sin(at.y * 0.0069 - _age * 0.7 + at.x * 0.0031))
	p.z += _flutter * free * 0.006 * sin(at.x * 0.013 - _age * 19.0 + at.y * 0.006)
	if pulled:
		var r := (at - _grip).length() / _reach
		p.x += _pull.x * exp(-r * r * 0.8)
		p.y += _pull.y * exp(-r * r * 0.8)
		p.z += _pull.z * exp(-r * 1.45)
	return p


static func _soft(x: float, r: float) -> float:
	return sqrt(x * x + r * r) - r


## The point of the page (its own pixels) that is seen at `point` of the canvas, and the other way round.
func _page_at(point: Vector2) -> Vector2:
	var at := (point - _place) / _seen_scale() + _paper.size * 0.5
	for turn in 2:
		at += (point - _seen(_holder.transform * _leaf(at, false))) / _seen_scale()
	return at


func _seen(place: Vector3) -> Vector2:
	var near := EYE_DISTANCE / maxf(0.05, EYE_DISTANCE - place.z) / METRE
	return Vector2(place.x, -place.y) * near + _canvas_size() * 0.5


func _plane(point: Vector2, out: float) -> Vector3:
	var flat := (point - _canvas_size() * 0.5) * METRE * (EYE_DISTANCE - out) / EYE_DISTANCE
	return Vector3(flat.x, -flat.y, out)


func _elbow_for(at: Vector3) -> Vector3:
	var base := _plane(ELBOW, ELBOW_DEPTH)
	return Vector3(base.x + (at.x - base.x) * 0.42, base.y + (at.y - base.y) * 0.26, base.z)


# --- the tear -----------------------------------------------------------------------------------------------------------------


func _begin() -> void:
	state = PULLING
	_time = 0.0
	_drag = 0.0
	_amount = 0.0
	_bitten = 0
	_word = _paper.words[_at_word]
	var shape := _paper.outline(_at_word)
	_piece = shape["piece"]
	_pinched = Vector2(_piece.x + _piece.z - 3.0, _piece.y + _piece.w * 0.45)
	_near_at = _seen(_holder.transform * _leaf(Vector2(_piece.x, _piece.y)))
	_front = _piece.x + _piece.z + 14.0
	_front_goal = _front
	_grip = _pinched
	_reach = clampf(_piece.z * 1.5 + 70.0, 110.0, 230.0)
	_loose = 0.0
	_grows = 1.0
	_hurry = 1.0
	_trail = Vector3.ZERO
	_trail_speed = Vector3.ZERO
	# Paper gives way in jerks, no two the same.
	_bites.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = _at_word * 7 + 3
	var many := clampi(roundi(_piece.z * 2.0 / 46.0), 3, 6)
	for index in many:
		var share := (index + 1.0) / many
		_bites.append(Vector2(lerpf(FIRST_BITE, 1.0, index / float(many - 1)) + (dice.randf_range(-0.035, 0.035) if index > 0 and index < many - 1 else 0.0),
				1.0 if index == many - 1 else share + dice.randf_range(-0.30, 0.30) / many))
	for ink: ShaderMaterial in [_leaf_ink, _flap_ink]:
		ink.set_shader_parameter(&"piece", _piece)
		ink.set_shader_parameter(&"piece_seed", shape["seed"])
		ink.set_shader_parameter(&"piece_rough", shape["rough"])
		ink.set_shader_parameter(&"front", _front)
		ink.set_shader_parameter(&"open", 0.0)
	var area := Rect2(_piece.x - _piece.z, _piece.y - _piece.w, _piece.z * 2.0, _piece.w * 2.0).grow(16.0)
	var scrap := PlaneMesh.new()
	scrap.orientation = PlaneMesh.FACE_Z
	scrap.size = Vector2(0.1, 0.1)
	scrap.subdivide_width = clampi(int(area.size.x / 4.0), 12, 90)
	scrap.subdivide_depth = clampi(int(area.size.y / 5.0), 6, 40)
	_flap.mesh = scrap
	_flap_ink.set_shader_parameter(&"area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	_flap_ink.set_shader_parameter(&"pinched", _pinched)
	_flap_ink.set_shader_parameter(&"loose", 0.0)
	_flap_ink.set_shader_parameter(&"grows", 1.0)
	_flap.visible = false
	_come_up()
	sounded.emit("grip", -5.0, 1.1)


## The paper lies flat again where nothing holds it.
func _let_paper_go() -> void:
	_word = {}
	_flap.visible = false
	_leaf_ink.set_shader_parameter(&"open", 0.0)
	_flutter = maxf(_flutter, 0.7)


func _pulling(step: float) -> void:
	var has_it := _time > 0.0 or (_holder.transform.affine_inverse() * _right.at).distance_to(_leaf(_pinched, false)) < HAS_IT
	if has_it:
		_time += step
	# Once it has begun to tear it goes on by itself.
	var driven := has_it and (_pressed or _bitten > 0)
	if driven:
		_amount = maxf(_amount, maxf((_time - 0.08) / TEAR_SECONDS, _drag / TEAR_LENGTH))
	var amount := clampf(_amount, 0.0, 1.0)
	if _bitten < _bites.size() and amount >= _bites[_bitten].x and _front - _front_goal < 6.0:
		_bite()
	_front = lerpf(_front, _front_goal, 1.0 - exp(-step * 46.0))
	var goal: Vector3
	var strain := amount / FIRST_BITE if _bitten == 0 else 1.0
	if _bitten == 0:
		# It gathers: up under the fingers, drawn in from all round.
		var ease_in := 1.0 - pow(1.0 - minf(strain, 1.0), 2.0)
		goal = _leaf(_pinched, false) + Vector3(0.006 * ease_in, 0.004 * ease_in, 0.004 + 0.030 * ease_in)
		_wrinkle = lerpf(_wrinkle, 0.0042 * ease_in, 1.0 - exp(-step * 16.0))
	else:
		var before := _bites[_bitten - 1].x
		var next := _bites[_bitten].x if _bitten < _bites.size() else 1.0
		var tight := clampf((amount - before) / maxf(next - before, 0.01), 0.0, 1.0)
		var share := clampf((_piece.x + _piece.z - _front) / (_piece.z * 2.0), 0.0, 1.0)
		var length := maxf(_pinched.x - _front, 4.0) * _unit
		var way := Vector3(0.80, 0.02, 0.60).lerp(Vector3(0.50, 0.22, 0.84), share).normalized()
		goal = _leaf(Vector2(_front, _pinched.y)) + way * length * (0.90 + 0.07 * tight)
		goal.z = maxf(goal.z, _leaf(_pinched, false).z + 0.016)
		_wrinkle = lerpf(_wrinkle, 0.0008 + 0.0020 * tight, 1.0 - exp(-step * 20.0))
	_right.way = "tear"
	_right.effort = strain
	var turned := clampf((_piece.x + _piece.z - _front) / (_piece.z * 2.0), 0.0, 1.0) if _bitten > 0 else 0.0
	_right.lean = _right.lean.slerp(Quaternion(Vector3.BACK, -0.10 * minf(strain, 1.0) - 0.34 * turned) * Quaternion(Vector3.RIGHT, 0.10 * minf(strain, 1.0) + 0.30 * turned), 1.0 - exp(-step * 14.0))
	var world := _holder.transform * goal
	_right.go(step, world, _elbow_for(world), 420.0 if _bitten == 0 else 330.0, 36.0 if _bitten == 0 else 27.0)
	var held := _holder.transform.affine_inverse() * _right.at
	if _bitten == 0:
		var from := _leaf(_pinched, false)
		_grip = _pinched
		_pull = (held - from) * smoothstep(0.0, 0.09, _time)
	else:
		# The paper stands up along the tear, higher the harder it is drawn.
		var before := _bites[_bitten - 1].x
		var next := _bites[_bitten].x if _bitten < _bites.size() else 1.0
		var tight := clampf((amount - before) / maxf(next - before, 0.01), 0.0, 1.0)
		_grip = _grip.lerp(Vector2(maxf(_front, _piece.x - _piece.z), _piece.y), 1.0 - exp(-step * 30.0))
		_pull = _pull.lerp(Vector3(0.001, 0.001, 0.004 + 0.013 * tight), 1.0 - exp(-step * 24.0))
		_flap_ink.set_shader_parameter(&"held", held)
		_flap_ink.set_shader_parameter(&"along", Vector3(0.80, 0.20, 0.56).normalized())
		_flap_ink.set_shader_parameter(&"up", Vector3(-0.16, 0.98, 0.05).normalized())
	_tilt_speed += Vector3(-0.35, 0.55, 0.0) * strain * step * 2.0
	if _bitten >= _bites.size() and _front < _piece.x - _piece.z + 2.0:
		_come_off()


## A little of it gives way.
func _bite() -> void:
	if _bitten == 0:
		_flap.visible = true
		_leaf_ink.set_shader_parameter(&"open", 1.0)
	_front_goal = lerpf(_piece.x + _piece.z + 14.0, _piece.x - _piece.z - 14.0, _bites[_bitten].y)
	_bitten += 1
	_flutter = maxf(_flutter, 0.75)
	_right.speed += Vector3(0.10, 0.06, 0.26)
	_tilt_speed += Vector3(0.30, -0.42, 0.12 * (1.0 if _bitten % 2 == 0 else -1.0))
	var place := _holder.transform * _leaf(Vector2(_front_goal, _piece.y))
	_crumbs.position = place
	_crumbs.emission_box_extents = Vector3(0.010, _piece.w * _unit, 0.001)
	_crumbs.restart()
	_crumbs.emitting = true
	sounded.emit("rip_bit" if _bitten < _bites.size() else "rip", -2.0 if _bitten < _bites.size() else 0.0, 0.92 + 0.05 * ((_bitten * 3) % 5))


## Off. What is left of the page swings back; the piece hangs from the fingers.
func _come_off() -> void:
	state = SHOWING
	_time = 0.0
	_right.effort = 0.0
	_right.speed += Vector3(0.05, 0.10, 0.42)
	_trail_speed = Vector3(-0.10, -0.05, -0.16)
	_flutter = 1.5
	_tilt_speed += Vector3(0.9, -1.1, 0.1)
	torn.emit({"text": _word["text"], "sense": _word["sense"], "number": _word["number"], "face": _word["face"], "ink": (_word["ink"] as Color).to_html(false), "from": _paper.look["from"]})


func _showing(step: float) -> void:
	if _pressed:
		_hurry = 2.6
	step *= _hurry
	_time += step
	_loose = move_toward(_loose, 1.0, step * 9.0)
	_pull = _pull.lerp(Vector3.ZERO, 1.0 - exp(-step * 16.0))
	_wrinkle = lerpf(_wrinkle, 0.0, 1.0 - exp(-step * 10.0))
	# She looks at it for a moment, then it goes to the notebook.
	var going := smoothstep(0.42, 0.72, _time)
	var word_at := _seen(_holder.transform * _leaf(_pinched, false))
	_right.lean = _right.lean.slerp(Quaternion.IDENTITY, 1.0 - exp(-step * 5.0))
	# Never through the page, however near that is held.
	var before := _holder.position.z + 0.045
	var look := _plane(Vector2(clampf(word_at.x + 120.0, 760.0, 1240.0), clampf(word_at.y + 10.0, 260.0, 600.0)), maxf(0.225 + 0.12 * _near, before))
	var goal := look.lerp(_plane(Vector2(1330.0, 1040.0), maxf(0.08, before)), going)
	_right.way = "tear" if going <= 0.0 else "pinch"
	_right.go(step, goal, _elbow_for(goal), lerpf(190.0, 84.0, going), lerpf(21.0, 14.5, going))
	var legible := clampf(62.0 / (float(_word.get("size", 60)) * _scale), 1.12, 1.9)
	_grows = lerpf(_grows, legible if _time < 0.44 else 0.55, 1.0 - exp(-step * 8.0))
	_trail_speed += (-_trail * 260.0 - _trail_speed * 11.0 - _right.speed * 2.6) * step
	_trail = (_trail + _trail_speed * step).limit_length(0.030)
	var back := _holder.transform.affine_inverse()
	_flap_ink.set_shader_parameter(&"loose", smoothstep(0.0, 1.0, _loose))
	_flap_ink.set_shader_parameter(&"held", back * _right.at)
	_flap_ink.set_shader_parameter(&"grows", _grows)
	_flap_ink.set_shader_parameter(&"along", Vector3(0.96, 0.16 - 0.5 * going, 0.20 * (1.0 - going)).normalized())
	_flap_ink.set_shader_parameter(&"up", Vector3(-0.16 + 0.5 * going, 0.97, 0.10).normalized())
	_flap_ink.set_shader_parameter(&"curl", 0.010 + 0.004 * sin(_age * 7.0))
	_flap_ink.set_shader_parameter(&"trail", back.basis * _trail)
	if _time >= SHOWN_SECONDS:
		_finish_piece()
		state = OPEN
		_still = 0.0


## The hole is printed into the page for good, and the piece is gone from the hand.
func _finish_piece() -> void:
	if _word.is_empty():
		return
	_paper.tear_out(int(_word["number"]))
	_word = {}
	_flap.visible = false
	_leaf_ink.set_shader_parameter(&"open", 0.0)
	_hurry = 1.0
	_at_word = -1
	stored.emit()


# --- every tick -------------------------------------------------------------------------------------------------------------------


## `gone` are the numbers of the words that are no longer on this page.
func advance(delta: float, gone: Array) -> void:
	if state == AWAY:
		return
	var step := minf(delta, 0.04)
	_age += step
	_still += step
	_flutter *= exp(-step * 3.4)
	if state != PULLING and state != SHOWING:
		_pull = _pull.lerp(Vector3.ZERO, 1.0 - exp(-step * 15.0))
		_wrinkle = lerpf(_wrinkle, 0.0, 1.0 - exp(-step * 7.0))
	_tilt_speed += (-_tilt * 150.0 - _tilt_speed * 11.0) * step
	_tilt += _tilt_speed * step
	if state in [COMING, GOING]:
		_time += step
	_stand_page(step)
	match state:
		PULLING:
			_pulling(step)
		SHOWING:
			_showing(step)
		OPEN:
			_hovering(step, gone)
		COMING:
			if _time >= COMES_IN:
				state = OPEN
		GOING:
			_take_back(step)
			if _time >= GOES_IN:
				vanish()
				closed.emit()
				return
	_give(step)


func _stand_page(step: float) -> void:
	_closer = lerpf(_closer, _closer_goal, 1.0 - exp(-step * 8.0))
	if state in [OPEN, COMING]:
		_place = _place.lerp(_place_for(_pointer), 1.0 - exp(-step * 7.0)) if step > 0.0 else _place_for(_pointer)
	# To tear she brings the place nearer to her eyes, and towards the middle.
	_near = lerpf(_near, 1.0 if state == PULLING or state == SHOWING and _time < 0.42 else 0.0, 1.0 - exp(-step * (5.5 if state == PULLING else 4.0)))
	var here := _plane(_place, CLOSEST * _closer)
	if _near > 0.001:
		var wanted := _near_at.lerp(Vector2(720.0, 450.0), 0.45)
		# The smaller the word, the nearer.
		var close_by := lerpf(0.25, 0.15, clampf((_piece.z * _scale - 18.0) / 60.0, 0.0, 1.0))
		close_by = maxf(close_by, CLOSEST * _closer)
		var out := lerpf(CLOSEST * _closer, close_by, _near)
		var spot := _holder.basis * _leaf(Vector2(_piece.x, _piece.y), false)
		here = here.lerp(_plane(wanted, close_by) - Vector3(spot.x, spot.y, 0.0), _near)
		here.z = out
	var turn := Vector3(_tilt.x + 0.008 * sin(_age * 0.8), _tilt.y + 0.010 * sin(_age * 0.63 + 1.0), _tilt.z + 0.006 * sin(_age * 0.51))
	var there := 1.0
	if state == COMING:
		there = 1.0 - pow(1.0 - clampf(_time / COMES_IN, 0.0, 1.0), 3.0)
	elif state == GOING:
		there = 1.0 - pow(clampf(_time / GOES_IN, 0.0, 1.0), 2.0)
	var from := _plane(_from, -0.35)
	_holder.position = from.lerp(here, there)
	_holder.rotation = Vector3(-1.05, 0.25, 0.32) * (1.0 - there) + turn
	_holder.scale = Vector3.ONE * lerpf(0.22, 1.0, there)
	(_behind.material as ShaderMaterial).set_shader_parameter(&"away", smoothstep(0.0, 1.0, there) if state != GOING else there)


## Nothing is pointed at: her hand leaves the picture.
func _take_back(step: float) -> void:
	if not _right.visible:
		return
	var below := _plane(BELOW, 0.05)
	_right.way = "rest"
	_right.idles = false
	_right.go(step, below, _elbow_for(below), 90.0, 15.0)
	if _right.at.y < _plane(OUT_OF_IT, 0.05).y:
		_right.visible = false


## The hand comes back into the picture from below, unless it is in it.
func _come_up() -> void:
	if not _right.visible:
		_right.enter(_plane(Vector2(1500.0, 1120.0), 0.05), _elbow_for(Vector3.ZERO), "rest")


func _hovering(step: float, gone: Array) -> void:
	if _turning >= 0.0:
		_turn_page(step)
		_take_back(step)
		_still = 0.0
		return
	var at := _page_at(_pointer)
	var found := -1
	var best := 46.0
	for index in _paper.words.size():
		if index in gone:
			continue
		var rect: Rect2 = _paper.words[index]["rect"]
		var off := (at - at.clamp(rect.position, rect.end)).length()
		if off < best:
			best = off
			found = index
	if found != _at_word:
		if found >= 0 and _at_word >= 0:
			_looking = 0.35
		_at_word = found
	if _at_word >= 0:
		var rect: Rect2 = _paper.words[_at_word]["rect"]
		_looked = Vector4(rect.get_center().x, rect.get_center().y, rect.size.x * 0.5 + 3.0, rect.size.y * 0.5 + 2.0)
	_looking = move_toward(_looking, 1.0 if _at_word >= 0 and _still < 6.0 else 0.0, step * 7.0)
	_flap.visible = false
	if _at_word < 0 or _still > 3.0:
		_take_back(step)
		return
	_come_up()
	# The open fingers wait at the word's right end, so that it can be read.
	var word: Rect2 = _paper.words[_at_word]["rect"]
	var goal := _holder.transform * (_leaf(Vector2(word.end.x + 14.0, word.get_center().y)) + Vector3(0.0, -0.001, 0.010))
	_right.way = "reach"
	_right.idles = true
	_right.go(step, goal, _elbow_for(goal), 230.0, 27.0)


## Hands the shaders how the paper stands now.
func _give(_step: float) -> void:
	for ink: ShaderMaterial in [_leaf_ink, _flap_ink, _under_ink, _turn_ink]:
		ink.set_shader_parameter(&"limp", _limp)
		ink.set_shader_parameter(&"phase", _age)
		ink.set_shader_parameter(&"flutter", _flutter)
		ink.set_shader_parameter(&"grip", _grip)
		ink.set_shader_parameter(&"pull", _pull if ink != _under_ink else Vector3.ZERO)
		ink.set_shader_parameter(&"reach", _reach)
		ink.set_shader_parameter(&"wrinkle", _wrinkle if ink != _under_ink else 0.0)
	_leaf_ink.set_shader_parameter(&"front", _front)
	_flap_ink.set_shader_parameter(&"front", _front)
	_leaf_ink.set_shader_parameter(&"looked", _looked)
	_leaf_ink.set_shader_parameter(&"looking", _looking if state in [OPEN, PULLING] and _bitten == 0 or state == OPEN else 0.0)
	_lamp.light_energy = 0.55 * daylight
	_fill.light_energy = 0.12 + 0.44 * daylight
	_air.ambient_light_energy = 0.12 + 0.22 * daylight
