extends Node3D
## Floor three: the church in the dark, standing in water. When the doors open there is nothing; then the sky over its wells snaps on (`lit`) and an island
## stands in black water, upside down in it too. The water is clear at first. Once the player comes to the building it heaves in front of the altar, a red
## spring breaks out, and with every beat of it the red goes further, until all the water is red (`water_red`).
##
## The level's axes: x right, y up, -z ahead. The church has its diagonal turned to the doors and stands where its light was made for, the cross 18.8 m
## before the origin. The elevator's doorway lies behind that (`DOORS_AT`), so that the island is small and far when the doors open; how far is that one
## number, everything that belongs to the doors goes with it. The water lies 3 cm below the sill and is 35 cm deep.
## Light is measured as in the hotel and is meant for the player's camera (`BodyLens`): 0.02 is a lit wall.
## `load_level()` may run on a thread; `place()` then puts it into the tree. (No class_name: whoever wants it preloads it.)

## The player has come so near that the water begins to turn, and: it is red all over.
signal reached_building
signal turned_red
## The water breaks open: a moment for the player to start.
signal spring_broke

const Mirror := preload("res://scripts/church/water_mirror.gd")
const Sounds := preload("res://scripts/church/church_sounds.gd")
const Spring := preload("res://scripts/church/church_spring.gd")
const Ball := preload("res://scripts/church/church_ball.gd")
const BallLook := preload("res://scripts/church/church_ball_look.gd")
const Item := preload("res://scripts/church/church_item.gd")
const Guard := preload("res://scripts/world/upload_guard.gd")
const HOME := "res://assets/floor_three_church"
const SHADERS := "res://shaders/church/"
const PARTS: Array[String] = ["conc", "props", "edges", "aloft", "floor", "steps", "sky", "light_a", "light_b", "light_c", "light_things", "light_edges",
	"light_aloft", "light_floor", "light_steps", "concrete_colour", "concrete_normal", "carpet", "wander", "ring", "stain"]
## Under the cross, on the platform; and the levels of the water and of the ground around the steps.
const CENTRE := Vector3(0.0, -0.06, -18.8)
## The middle of the elevator's doorway, on its floor. The church's light was made with the doors at the origin; they stand further off (planner, 2026-12-27).
const DOORS_AT := Vector3(0.0, 0.0, 10.0)
const WATER := -0.03
const GROUND := -0.38
## Where the spring breaks out, before the altar.
const SPRING := Vector3(0.08, -0.06, -16.75)
## Here, this far from the cross, between the first two columns, the water begins to heave, and so many seconds later it is red everywhere.
const RED_FROM := 8.9
const RED_SECONDS := 4.1
## Nobody walks further behind the cross than this: out there it is night, and there is no way. The way ends all round, in a circle through the doorway.
const END := 18.75
## Half the gap that is left in that before the elevator.
const DOORWAY := 1.3
const DROPS := 48
const DROP_SECONDS := 4.0
## How hard a foot and a drop from the ceiling push the water.
const FOOT := 0.16
const DRIP := 0.30
const DRIP_PAUSE := Vector2(1.1, 4.0)
## The rings the spring sends out: when it breaks open, with every beat, and where its water comes down again (this often a second).
const OUTBREAK := 1.7
const THROB := 0.8
const SPLASH := 0.22
const SPLASHES := 3.5
## Reflection straight on, roughness, by the name of the material in Blender.
const SHINE := {"wood": Vector2(0.04, 0.40), "type": Vector2(0.04, 0.34), "wax": Vector2(0.03, 0.42), "rodsteel": Vector2(0.10, 0.45), "black": Vector2(0.04, 0.40)}

## The sky over the wells: 1 on, 0 out. It has no in-between of its own; who wants a flicker sets it frame by frame.
var lit := 1.0: set = _set_lit
## 0 clear, 1 red all over. It moves by itself when the player comes near, unless `red_by_itself` is false.
var water_red := 0.0: set = _set_water_red
var red_by_itself := true
var mirror: Mirror
var sounds := Sounds.new()
var spring := Spring.new()
## The green ball on the spring's eye.
var ball := Ball.new()
## What lies on the altar for whoever has earned it (`ChurchRide.earned`); hidden otherwise, and once it is taken.
var item := Item.new()

var _parts := {}
var _things: Array[ShaderMaterial] = []
var _water: ShaderMaterial
var _linen: Array[ShaderMaterial] = []
var _gate: CollisionShape3D
var _look := BallLook.new()
var _ground: Array[ShaderMaterial] = []
var _keeps_off: StaticBody3D				# holds back the player, not the ball
var _drops: Array[Vector4] = []				# x, z, when, strength
var _clock := 0.0
var _coming := false
var _last_foot := Vector3.INF
var _feet := Vector3.INF
var _side := 1.0
var _next_drip := 1.5
var _next_splash := 0.0
var _next_wake := 0.0
var _beats := 0
var _chance := RandomNumberGenerator.new()


static func is_here() -> bool:
	return ResourceLoader.exists(HOME + "/conc.res")


## Everything that takes time and does not need the tree.
func load_level() -> void:
	for attempt in Guard.ATTEMPTS:
		Guard.begin()
		for part in PARTS:
			if Guard.hurry:															# the program is being closed
				return
			_parts[part] = _read("%s/%s.res" % [HOME, part], attempt)
		var things := Item.files() if Item.is_here() else {}
		for part: String in things:
			if Guard.hurry:
				return
			item.take(part, _read(things[part], attempt))
		if not Guard.was_too_busy():
			break
	sounds.read()
	spring.read()


static func _read(file: String, attempt: int) -> Resource:
	return Guard.send(ResourceLoader.load.bind(file, "", ResourceLoader.CACHE_MODE_REUSE if attempt == 0 else ResourceLoader.CACHE_MODE_REPLACE))


func place() -> void:
	_chance.seed = 3
	var concrete := _material("church_concrete", {"light_a": "light_a", "light_b": "light_b", "light_c": "light_c", "colour": "concrete_colour",
			"relief": "concrete_normal", "wander": "wander"})
	concrete.set_shader_parameter("landing", DOORS_AT.z)
	_stand("conc", concrete, true).extra_cull_margin = DOORS_AT.z
	for thing: String in ["props", "edges"]:
		var material := _material("church_thing", {"page": "light_things" if thing == "props" else "light_edges"})
		_let_shine(material)
		material.set_shader_parameter("stain", _parts["stain"])
		var shine := PackedVector3Array()
		for name: String in _parts[thing].get_meta("materials"):
			var sort: Vector2 = SHINE.get(name.get_slice(".", 0), Vector2.ZERO)
			if name.get_slice(".", 0) == "linen":
				material.set_shader_parameter("linen", shine.size())
				_linen.append(material)
			shine.append(Vector3(sort.x, sort.y, 0.0))
		shine.resize(16)
		material.set_shader_parameter("shine_rough", shine)
		_stand(thing, material, thing == "props")
	_stand("aloft", _material("church_metal", {"light": "light_aloft"}), true)
	for part: String in ["floor", "steps"]:
		_ground.append(_material("church_ground", {"light": "light_" + part, "carpet": "carpet"}))
		_stand(part, _ground[-1], false)
	_stand("sky", _material("church_sky", {}), true)
	_pour()
	_make_solid()
	add_child(sounds)
	spring.name = "Spring"
	spring.position = SPRING
	add_child(spring)
	spring.place(1 | 1 << (Mirror.LAYER - 1))
	for material in spring.materials:
		_let_shine(material)
		_things.append(material)
	_lay_ball()
	_lay_item()
	_set_lit(lit)
	_set_water_red(water_red)


## The light snaps on: the picture in this frame, the contact far up in the hall with it.
func let_light_in() -> void:
	lit = 1.0
	sounds.light_on()


## The water heaves and breaks open, and the red goes out from there. It happens by itself when the player comes near, unless `red_by_itself` is false.
func break_out() -> void:
	if _coming:
		return
	_coming = true
	_beats = 0
	spring.begin()
	ball.let_go()
	sounds.break_out()


## The world is held: settings are open, or the window is out of focus.
func set_paused(paused: bool) -> void:
	set_process(not paused)
	ball.hold(paused)
	sounds.set_paused(paused)


## Everything as it was when the doors opened: nothing lit, the water clear and still.
func begin_anew() -> void:
	_coming = false
	spring.stop()
	ball.lie_down()
	_look.dry()
	sounds.still()
	_bridge(false)
	_stain(-1.0)
	_last_foot = Vector3.INF
	_feet = Vector3.INF
	_drops.clear()
	water_red = 0.0
	lit = 0.0


func _notification(what: int) -> void:
	# A church that was read and never stood anywhere.
	if what == NOTIFICATION_PREDELETE:
		for part: Node in [sounds, spring, ball, _look, item]:
			if is_instance_valid(part) and part.get_parent() == null:
				part.free()


## Where the player's feet are after each tick. Every step sends its rings over the water, and near the church the red begins to come.
func walked(feet: Vector3, on_floor: bool, delta: float) -> void:
	var here := to_local(feet)
	if _feet != Vector3.INF and delta > 0.0:
		ball.touched_by(here, ((here - _feet) / delta).limit_length(6.0))
	_feet = here
	ball.towards = here
	var flat := Vector3(here.x, 0.0, here.z)
	if _last_foot == Vector3.INF:
		_last_foot = flat
	if red_by_itself and not _coming and lit > 0.0 and Vector2(here.x - CENTRE.x, here.z - CENTRE.z).length() < RED_FROM:
		reached_building.emit()
		break_out()
	if not on_floor or here.y > WATER or flat.distance_to(_last_foot) < 0.80:
		return
	var way := (flat - _last_foot).normalized()
	_last_foot = flat
	_side = -_side
	var foot := flat + way * 0.12 + way.cross(Vector3.UP) * 0.10 * _side
	touch_water(foot, FOOT)
	touch_water(foot - way * 0.13, -FOOT * 0.55)
	sounds.wade(depth_at(here) / (WATER - GROUND))


## Something touches the water at `at` (in the level's own space).
func touch_water(at: Vector3, strength: float) -> void:
	if _drops.size() >= DROPS:
		_drops.pop_front()
	_drops.append(Vector4(at.x, at.z, _clock, strength))


## How deep the water is there.
func depth_at(at: Vector3) -> float:
	return clampf(WATER - at.y, 0.0, WATER - GROUND)


func _process(delta: float) -> void:
	if _water == null:
		return
	_clock += delta
	if lit <= 0.0 and not _coming:
		spring.rehearse()
	if _coming:
		_well_up(delta)
	_watch_ball(delta)
	_next_drip -= delta
	if _next_drip < 0.0:
		_next_drip = _chance.randf_range(DRIP_PAUSE.x, DRIP_PAUSE.y)
		var far := _chance.randf_range(3.0, 11.0)
		var at := CENTRE + Vector3(far, 0.0, 0.0).rotated(Vector3.UP, _chance.randf_range(0.0, TAU))
		touch_water(at, DRIP * _chance.randf_range(0.6, 1.2))
		sounds.drip(Vector3(at.x, WATER, at.z))
	while not _drops.is_empty() and _clock - _drops[0].z > DROP_SECONDS:
		_drops.pop_front()
	var seen := PackedVector4Array()
	for drop in _drops:
		var at := to_global(Vector3(drop.x, 0.0, drop.y))
		seen.append(Vector4(at.x, at.z, _clock - drop.z, drop.w))
	_water.set_shader_parameter("drop_count", seen.size())
	seen.resize(DROPS)
	_water.set_shader_parameter("drops", seen)
	_water.set_shader_parameter("clock", _clock)


## The spring goes on: its water, its rings, the red it drives, the drops on the altar cloth.
func _well_up(delta: float) -> void:
	spring.advance(delta)
	var after := spring.seconds - Spring.SWELL
	if after >= _beats * Spring.BEAT:
		touch_water(SPRING, OUTBREAK if _beats == 0 else THROB)
		_beats += 1
		if _beats == 1:
			_bridge(true)
			spring_broke.emit()
	_next_splash -= delta
	if after > 0.25 and _next_splash < 0.0:
		_next_splash = _chance.randf_range(0.5, 1.5) / SPLASHES
		touch_water(SPRING + Vector3(_chance.randf_range(0.35, 1.0), 0.0, 0.0).rotated(Vector3.UP, _chance.randf_range(0.0, TAU)), SPLASH * _chance.randf_range(0.5, 1.4))
	_water.set_shader_parameter("broken", after)
	_stain(after)
	if water_red < 1.0:
		water_red = maxf(water_red, (red_reach(after) + 1.2) / 20.0)
		if water_red >= 1.0:
			turned_red.emit()


## How far from the spring the red has come, in metres, so many seconds after the outbreak: a stain while the water heaves, then further with every beat.
static func red_reach(after: float) -> float:
	if after < 0.0:
		return -1.2 + 1.9 * smoothstep(-Spring.SWELL, 0.0, after)
	var a := after + 0.10 * sin(TAU * after / Spring.BEAT)
	return 0.7 + 1.9 * a + 0.85 * a * a


## The ball on the spring's eye, and what it alone runs into: the altar, the desk and the stone as they really are. What keeps the player away from them is
## larger, and it does not keep the ball.
func _lay_ball() -> void:
	var own := StaticBody3D.new()
	own.name = "SolidForBall"
	add_child(own)
	for one: Array in [[Vector3(0.0, 0.92, 0.0), Vector3(1.62, 0.20, 1.62)], [Vector3(0.0, 0.62, 0.79), Vector3(1.60, 0.44, 0.04)], [Vector3(0.0, 0.62, -0.79), Vector3(1.60, 0.44, 0.04)],
			[Vector3(0.0, 0.41, 0.0), Vector3(0.86, 0.86, 0.86)], [Vector3(-0.845, 0.60, 2.405), Vector3(0.61, 1.20, 0.35)], [Vector3(0.05, 0.40, -2.50), Vector3(1.1, 1.3, 1.1)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = one[1]
		shape.shape = box
		shape.position = CENTRE + one[0]
		own.add_child(shape)
	ball.name = "Ball"
	ball.spring = spring
	ball.level = WATER
	ball.eye = SPRING
	add_child(ball)
	ball.add_collision_exception_with(_keeps_off)
	ball.lie_down()
	ball.struck.connect(_ball_struck)
	ball.plunged.connect(_ball_plunged)
	_look.name = "BallLook"
	add_child(_look)
	_look.dress(ball, spring.drop, _parts["wander"], WATER, 1 | 1 << (Mirror.LAYER - 1))
	for material in _look.materials:
		_let_shine(material)
		_things.append(material)


## It is there from the beginning, so that nothing has to be made ready when it is seen; whoever owns the ride shows it.
func _lay_item() -> void:
	if not Item.is_here():
		return
	item.place()
	item.visible = false
	add_child(item)
	for material in item.materials:
		_let_shine(material)
		_things.append(material)


func _ball_struck(speed: float) -> void:
	sounds.ball_hit(ball.position, speed)


func _ball_plunged(speed: float) -> void:
	touch_water(ball.position, clampf(speed * 0.35, 0.2, 1.5))
	sounds.ball_plunge(ball.position, speed)
	_look.splash(ball.position, speed)


## Its shadow on the carpet, its wake, and the sound of the water it pushes along.
func _watch_ball(delta: float) -> void:
	_look.advance(delta, ball, water_red)
	var at := ball.global_position
	for material in _ground:
		material.set_shader_parameter("ball", Vector4(at.x, at.y, at.z, Ball.RADIUS))
	var flat := Vector2(ball.linear_velocity.x, ball.linear_velocity.z).length()
	var swims := ball.state == Ball.GONE and not ball.freeze and ball.position.y - Ball.RADIUS < WATER
	sounds.ball_rolls(ball.position, flat if swims else 0.0, delta)
	_next_wake -= delta * flat
	if swims and _next_wake < 0.0:
		_next_wake = 0.16
		touch_water(ball.position, clampf(flat * 0.16, 0.02, 0.22))


func _stain(after: float) -> void:
	for material in _linen:
		material.set_shader_parameter("stain_now", after)


## Nobody walks through the column.
func _bridge(shut: bool) -> void:
	if _gate != null:
		_gate.set_deferred("disabled", not shut)


func _let_shine(material: ShaderMaterial) -> void:
	material.set_shader_parameter("wells", Vector4(0.24, 0.13, 0.13, 0.24))
	material.set_shader_parameter("centre", CENTRE)


func _set_lit(value: float) -> void:
	if value > 0.0 and lit <= 0.0 and not _coming:
		spring.stop()																	# the rehearsal in the dark is over
	lit = value
	for material in _things:
		material.set_shader_parameter("lit", value)


func _set_water_red(value: float) -> void:
	water_red = clampf(value, 0.0, 1.0)
	if _water != null:
		_water.set_shader_parameter("red", water_red)
	for material in item.materials:
		material.set_shader_parameter("red", water_red)


func _material(shader: String, pictures: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + shader + ".gdshader")
	for name: String in pictures:
		material.set_shader_parameter(name, _parts[pictures[name]])
	_things.append(material)
	return material


func _stand(part: String, material: ShaderMaterial, mirrored: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part.to_pascal_case()
	node.mesh = _parts[part]
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if mirrored:
		node.layers |= 1 << (Mirror.LAYER - 1)
	add_child(node)
	return node


func _pour() -> void:
	_water = _material("church_water", {"ring": "ring", "wander": "wander"})
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (DOORS_AT.z - CENTRE.z + 3.1) * sqrt(2.0)						# it stands on its corner: that lies in the elevator
	var node := MeshInstance3D.new()
	node.name = "Water"
	node.mesh = plane
	node.material_override = _water
	node.position = Vector3(CENTRE.x, WATER, CENTRE.z)
	node.rotation.y = PI / 4.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	mirror = Mirror.new()
	mirror.name = "Mirror"
	add_child(mirror)
	mirror.level = WATER
	_water.set_shader_parameter("mirror", mirror.picture())
	_water.set_shader_parameter("spring", SPRING)
	_water.set_shader_parameter("mirror_wide", Mirror.WIDE)


## The ground, the two steps (as slopes, so that nobody stumbles under water), piers, altar, desk, stone, and the end of the way.
func _make_solid() -> void:
	var body := StaticBody3D.new()
	body.name = "Solid"
	add_child(body)
	_keeps_off = StaticBody3D.new()
	_keeps_off.name = "KeepsOff"
	add_child(_keeps_off)
	var ground := CollisionShape3D.new()
	ground.shape = WorldBoundaryShape3D.new()
	ground.position.y = GROUND
	body.add_child(ground)
	_slope(body, [Rect2(-1.62, -4.40, 3.17, 7.45)], 0.88, -0.32, -0.16)
	_slope(body, [Rect2(-1.62, -4.40, 3.17, 7.45)], 0.0, -0.16, 0.0)
	# the landing before the doors
	var landing: Array[Vector3] = [Vector3(-1.5, 0.0, 0.8), Vector3(1.5, 0.0, 0.8), Vector3(-1.5, 0.0, 0.0), Vector3(1.5, 0.0, 0.0), Vector3(-1.9, GROUND, -1.35),
			Vector3(1.9, GROUND, -1.35), Vector3(-1.9, GROUND, 0.8), Vector3(1.9, GROUND, 0.8)]
	for index in landing.size():
		landing[index] += DOORS_AT
	_hull(body, landing)
	for turn in 4:
		for side: float in [-1.0, 1.0]:
			_box(body, Vector3(1.10 * side, 7.74, 0.85), Vector3(0.36, 0.50, 2.5), turn)			# the piers, in Blender's axes
	_box(_keeps_off, Vector3(0.0, 0.0, 0.5), Vector3(2.0, 2.0, 1.1), 0, PI / 4.0)
	_box(_keeps_off, Vector3(-2.30, -1.10, 0.55), Vector3(0.62, 0.62, 1.2), 0, PI / 4.0)
	_box(_keeps_off, Vector3(1.75, 1.72, 0.2), Vector3(1.35, 1.25, 1.8), 0)
	_gate = CollisionShape3D.new()
	var column := CylinderShape3D.new()
	column.radius = 1.05																	# not nearer than a long step: it would strike her down
	column.height = 3.0
	_gate.shape = column
	_gate.position = SPRING + Vector3(0.0, 1.0, 0.0)
	_gate.disabled = true
	_keeps_off.add_child(_gate)
	for side: float in [-1.0, 1.0]:
		_fence(body, DOORS_AT + Vector3((DOORWAY + 1.5) * side, 1.0, 0.2), 3.0, 0.0)
	var round_ := END + DOORS_AT.z * 0.5
	for index in range(1, 24):																			# the first would stand across the doors
		var angle := TAU * index / 24.0
		_fence(body, Vector3(CENTRE.x, 1.0, CENTRE.z + DOORS_AT.z * 0.5) + Vector3(sin(angle), 0.0, cos(angle)) * (round_ + 0.25), 0.285 * round_, angle)


func _fence(body: StaticBody3D, at: Vector3, wide: float, angle: float) -> void:
	var fence := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(wide, 6.0, 0.5)
	fence.shape = slab
	fence.position = at
	fence.rotation.y = angle
	body.add_child(fence)


## A place of the Blender scene (x, y, z up; the origin under the cross) in the level.
static func from_plan(at: Vector3) -> Vector3:
	const HALF := 0.70710678
	return CENTRE + Vector3((at.x - at.y) * HALF, at.z, -(at.x + at.y) * HALF)


func _box(body: StaticBody3D, at: Vector3, size: Vector3, turn: int, twist := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.z, size.y)
	shape.shape = box
	shape.position = from_plan(at.rotated(Vector3.BACK, turn * PI / 2.0))
	shape.rotation.y = turn * PI / 2.0 + PI / 4.0 + twist
	body.add_child(shape)


func _slope(body: StaticBody3D, plan: Array[Rect2], grow: float, low: float, high: float) -> void:
	for stage in plan:
		var points: Array[Vector3] = []
		for ring: Vector2 in [Vector2(grow, high), Vector2(grow + 0.34, low)]:
			var a := stage.grow(ring.x)
			for corner: Vector2 in [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]:
				for cut: Vector2 in [Vector2(0.6, 0.0), Vector2(0.0, 0.6)]:
					var to_middle := (a.get_center() - corner).sign()
					var at := corner + cut * to_middle
					points.append(from_plan(Vector3((at.y + at.x) * 0.70710678, (at.y - at.x) * 0.70710678, ring.y)))
		_hull(body, points)


func _hull(body: StaticBody3D, points: Array[Vector3]) -> void:
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = PackedVector3Array(points)
	shape.shape = hull
	body.add_child(shape)
