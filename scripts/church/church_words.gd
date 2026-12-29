extends "res://scripts/words/word_level.gd"
## What stands in the church (`church_ride.gd`, `church_floor.gd`) and what words may change of it. The altar, the cross, the candles and
## all else on the island are one mesh with one light in it: whatever words change is cut out of that (`thing_cutter.gd`) and has a body
## of its own from then on. Done here is what only this place has: the light on the black water, the water itself, and a flame for each
## candle.
##
## The red that comes by itself when the player reaches the building is the story's, not the words': they can bring it sooner or wash it
## away, and nothing more. What a sentence makes a way out leads nowhere from here but before the church again.
##
## Whoever owns the ride makes one with the ride, the hands that hold the player's camera, and what turns the player's look
## (`func(yaw: float)`, radians in the world), and hangs it under the ride, so that it comes after it in every frame.

const Ride = preload("res://scripts/church/church_ride.gd")
const Church = preload("res://scripts/church/church_floor.gd")
const Ball = preload("res://scripts/church/church_ball.gd")
const Bodies = preload("res://scripts/world/floor_two/floor_two_bodies.gd")
const Pane = preload("res://scripts/words/word_pane.gd")
const Lens = preload("res://scripts/world/body_lens.gd")
const Blur = preload("res://scripts/world/motion_blur.gd")
const PAINT := preload("res://shaders/words_paint.gdshader")
const FLAME := preload("res://shaders/words_flame.gdshader")
const POOL := preload("res://shaders/words_pool.gdshader")
const LINES := "res://content/words/church.json"

const EYE := BodyCamera.EYE_HEIGHT
## Nothing rises higher than this. White paper under this sky, in the measure of the player's lens, and how light the concrete is.
const CEILING := 5.6
const WHITE := Color(0.0716, 0.0463, 0.0269)
const CONCRETE := 0.34
## The things in the one mesh: what they are called, the box they lie in and the numbers of their materials there (none: all in the box);
## then where the eye goes, and whatever else is said of a thing (`word_thing.gd`). "on" stands on that one, "solid" is bumped into.
const THINGS := {
	"cross": [[&"cross"], AABB(Vector3(-0.6, 1.9, -19.2), Vector3(1.2, 1.6, 0.8)), [6], Vector3(0.0, 2.73, -18.8), {"fixed": "ceiling", "near": 5.0, "wide": 0.5}],
	"altar": [[&"altar", &"table"], AABB(Vector3(-1.0, -0.2, -19.8), Vector3(2.0, 1.25, 2.0)), [2, 3, 8], Vector3(0.0, 0.78, -18.8), {"near": 3.6, "wide": 0.85, "solid": true}],
	"candles": [[&"candle"], AABB(Vector3(-1.0, 0.9, -19.8), Vector3(2.0, 0.6, 0.8)), [1, 5], Vector3(-0.06, 1.12, -19.45), {"near": 3.4, "wide": 0.42, "on": "altar"}],
	"lectern": [[&"lectern", &"table"], AABB(Vector3(-1.3, -0.2, -16.75), Vector3(0.95, 1.6, 0.7)), [3, 5], Vector3(-0.86, 0.58, -16.40), {"near": 3.0, "wide": 0.30, "solid": true}],
	"sheet": [[&"paper", &"book"], AABB(Vector3(-1.2, 0.85, -16.65), Vector3(0.65, 0.25, 0.55)), [7], Vector3(-0.89, 0.96, -16.385), {"near": 2.4, "wide": 0.15, "on": "lectern", "reads": "lesson"}],
	"stone": [[&"stone"], AABB(Vector3(-0.95, -1.3, -22.15), Vector3(2.1, 2.5, 1.7)), [9], Vector3(0.05, 0.52, -21.28), {"near": 3.4, "wide": 0.75, "solid": true}],
	"banner_1": [[&"banner", &"curtain"], AABB(Vector3(-5.6, -0.1, -24.4), Vector3(0.95, 2.45, 0.95)), [], Vector3(-5.14, 1.30, -23.94), {"near": 3.2, "wide": 0.32}],
	"banner_2": [[&"banner", &"curtain"], AABB(Vector3(4.65, -0.1, -24.4), Vector3(0.95, 2.45, 0.95)), [], Vector3(5.12, 1.30, -23.94), {"near": 3.2, "wide": 0.32}],
}
## Whoever has all three monkeys of the floor below finds a blue fountain pen on the white altar cloth: the church has it lying there.
const MONKEYS: Array[StringName] = [&"monkey_see", &"monkey_hear", &"monkey_speak"]
const LOGOS := {"model": "res://assets/special/logos.scn"}
## So long after the light has come (seconds) he speaks: first there is something to look at.
const SPEAKS_AFTER := 2.6
const WAX := 1
const BREADTH := 0.2
## The altar cloth seen from above (x, z), how high it lies, and how much of the sky's light a candle gives it: by day, and once it is dark.
const CLOTH := Rect2(-0.80, -19.60, 1.60, 1.60)
const CLOTH_AT := 0.959
const CANDLE := Vector2(0.008, 0.032)
## The ball on the spring, told to be large or small; how high it hangs in the air when it is told to fly, and how hard it is held there (1/s², 1/s).
const BALL_GROWS := {-2: 0.42, -1: 0.68, 0: 1.0, 1: 1.8, 2: 3.2}
const BALL_FLIES := {1: 1.35, 2: 2.35}
const BALL_HELD := Vector2(5.0, 2.6)
## It rolls off the spring by itself as far as the water there would throw it back, this fast (metres, metres a second).
const BALL_LEAVES := Vector2(0.78, 0.75)
## Told to move: seconds between two pushes that nobody gives it, and how hard they are (metres a second).
const BALL_PUSHED := Vector2(1.0, 2.6)
const BALL_JUMPS := Vector2(0.9, 2.1)
## Told to come it stops so far from her; told to keep away it does within the second.
const BALL_COMES := Vector2(0.75, 3.6)
## The platform in the church's axes, seen from above (x, and how far ahead of the cross), and how far out its two steps go.
const PLATFORM := Rect2(-1.62, -4.40, 3.17, 7.45)
const STEPS := 1.30
## The wells the light falls through lie so high, no further from the middle than this.
const WELLS := Vector2(7.42, 8.3)
## The sky with words said over it: out it leaves a trace, so that nobody stands in nothing. How it goes and comes: seconds, and how bright.
const DARK := 0.022
const BRIGHT := 1.55
const GOES_OUT := [[0.0, 0.30], [0.06, 0.95], [0.21, 0.15], [0.26, 0.7], [0.40, 0.0]]
const STRIKES := [[0.0, 0.45], [0.05, 0.05], [0.33, 0.6], [0.38, 0.1], [0.52, 1.0]]
## White paper under a coloured sky: what the lens's white balance is multiplied by.
const SKIES := {
	"red": Vector3(1.55, 0.13, 0.07), "green": Vector3(0.26, 1.25, 0.30), "blue": Vector3(0.22, 0.42, 1.75), "yellow": Vector3(1.25, 0.88, 0.22), "white": Vector3(1.06, 1.04, 0.98), "black": Vector3(0.62, 0.58, 0.70),
}
## How much the water moves by itself, told to move and told to be still.
const SWELL := {1: 3.4, 0: 1.0, -1: 0.06}
## While the red is washed away the light is out for so long.
const RINSES := 0.34
## Going out by a way that words made (seconds): it gets dark, there is the church again, it gets light.
const LEAVES := 0.55
const COMES := 1.15
const AGAIN := Vector3(0.0, 0.0, -0.75)
## The words on the water: so far before her feet, so large a patch, so tall the letters, drawn out so much that they seem to stand.
const LIES_AHEAD := 1.72
const PATCH := Vector2(1.62, 0.46)
const LETTERS := 0.105
const DRAWN_OUT := 1.62
## She never bends nearer to anything than this, and never looks from under the water.
const KEEPS_OFF := 0.30
const OVER_WATER := 0.13
## Three ways to lay a line where there is room for it: straight ahead, or a little aside (radians).
const ASIDE := [0.0, 0.38, -0.38]

var ride: Ride
var bodies := Bodies.new()

var _hands: BodyCamera
var _turn_to := Callable()
var _church: Church
var _list: Array[Thing] = []
var _known := {}
## What stands on something else: the thing under it and its own nodes.
var _riding := {}
var _language := "zh"
var _on_water: Pane
## Paint over the concrete and over the water; the colours the carpets had.
var _concrete: ShaderMaterial
var _water_paint: ShaderMaterial
var _carpets := {}
var _sky_goal := 1.0
var _sky_steps := []
var _sky_time := 100.0
var _sky := 1.0
var _balance := Vector3.ONE
var _sky_colour := Vector3.ONE
var _swell := 1.0
var _rinsing := -1.0
## How large the ball is now, when nobody pushes it next, and the way it rolls off the spring.
var _ball_size := 1.0
var _ball_waits := 0.4
var _ball_way := Vector3.ZERO
var _ball_colour := ""
var _ball_held := false
var _chance := RandomNumberGenerator.new()
var _flames: Array[MeshInstance3D] = []
var _pool: MeshInstance3D
var _burns := 0.0
var _going := -1.0
var _logos: Node3D
var _seen_for := 0.0
var _has_spoken := false
var _spoken := {}
var _lifted := 0.0
var _leans := 0.0
var _nearer := 1.0
var _towards := Vector3.INF
var _leaned := Transform3D.IDENTITY
var _looked_at := -1
var _in_the_look := {}


func _init(its_ride: Ride, hands: BodyCamera, turn_to: Callable) -> void:
	name = "ChurchWords"
	ride = its_ride
	_church = its_ride.church
	_hands = hands
	_turn_to = turn_to
	bodies.name = "Bodies"
	bodies.near_enough = INF
	add_child(bodies)


func _ready() -> void:
	_list_things()
	_sky = _church.lit
	# The lens may still be as words left it on the floor before.
	_balance = _hands.lens.white_balance / Lens.WHITE_BALANCE
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES))
	_on_water = Pane.new()
	_on_water.lay("water", said["panes"]["water"] if said is Dictionary else [], "mirrored", PATCH, LETTERS, WHITE)
	_on_water.place = _where_words_lie
	_on_water.set_locale(_language)
	_church.add_child(_on_water)


func _exit_tree() -> void:
	if is_instance_valid(_on_water) and not _on_water.is_queued_for_deletion():
		_on_water.queue_free()


func level_id() -> StringName:
	return &"church"


## By himself he only says what he has to say once it has grown light.
func he_is_quiet() -> bool:
	return true


## That he says once, whoever asks for it, and whenever.
func recite(what: Variant) -> void:
	if _has_spoken:
		recited.emit.call_deferred(what)
		return
	_has_spoken = true
	super(what)


func things() -> Array[Thing]:
	return _list


func sources() -> Array[Source]:
	var out: Array[Source] = []
	if is_instance_valid(_on_water) and _on_water.is_inside_tree():
		out.append(_on_water)
	return out


func camera() -> Camera3D:
	return ride.get_viewport().get_camera_3d() if ride.is_inside_tree() else null


func setting() -> Dictionary:
	return {"place": "church", "water": "red" if _church.water_red > 0.4 else "clear"}


func set_locale(code: String) -> void:
	_language = code
	if is_instance_valid(_on_water):
		_on_water.set_locale(code)


## Nothing is said or taken before there is something to see.
func is_busy() -> bool:
	return _going >= 0.0 or ride.is_in_lift() and ride.doors < 1.0 or _church.lit <= 0.0


func daylight() -> float:
	return 0.52 * lerpf(0.22, 1.0, clampf(_church.lit, 0.0, 1.0))


# --- what there is ------------------------------------------------------------------------------------------------------


func _add(id: String, kinds: Array, place: Variant, more := {}) -> Thing:
	var thing: Thing = Thing.made(id, kinds, place, more)
	_list.append(thing)
	_known[id] = thing
	return thing


func _list_things() -> void:
	const PAINTED: Array[StringName] = [&"colour", &"sound", &"roles"]
	_add("around", [&"church", &"room", &"storey"], func() -> Vector3: return _eye() + Vector3.DOWN * 3.0, {
			"surrounds": true, "near": INF, "can": [&"size", &"tall", &"up", &"turned", &"right", &"alive", &"light", &"colour", &"sound", &"roles"]})
	_add("skylight", [&"skylight", &"lamp", &"sky", &"window"], _wells_in_the_look, {
			"near": 26.0, "wide": 1.2, "fixed": "ceiling", "yields": true, "nature": {&"light": 1}, "can": [&"light", &"there", &"colour", &"sound", &"roles"]})
	_add("water", [&"water"], func() -> Vector3: return _look_ends_on("water"), {
			"near": 4.6, "wide": 0.5, "yields": true, "can": [&"there", &"size", &"tall", &"up", &"colour", &"moves", &"sound", &"roles"]})
	_add("steps", [&"stairs"], func() -> Vector3: return _look_ends_on("steps"), {"near": 4.6, "wide": 0.5, "yields": true, "can": PAINTED})
	_add("carpet", [&"carpet", &"floor"], func() -> Vector3: return _look_ends_on("carpet"), {"near": 4.6, "wide": 0.5, "yields": true, "can": PAINTED})
	_add("pillar", [&"pillar", &"wall", &"ceiling"], func() -> Vector3: return _look_ends_on("pillar"), {"near": 4.0, "wide": 0.4, "yields": true, "can": PAINTED})
	_add("ball", [&"ball"], func() -> Vector3: return _church.ball.global_position if _church.ball != null else Vector3.INF, {
			"near": 3.2, "wide": 0.17, "can": [&"there", &"size", &"up", &"moves", &"near", &"alive", &"colour", &"roles"]})
	_add("lift", [&"elevator"], ride.to_global(Church.DOORS_AT + Vector3(0.0, 1.2, 0.0)), {"near": 3.4, "wide": 0.8, "can": [&"sound", &"roles"]})
	var props := _church.get_node_or_null("Props") as MeshInstance3D
	for id: String in THINGS:
		var row: Array = THINGS[id]
		var more: Dictionary = (row[4] as Dictionary).duplicate()
		var on := str(more.get("on", ""))
		var solid: bool = more.get("solid", false)
		more.erase("on")
		more.erase("solid")
		var thing := _add(id, row[0], _church.to_global(row[3]), {"fixed": "floor", "line": id.get_slice("_", 0)}.merged(more, true))
		if solid:
			thing.bodies.assign(_own_bodies(row[1]))
		if props == null or not on.is_empty():
			continue
		var wanted := [{"wall": props, "box": row[1], "called": [""], "marked": row[2]}]
		var riding := []
		for other: String in THINGS:
			if (THINGS[other][4] as Dictionary).get("on", "") != id:
				continue
			# What stands on it hangs under it, one node for each of its materials.
			var nodes := []
			for mark: int in THINGS[other][2]:
				nodes.append(Node3D.new())
				nodes.back().set_meta(&"mark", mark)
				wanted.append({"wall": props, "box": THINGS[other][1], "called": [""], "marked": [mark], "into": nodes.back()})
			riding.append([other, nodes])
		bodies.add(thing, props, wanted)
		for one: Array in riding:
			_riding[one[0]] = [thing, one[1]]
	for id: String in _riding:
		bodies.add_on(_riding[id][0], _known[id], _riding[id][1])


## One body keeps the player off all that stands here, and one the ball. Whatever can go away gets its share of both for itself.
func _own_bodies(box: AABB) -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	for whole: String in ["KeepsOff", "Solid", "SolidForBall"]:
		var body := _church.get_node_or_null(whole) as StaticBody3D
		var own: StaticBody3D
		for shape: Node in body.get_children() if body != null else []:
			var middle := box.get_center() - (shape as Node3D).position if shape is CollisionShape3D and (shape as CollisionShape3D).shape is BoxShape3D else Vector3.INF
			if absf(middle.x) > box.size.x * 0.5 or absf(middle.z) > box.size.z * 0.5:
				continue
			if own == null:
				own = StaticBody3D.new()
				own.name = "OwnBody"
				own.collision_layer = body.collision_layer
				own.collision_mask = body.collision_mask
				own.physics_material_override = body.physics_material_override
				_church.add_child(own)
				if whole != "SolidForBall" and _church.ball != null:
					_church.ball.add_collision_exception_with(own)
				out.append(own)
			shape.reparent(own)
	return out


# --- every frame --------------------------------------------------------------------------------------------------------


func _process(delta: float) -> void:
	if _known.has("lift") and ride.out >= Ride.GOES_OUT:
		_list.erase(_known["lift"])
		_known.erase("lift")
		things_changed.emit.call_deferred()
	_go_on(delta)
	_heed_the_red()
	_advance_sky(delta)
	_advance_water(delta)
	_burn(delta)
	_dress_ball(delta)
	_show_logos()
	_lean()
	if not _has_spoken and not is_busy():
		_seen_for += delta
		if _seen_for > SPEAKS_AFTER:
			recite("light")


## It goes wherever the altar goes. Whoever has put it away already does not find another one there.
func _show_logos() -> void:
	if _logos != null or not _church.item.is_inside_tree():
		return
	_church.item.visible = not has_taken(&"logos") and (ride.earned or MONKEYS.all(has_taken))
	if not _church.item.visible:
		return
	_logos = _church.item
	_add("logos", [&"pen", &"pencil"], func() -> Vector3: return _logos.global_position, {
			"near": 3.0, "wide": 0.16, "on": &"altar", "takes": LOGOS, "nodes": [_logos], "can": [&"sound", &"roles"]})
	things_changed.emit.call_deferred()


func _say(occasion: String) -> void:
	if not _spoken.has(occasion):
		_spoken[occasion] = true
		moment.emit.call_deferred(occasion)


# --- what words do ------------------------------------------------------------------------------------------------------


func prepare(changer: Changer) -> void:
	changer.measure = WHITE
	changer.ceiling = CEILING
	changer.blocked = _ends
	changer.stands_at = _can_stand
	changer.paint_goes = -1
	bodies.general = changer


func will_change(things_meant: Array[Thing]) -> void:
	bodies.will_change(things_meant)


## The water was here first.
func refuses(thing: Thing, axis: StringName, _value: Variant) -> String:
	return "water_stays" if thing.id == &"water" and axis in [&"there", &"size", &"tall", &"up"] else ""


func change(thing: Thing, state: Dictionary, sudden: bool) -> bool:
	match thing.id:
		&"around", &"skylight":
			_light_sky(sudden)
		&"water":
			_colour_water(state, sudden)
		&"steps":
			_dye("Steps", str(state.get(&"colour", "")))
		&"carpet":
			_dye("Floor", str(state.get(&"colour", "")))
		&"ball":
			_hold_ball()
		&"pillar":
			_concrete = _paint_over("Conc", _concrete, str(state.get(&"colour", "")), CONCRETE, -1)
		_:
			return bodies.change(thing, sudden)
	return true


## Both the place and its light are the sky's: what is said of one holds for the other.
func _light_sky(sudden: bool) -> void:
	var light := 0
	var paint := ""
	for thing: Thing in [_known["around"], _known["skylight"]]:
		if thing.shown(&"light") != 0:
			light = thing.shown(&"light")
		if int(thing.state.get(&"there", 1)) < 0:
			light = -1
		if str(thing.state.get(&"colour", "")) != "":
			paint = thing.state[&"colour"]
	_sky_colour = SKIES.get(paint, Vector3.ONE)
	var goal := DARK if light < 0 else (BRIGHT if light > 0 else 1.0)
	if is_equal_approx(goal, _sky_goal):
		return
	_sky_goal = goal
	_sky_time = 0.0
	_sky_steps = [] if sudden else (GOES_OUT if goal < 0.5 else STRIKES)
	if not sudden:
		_church.sounds.light_on()


func _advance_sky(delta: float) -> void:
	_sky_time += delta
	var share := 1.0
	for step: Array in _sky_steps:
		if _sky_time >= float(step[0]):
			share = step[1]
	_sky = _sky_goal if _sky_steps.is_empty() or _sky_time > float(_sky_steps[-1][0]) else lerpf(DARK, maxf(_sky_goal, 1.0), share)
	if _rinsing >= 0.0:
		_rinsing += delta
		if _rinsing > RINSES:
			_rinsing = -1.0
	# The first light is the ride's to give.
	if _church.lit > 0.0:
		var now := DARK if _rinsing >= 0.0 else _sky
		if not is_equal_approx(_church.lit, now):
			_church.lit = now
	_balance = _balance.lerp(_sky_colour, 1.0 - exp(-delta * 5.0))
	if _balance.distance_to(_sky_colour) < 0.002:
		_balance = _sky_colour
	_hands.lens.white_balance = Lens.WHITE_BALANCE * _balance
	if _going < 0.0 and _hands.lens.darkness > 0.0:
		_hands.lens.darkness = maxf(0.0, _hands.lens.darkness - delta / COMES)


## Another colour for one mesh and its baked light, laid over it. "" takes it off. Returns the paint, for the next time.
func _paint_over(part: String, paint: ShaderMaterial, colour: String, typical: float, goes: int) -> ShaderMaterial:
	var mesh := _church.get_node_or_null(part) as MeshInstance3D
	if mesh == null or colour.is_empty() and paint == null:
		return paint
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = PAINT
		paint.render_priority = goes
	paint.set_shader_parameter(&"typical", typical)
	if not colour.is_empty():
		var tint := Changer.dye(colour, typical)
		paint.set_shader_parameter(&"tint", Color(tint.r, tint.g, tint.b, 0.93))
	mesh.material_overlay = paint if not colour.is_empty() else null
	return paint


## What lies under water is seen through it: its own material takes the colour, no paint would show.
func _dye(part: String, colour: String) -> void:
	var mesh := _church.get_node_or_null(part) as MeshInstance3D
	var material := mesh.material_override as ShaderMaterial if mesh != null else null
	if material == null:
		return
	if not _carpets.has(part):
		var own: Variant = material.get_shader_parameter(&"tint")
		_carpets[part] = own if own is Vector3 else RenderingServer.shader_get_parameter_default(material.shader.get_rid(), &"tint")
	var tint := Changer.dye(colour, 1.0)
	material.set_shader_parameter(&"tint", _carpets[part] if colour.is_empty() else Vector3(tint.r, tint.g, tint.b) * 0.8 + Vector3.ONE * 0.008)


# --- the water ----------------------------------------------------------------------------------------------------------


## Red is the red that breaks out before the altar; any other colour is the water's shine.
func _colour_water(state: Dictionary, sudden: bool) -> void:
	var water: Thing = _known["water"]
	var said: Variant = state.get(&"colour")
	var red := str(water.by_nature.get(&"colour", "")) == "red" if said == null else str(said) == "red"
	if red and _church.water_red < 1.0:
		_church.red_by_itself = false
		if sudden:
			_church.water_red = 1.0
		else:
			_church.break_out()
	elif not red and _church.water_red > 0.0:
		_rinse()
	var colour := str(said) if said != null and not red else ""
	_water_paint = _paint_over("Water", _water_paint, colour, 0.40 if colour == "white" else 0.11, 1)


## The light goes out for a moment, and then nothing is red.
func _rinse() -> void:
	_church.begin_anew()
	_church.red_by_itself = false
	_church.lit = DARK
	_rinsing = 0.0


## It has come by itself: that is how the water is now, and whatever colour words had given it is under the red.
func _heed_the_red() -> void:
	var water: Thing = _known["water"]
	if _church.water_red <= 0.0 or str(water.state.get(&"colour", water.by_nature.get(&"colour", ""))) == "red":
		return
	water.by_nature = {&"colour": "red"}
	if water.state.has(&"colour"):
		var next := water.state.duplicate(true)
		next.erase(&"colour")
		water.state = next
		_water_paint = _paint_over("Water", _water_paint, "", 0.17, 1)


func _advance_water(delta: float) -> void:
	var goal: float = SWELL[signi((_known["water"] as Thing).shown(&"moves"))]
	if is_equal_approx(_swell, goal):
		return
	_swell = move_toward(_swell, goal, delta * 1.4)
	var mesh := _church.get_node_or_null("Water") as MeshInstance3D
	if mesh != null and mesh.material_override is ShaderMaterial:
		(mesh.material_override as ShaderMaterial).set_shader_parameter(&"calm", _swell)


## Where a line can lie on the water before her: open water, nothing standing in it. In the church's own axes x is to her right.
func _where_words_lie(eye: Camera3D) -> Variant:
	if is_busy() or ride.is_in_lift() or eye.global_basis.z.y > 0.80:
		return null
	var ahead := Vector3(-eye.global_basis.z.x, 0.0, -eye.global_basis.z.z)
	if ahead.length() < 0.1:
		return null
	for aside: float in ASIDE:
		var forth := ahead.normalized().rotated(Vector3.UP, aside)
		var at := Vector3(eye.global_position.x, _church.to_global(Vector3(0.0, Church.WATER, 0.0)).y, eye.global_position.z) + forth * LIES_AHEAD
		var right := forth.cross(Vector3.UP).normalized()
		var free := true
		for side: float in [-0.5, 0.0, 0.5]:
			var end := at + right * PATCH.x * side
			free = free and _can_stand(end) and _ends(eye.global_position, end + Vector3.UP * 0.1) == Vector3.INF
		if free and _from_plan_of(at).length() < Church.END + Church.DOORS_AT.z:
			return Transform3D(Basis(right, forth * DRAWN_OUT, Vector3.UP), at + Vector3.UP * 0.004)
	return null


# --- the ball ----------------------------------------------------------------------------------------------------------


## It lies on the spring until the water throws it up, and then only its weight and the water move it (`church_ball.gd`). Words push it, lift it,
## hold it still or make it another size; nothing else here knows of that.
func _ball_has(axis: StringName) -> int:
	var thing: Thing = _known["ball"]
	return thing.shown(axis) if axis != &"there" else int(thing.state.get(&"there", 1))


## Gone or told to stand still it is held where it is; let go, it goes on from there.
func _hold_ball() -> void:
	var ball := _church.ball
	var held := _ball_has(&"there") < 0 or _ball_has(&"moves") < 0
	ball.visible = _ball_has(&"there") > 0
	if held and not _ball_held:
		ball.freeze = true
	elif _ball_held and not held:
		ball.freeze = ball.state == Ball.LIES
	_ball_held = held
	var skin := ball.get_node_or_null("Skin") as MeshInstance3D
	if skin == null:
		return
	var colour := str((_known["ball"] as Thing).state.get(&"colour", ""))
	var rubber := skin.material_override as ShaderMaterial
	if rubber == null or colour == _ball_colour:
		return
	# It is a colour through and through: paint laid over the green would only darken it.
	_ball_colour = colour
	rubber.set_shader_parameter(&"green", (Changer.COLOURS[colour] as Color).linear_to_srgb() if not colour.is_empty() else null)


## Whether words want it anywhere but on the spring.
func _ball_goes() -> bool:
	return not _ball_held and (_ball_has(&"up") != 0 or _ball_has(&"moves") > 0 or _ball_has(&"near") != 0 or _ball_has(&"alive") > 0)


func _physics_process(delta: float) -> void:
	var ball := _church.ball
	if ball == null or not _known.has("ball") or not ball.is_inside_tree() or _church.lit <= 0.0 or not _ball_goes():
		return
	if ball.state == Ball.LIES:
		_roll_off(ball, delta)
		return
	if ball.freeze or ball.state != Ball.GONE:
		return
	var up := _ball_has(&"up")
	var home := _church.global_basis
	var at := ball.position
	if up > 0:
		var hangs := Church.WATER + float(BALL_FLIES[mini(up, 2)]) + 0.07 * sin(Time.get_ticks_msec() * 0.0013)
		ball.apply_central_force(home * Vector3.UP * ball.mass * (Ball.G + (hangs - at.y) * BALL_HELD.x - ball.linear_velocity.y * BALL_HELD.y))
	elif up < 0:
		# Heavier than what it pushes aside.
		ball.apply_central_force(Vector3.DOWN * ball.mass * Ball.G * (14.0 if at.y - Ball.RADIUS < Church.WATER else 1.0))
	var near := _ball_has(&"near") if _ball_has(&"near") != 0 else (1 if _ball_has(&"alive") > 0 else 0)
	if near != 0:
		var to := ride.body.global_position - ball.global_position
		to.y = 0.0
		var far := to.length()
		var wants := 0.0 if far < 0.05 else (1.0 if near > 0 and far > BALL_COMES.x else (-1.0 if near < 0 and far < BALL_COMES.y else 0.0))
		ball.apply_central_force(to.normalized() * wants * ball.mass * 2.6 - Vector3(ball.linear_velocity.x, 0.0, ball.linear_velocity.z) * ball.mass * (0.5 if wants != 0.0 else 1.6))
	if _ball_has(&"moves") > 0 or _ball_has(&"alive") > 0:
		_ball_waits -= delta
		if _ball_waits <= 0.0:
			_ball_waits = _chance.randf_range(BALL_PUSHED.x, BALL_PUSHED.y)
			# Not off into the dark: from far out it is pushed back to the island.
			var off := Vector3(at.x - Church.CENTRE.x, 0.0, at.z - Church.CENTRE.z)
			var way := Vector3.FORWARD.rotated(Vector3.UP, _chance.randf_range(-PI, PI))
			if off.length() > 4.5:
				way = (way * 0.6 - off.normalized()).normalized()
			var hard := _chance.randf_range(BALL_JUMPS.x, BALL_JUMPS.y)
			ball.linear_velocity += home * (way * hard + (Vector3.UP * hard * 1.2 if up <= 0 else Vector3.ZERO))


## Off the spring at a walk, to where the water would not throw it back, on the side the player is on.
func _roll_off(ball: Ball, delta: float) -> void:
	if _ball_way == Vector3.ZERO:
		var angle := 0.0
		var to := _church.to_local(ride.body.global_position) - Church.SPRING
		if Vector2(to.x, to.z).length() > 0.3:
			angle = clampf(rad_to_deg(atan2(to.x, to.z)), Ball.OPEN_SIDE.x, Ball.OPEN_SIDE.y)
		_ball_way = Vector3(sin(deg_to_rad(angle)), 0.0, cos(deg_to_rad(angle)))
	var off := Vector2(ball.position.x - Church.SPRING.x, ball.position.z - Church.SPRING.z).length()
	var fast := BALL_LEAVES.y * smoothstep(-0.06, 0.25, off)
	var radius := Ball.RADIUS * _ball_size
	ball.position += _ball_way * fast * delta
	ball.basis = Basis(Vector3.UP.cross(_ball_way).normalized(), fast * delta / radius) * ball.basis
	if off >= BALL_LEAVES.x:
		ball.state = Ball.GONE
		ball.freeze = false
		ball.linear_velocity = _church.global_basis * _ball_way * fast
		ball.angular_velocity = _church.global_basis * Vector3.UP.cross(_ball_way) * fast / radius
		_ball_way = Vector3.ZERO


## How large it is, for the eye and for what it runs into; and its shadow on the carpet, which the church draws.
func _dress_ball(delta: float) -> void:
	var ball := _church.ball
	if ball == null or not _known.has("ball"):
		return
	var goal: float = BALL_GROWS[clampi(_ball_has(&"size"), -2, 2)]
	if not is_equal_approx(goal, _ball_size):
		var was := _ball_size
		_ball_size = move_toward(_ball_size, goal, delta * 1.5)
		for part in ball.get_children():
			if part is MeshInstance3D:
				(part as MeshInstance3D).scale = Vector3.ONE * _ball_size
			elif part is CollisionShape3D and (part as CollisionShape3D).shape is SphereShape3D:
				((part as CollisionShape3D).shape as SphereShape3D).radius = Ball.RADIUS * _ball_size
		# It grows upwards, not into the floor.
		ball.position.y += Ball.RADIUS * (_ball_size - was)
	if is_equal_approx(_ball_size, 1.0) and ball.visible:
		return
	var at := ball.global_position if ball.visible else Vector3(0.0, -100.0, 0.0)
	for part: String in ["Floor", "Steps"]:
		var mesh := _church.get_node_or_null(part) as MeshInstance3D
		if mesh != null and mesh.material_override is ShaderMaterial:
			(mesh.material_override as ShaderMaterial).set_shader_parameter(&"ball", Vector4(at.x, at.y, at.z, Ball.RADIUS * _ball_size))


# --- the candles --------------------------------------------------------------------------------------------------------


## Lit by words each has a flame at its wick. They are hung up when they are first wanted and go wherever the candles go.
func _burn(delta: float) -> void:
	var candles: Thing = _known["candles"]
	var lit := candles.shown(&"light") > 0 and bodies.is_loose(candles)
	if lit and _flames.is_empty():
		_set_wicks(candles)
	var goal := 1.0 if lit else 0.0
	_lay_pool()
	if is_equal_approx(_burns, goal):
		return
	_burns = move_toward(_burns, goal, delta * 1.5)
	for flame in _flames:
		if is_instance_valid(flame):
			flame.visible = _burns > 0.0
			(flame.material_override as ShaderMaterial).set_shader_parameter(&"burns", _burns)


## Their light on the cloth they stand on, as long as altar and candles stand as they were built.
func _lay_pool() -> void:
	if _flames.is_empty():
		return
	if _pool == null:
		var quad := PlaneMesh.new()
		quad.size = CLOTH.size
		var look := ShaderMaterial.new()
		look.shader = POOL
		look.render_priority = 1
		look.set_shader_parameter(&"measure", Vector3(WHITE.r, WHITE.g, WHITE.b))
		_pool = MeshInstance3D.new()
		_pool.mesh = quad
		_pool.material_override = look
		_pool.layers = _flames[0].layers
		_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pool.position = Vector3(CLOTH.get_center().x, CLOTH_AT, CLOTH.get_center().y)
		_church.add_child(_pool)
	var stands := func(thing: Thing) -> bool: return [&"there", &"up", &"turned", &"size", &"tall", &"near", &"right", &"many", &"moves"].all(func(axis: StringName) -> bool: return thing.shown(axis) == 0)
	_pool.visible = _burns > 0.0 and stands.call(_known["altar"]) and stands.call(_known["candles"])
	if not _pool.visible:
		return
	var flames := PackedVector4Array()
	for flame in _flames:
		if is_instance_valid(flame) and flames.size() < 4:
			flames.append(Vector4(flame.global_position.x, flame.global_position.y + 0.025, flame.global_position.z, 1.0))
	flames.resize(4)
	var look := _pool.material_override as ShaderMaterial
	look.set_shader_parameter(&"flames", flames)
	look.set_shader_parameter(&"burns", _burns)
	look.set_shader_parameter(&"strong", lerpf(CANDLE.y, CANDLE.x, clampf(_church.lit, 0.0, 1.0)))


func _set_wicks(candles: Thing) -> void:
	for node: Node3D in candles.nodes:
		if int(node.get_meta(&"mark", 0)) != WAX:
			continue
		for piece: Node in node.get_children():
			if piece is MeshInstance3D and (piece as MeshInstance3D).mesh is ArrayMesh:
				var mesh := (piece as MeshInstance3D).mesh as ArrayMesh
				for at in _tops(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]):
					_flames.append(_flame(node, piece as MeshInstance3D, at))


## The middles of the upper ends of the candles among these points: what lies within a hand's breadth of a highest point, seen from above.
static func _tops(points: PackedVector3Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rest := points.duplicate()
	while not rest.is_empty():
		var top := rest[0]
		for point in rest:
			if point.y > top.y:
				top = point
		var sum := Vector3.ZERO
		var count := 0
		var others := PackedVector3Array()
		for point in rest:
			if Vector2(top.x - point.x, top.z - point.z).length() > BREADTH:
				others.append(point)
			elif point.y > top.y - 0.02:
				sum += point
				count += 1
		out.append(Vector3(sum.x / count, top.y, sum.z / count))
		rest = others
	return out


func _flame(under: Node3D, piece: MeshInstance3D, at: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.8)
	var look := ShaderMaterial.new()
	look.shader = FLAME
	look.set_shader_parameter(&"measure", Vector3(WHITE.r, WHITE.g, WHITE.b))
	look.set_shader_parameter(&"burns", 0.0)
	look.render_priority = 1
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.material_override = look
	flame.layers = piece.layers
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_meta(Changer.BARE, true)
	under.add_child(flame)
	flame.global_position = piece.global_transform * at + Vector3.UP * 0.006
	return flame


# --- where the look ends ------------------------------------------------------------------------------------------------


func _eye() -> Vector3:
	var eye := camera()
	return eye.global_position if eye != null else Vector3.ZERO


func _ahead() -> Vector3:
	var eye := camera()
	return -eye.global_basis.z if eye != null else Vector3.FORWARD


## Above the platform as it lies in the church, from the middle of it: x to the right, y ahead.
func _from_plan_of(point: Vector3) -> Vector2:
	var at := _church.to_local(point) - Church.CENTRE
	return Vector2(at.x, -at.z)


## What the look ends on when nothing in particular is in it: the water, the steps or the carpet under it, or the concrete.
func _look_ends_on(what: String) -> Vector3:
	var now := Engine.get_process_frames()
	if now != _looked_at:
		_looked_at = now
		_in_the_look = {}
		var eye := _eye()
		var to := eye + _ahead() * 4.8
		var hit := _hit(eye, to)
		var water := _church.to_global(Vector3(0.0, Church.WATER, 0.0)).y
		var surface := eye.lerp(to, (eye.y - water) / (eye.y - to.y)) if eye.y > water and to.y < water else Vector3.INF
		if not hit.is_empty() and (surface == Vector3.INF or eye.distance_to(hit["position"]) < eye.distance_to(surface)):
			if _is_a_wall(hit):
				_in_the_look = {"pillar": hit["position"]}
			elif surface == Vector3.INF:
				return Vector3.INF
		if _in_the_look.is_empty() and surface != Vector3.INF:
			var at := _from_plan_of(surface)
			var out := maxf(maxf(PLATFORM.position.x - at.x, at.x - PLATFORM.end.x), maxf(PLATFORM.position.y - at.y, at.y - PLATFORM.end.y))
			# Red, the water hides what is under it.
			var deep := out > STEPS or _church.water_red > 0.4
			_in_the_look = {"water" if deep else ("steps" if out > 0.0 else "carpet"): surface}
	return _in_the_look.get(what, Vector3.INF)


func _wells_in_the_look() -> Vector3:
	var eye := _eye()
	var ahead := _ahead()
	var middle := _church.to_global(Vector3(Church.CENTRE.x, WELLS.x, Church.CENTRE.z))
	if ahead.y > 0.05:
		var at := eye + ahead * (middle.y - eye.y) / ahead.y
		if Vector2(at.x - middle.x, at.z - middle.z).length() < WELLS.y:
			return at
	return middle


## The first thing in the way that can be seen. What only keeps the player in, or off the spring, is nothing to be seen: the one is higher
## than anything here, the other round.
func _hit(from: Vector3, to: Vector3) -> Dictionary:
	if not ride.is_inside_tree() or not from.is_finite() or not to.is_finite():
		return {}
	var hit := ride.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Ride.SOLID))
	return hit if not hit.is_empty() and _box_of(hit) != Vector3.ZERO and _box_of(hit).y < 5.0 else {}


static func _box_of(hit: Dictionary) -> Vector3:
	var body := hit["collider"] as CollisionObject3D
	var holder := body.shape_owner_get_owner(body.shape_find_owner(hit["shape"])) as CollisionShape3D if body != null else null
	var box := holder.shape as BoxShape3D if holder != null else null
	return box.size if box != null else Vector3.ZERO


func _is_a_wall(hit: Dictionary) -> bool:
	return (hit["collider"] as Node).name == &"Solid" and _box_of(hit).y > 2.0


func _ends(from: Vector3, to: Vector3) -> Vector3:
	var hit := _hit(from, to)
	return hit["position"] if not hit.is_empty() else Vector3.INF


## Somewhere in the open, in the water or on the platform.
func _can_stand(point: Vector3) -> bool:
	if _from_plan_of(point).length() > Church.END + Church.DOORS_AT.z:
		return false
	var query := PhysicsPointQueryParameters3D.new()
	query.position = Vector3(point.x, _church.to_global(Vector3.UP * (Church.WATER + 0.55)).y, point.z)
	query.collision_mask = Ride.SOLID
	return ride.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


## The church is open; a thing is not hidden by itself or by what stands close to it.
func sees(point: Vector3) -> bool:
	var eye := _eye()
	var far := eye.distance_to(point)
	return far < 1.5 or _ends(eye, eye.lerp(point, 1.0 - 1.35 / far)) == Vector3.INF


# --- how she sees -------------------------------------------------------------------------------------------------------


func on_glass(point: Vector3) -> Vector2:
	var eye := camera()
	if eye == null or eye.is_position_behind(point):
		return Vector2.INF
	return _hands.on_screen(point) * eye.get_viewport().get_visible_rect().size


func sees_as(view: Dictionary, nearer: float, towards: Vector3) -> void:
	var feet := ride.body.global_position.y
	var water := _church.to_global(Vector3.UP * Church.WATER).y
	_lifted = clampf(EYE * float(view.get("height", 1.0)) + float(view.get("lift", 0.0)), maxf(0.16, water + OVER_WATER - feet), CEILING) - EYE
	_leans = float(view.get("roll", 0.0)) + sin(Time.get_ticks_msec() * 0.0011) * float(view.get("sway", 0.0))
	_nearer = nearer
	_towards = towards
	_hands.eye_height = EYE + _lifted


## The ride has put the camera where it is by now. She bends nearer all of the way, for this lens has no other; and the picture leans.
func _lean() -> void:
	var eye := camera()
	if eye == null or eye.global_transform.is_equal_approx(_leaned):
		return
	if _nearer <= 1.001 and is_zero_approx(_leans):
		_leaned = Transform3D.IDENTITY
		return
	if _nearer > 1.001 and _towards.is_finite():
		var far := eye.global_position.distance_to(_towards)
		eye.global_position = eye.global_position.lerp(_towards, clampf(1.0 - maxf(1.0 / _nearer, KEEPS_OFF / maxf(far, 0.01)), 0.0, 1.0))
	if not is_zero_approx(_leans):
		eye.global_basis = eye.global_basis * Basis(Vector3.BACK, _leans)
	_leaned = eye.global_transform


func facing() -> Vector2:
	var ahead := _ahead()
	return Vector2(rad_to_deg(atan2(-ahead.x, -ahead.z)), rad_to_deg(asin(clampf(ahead.y, -1.0, 1.0))))


# --- out ----------------------------------------------------------------------------------------------------------------


func leads_on() -> bool:
	return true


## There is nothing behind the church yet: every way out of it is a way back to it.
func leave_by(_thing: Thing) -> void:
	if _going < 0.0:
		_going = 0.0


func _go_on(delta: float) -> void:
	if _going < 0.0:
		return
	_going += delta
	_hands.lens.darkness = smoothstep(0.0, LEAVES, _going)
	if _going < LEAVES:
		return
	_going = -1.0
	_hands.lens.darkness = 1.0
	var feet := ride.to_global(Church.DOORS_AT + AGAIN)
	ride.body.global_position = feet
	ride.body.velocity = Vector3.ZERO
	_hands.put(feet)
	Blur.cuts += 1
	_turn_to.call(0.0)
	_spoken.erase("church_again")
	_say("church_again")
