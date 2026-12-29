extends TextureRect
## Emida's hand on the screen: it comes in from the lower right on an arm that has an elbow, takes a word by its edge
## between thumb and fingers, pulls until the last strand that holds it breaks and carries it off to the notebook. It lives
## in a small world of its own whose plane z = 0 is the screen (one canvas pixel is `METRE` wide there), so words can lie
## between its fingers.

const Arm = preload("res://scripts/words/word_arm.gd")
const PULL_SHADER := preload("res://shaders/words_pull.gdshader")
const SHEET_SHADER := preload("res://shaders/words_sheet.gdshader")
const Tile = preload("res://scripts/words/word_tile.gd")
const SCRAP_SHADER := preload("res://shaders/words_scrap.gdshader")

## The fingers have closed on the word; it has come off; it is in the notebook (or gone from the hand).
signal gripped()
signal torn()
signal stored()
## It slipped through the fingers.
signal slipped()
## One of the strands by which the word hung on its line gave way, or what held a tile to its wall.
signal strand_broke()
## The fingers went in through a glass, or came out of it again.
signal dipped()

const METRE := 0.00052
const EYE_DISTANCE := 0.62
const ELBOW := Vector2(2080.0, 1380.0)
const ELBOW_DEPTH := 0.17

## By how many strands a word hangs on its line, and how much of its right end lies between the fingers (canvas pixels).
const STRANDS := 5
const BITE := 13.0
## How the fingers get hold of a word: seconds until they have it, by the way it is taken. In his line and on a screen it is
## a word of light; a tile is levered off its wall; what was only heard hangs loose.
const CLOSES := {"grab": 0.11, "fish": 0.36, "pry": 0.24, "ear": 0.10}
## How deep they go in behind a glass, and how far a tile is levered open before it breaks off (radians).
const DEEP := -0.098
## What is behind a glass does not want to come. Up to this strain the hand only tugs at it, so many times a second and
## so far (canvas pixels); then it is drawn out like a strip of gum whose end still sticks to the glass.
const COMES_OUT := 0.55
const TUGS := 3.3
const TUG_BY := Vector2(34.0, -20.0)
## Where the fingers are when it is out and the moment it comes off, from where it lay (metres), and how long it is
## looked at before it goes to the notebook (seconds: from, until).
const DRAWN_TO := Vector3(0.098, -0.004, 0.205)
const SHOWN := Vector2(0.92, 1.24)
## How large its letters are then (canvas pixels in the plane of the glass, before they come nearer), and how wide it may be.
const SHOWN_TALL := 112.0
## So many dots (nine to a letter) hang over at its right end, for the fingers.
const HELD_BY := 6.0
const SHOWN_WIDE := 330.0
const LEVER := 0.82
## The last threads of glue go along with it a little: seconds after it came off until the first of them snaps, and each next.
const SNAPS := Vector2(0.05, 0.035)
## How tall (canvas pixels) a word has grown when it comes off, before it also comes nearer to the eye.
const GROWN := 88.0

enum {AWAY, REACHING, HELD, PULLING, CARRYING, LEAVING, GUIDED}

var state := AWAY
## Where it is to be (canvas) while it reaches or is guided, and how far towards the eye.
var target := Vector2(1200.0, 700.0)
var depth := 0.0
## 0..1 how bright the place is where the hand is held.
var daylight := 1.0
## How far the word has been drawn: 1 tears it.
var strain := 0.0

var _view: SubViewport
var _camera: Camera3D
var _arm: Arm
var _key: DirectionalLight3D
var _fill: DirectionalLight3D
var _age := 0.0
var _time := 0.0
var _pull_to := Vector2.ZERO
var _word: MeshInstance3D
var _word_ink: ShaderMaterial
var _word_view: SubViewport
var _word_at := Vector3.ZERO
var _word_size := Vector2.ZERO
var _word_tilt := 0.0
## What is held and how it comes: see `grip`.
var _how := {}
var _comes := "grab"
var _started := Quaternion.IDENTITY
var _turned := Quaternion.IDENTITY
var _hinge := Vector3.ZERO
var _lever := 0.0
var _swing := 0.0
var _swing_speed := 0.0
var _tile_skin: StandardMaterial3D
var _was_deep := false
## How far a word has come out from behind its glass (0..1), how long the hand has been at it, the tug it is in and how far that has moved it
## (canvas pixels), where its far end sticks, and how that lies to the fingers from the moment it came off.
var _out := 0.0
var _at_it := 0.0
var _tugs := -1
var _tug := Vector2.ZERO
var _sticks_at := Vector3.ZERO
var _off_from := Vector3.ZERO
var _lay := Vector2.ZERO
var _glassed := false
var _word_grows := 1.0
var _bite := BITE
var _glow := 0.0
var _glow_of := Color.WHITE
var _strands: MeshInstance3D
var _strand_lines: ImmediateMesh
## Each: {"on": where on the word (0..1), "root": where it hangs on, "holds": the strain it bears, "broken": seconds since}.
var _threads: Array[Dictionary] = []
var _trail := Vector3.ZERO
var _trail_speed := Vector3.ZERO
var _home := Vector2(1330.0, 1010.0)
var _sheet: MeshInstance3D
var _sheet_ink: ShaderMaterial
var _sheet_size := Vector2.ZERO
var _sheet_held := Vector2(0.97, 0.5)
var _sheet_place := Vector2.ZERO
var _sheet_laid := false
var _sheet_trail := Vector3.ZERO
var _sheet_curl := 0.02
## How it hangs from the fingers: turned by this much, and how far its free end bends away from the eye.
var _sheet_tilt := -0.10
var _sheet_bend := 0.045
var _sheet_front := 2.0


func _init() -> void:
	name = "EmidaHand"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	visible = false


func _ready() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	texture = _view.get_texture()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0, 0, 0, 0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.62, 0.60, 0.52)
	air.ambient_light_energy = 0.34
	var world := WorldEnvironment.new()
	world.environment = air
	_view.add_child(world)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 0.0, EYE_DISTANCE)
	_camera.near = 0.03
	_camera.far = 3.0
	_view.add_child(_camera)
	_key = DirectionalLight3D.new()
	_key.look_at_from_position(Vector3(-0.28, 0.92, 0.62), Vector3.ZERO)
	_key.light_color = Color(1.0, 0.955, 0.88)
	_view.add_child(_key)
	_fill = DirectionalLight3D.new()
	_fill.look_at_from_position(Vector3(0.9, -0.1, -0.35), Vector3.ZERO)
	_fill.light_color = Color(0.72, 0.86, 0.80)
	_view.add_child(_fill)
	_arm = Arm.new()
	_view.add_child(_arm)
	_word_ink = ShaderMaterial.new()
	_word_ink.shader = PULL_SHADER
	_word = MeshInstance3D.new()
	_word.material_override = _word_ink
	_word.visible = false
	_view.add_child(_word)
	_strand_lines = ImmediateMesh.new()
	_strands = MeshInstance3D.new()
	_strands.mesh = _strand_lines
	var gum := StandardMaterial3D.new()
	gum.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gum.vertex_color_use_as_albedo = true
	gum.cull_mode = BaseMaterial3D.CULL_DISABLED
	_strands.material_override = gum
	_view.add_child(_strands)
	_sheet_ink = ShaderMaterial.new()
	_sheet_ink.shader = SHEET_SHADER
	_sheet = MeshInstance3D.new()
	_sheet.material_override = _sheet_ink
	_sheet.visible = false
	_view.add_child(_sheet)
	_word_view = SubViewport.new()
	_word_view.transparent_bg = true
	_word_view.disable_3d = true
	_word_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_word_view)
	_size_view()
	resized.connect(_size_view)


func _size_view() -> void:
	var canvas := _canvas_size()
	var sharp := 1.0
	if is_inside_tree() and get_window() != null:
		sharp = clampf(float(get_window().size.y) / canvas.y, 0.75, 1.6)
	_view.size = Vector2i(canvas * sharp)
	_camera.fov = rad_to_deg(2.0 * atan(canvas.y * METRE * 0.5 / EYE_DISTANCE))


func _canvas_size() -> Vector2:
	return size if size.x > 1.0 else Vector2(1600.0, 900.0)


# --- what it is told --------------------------------------------------------------------------------------------------


func is_out() -> bool:
	return state != AWAY


## The hand comes out and goes to `point`; told again, it goes on to the next.
func reach(point: Vector2) -> void:
	if state == AWAY:
		_enter()
	if state in [AWAY, LEAVING, REACHING, GUIDED]:
		state = REACHING
		_arm.way = "reach"
	target = point
	depth = 0.012


## The fingers close on a word that lies there: `rect` on the canvas, drawn in `font` at `font_size`. `how` it is held:
## "way": "grab" (it hangs by strands), "fish" (behind a glass, which shows the hand as "glass" says), "pry" (it is levered
## off: "made" is "metal", "black" or "red" for solid letters and "pane" for a board they are printed on, "thick" on the
## canvas, "glows", "picture": what is on the pane, if not the word itself) or "ear" (loose); "stock": the bit it comes off with (`word_piece.gd`); "turn": how it stands, a Basis
## in the eye's own axes.
func grip(text: String, rect: Rect2, font: Font, font_size: int, ink: Color, how := {}) -> void:
	_how = how
	_comes = str(how.get("way", "grab"))
	state = HELD
	_time = 0.0
	strain = 0.0
	_lever = 0.0
	_swing = 0.0
	_swing_speed = 0.0
	_was_deep = false
	_out = 0.0
	_at_it = 0.0
	_tugs = -1
	_tug = Vector2.ZERO
	_started = (how.get("turn", Basis.IDENTITY) as Basis).orthonormalized().get_rotation_quaternion()
	_turned = _started
	_bite = 4.0 if _comes == "pry" else minf(BITE, minf(rect.size.x * 0.22, font_size * 0.30))
	_hang_word(text, rect, font, font_size, ink)
	if _comes == "fish":
		_arm.way = "dive"
		_lay = rect.get_center()
		_glassed = true
		_arm.behind_glass(how.get("glass", {"dots": 1.0}))
	else:
		_arm.way = "hook" if _comes == "pry" else "grab"
	depth = 0.0


## Draws the held word `amount` (0..1) of the way out, towards `to` (canvas, from where it lay).
func pull(amount: float, to: Vector2) -> void:
	if state in [HELD, PULLING]:
		state = PULLING
		strain = clampf(amount, 0.0, 1.0)
		_pull_to = to


## How the thing is dragged about that the word is part of: how far the hand has moved it (canvas pixels) and how much of the word is out of it.
func drags() -> Dictionary:
	return {"by": _tug if state == PULLING and _comes == "fish" else Vector2.ZERO, "out": _out}


## Where the middle of the held word lies by now (canvas), while she still bends towards it: the hand stays at it.
func lies_at(point: Vector2) -> void:
	if state in [HELD, PULLING] and _comes == "fish":
		var moved := (point - _lay) * METRE
		_word_at += Vector3(moved.x, -moved.y, 0.0)
		_sticks_at += Vector3(moved.x, -moved.y, 0.0)
		_lay = point


## Nothing comes off before all of it is out.
func is_drawn() -> bool:
	return _comes != "fish" or _out > 0.97


## It comes off: the hand flies back with it.
func tear() -> void:
	state = CARRYING
	_time = 0.0
	strain = 1.0
	_trail = Vector3.ZERO
	_trail_speed = Vector3(-_pull_to.x, _pull_to.y, 0.0) * METRE * 2.2
	_arm.speed += Vector3(_pull_to.x, -_pull_to.y, 0.0) * METRE * 5.0 + Vector3(0.0, 0.0, 0.45)
	for thread in _threads:
		if float(thread["broken"]) < 0.0 and _comes != "pry":
			thread["broken"] = 0.0
	if _comes == "pry":
		# The last of it breaks: the tile jumps at the fingers and swings between them.
		_turned = _word.quaternion
		_swing_speed = -7.5
	elif _comes == "fish":
		# The end that stuck to the glass lets go: it snaps round to the fingers.
		_out = 1.0
		_off_from = _sticks_at - _arm.at
		_arm.speed = Vector3(0.62, 0.26, 1.05)
		_arm.way = "show"
	torn.emit()


## He keeps it: the word springs back into his line, the fingers close on nothing.
func lose() -> void:
	_word.visible = false
	_threads.clear()
	_arm.speed += Vector3(_pull_to.x, -_pull_to.y, 0.0) * METRE * 4.0
	state = REACHING
	_arm.way = "grab"
	_time = 0.0
	slipped.emit()


func leave() -> void:
	if state != AWAY and state != CARRYING:
		_word.visible = false
		_threads.clear()
		state = LEAVING
		_arm.way = "rest"
		_time = 0.0


## For the notebook and the strip: the hand goes where the pointer is, in the way asked for.
func guide(point: Vector2, way: String, towards_eye := 0.0) -> void:
	if state == AWAY:
		_enter()
	state = GUIDED
	_arm.way = way
	target = point
	depth = towards_eye


## A leaf of paper between the fingers: `held` is where on it (0..1) they hold it, `area` its size on the canvas.
func take_sheet(page: Texture2D, area: Vector2, held := Vector2(0.97, 0.5)) -> void:
	if state == AWAY:
		_enter()
	var leaf := PlaneMesh.new()
	leaf.orientation = PlaneMesh.FACE_Z
	leaf.size = area * METRE
	leaf.subdivide_width = 40
	leaf.subdivide_depth = 12
	_sheet.mesh = leaf
	_sheet_size = area * METRE
	_sheet_held = held
	_sheet_laid = false
	_sheet_tilt = -0.10
	_sheet_bend = 0.045
	_sheet_front = 2.0
	_sheet_curl = 0.03
	_sheet_trail = Vector3.ZERO
	_sheet_ink.set_shader_parameter(&"page", page)
	_sheet_ink.set_shader_parameter(&"size", _sheet_size)
	_sheet_ink.set_shader_parameter(&"held", held)
	_sheet_ink.set_shader_parameter(&"shown", 1.0)
	_sheet.rotation = Vector3(0.0, 0.0, -0.10)
	_sheet.visible = true
	_place_sheet(0.0)


## The leaf is laid down flat with its middle at `point`; the hand is free again.
func lay_sheet(point: Vector2, front := -1.0) -> void:
	_sheet_laid = true
	_sheet_place = point
	_sheet_front = front


## How it hangs while it is brought somewhere: `tilt` in radians, `bend` how far its free end stands off, away from the eye (or, below 0,
## towards it).
func hang_sheet(tilt: float, bend: float) -> void:
	_sheet_tilt = tilt
	_sheet_bend = bend


func drop_sheet() -> void:
	_sheet.visible = false
	_sheet_laid = false


func vanish() -> void:
	state = AWAY
	_out_of_glass()
	_word.visible = false
	_threads.clear()
	_strand_lines.clear_surfaces()
	if _sheet.visible:
		# The leaf still lies there: only the arm goes.
		_arm.visible = false
		return
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _out_of_glass() -> void:
	if _glassed:
		_glassed = false
		_arm.behind_glass({})


## A knock through the whole arm: something hit back.
func jolt(push: Vector3) -> void:
	_arm.speed += push


# --- every tick -------------------------------------------------------------------------------------------------------


func advance(delta: float) -> void:
	var step := minf(delta, 0.05)
	_age += step
	if _sheet.visible:
		_place_sheet(step)
	if state == AWAY:
		if visible and not _sheet.visible:
			vanish()
		return
	_time += step
	var goal := _plane(target, depth)
	var stiff := 210.0
	var damp := 24.0
	match state:
		REACHING:
			goal += Vector3(sin(_age * 2.1), cos(_age * 1.7), 0.0) * 0.0016
			if _arm.way in ["grab", "hook"] and _time > 0.22:
				_arm.way = "reach"
		HELD:
			goal = _hold_place()
			stiff = 520.0
			damp = 40.0
			if _comes == "fish":
				# In through the glass with open fingers, up to the wrist; down there they close.
				stiff = 340.0
				damp = 27.0
				if _time > 0.21:
					_arm.way = "dive_grab"
			elif _comes == "pry":
				goal += Vector3(sin(_age * 61.0), cos(_age * 53.0), 0.0) * 0.0009
			if _time >= float(CLOSES.get(_comes, 0.11)):
				_arm.way = {"pry": "hook", "fish": "dive_grab"}.get(_comes, "grab")
				state = PULLING
				gripped.emit()
		PULLING:
			# It gives, but less and less: the arm works against it, and with each strand that breaks it comes a little further.
			var held := 0
			for thread in _threads:
				held += 1 if float(thread["broken"]) < 0.0 else 0
			var given := (1.0 - exp(-strain * 1.6)) * (0.78 + 0.30 * (1.0 - held / float(STRANDS)))
			var out := _pull_to * METRE * given
			goal = _word_at + Vector3(out.x, -out.y, given * 0.17)
			stiff = 260.0
			damp = 24.0
			if _comes == "pry":
				# It turns on its far edge, a little further with each thing that gives.
				_lever = lerpf(_lever, LEVER * (0.72 * (1.0 - exp(-strain * 2.2)) + 0.28 * (1.0 - held / float(STRANDS))), 1.0 - exp(-step * 20.0))
				goal = _hold_place()
				stiff = 620.0
				damp = 44.0
			elif _comes == "fish":
				goal = _drag_out(step)
				stiff = lerpf(560.0, 330.0, _out)
				damp = lerpf(34.0, 27.0, _out)
			goal += Vector3(sin(_age * 47.0), cos(_age * 41.0), 0.0) * 0.0008 * strain
			for thread in _threads:
				if float(thread["broken"]) < 0.0 and strain > float(thread["holds"]) and strain < 1.0:
					thread["broken"] = 0.0
					_arm.speed += Vector3(_pull_to.x, -_pull_to.y, 0.0) * METRE * 1.5 + Vector3(0.0, 0.0, 0.05)
					strand_broke.emit()
		CARRYING:
			for index in _threads.size():
				if float(_threads[index]["broken"]) < 0.0 and _time > SNAPS.x + SNAPS.y * index:
					_threads[index]["broken"] = 0.0
			# For a moment it is looked at, then it goes to the notebook.
			var looked := smoothstep(0.36, 0.68, _time) if _comes == "pry" else smoothstep(0.16, 0.46, _time)
			var shown_at := _word_at + Vector3(_pull_to.x, -_pull_to.y, 0.0) * METRE * 1.08 + Vector3(0.0, 0.0, 0.17)
			if _comes == "fish":
				looked = smoothstep(SHOWN.x, SHOWN.y, _time)
				shown_at = _shown_at()
			goal = shown_at.lerp(_plane(_home, 0.06), looked)
			stiff = lerpf(150.0, 74.0, looked)
			damp = lerpf(15.0, 13.0, looked)
			if _time > (1.06 if _comes == "pry" else (SHOWN.y + 0.30 if _comes == "fish" else 0.86)):
				_word.visible = false
				state = LEAVING
				_time = 0.0
				stored.emit()
		LEAVING:
			goal = _plane(_home + Vector2(130.0, 210.0), 0.05)
			stiff = 70.0
			damp = 15.0
			if _time > 0.5:
				vanish()
				return
	if _comes == "fish" and state in [HELD, PULLING, CARRYING] and _was_deep != (_arm.at.z < -0.004):
		_was_deep = not _was_deep
		dipped.emit()
	if _glassed and state not in [HELD, PULLING] and _arm.at.z > 0.045:
		_out_of_glass()
	_arm.idles = state == REACHING
	_arm.effort = strain if state == PULLING else 0.0
	_arm.go(step, goal, _elbow_for(_arm.at), stiff, damp)
	_move_word(step)
	_draw_strands(step)
	_key.light_energy = 0.98 * daylight
	# What shines at the fingers shines on them.
	_glow = lerpf(_glow, 1.0 if _word.visible and (state in [HELD, PULLING] or _comes == "fish" and state == CARRYING) else 0.0, 1.0 - exp(-step * 7.0))
	var shines := _glow * minf(1.0, _glow_of.s * 2.0)
	_fill.light_color = Color(0.72, 0.86, 0.80).lerp(_glow_of, shines * 0.75)
	_fill.look_at_from_position(Vector3(0.9, -0.1, -0.35).lerp(Vector3(-0.85, -0.25, 0.15), shines), Vector3.ZERO)
	_fill.light_energy = lerpf(0.30 * daylight, 0.44, shines)


func _enter() -> void:
	visible = true
	_arm.visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var from := _plane(_home + Vector2(60.0, 120.0), 0.07)
	_arm.enter(from, _elbow_for(from))
	_size_view()


## Where the fingers have to be for what they hold, as it stands now.
func _hold_place() -> Vector3:
	match _comes:
		"pry":
			return _hinge + Basis(_started * Quaternion(Vector3.UP, -_lever)) * Vector3(_word_size.x * _word.scale.x + 0.001, 0.0, -0.002)
		"fish":
			return Vector3(_word_at.x, _word_at.y, DEEP)
	return _word_at


## It tugs, and it holds; it tugs harder. When it gives, it comes all at once.
func _drag_out(step: float) -> Vector3:
	_at_it += step
	var wanted := smoothstep(COMES_OUT, 1.0, strain)
	# However hard the mouse is torn away, it has to be seen coming.
	_out = minf(maxf(_out, wanted), _out + step * 4.6)
	var beat := _at_it * TUGS
	if _out <= 0.0 and int(beat) != _tugs:
		_tugs = int(beat)
		strand_broke.emit()
	var part := fposmod(beat, 1.0)
	var yank := (smoothstep(0.0, 0.26, part) - 0.62 * smoothstep(0.34, 0.95, part)) * (0.55 + 0.75 * strain / COMES_OUT)
	_tug = TUG_BY * lerpf(yank, 1.0, minf(1.0, _out * 3.0))
	var hold := Vector3(_word_at.x + _tug.x * METRE, _word_at.y - _tug.y * METRE, DEEP + _tug.x * METRE * 0.8)
	return hold.lerp(_word_at + DRAWN_TO, _out)


## Where what came out is held up to be read: to the right of the middle, so that all of it is on the picture.
func _shown_at() -> Vector3:
	var canvas := _canvas_size()
	var lay := Vector2(canvas.x * 0.5 + _word_at.x / METRE, canvas.y * 0.5 - _word_at.y / METRE)
	return _plane(Vector2(clampf(lay.x + 210.0, 960.0, 1190.0), clampf(lay.y - 10.0, 330.0, 520.0)), 0.235 + 0.006 * sin(_age * 2.3))


## The point of the hand's world behind a point of the canvas, `out` metres towards the eye.
func _plane(point: Vector2, out: float) -> Vector3:
	var canvas := _canvas_size()
	var flat := Vector2(point.x - canvas.x * 0.5, canvas.y * 0.5 - point.y) * METRE * (EYE_DISTANCE - out) / EYE_DISTANCE
	return Vector3(flat.x, flat.y, out)


func _elbow_for(at: Vector3) -> Vector3:
	# Into a glass the arm goes straight, from the side.
	var base := _plane(Vector2(2190.0, 1060.0), 0.21) if _comes == "fish" and state in [HELD, PULLING, CARRYING] else _plane(ELBOW, ELBOW_DEPTH)
	# Over the notebook she leans along with the hand; for a word she only reaches.
	return Vector3(base.x + (at.x - base.x) * (0.62 if state == GUIDED else 0.26), base.y + (at.y - base.y) * 0.22, base.z)


# --- the word in the hand ---------------------------------------------------------------------------------------------


func _hang_word(text: String, rect: Rect2, font: Font, font_size: int, ink: Color) -> void:
	_glow_of = ink
	_threads.clear()
	if _comes == "pry":
		_hang_tile(text, rect, font, ink)
		return
	var stock: Dictionary = _how.get("stock", {})
	var margin := (Vector2(17.0, 13.0) / 62.0 if stock.has("stock") else Vector2(9.0, 8.0) / 45.0) * font_size
	var fine := clampf(150.0 / font_size, 2.0, 9.0)
	_word_grows = clampf(GROWN / font_size, 1.25, 7.0)
	if float(stock.get("screen", 0.0)) > 0.0:
		# In whole dots: nine to a letter, and two all round.
		margin = Vector2.ONE * font_size / 9.0 * 2.0
		fine = 189.0 / font_size
	if _comes == "fish":
		_word_grows = clampf(minf(SHOWN_TALL / font_size, SHOWN_WIDE / maxf(rect.size.x, 1.0)), 1.0, 7.0)
	# What comes out of a glass has a bare end to hold it by, so that the letters stay whole.
	var tab := font_size / 9.0 * HELD_BY if _comes == "fish" else 0.0
	var area := rect.grow_individual(margin.x, margin.y, margin.x + tab, margin.y)
	var written := Vector2(area.size.x - tab, area.size.y) * fine
	for old: Node in _word_view.get_children():
		old.queue_free()
	_word_view.size = Vector2i(area.size * fine)
	if stock.has("stock"):
		var patch := ColorRect.new()
		patch.size = area.size * fine
		var torn_off := ShaderMaterial.new()
		torn_off.shader = SCRAP_SHADER
		torn_off.set_shader_parameter(&"size", area.size * 62.0 / font_size)
		for what: String in ["stock", "ragged", "gloss", "screen"]:
			torn_off.set_shader_parameter(what, stock.get(what, 0.0))
		torn_off.set_shader_parameter(&"seed", float(text.hash() % 97))
		torn_off.set_shader_parameter(&"dot_size", 62.0 / 9.0)
		patch.material = torn_off
		_word_view.add_child(patch)
		if float(stock.get("screen", 0.0)) > 0.0:
			# They shine, and it shows round them.
			for halo: Array in [[46.0, 0.10], [20.0, 0.17]]:
				var shine := _letters(text, written, font, roundi(font_size * fine), Color.TRANSPARENT)
				shine.add_theme_color_override(&"font_outline_color", Color(0.36, 1.0, 0.56, halo[1]))
				shine.add_theme_constant_override(&"outline_size", roundi(halo[0]))
				_word_view.add_child(shine)
	var letters := _letters(text, written, font, roundi(font_size * fine), ink)
	if not stock.has("stock"):
		letters.add_theme_color_override(&"font_outline_color", stock.get("rim", Color(0.012, 0.012, 0.014, 0.92)))
		letters.add_theme_constant_override(&"outline_size", roundi(font_size * fine * (0.12 if stock.has("rim") else 0.30)))
	_word_view.add_child(letters)
	_word_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	_word_size = area.size * METRE
	sheet.size = _word_size
	sheet.subdivide_width = 30
	sheet.subdivide_depth = 9
	_word.mesh = sheet
	_word.material_override = _word_ink
	# Held by its right end; the rest of it stays to be read.
	_word_tilt = 0.0
	_word.position = _plane(area.get_center(), 0.0)
	_word.basis = Basis(_started)
	_word_at = _word.position + _word.basis * Vector3((rect.size.x * 0.5 - _bite) * METRE, 0.0, 0.0)
	_word_ink.set_shader_parameter(&"glass", 1.0 if _comes == "fish" else 0.0)
	_word_ink.set_shader_parameter(&"word", _word_view.get_texture())
	_word_ink.set_shader_parameter(&"size", _word_size)
	_word_ink.set_shader_parameter(&"grip", Vector2(1.0 - ((_bite if tab <= 0.0 else tab * 0.34) + margin.x) / area.size.x, 0.5))
	_word_ink.set_shader_parameter(&"pull", Vector3.ZERO)
	_word_ink.set_shader_parameter(&"trail", Vector3.ZERO)
	_word_ink.set_shader_parameter(&"tied", 0.0)
	_word_ink.set_shader_parameter(&"crushed", 0.0)
	_word_ink.set_shader_parameter(&"shown", 1.0)
	_word_ink.set_shader_parameter(&"ribbon", 1.0 if _comes == "fish" else 0.0)
	_word.visible = _comes != "fish"
	if _comes == "fish":
		# Until it gives it is still what is written behind the glass.
		_word.transform = Transform3D.IDENTITY
		_word.custom_aabb = AABB(Vector3(-1.0, -1.0, -1.0), Vector3(2.0, 2.0, 2.0))
		_sticks_at = _plane(Vector2(rect.position.x, rect.get_center().y), -0.030)
		_word_ink.set_shader_parameter(&"eye_at", EYE_DISTANCE)
		return
	if _comes == "ear":
		return
	for index in STRANDS:
		var along := (index + 0.5) / STRANDS
		var root := Vector2(lerpf(rect.position.x + rect.size.x * 0.1, rect.end.x - rect.size.x * 0.1, along), rect.position.y + rect.size.y * (0.60 + 0.24 * fposmod(index * 0.618, 1.0)))
		_threads.append({"on": Vector2(lerpf(0.10, 0.90, along), 0.60 + 0.26 * fposmod(index * 0.38 + 0.2, 1.0)), "root": _plane(root, -0.001),
				"holds": 0.62 + 0.42 * fposmod(index * 0.618 + 0.31, 1.0), "broken": -1.0, "ink": ink, "wide": 0.8 + 0.5 * fposmod(index * 0.77, 1.0)})


func _letters(text: String, room: Vector2, font: Font, tall: int, ink: Color) -> Label:
	var made := Label.new()
	made.text = text
	made.size = room
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	made.add_theme_font_override(&"font", font)
	made.add_theme_font_size_override(&"font_size", tall)
	made.add_theme_color_override(&"font_color", ink)
	return made


## It hangs there as it does in the world, held by its glue: letters of metal or acrylic, or a pane they are printed on.
func _hang_tile(text: String, rect: Rect2, font: Font, ink: Color) -> void:
	_word_size = rect.size * METRE
	var made := str(_how.get("made", "pane"))
	# Thicker than it is: it has to be seen that these are things.
	var thick := maxf(float(_how.get("thick", 4.0)) * 1.8, rect.size.y * 0.09) * METRE
	if made == "pane":
		_word.mesh = Tile.board(_word_size, thick)
		var picture := _how.get("picture") as Texture2D
		if picture == null:
			Tile.print_pane(_word_view, text, rect.size * clampf(420.0 / maxf(rect.size.x, 1.0), 1.0, 8.0), font, ink, _how.get("ground", Color(0.035, 0.42, 0.20)))
		_tile_skin = Tile.skin(picture if picture != null else _word_view.get_texture(), float(_how.get("glows", 0.0)))
	else:
		_word.mesh = Tile.letters(text, font, _word_size, thick)
		_tile_skin = Tile.letter_skin(made)
	_word.material_override = _tile_skin
	_word_grows = clampf(210.0 / maxf(rect.size.x, 1.0), 1.0, 3.2)
	_word_tilt = 0.0
	_word.basis = Basis(_started)
	_word.position = _plane(rect.get_center(), 0.0)
	_hinge = _word.position - _word.basis * Vector3(_word_size.x * 0.5, 0.0, 0.0)
	_word_at = _hinge + _word.basis * Vector3(_word_size.x, 0.0, 0.0)
	_word.visible = true
	_glow_of = Color(_glow_of, 1.0) if float(_how.get("glows", 0.0)) > 0.0 else Color.WHITE
	_shine_on(1.0 if float(_how.get("glows", 0.0)) > 0.0 else 0.0)
	# What was glued on draws threads; a pane only clicks out of its frame.
	for index in STRANDS:
		var along := (index + 0.5) / STRANDS
		var on := Vector2(lerpf(0.25, 0.96, along), 0.30 + 0.50 * fposmod(index * 0.618, 1.0))
		# Glue holds longest where it is levered from.
		_threads.append({"holds": 1.30 - 1.05 * along + 0.10 * fposmod(index * 0.618, 1.0), "broken": -1.0, "on": on, "wide": 0.70 + 0.45 * fposmod(index * 0.77, 1.0),
				"root": _word.transform * Vector3((on.x - 0.5) * _word_size.x, (0.5 - on.y) * _word_size.y, -0.002), "ink": Color(0.74, 0.69, 0.53) if made != "pane" else Color.TRANSPARENT})


func _move_tile(step: float) -> void:
	if state in [HELD, PULLING]:
		_word.basis = Basis(_started * Quaternion(Vector3.UP, -_lever)) * Basis(Vector3.RIGHT, sin(_age * 53.0) * 0.006 * strain)
		_word.position = _hinge + _word.basis * Vector3(_word_size.x * 0.5, 0.0, 0.0)
		# The further it stands from the lamp behind it, the more it is only a coloured pane.
		_shine_on(1.0 - smoothstep(0.02, 0.62, _lever))
		return
	# Off: it hangs from the fingers by its edge, comes round to be read and swings out.
	_swing_speed += (-_swing * 95.0 - _swing_speed * 7.0 - _arm.speed.x * 3.0) * step
	_swing += _swing_speed * step
	var facing := Quaternion(Vector3.BACK, -0.07 if _time < 0.4 else -0.42) * Quaternion(Vector3.UP, _swing)
	_turned = _turned.slerp(facing, 1.0 - exp(-step * 13.0))
	var grown := lerpf(_word.scale.x, _word_grows if _time < 0.45 else _word_grows * 0.55, 1.0 - exp(-step * 9.0))
	_word.basis = Basis(_turned).scaled(Vector3.ONE * grown)
	_word.position = _arm.at - _word.basis * Vector3(_word_size.x * 0.5, 0.0, 0.0)
	# What lit it up stays behind.
	_shine_on(0.0)
	_tile_skin.emission_energy_multiplier = lerpf(_tile_skin.emission_energy_multiplier, 0.0, 1.0 - exp(-step * 16.0))


## A pane before its lamp is brighter than any paper: the colour runs over into white, as in the eye. 1: all of it, 0: none.
func _shine_on(share: float) -> void:
	if _tile_skin == null or not _tile_skin.emission_enabled or float(_how.get("glows", 0.0)) <= 0.0:
		return
	_tile_skin.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	_tile_skin.emission = Color(0.20, 0.44, 0.42) * share
	_tile_skin.emission_energy_multiplier = float(_how["glows"]) * lerpf(0.62, 1.0, share)


func _move_word(step: float) -> void:
	if _comes == "fish" and state == PULLING and _out > 0.0:
		_word.visible = true
	if not _word.visible:
		return
	if _comes == "pry":
		_move_tile(step)
		return
	if _comes == "fish":
		_move_strip()
		return
	var bite := _word_size.x * (1.0 - (_word_ink.get_shader_parameter(&"grip") as Vector2).x)
	_turned = _turned.slerp(Quaternion.IDENTITY, 1.0 - exp(-step * (11.0 if state != HELD else 0.0)))
	match state:
		HELD:
			_word_ink.set_shader_parameter(&"crushed", clampf(_time / 0.11, 0.0, 1.0) * 0.10)
			return
		PULLING:
			_word_tilt = lerpf(_word_tilt, 0.06 + 0.17 * strain, 1.0 - exp(-step * 9.0))
			_word.scale = Vector3.ONE * lerpf(_word.scale.x, lerpf(1.0, _word_grows, strain), 1.0 - exp(-step * 14.0))
			_word_ink.set_shader_parameter(&"trail", Vector3(-0.004, -0.006, -0.004) * strain)
		CARRYING:
			# Off: its free end whips after the hand.
			_trail_speed += (-_trail * 300.0 - _trail_speed * 15.0 - _arm.speed * 1.5) * step
			_trail = (_trail + _trail_speed * step).limit_length(0.011)
			_word_tilt = lerpf(_word_tilt, 0.10 if _time < 0.3 else -0.35, 1.0 - exp(-step * 6.0))
			_word.scale = Vector3.ONE * lerpf(_word.scale.x, _word_grows * 1.12 if _time < 0.3 else _word_grows * 0.45, 1.0 - exp(-step * 9.0))
			_word_ink.set_shader_parameter(&"trail", _trail)
	var grown := _word.scale.x
	_word.basis = (Basis(_turned) * Basis(Vector3.BACK, _word_tilt)).scaled(Vector3.ONE * grown)
	_word.position = _arm.at - _word.basis * Vector3(_word_size.x * 0.5 - bite, 0.0, 0.0)


## A word that comes out from behind a glass: a strip between the fingers and the place where it still sticks. Off, it whips round,
## swings and hangs there to be read, larger than it ever was.
func _move_strip() -> void:
	var fingers := _arm.at
	var grown := lerpf(1.0, _word_grows, 0.62 * _out)
	var freed := 0.0
	var ends := _sticks_at + Vector3(_tug.x, -_tug.y, 0.0) * METRE * 0.35
	if state == CARRYING:
		freed = 1.0 - exp(-5.2 * _time) * cos(11.9 * _time)
		grown = _word_grows * lerpf(0.62, 1.0, 1.0 - exp(-9.0 * _time)) * lerpf(1.0, 0.42, smoothstep(SHOWN.x + 0.05, SHOWN.y + 0.2, _time))
		ends = fingers + _off_from
	var long := _word_size.x * (_word_ink.get_shader_parameter(&"grip") as Vector2).x * grown
	# The further it is drawn out, the lower it gets.
	var stretched := maxf(0.0, fingers.distance_to(ends) / maxf(long, 0.001) - 1.0) * (1.0 - clampf(freed, 0.0, 1.0))
	_word_ink.set_shader_parameter(&"near_end", fingers)
	_word_ink.set_shader_parameter(&"far_end", ends)
	_word_ink.set_shader_parameter(&"freed", freed)
	_word_ink.set_shader_parameter(&"since", _time if state == CARRYING else 0.0)
	_word_ink.set_shader_parameter(&"strip", Vector2(long, _word_size.y * grown * maxf(0.5, 1.0 - 0.13 * stretched)))
	_word_ink.set_shader_parameter(&"crushed", 1.0)
	_word_ink.set_shader_parameter(&"shown", smoothstep(0.0, 0.16, _out))


## What the word hangs by: drawn out thin between it and the gap it leaves, each to its own breaking.
func _draw_strands(step: float) -> void:
	_strand_lines.clear_surfaces()
	if _threads.is_empty() or _comes == "pry" and str(_how.get("made", "pane")) == "pane":
		return
	var runs: Array = []
	for index in _threads.size():
		var thread: Dictionary = _threads[index]
		var on: Vector2 = thread["on"]
		var end: Vector3 = _word.transform * Vector3((on.x - 0.5) * _word_size.x, (0.5 - on.y) * _word_size.y, -0.001)
		var root: Vector3 = thread["root"]
		var length := root.distance_to(end)
		var broken: float = thread["broken"]
		var thin := clampf(1.25 - length * 6.0, 0.60, 1.0) * float(thread["wide"])
		if broken < 0.0:
			if length > 0.004:
				runs.append([root, end, thin * 1.6, thin, sin(_age * 83.0 + index * 2.1) * 0.0011 * strain, thread["ink"]])
			continue
		thread["broken"] = broken + step
		var down := clampf(1.0 - broken / 0.16, 0.0, 1.0)
		var up := clampf(1.0 - broken / 0.30, 0.0, 1.0)
		if down > 0.0:
			runs.append([root, root.lerp(end, 0.5 * down * down), thin * 1.6, thin * 0.4, sin(broken * 90.0 + index) * 0.004 * down, thread["ink"]])
		if up > 0.0:
			runs.append([end, end.lerp(root, 0.42 * up * up) + Vector3(sin(broken * 46.0 + index) * 0.006 * up, 0.0, 0.0), thin, thin * 0.4, sin(broken * 60.0) * 0.004 * up, thread["ink"]])
	_threads = _threads.filter(func(thread: Dictionary) -> bool: return float(thread["broken"]) < 0.30)
	if runs.is_empty():
		return
	_strand_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for dark: bool in [true, false]:
		for run: Array in runs:
			_ribbon(run[0], run[1], (float(run[2]) * 0.0026 + (0.0019 if dark else 0.0)), (float(run[3]) * 0.0026 + (0.0019 if dark else 0.0)), run[4], Color(0.012, 0.012, 0.014) if dark else run[5], -0.0006 if dark else 0.0)
	_strand_lines.surface_end()


func _ribbon(from: Vector3, to: Vector3, wide_from: float, wide_to: float, sway: float, colour: Color, back: float) -> void:
	var along := to - from
	var side := Vector3(-along.y, along.x, 0.0).normalized()
	var before := PackedVector3Array()
	for part in 9:
		var t := part / 8.0
		var middle := from + along * t + side * sway * sin(t * PI) + Vector3(0.0, 0.0, back)
		# Thinnest half way, like anything drawn out.
		var wide := lerpf(wide_from, wide_to, t) * (1.0 - 0.45 * sin(t * PI)) * 0.5
		var edge := PackedVector3Array([middle - side * wide, middle + side * wide])
		if part > 0:
			for corner: Vector3 in [before[0], before[1], edge[1], before[0], edge[1], edge[0]]:
				_strand_lines.surface_set_color(colour)
				_strand_lines.surface_add_vertex(corner)
		before = edge


## The held leaf hangs from the fingers and trails them; the laid one settles where it was put.
func _place_sheet(step: float) -> void:
	var goal: Vector3
	var turn := _sheet_tilt
	if _sheet_laid:
		goal = _plane(_sheet_place, -0.004)
		turn = 0.0
	else:
		var from := Vector2(0.5 - _sheet_held.x, _sheet_held.y - 0.5) * _sheet_size
		goal = _arm.at + Basis(Vector3.BACK, _sheet.rotation.z) * Vector3(from.x, from.y, -0.002)
	if step <= 0.0:
		_sheet.position = goal
	else:
		_sheet.position = _sheet.position.lerp(goal, 1.0 - exp(-step * (26.0 if _sheet_laid else 40.0)))
	_sheet.rotation.z = lerpf(_sheet.rotation.z, turn, 1.0 - exp(-step * 10.0))
	_sheet_curl = lerpf(_sheet_curl, 0.0 if _sheet_laid else _sheet_bend, 1.0 - exp(-step * 8.0))
	_sheet_trail = _sheet_trail.lerp(Vector3.ZERO if _sheet_laid else (-_arm.speed * 0.05).limit_length(0.05), 1.0 - exp(-step * 9.0))
	_sheet_ink.set_shader_parameter(&"curl", _sheet_curl)
	_sheet_ink.set_shader_parameter(&"ripple", 0.0004 if _sheet_laid and _sheet_front <= 0.0 else 0.004)
	_sheet_ink.set_shader_parameter(&"front", _sheet_front if _sheet_laid else 2.0)
	_sheet_ink.set_shader_parameter(&"trail", _sheet_trail)
	_sheet_ink.set_shader_parameter(&"daylight", 0.25 + 0.75 * daylight)
