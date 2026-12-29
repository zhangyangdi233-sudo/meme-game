extends SceneTree
## The elevator's security camera comes off its wall into the player's hand (planner, 2026-12-26: 「乙 她把監視器拔下來拿著」). Reckoned by itself
## (`elevator_ride_taking.gd`): it leaves the corner where it hung, stays in the car, and ends exactly where the player holds it with exactly their lens,
## without a jump whatever they do meanwhile; nothing is seen twice while its picture clears up; the palm lets go first, keys and mouse come back last and
## little by little. And taken by the crossing: only before a level that films the player itself, once, held while the game is held, and with nothing of the
## ride left afterwards.

const TakingScript := preload("res://scripts/world/elevator_ride_taking.gd")
const LensScript := preload("res://scripts/world/body_lens.gd")

const TICK := 1.0 / 60.0
const WIDE := 16.0 / 9.0
const EYES := Vector3(0.0, 1.56, 0.0)
## How fast the camera moves at most (m/s), beside the player's own pace, and how fast it is turned (degrees a second): it is torn off and swung round.
const FASTEST := 2.6
const FASTEST_TURN := 650.0
## Where the picture of the security camera and that of the player's lens show the same, they are no further apart (half heights).
const SAME_PICTURE := 0.0075
## The car inside its walls as the camera may use it, from the doorway of floor two (metres).
const CAR_ROOM := AABB(Vector3(-0.60, 0.9, 0.0), Vector3(1.20, 1.45, 1.70))
## What a player may do meanwhile: how they want to go on (m/s, to the right and ahead) and how fast they look round (degrees a second).
const WALKS := {
	"straight on": [Vector2(0.0, 0.9), 0.0],
	"running": [Vector2(0.0, 3.4), 0.0],
	"standing": [Vector2.ZERO, 0.0],
	"back": [Vector2(0.0, -3.4), 0.0],
	"aside, looking round": [Vector2(3.4, 0.0), 220.0],
	"spinning round": [Vector2.ZERO, -1400.0],
}

var _failures: Array[String] = []


## A level that films the player itself: in every frame it puts their camera where they hold it.
class Filmed extends ElevatorRideLevel:
	var camera: Camera3D
	var taken_behind := -1.0
	var taken_times := 0
	var received := 0
	var came := 0
	var feet := Vector3.ZERO
	var turned := 0.0
	var own := Transform3D.IDENTITY

	func build() -> void:
		pass

	func take_camera(of_player: Camera3D, car: ElevatorCar) -> void:
		camera = of_player
		taken_behind = car.doors_open
		taken_times += 1

	func receive(_body: CharacterBody3D, _of_player: Camera3D, _car: ElevatorCar) -> void:
		received += 1

	func camera_has_come() -> void:
		came += 1

	func is_filmed() -> bool:
		return camera != null

	func _process(_delta: float) -> void:
		own = Transform3D(Basis(Vector3.UP, turned), feet + EYES)
		if camera != null:
			camera.global_transform = own


func _init() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_main")


func _main() -> void:
	_test_it_goes_from_the_corner_into_the_hand()
	_test_the_lens_goes_over()
	_test_nothing_is_seen_twice()
	_test_one_thing_follows_the_other()
	_test_a_frame_between_two_ticks()
	await _test_the_crossing_gives_the_camera_away()
	await _test_a_held_way_stands_still()
	await _test_a_way_broken_off_leaves_nothing()
	if _failures.is_empty():
		print("elevator ride taking tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_it_goes_from_the_corner_into_the_hand() -> void:
	for name: String in WALKS:
		var taking := _taking(_ride())
		var wish: Vector2 = WALKS[name][0]
		var feet := Vector3(0.18, 0.0, 1.05)
		var yaw := 0.0
		var before := Transform3D.IDENTITY
		while true:
			var own := Transform3D(Basis(Vector3.UP, yaw), feet + EYES)
			var camera := taking.view(taking.time, own)
			if taking.time <= 0.0:
				_assert_true(camera.origin.distance_to(_corner(_ride()).origin) < 0.001 and _between(camera.basis, _corner(_ride()).basis) < 0.1, "%s: it begins as it hung" % name)
			else:
				var goes := camera.origin.distance_to(before.origin) / TICK
				var hands := TakingScript.hands(taking.time)
				_assert_true(goes < FASTEST + TakingScript.HURRY * hands, "%s: it jumps at %.2f s: %.1f m/s" % [name, taking.time, goes])
				var turns := _between(camera.basis, before.basis) / TICK
				_assert_true(turns < FASTEST_TURN + absf(float(WALKS[name][1])) * hands, "%s: it snaps round at %.2f s: %.0f degrees a second" % [name, taking.time, turns])
			_assert_true(camera.origin.z < 0.0 or CAR_ROOM.has_point(camera.origin), "%s: it goes through the car's wall at %.2f s: %s" % [name, taking.time, camera.origin])
			before = camera
			if taking.over():
				_assert_true(camera.origin.distance_to(own.origin) < 0.001 and _between(camera.basis, own.basis) < 0.1, "%s: it ends in the hand: %.3f m, %.2f degrees" % [name, camera.origin.distance_to(own.origin), _between(camera.basis, own.basis)])
				break
			var goes_on := taking.steer(Vector3(wish.x, 0.0, -wish.y), Vector3.FORWARD)
			if taking.time < TakingScript.SETS_OFF.x:
				_assert_true(goes_on == Vector3.ZERO, "%s: at first they stand" % name)
			feet += goes_on * TICK
			# The car's walls hold them.
			feet.x = clampf(feet.x, -0.47, 0.47)
			feet.z = minf(feet.z, 1.4)
			yaw += deg_to_rad(float(WALKS[name][1])) * TakingScript.hands(taking.time) * TICK
			taking.advance(TICK)
		if name == "straight on":
			_assert_true(feet.z < 0.1 and feet.z > -0.6, "they come out of the doors with it: %.2f" % feet.z)


## At first the player's own lens shows what the security camera shows, or one would see everything twice while its picture clears up. At last it is theirs.
func _test_the_lens_goes_over() -> void:
	var half := tan(deg_to_rad(ElevatorRide.LOOK_FOV) * 0.5)
	var shape := Vector2(TakingScript.PICTURE_WIDE, 1.0)
	var worst := 0.0
	for across in 21:
		for down in 21:
			var at := Vector2(across - 10, down - 10) / 10.0
			var ray := (_bent(at) * shape).length() * half
			var in_film := tan(atan(ray) * TakingScript.BOW) * TakingScript.FOCAL / TakingScript.BOW
			worst = maxf(worst, absf(in_film - (at * shape).length()))
	_assert_true(worst < SAME_PICTURE, "the two pictures lie %.4f half heights apart" % worst)
	var first := TakingScript.lens(0.0, WIDE)
	_assert_true(is_equal_approx(first.x, TakingScript.FOCAL) and is_equal_approx(first.y, TakingScript.BOW), "the lens begins as the security camera's: %s" % first)
	for aspect: float in [4.0 / 3.0, 1.6, WIDE, 21.0 / 9.0]:
		var last := TakingScript.lens(TakingScript.SECONDS, aspect)
		_assert_true(is_equal_approx(last.x, LensScript.LENS_F) and is_equal_approx(last.y, LensScript.LENS_BOW) and is_equal_approx(last.z, LensScript.flat_fov(aspect)), "and ends as the player's own: %s" % last)
	var narrow := TakingScript.lens(0.0, 1.0)
	_assert_true(is_equal_approx(narrow.x, TakingScript.FOCAL * 0.75), "in a square window the picture is as wide as the window, and not as high: %s" % narrow)
	var wider := INF
	for step in 60:
		var seen := TakingScript.lens(step / 59.0 * TakingScript.SECONDS, WIDE).z
		_assert_true(seen <= wider + 0.0001 and seen < 140.0, "it narrows all the way: %.2f degrees" % seen)
		wider = seen


## As long as anything of the security camera's picture is left, the player's lens shows the same as it.
func _test_nothing_is_seen_twice() -> void:
	var out := Vector2(TakingScript.PICTURE_WIDE, 1.0)
	var ray := (_bent(Vector2.ONE) * out).length() * tan(deg_to_rad(ElevatorRide.LOOK_FOV) * 0.5)
	for step in roundi(TakingScript.SECONDS / TICK):
		var time := step * TICK
		var lens := TakingScript.lens(time, WIDE)
		var apart := absf(tan(atan(ray) * lens.y) * lens.x / lens.y - out.length()) * (1.0 - TakingScript.cleared(time))
		_assert_true(apart < 0.01, "after %.2f s one sees everything twice, %.3f half heights apart" % [time, apart])


func _test_one_thing_follows_the_other() -> void:
	var taking := _taking(_ride())
	_assert_true(taking.palm(0.0) == _ride().palm and taking.palm(TakingScript.LETS_GO.y) == 0.0, "the palm lies on the glass, and then it does not")
	_assert_true(TakingScript.LETS_GO.y < TakingScript.CLEARS.x and TakingScript.palm_sinks(TakingScript.LETS_GO.y).y < -0.4, "it has sunk out of the picture before that clears up")
	_assert_true(TakingScript.cleared(TakingScript.CLEARS.x) == 0.0 and TakingScript.opened(TakingScript.CLEARS.x) == 0.0, "the poor picture is whole at first")
	_assert_true(TakingScript.CLEARS.y < TakingScript.OPENS.y and TakingScript.OPENS.y < TakingScript.NARROWS.y, "it clears up, the black beside it opens, the lens is the last")
	_assert_true(TakingScript.IN_HAND < TakingScript.HANDS.x and TakingScript.HANDS.y < TakingScript.SECONDS, "the look is the player's once the camera is still, and wholly theirs before the way is over")
	_assert_true(TakingScript.cleared(TakingScript.SECONDS) == 1.0 and TakingScript.opened(TakingScript.SECONDS) == 1.0 and TakingScript.hands(TakingScript.SECONDS) == 1.0, "and at the end nothing is left over")
	for tear: Array in TakingScript.TEARS:
		_assert_true(float(tear[0]) + float(tear[1]) < TakingScript.CLEARS.y and TakingScript.glitch(float(tear[0]) + 0.01) > 0.0, "it tears only while it is poor")


## A frame that falls between two ticks shows the moment between them.
func _test_a_frame_between_two_ticks() -> void:
	var taking := _taking(_ride())
	taking.advance(TICK)
	_assert_true(is_equal_approx(taking.moment(0.5), TICK * 0.5) and taking.moment(1.0) == taking.time, "a frame between two ticks lies between them")


## In the crossing: the level gets the player's camera behind the shut doors, the ride lays the camera's way over it, and at the end nothing of it is left.
func _test_the_crossing_gives_the_camera_away() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var level: Filmed = stage["level"]
	var camera: Camera3D = stage["camera"]
	var lens := LensScript.new()
	camera.compositor = Compositor.new()
	camera.compositor.compositor_effects = [lens]
	var layers := _layers_of(stage["car"])
	var handed: Array[Transform3D] = []
	crossing.crossed.connect(func(place: Transform3D, _velocity: Vector3, _wish: Vector2) -> void:
		handed.append(place)
		level.feet = place.origin
		level.turned = place.basis.get_euler().y
		level.receive(null, camera, crossing.car))
	await _ride_there(crossing)
	_assert_true(level.taken_times == 1 and level.taken_behind == 0.0, "the level gets the camera once, behind shut doors: %d times, %.2f open" % [level.taken_times, level.taken_behind])
	_assert_true(handed.size() == 1 and level.received == 1 and not crossing.riding(), "the player is handed over when it comes off")
	_assert_true(crossing.hands() == 0.0 and not crossing.over(), "but the picture is still the security camera's")
	_assert_true(crossing._picture_layer != null and crossing._picture_layer.visible, "which goes on")
	_assert_true(is_equal_approx(lens.focal, TakingScript.FOCAL) and is_equal_approx(lens.bowing, TakingScript.BOW), "and the player's own camera has looked through its lens behind it: %.3f, %.3f" % [lens.focal, lens.bowing])
	var corner := crossing.car.global_transform * crossing.ride.camera_place()
	var ticks := 0
	while crossing._taking != null and ticks < 600:
		ticks += 1
		_assert_true(level.came == 0 and not crossing.seen_by_player(), "nobody is told that the camera has come while it is on its way")
		var goes := crossing.steer(Vector3(0.0, 0.0, -3.4))
		_assert_true(goes.z <= 0.0 and goes.length() < 1.5, "they go on, at %s" % goes)
		_assert_true(crossing.leads_on(Vector2(0.0, 1.0), 3.4).is_equal_approx(Vector2(0.0, -goes.z / 3.4)), "and a level that moves them itself hears the same")
		level.feet += goes * TICK
		crossing.advance(TICK)
		crossing.track(level.feet)
		await process_frame
		if crossing._taking == null:
			break
		if ticks == 1:
			_assert_true(camera.global_transform.origin.distance_to(corner.origin) < 0.05, "the player's camera begins in the corner: %s, not %s" % [camera.global_transform.origin, corner.origin])
		var time: float = crossing._taking.time
		var screen: ShaderMaterial = crossing._view._screen_material
		_assert_true(absf(float(screen.get_shader_parameter("cleared")) - TakingScript.cleared(time)) < 0.06 and absf(float(screen.get_shader_parameter("opened")) - TakingScript.opened(time)) < 0.06, "its picture is as clear and as wide as it should be at %.2f s" % time)
		_assert_true(crossing._view._hand.visible == (time < TakingScript.LETS_GO.y + 0.1 and crossing._view._hand.visible) and not crossing._view._body.visible, "he is behind the camera, and his hand lets go of the glass")
		_assert_true(crossing.car._watched == (crossing.to_local(camera.global_position).z > -ElevatorRideCrossing.OUT_OF_CAR), "the car is drawn from every side as long as the camera is in it, and only then")
		_assert_true(time > TakingScript.PRINT_WAITS or crossing._glass._since <= TICK * 1.01, "the print stays as it was until the picture is nearly gone, but has dried for %.2f s after %.2f s" % [crossing._glass._since, time])
		var drawn := _layers_of(crossing.car)
		_assert_true(drawn.keys().all(func(node: Node) -> bool: return drawn[node] == layers.get(node, drawn[node])), "what is drawn must not change its layers: Godot 4.6 crashes over it")
	_assert_true(absi(ticks - roundi(TakingScript.SECONDS / TICK)) <= 1, "it takes its time and no more: %d ticks" % ticks)
	await process_frame
	await process_frame
	_assert_true(camera.global_transform.is_equal_approx(level.own), "then the level has the camera to itself: %s, not %s" % [camera.global_transform.origin, level.own.origin])
	_assert_true(is_equal_approx(lens.focal, LensScript.LENS_F) and is_equal_approx(lens.bowing, LensScript.LENS_BOW), "with its own lens: %.3f, %.3f" % [lens.focal, lens.bowing])
	_assert_true(crossing.hands() == 1.0 and crossing.steer(Vector3(1.0, 0.0, 0.0)) == Vector3(1.0, 0.0, 0.0), "and the player their hands")
	var pace := crossing.steer(Vector3(6.1, 0.0, 0.0)).x
	_assert_true(absf(pace - TakingScript.HURRY) < 0.02, "nobody who has held the keys down all along is pushed when the camera has come: %.2f m/s" % pace)
	for tick in ceili(ElevatorRideCrossing.GETS_GOING / TICK) + 1:
		crossing.advance(TICK)
		var faster := crossing.steer(Vector3(6.1, 0.0, 0.0)).x
		_assert_true(faster >= pace and faster - pace < 0.25, "they get going little by little, not from %.2f to %.2f m/s in one tick" % [pace, faster])
		pace = faster
	_assert_true(crossing.steer(Vector3(6.1, 0.0, 0.0)) == Vector3(6.1, 0.0, 0.0), "until they are as fast as they want to be, not %.2f m/s" % pace)
	_assert_true(not crossing._picture_layer.visible and not crossing.car.find_child("ElevatorRideStage", true, false).visible, "nobody sees the security camera's picture any more, nor him in the car")
	for material: ShaderMaterial in crossing.car._all_materials():
		_assert_true(material.get_shader_parameter("without_camera") == true, "and none hangs in its corner any more")
	_assert_true(crossing._view != null, "giving back what they were drawn with costs a frame, and that must not be this one")
	_assert_true(crossing.ride.hums() > 0.0 and crossing._sound._hum_wanted <= 0.0, "its hum has faded")
	for tick in roundi(8.0 / TICK):
		crossing.track(crossing.to_global(Vector3(0.0, 0.0, -3.0)))
		crossing.advance(TICK)
	_assert_true(crossing.over() and crossing.car.doors_open <= 0.0, "the print dries and the doors shut")
	await process_frame
	await process_frame
	_assert_true(crossing._view == null and crossing.find_children("*", "SubViewport", true, false).is_empty(), "behind them what the security camera's picture was drawn in is given back")
	_assert_true(crossing.car.find_child("ElevatorRideStage", true, false) == null, "and he is gone from the car")
	_assert_true(level.came == 1 and crossing.seen_by_player(), "the level is told once that the camera has come, not %d times" % level.came)
	await _strike(stage)


func _test_a_held_way_stands_still() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var camera: Camera3D = stage["camera"]
	await _ride_there(crossing)
	for tick in 50:
		crossing.advance(TICK)
	await process_frame
	var now: float = crossing._taking.time
	crossing.set_paused(true)
	(stage["level"] as Filmed).set_process(false)
	var held := camera.global_transform
	for tick in 30:
		crossing.advance(TICK)
		await process_frame
	_assert_true(crossing._taking.time == now and camera.global_transform == held, "a held way stands still")
	_assert_true(crossing.steer(Vector3(0.0, 0.0, -3.4)) == Vector3.ZERO and crossing.leads_on(Vector2(0.0, 1.0), 3.4) == Vector2.ZERO, "and so do they")
	crossing.set_paused(false)
	crossing.advance(TICK)
	_assert_true(crossing._taking.time > now, "and goes on afterwards")
	await _strike(stage)


func _test_a_way_broken_off_leaves_nothing() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	await _ride_there(crossing)
	for tick in 30:
		crossing.advance(TICK)
	await process_frame
	crossing.queue_free()
	await process_frame
	await process_frame
	_assert_true(not is_instance_valid(crossing) and not root.disable_3d, "the view is whole")
	_assert_true(root.find_children("*", "SubViewport", true, false).is_empty(), "and nothing is drawn any more")
	await _strike(stage)


## Where the security camera's picture shows what lies at `at` (-1 to 1 each) of an unbent one.
func _bent(at: Vector2) -> Vector2:
	var shared := FileAccess.get_file_as_string("res://shaders/elevator_ride.gdshaderinc")
	var barrel := _number(shared, "BARREL")
	return at * (1.0 + barrel * (at * Vector2(0.80, 0.60)).length_squared()) / (1.0 + barrel * _number(shared, "UNBENT"))


func _number(code: String, number_name: String) -> float:
	var found := RegEx.create_from_string("float %s\\b[^=;]*= ([0-9.]+);" % number_name).search(code)
	return found.get_string(1).to_float() if found != null else -1.0


## The angle between two looks (degrees).
func _between(one: Basis, other: Basis) -> float:
	return rad_to_deg(one.get_rotation_quaternion().angle_to(other.get_rotation_quaternion()))


## A ride that has just ended.
func _ride() -> ElevatorRide:
	var ride := ElevatorRide.new()
	ride.skip()
	while not ride.finished:
		ride.advance(TICK, Vector2.ZERO)
	return ride


func _corner(ride: ElevatorRide) -> Transform3D:
	return ElevatorRideCrossing.CAR_PLACE * ride.camera_place()


func _taking(ride: ElevatorRide) -> TakingScript:
	return TakingScript.new(_corner(ride), 0.0, ride)


func _layers_of(car: ElevatorCar) -> Dictionary:
	var layers: Dictionary = {}
	for node: Node in car.find_children("*", "VisualInstance3D", true, false):
		layers[node] = (node as VisualInstance3D).layers
	return layers


## An elevator with open doors, a crossing with a level behind it that films the player, and the player's camera.
func _stage() -> Dictionary:
	var world := Node3D.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	var car := ElevatorCar.new()
	world.add_child(car)
	_assert_true(car.build(true), "the elevator should build")
	car.set_doors_open(1.0)
	var crossing := ElevatorRideCrossing.new()
	world.add_child(crossing)
	_assert_true(crossing.build(), "the ride should build")
	var level := Filmed.new()
	crossing.arrive_at(level)
	crossing.begin(car, Vector2.ZERO)
	crossing.track(car.to_global(Vector3(0.1, 0.0, -0.9)))
	return {"world": world, "car": car, "crossing": crossing, "level": level, "camera": camera}


## Waits until the doors have shut, holds the skip key until they open on floor two, and waits until the camera comes off its wall.
func _ride_there(crossing: ElevatorRideCrossing) -> void:
	while crossing.before_own_eyes():
		crossing.advance(TICK)
	for tick in 60 * 30:
		if not crossing.riding():
			return
		crossing.advance(TICK, Vector2.ZERO, tick > 0 and not crossing.ride.part() in ElevatorRideCrossing.ARRIVED)
		if tick % 30 == 0:
			await process_frame


func _strike(stage: Dictionary) -> void:
	(stage["world"] as Node3D).queue_free()
	await process_frame
	await process_frame


func _assert_true(value: bool, message: String) -> void:
	if not value and message not in _failures:
		_failures.append(message)
