extends SceneTree
## Floor three (`scripts/church/church_floor.gd`): from the elevator's sill one wades down into the water and up onto the platform, nobody walks through a
## pier or out of the world; the light is all or nothing; the spring breaks out only when the player comes, once, and dyes all the water.

const Church := preload("res://scripts/church/church_floor.gd")
const Spring := preload("res://scripts/church/church_spring.gd")
const Pace := preload("res://scripts/church/church_pace.gd")

const TICK := 1.0 / 60.0

var _failures: Array[String] = []
var _heard: Array[String] = []


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	if not Church.is_here():
		print("church floor tests skipped: the level is not in this copy")
		quit(0)
		return
	await _run()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("church floor tests passed")
	quit(0 if _failures.is_empty() else 1)


func _run() -> void:
	var unborn := Church.new()
	unborn.load_level()
	unborn.free()
	var church := Church.new()
	church.reached_building.connect(func() -> void: _heard.append("near"))
	church.turned_red.connect(func() -> void: _heard.append("red"))
	church.spring_broke.connect(func() -> void: _heard.append("broke"))
	church.load_level()
	root.add_child(church)
	church.place()
	church.begin_anew()
	await physics_frame
	await physics_frame
	_test_light(church)
	var body := _somebody(church)
	await _walk(church, body, Vector3(0.0, 0.0, -1.0), 3.0)
	_check(absf(body.position.y - Church.GROUND) < 0.03, "after three metres they stand on the ground, not at %.2f" % body.position.y)
	_check(absf(church.depth_at(body.position) - 0.35) < 0.03, "the water is 35 cm deep there")
	_check(_heard.is_empty() and church.water_red == 0.0, "far from the church the water stays clear")
	church.lit = 0.0
	body.position = Vector3(0.0, Church.GROUND, -8.5)
	await _walk(church, body, Vector3.ZERO, 0.2)
	_check(_heard.is_empty(), "nothing turns red in the dark")
	church.lit = 0.0
	for step in 200:
		church._process(1.0 / 60.0)
	_check(church.spring.rehearse() and not _is_seen(church.spring), "in the dark the spring has been gone through once")
	church.lit = 1.0
	_check(not _is_seen(church.spring), "and there is no spring yet")
	_check(not church.sounds._hum.playing, "in the dark no tube hums")
	church.let_light_in()
	_check(church.sounds._hum.playing and church.sounds._hum.volume_db < Church.Sounds.AIR_DB, "the hum comes with the light, and only a little of it")
	await _walk(church, body, Vector3(0.0, 0.0, -1.0), 1.2)
	_check(_heard == ["near"] and _is_seen(church.spring), "between the first columns the water begins to heave: %s" % [_heard])
	await _walk(church, body, Vector3(0.0, 0.0, -1.0), 0.8)
	_check(_heard == ["near", "broke"] and church.water_red > 0.05 and church.water_red < 0.5, "then it breaks open, and the red goes out from there: %s, %.2f" % [_heard, church.water_red])
	await _walk(church, body, Vector3(0.0, 0.0, -1.0), 3.6)
	_check(absf(body.position.y - Church.CENTRE.y) < 0.03, "both steps can be climbed under water: %.2f at %.2f" % [body.position.y, body.position.z])
	_check(body.position.z > Church.SPRING.z + 0.6, "nobody walks through the column: %.2f" % body.position.z)
	church._process(Church.RED_SECONDS)
	church._process(Church.RED_SECONDS)
	_check(_heard == ["near", "broke", "red"] and church.water_red == 1.0, "then it is red all over, once: %s" % [_heard])
	_test_spring(church)
	_test_pace()
	church.begin_anew()
	_check(not church.sounds._hum.playing, "and is gone when all begins anew")
	church.lit = 1.0
	church.red_by_itself = false
	await _walk(church, body, Vector3(0.0, 0.0, -1.0), 2.5)
	_check(body.position.z > Church.CENTRE.z + 0.9 and body.position.z < Church.SPRING.z, "the spring is gone, the altar stands in the way: %.2f" % body.position.z)
	_check(not _is_seen(church.spring) and church.water_red == 0.0, "who wants to decide for themselves when it comes, can")
	for turn in 4:
		var pier := Church.from_plan(Vector3(1.10, 7.74, 0.0).rotated(Vector3.BACK, turn * PI / 2.0))
		var from := Church.CENTRE + (pier - Church.CENTRE) * 0.75
		body.position = Vector3(from.x, Church.GROUND + 0.02, from.z)
		await _walk(church, body, (Vector3(pier.x, 0.0, pier.z) - Vector3(from.x, 0.0, from.z)).normalized(), 3.0)
		_check(Vector2(body.position.x - pier.x, body.position.z - pier.z).length() < 1.2, "pier %d is solid" % turn)
	var middle := Vector3(Church.CENTRE.x, Church.GROUND + 0.02, Church.CENTRE.z + Church.DOORS_AT.z * 0.5)
	var end := Church.END + Church.DOORS_AT.z * 0.5
	for turn in 24:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * (turn + 0.5) / 24.0)							# to both sides of the doorway, not into it
		body.position = middle + way * (end - 1.0)
		await _walk(church, body, way, 1.6)
		var far := Vector2(body.position.x - middle.x, body.position.z - middle.z).length()
		_check(far < end + 0.2 and body.position.y > Church.GROUND - 0.1, "nobody leaves the world, way %d: %.1f m" % [turn, far])
	for index in 200:
		church.touch_water(Vector3(index * 0.01, 0.0, 0.0), 0.1)
	_check(church._drops.size() == Church.DROPS, "old rings make room for new ones")
	church.begin_anew()
	_check(church.water_red == 0.0 and church.lit == 0.0, "it can begin anew")
	church.queue_free()
	body.queue_free()
	await process_frame


func _test_light(church: Church) -> void:
	var dark := true
	for material in church._things:
		dark = dark and material.get_shader_parameter("lit") == 0.0
	_check(dark and church._things.size() >= 7, "before the light comes nothing is lit")
	church.lit = 1.0
	_check(church._things.all(func(material: ShaderMaterial) -> bool: return material.get_shader_parameter("lit") == 1.0), "then everything is, in the same frame")


func _test_spring(church: Church) -> void:
	var before := -INF
	var falls := false
	for step in 100:
		var reach := Church.red_reach(step * 0.05 - Spring.SWELL)
		falls = falls or reach < before
		before = reach
	_check(not falls and Church.red_reach(Church.RED_SECONDS - Spring.SWELL) > 18.5, "the red only ever goes further, and is everywhere in time")
	var spring := church.spring
	var lost := 0
	for step in 400:
		spring.advance(0.031)
		lost += 0 if (spring.get_node("Water") as MeshInstance3D).mesh != null else 1
	_check(lost == 0, "the beats go round without a gap: %d" % lost)
	var weakest := INF
	var strongest := 0.0
	for step in 60:
		spring.advance(Spring.BEAT / 60.0)
		weakest = minf(weakest, spring.pulse())
		strongest = maxf(strongest, spring.pulse())
	_check(weakest < 0.15 and strongest > 0.95, "it beats: %.2f to %.2f" % [weakest, strongest])


func _test_pace() -> void:
	var view := SubViewport.new()
	view.scaling_3d_scale = 0.8
	var pace := Pace.new()
	pace.watch(view)
	for i in 600:
		pace.frame_took(16.7)
	_check(pace.step == 0 and is_equal_approx(view.scaling_3d_scale, 0.8), "while the frames come in time nothing changes")
	pace.frame_took(900.0)
	_check(pace.step == 0, "nor does one long frame change it")
	for i in 200:
		pace.frame_took(30.0)
	_check(pace.step == Pace.STEPS.size() - 1 and is_equal_approx(view.scaling_3d_scale, 0.8 * Pace.STEPS[-1]), "when they are slow the picture gets fewer lines: %.2f" % view.scaling_3d_scale)
	for i in 6000:
		pace.frame_took(16.7)
	_check(pace.step == 0 and is_equal_approx(view.scaling_3d_scale, 0.8), "and all of them again afterwards: %.2f" % view.scaling_3d_scale)
	pace.free()
	view.free()


func _is_seen(spring: Spring) -> bool:
	return (spring.get_node("Mound") as MeshInstance3D).visible


func _somebody(church: Church) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	var solid := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.7
	solid.shape = capsule
	solid.position.y = 0.85
	body.add_child(solid)
	body.floor_snap_length = 0.4
	body.floor_max_angle = deg_to_rad(50.0)
	church.get_parent().add_child(body)
	body.position = Church.DOORS_AT + Vector3(0.0, 0.02, 0.2)
	return body


func _walk(church: Church, body: CharacterBody3D, way: Vector3, seconds: float) -> void:
	for tick in int(seconds / TICK):
		body.velocity = Vector3(way.x * 1.5, body.velocity.y - 9.8 * TICK, way.z * 1.5)
		await physics_frame
		body.move_and_slide()
		church.walked(body.position, body.is_on_floor(), TICK)


func _check(so: bool, what: String) -> void:
	if not so:
		_failures.append(what)
