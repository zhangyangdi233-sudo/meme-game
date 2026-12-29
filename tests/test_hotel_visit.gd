extends SceneTree
## Floor two as somebody comes to it (`scripts/world/hotel_visit.gd`): it is read while the game runs on, takes the player's camera over
## when the elevator hands it on and gives everything back when it goes; one leans over the parapet only there and only when looking down. And the hotel itself:
## wherever a body can get to there is a floor under it, and the rooms the planner filmed can all be reached.

const HotelVisitScript = preload("res://scripts/world/hotel_visit.gd")
const HotelFloorScript = preload("res://scripts/world/hotel_floor.gd")
const HotelSoundsScript = preload("res://scripts/world/hotel_sounds.gd")
const BodySoundScript = preload("res://scripts/world/body_sound.gd")
const RealitySceneAdapterScript = preload("res://scripts/world/reality_scene_adapter.gd")
const ViewerScript = preload("res://tools/hotel_viewer.gd")
const SteadyPaceScript = preload("res://scripts/world/steady_pace.gd")
const UploadGuardScript = preload("res://scripts/world/upload_guard.gd")

const TICK := 1.0 / 30.0
const BODY_RADIUS := HotelVisitScript.BODY_RADIUS
const BODY_HEIGHT := ViewerScript.BODY_HEIGHT
## How fine the ground is felt out (metres).
const CELL := 0.1
## In front of the window, at the end of each corridor, on the other side of the well, x and the way ahead.
const PLACES := {"the window": Vector2(12.0, -0.9), "the right corridor": Vector2(20.4, 2.55), "the left corridor": Vector2(-17.0, 7.65), "the far corridor": Vector2(0.0, 30.0), "the far corridor's end": Vector2(0.0, 38.8), "across the well": Vector2(0.0, 9.3)}

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	await _run()
	if _failures.is_empty():
		print("hotel visit tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	_test_the_viewer_moves_like_the_game()
	_test_a_slow_computer_draws_smaller()
	_test_the_surfaces_know_the_security_camera()
	_test_a_page_with_another_light_is_found()
	await _test_it_may_go_before_it_is_read()
	await _test_it_may_go_while_nothing_goes_round()
	var visit := HotelVisitScript.new()
	visit.build()
	await _test_it_is_read_while_nothing_goes_round(visit)
	for picture: String in ["lm_light", "lm_dir", "noise_box", "win_rain", "win_air", "win_city"]:
		_assert_true(visit.hotel.stock.get(picture) is Texture, "the hotel should bring its %s" % picture)
	var player := _player()
	var camera := player.get_child(1) as Camera3D
	var car := ElevatorCar.new()
	root.add_child(car)
	car.build()
	car.transform = ElevatorRideCrossing.CAR_PLACE
	car.stand_in_building()
	car.set_doors_open(1.0)
	root.add_child(visit)
	_test_it_takes_the_player_over(visit, player, camera, car)
	_test_the_far_storeys_come_back_little_by_little(visit, camera)
	_test_feet_fall_with_the_step_that_is_seen(visit, player)
	_test_the_hall_lights_the_shut_doors(visit, car)
	_test_leaning_over(visit)
	await _test_there_is_a_floor_everywhere(visit)
	await _test_every_place_has_its_sound()
	_test_every_copy_has_its_own_light()
	await _test_the_breath_follows_the_camera()
	await _test_feet_know_the_carpet_from_the_wood()
	_test_it_gives_everything_back(visit, player, camera)
	car.queue_free()
	player.queue_free()
	visit.queue_free()
	await process_frame


func _test_the_viewer_moves_like_the_game() -> void:
	for key: String in ["MOVE_SPEED", "SPRINT_MULTIPLIER", "ACCELERATION", "MIN_PITCH", "MAX_PITCH", "EYE_HEIGHT"]:
		_assert_true((ViewerScript as GDScript).get_script_constant_map()[key] == (RealitySceneAdapterScript as GDScript).get_script_constant_map()[key], "the viewer's %s is not the game's" % key)


func _test_a_slow_computer_draws_smaller() -> void:
	var pace := SteadyPaceScript.new()
	for picture in 300:
		pace.tick(1.0 / 60.0)
	_assert_true(pace.size == 0, "nothing changes while there is time enough")
	pace.tick(0.8)
	for picture in 60:
		pace.tick(1.0 / 60.0)
	_assert_true(pace.size == 0, "nor for a single slow picture")
	for picture in 90:
		pace.tick(1.0 / 30.0 if pace.size < 2 else 1.0 / 60.0)
	_assert_true(pace.size == 2, "slow pictures should make it draw smaller until they are quick enough: %d" % pace.size)
	var changes := 0
	var last := pace.size
	for picture in 60 * 60:
		pace.tick(1.0 / 30.0 if pace.size < 1 else 1.0 / 60.0)
		changes += int(pace.size != last)
		last = pace.size
	_assert_true(pace.size <= 1 and changes <= 9, "with time to spare it draws larger again, but does not swing to and fro: %d, %d changes" % [pace.size, changes])


## Which storeys of the well are drawn, the player's own is 0.
func _storeys_drawn(visit: HotelVisit) -> Array:
	var drawn := {}
	for part: MeshInstance3D in visit.hotel.level.get_children():
		if part.visible:
			drawn[int(part.get_meta("storey"))] = true
	var storeys := drawn.keys()
	storeys.sort()
	return storeys


func _test_the_far_storeys_come_back_little_by_little(visit: HotelVisit, camera: Camera3D) -> void:
	var all := _storeys_drawn(visit)
	_assert_true(all.size() > 20, "they are all there once the player is out: %s" % str(all))
	visit.hotel.leave_out_far_storeys()
	var few := _storeys_drawn(visit)
	for picture in 5:
		camera.global_position = visit.to_global(Vector3(0.4, 2.2, 1.2))
		visit._process(TICK)
	_assert_true(few.size() < all.size() and _storeys_drawn(visit) == few, "as long as the camera is in the car none is drawn again")
	var before := few.size()
	for picture in all.size() / 2:
		camera.global_position = visit.to_global(Vector3(0.0, 1.6, -0.3))
		visit._process(TICK)
		var now := _storeys_drawn(visit)
		_assert_true(now.size() - before <= 2 and now.size() == now.back() - now.front() + 1, "over the doorsill the nearest comes back first, one above and one below: %s" % str(now))
		before = now.size()
	_assert_true(_storeys_drawn(visit) == all, "and soon the well is whole: %s" % str(_storeys_drawn(visit)))
	var ends := visit.hotel.level.get_children().filter(func(part: MeshInstance3D) -> bool: return part.has_meta("over"))
	_assert_true(ends.size() > 20 and ends.all(func(part: MeshInstance3D) -> bool: return not part.visible), "the closed ends between its storeys stay hidden, for none is turned")


## The game's body and its eyes, as the adapter makes them.
func _player() -> CharacterBody3D:
	var player := CharacterBody3D.new()
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = ViewerScript.BODY_RADIUS
	capsule.height = BODY_HEIGHT
	body.shape = capsule
	player.add_child(body)
	var camera := Camera3D.new()
	camera.near = 0.05
	camera.far = 90.0
	camera.fov = 58.0
	camera.attributes = CameraAttributesPractical.new()
	player.add_child(camera)
	player.position = Vector3(0.0, 0.0, -0.2)
	root.add_child(player)
	camera.make_current()
	return player


func _radius(player: CharacterBody3D) -> float:
	return ((player.get_child(0) as CollisionShape3D).shape as CapsuleShape3D).radius


func _test_it_may_go_before_it_is_read() -> void:
	var visit := HotelVisitScript.new()
	visit.build()
	_assert_true(not visit.is_built(), "setup should be reading it still")
	var hotel: HotelFloor = visit._reading.hotel
	visit.dismiss(self)
	_assert_true(visit.is_queued_for_deletion() and HotelVisitScript.unclaimed != null, "what is being read has to come in first")
	await process_frame
	_assert_true(not is_instance_valid(visit) and is_instance_valid(hotel), "though nobody waits for it any more")
	var next := HotelVisitScript.new()
	next.build()
	_assert_true(next._reading.hotel == hotel and HotelVisitScript.unclaimed == null, "whoever comes meanwhile takes it over")
	next.dismiss(self)
	for frame in 20000:
		await process_frame
		if not is_instance_valid(hotel):
			break
	await process_frame
	_assert_true(not is_instance_valid(hotel) and HotelVisitScript.unclaimed == null, "else it goes once it has been read")
	_assert_true(root.get_child_count() == 0, "and leaves nothing in the tree: %s" % str(root.get_children()))


## When the program is closed the main thread waits for the one that reads, and the engine does not go round any more. So that thread must not wait for
## the main thread either (`one_file.gd`).
func _test_it_is_read_while_nothing_goes_round(visit: HotelVisit) -> void:
	var until := Time.get_ticks_msec() + 30000
	while not visit.is_built() and Time.get_ticks_msec() < until:
		RenderingServer.force_sync()
		OS.delay_msec(1)
	_assert_true(visit.is_built(), "the thread that reads the hotel should not wait for the main thread")
	while not visit.is_built():
		await process_frame


func _test_it_may_go_while_nothing_goes_round() -> void:
	for frames: int in [0, 20]:
		var visit := HotelVisitScript.new()
		visit.build()
		for frame in frames:
			await process_frame
		_assert_true(not visit.is_built(), "setup should be reading it still")
		var hotel: HotelFloor = visit._reading.hotel
		visit.free()
		_assert_true(not is_instance_valid(hotel) and HotelVisitScript.unclaimed == null, "what was being read goes with it")


func _test_it_takes_the_player_over(visit: HotelVisit, player: CharacterBody3D, camera: Camera3D, car: ElevatorCar) -> void:
	var before := AudioServer.bus_count
	visit._process(TICK)
	_assert_true(not visit.is_filmed() and camera.far == 90.0 and is_equal_approx(_radius(player), ViewerScript.BODY_RADIUS), "until it is given them it leaves the player's body and camera alone")
	_assert_true(root.msaa_3d == Viewport.MSAA_4X, "but draws as finely as it will, so that nothing is made anew when they come out")
	var storeys := _storeys_drawn(visit)
	visit.take_camera(camera, car)
	_assert_true(storeys.size() > 20 and _storeys_drawn(visit) == range(-HotelFloorScript.SEEN_FROM_THE_CAR, HotelFloorScript.SEEN_FROM_THE_CAR + 1), "of all the well's storeys only those are drawn that can be seen from the car: %s" % str(_storeys_drawn(visit)))
	visit.look(0.0, -60.0)
	visit.walked(Vector3(0.4, 0.0, -3.2), true, TICK)
	for tick in 30:
		visit._process(TICK)
	_assert_true(visit.is_filmed() and is_equal_approx(_radius(player), ViewerScript.BODY_RADIUS), "their camera alone it is given behind the shut doors")
	_assert_true(visit._let_in == 0.0 and visit._lean == Vector3.ZERO, "nothing of it is heard before they are out, and nobody leans over a parapet they have not come to")
	visit.receive(player, camera, car)
	visit.look(20.0, -5.0)
	for tick in 60:
		visit.walked(player.position, true, TICK)
		visit._process(TICK)
	_assert_true(visit.is_filmed() and visit.filming.is_worn(), "it films them once they are out")
	_assert_true(is_equal_approx(_radius(player), HotelVisitScript.BODY_RADIUS) and camera.far == HotelVisitScript.SIGHT.y and camera.attributes == null, "with its own sight, and slim enough for the room doors")
	var eyes := player.position + Vector3(0.0, HotelVisitScript.EYE_HEIGHT, 0.0)
	_assert_true(camera.global_position.distance_to(eyes) < 0.15, "from where their eyes are: %s, not %s" % [camera.global_position, eyes])
	_assert_true(absf(camera.global_rotation_degrees.y - 20.0) < 4.0, "towards where they look: %s" % camera.global_rotation_degrees)
	_assert_true(before == AudioServer.bus_count and AudioServer.get_bus_index(HotelSoundsScript.BUS) > 0, "and lets them hear it")
	visit.set_paused(true)
	_assert_true((visit.sounds._beds["air_hall"] as AudioStreamPlayer).stream_paused and not visit.is_processing(), "open settings hold it")
	visit.set_paused(false)
	_assert_true(not (visit.sounds._beds["air_hall"] as AudioStreamPlayer).stream_paused and visit.is_processing(), "and it goes on after them")


## As long as he is seen from behind, feet are heard when he puts his down. The hotel takes his step up in the middle of it, and no foot falls by that,
## however long the first frame is.
func _test_feet_fall_with_the_step_that_is_seen(visit: HotelVisit, player: CharacterBody3D) -> void:
	var heard := [0]
	var count := func(_weight: float, _running: float) -> void: heard[0] += 1
	visit.filming.stepped.connect(count)
	visit.filming.every_frame = true
	for first: float in [TICK, 0.07, 0.13]:
		for tenth in range(1, 8):
			var gone := tenth * 0.1
			var feet := player.position
			visit.filming.shake.reset()
			visit.filming.put(feet)
			visit._process(TICK)
			heard[0] = 0
			for tick in 12:
				var delta := first if tick == 0 else TICK
				feet.z -= 0.88 * delta
				gone += delta / 0.515
				visit.keep_step(gone)
				visit.walked(feet, true, delta)
				visit._process(delta)
				if gone > 0.94:
					break
			_assert_true(heard[0] == 0, "a step that is %.1f gone is taken up without a sound, also in a frame of %.2f s: %d heard" % [tenth * 0.1, first, heard[0]])
			visit.keep_step(0.04)
			visit._process(TICK)
			_assert_true(heard[0] == 1, "the foot is heard when it comes down: %d" % heard[0])
			visit.keep_step(-1.0)
	visit.filming.every_frame = false
	visit.filming.stepped.disconnect(count)
	visit.filming.put(player.position)


func _test_the_hall_lights_the_shut_doors(visit: HotelVisit, car: ElevatorCar) -> void:
	var spill := car.get_node("ElevatorSpill") as SpotLight3D
	_assert_true(is_equal_approx(spill.light_energy, HotelVisitScript.SPILL), "the open elevator throws light onto the hall's carpet")
	car.set_doors_open(0.0)
	visit._process(TICK)
	_assert_true(spill.light_energy == 0.0, "the shut one none")
	car.set_doors_open(1.0)
	visit._process(TICK)


func _test_it_gives_everything_back(visit: HotelVisit, player: CharacterBody3D, camera: Camera3D) -> void:
	root.remove_child(visit)
	_assert_true(is_equal_approx(_radius(player), ViewerScript.BODY_RADIUS) and is_equal_approx(camera.near, 0.05) and camera.far == 90.0 and is_equal_approx(camera.fov, 58.0), "the player's body and eyes are theirs again: %.2f m, %.3f to %.1f m, %.1f degrees" % [_radius(player), camera.near, camera.far, camera.fov])
	_assert_true(camera.attributes != null and camera.compositor == null, "without the lens")
	_assert_true(root.msaa_3d == ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0), "the picture is drawn as before")
	_assert_true(AudioServer.get_bus_index(HotelSoundsScript.BUS) < 0, "nothing of it is heard any more")


## The security camera of the ride is told from the player's by the layer that only it sees.
func _test_the_surfaces_know_the_security_camera() -> void:
	var text := FileAccess.get_file_as_string("res://shaders/hotel/hotel_surface.gdshaderinc")
	var layer := text.get_slice("const uint SECURITY_LAYER = 0x", 1).get_slice("u;", 0).hex_to_int()
	_assert_true(layer == ElevatorRideView.RIDE_LAYER, "the hotel's surfaces look for the layer %x, the ride's camera sees %x" % [layer, ElevatorRideView.RIDE_LAYER])
	for file in DirAccess.get_files_at("res://shaders/hotel"):
		var shader := _whole("res://shaders/hotel/" + file)
		if file.ends_with(".gdshader") and shader.contains("finish_surface("):
			_assert_true(shader.contains("s_film = film_of(CAMERA_VISIBLE_LAYERS);"), "%s does not know who looks at it" % file)


## A shader's text with the shared parts it includes from `shaders/hotel_kinds`.
func _whole(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	for part in text.split("#include \"res://shaders/hotel_kinds/").slice(1):
		text += _whole("res://shaders/hotel_kinds/" + part.get_slice("\"", 0))
	return text


## While something else keeps the graphics card busy a page of light can arrive with another's light in it, or black.
func _test_a_page_with_another_light_is_found() -> void:
	var spots := UploadGuardScript.ACROSS * UploadGuardScript.DOWN
	var sent := PackedFloat32Array()
	for spot in spots * 3:
		var dim := 0.0004 * (1 + spot / spots)
		sent.append_array([dim, dim * 0.5, dim * 0.25, 1.0])
	_assert_true(UploadGuardScript.first_wrong(sent, sent) == -1, "pages that hold what was sent should be left alone")
	var held := sent.duplicate()
	held[spots * 4 + 40] = 0.0
	_assert_true(UploadGuardScript.first_wrong(sent, held) == 1, "one black spot on a dim page should be enough to send it again")
	_assert_true(UploadGuardScript.first_wrong(sent, PackedFloat32Array()) == 0, "an answer with nothing in it should count as wrong")
	var page := Image.create_empty(UploadGuardScript.ACROSS * 8, UploadGuardScript.DOWN * 8, false, Image.FORMAT_RGBH)
	page.fill(Color(0.5, 0.25, 0.125))
	var looked_at := PackedInt32Array()
	var plain := UploadGuardScript.texels(page, 2, looked_at)
	_assert_true(looked_at.size() == plain.size() and looked_at[2] == 2 and plain[0] == 0.5, "it should be known what a page holds where it is looked at")
	_assert_true(page.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC) == OK and page.is_compressed(), "the page should be packed")
	_assert_true(UploadGuardScript.first_wrong(plain, UploadGuardScript.texels(page, 2, looked_at)) == -1 and page.is_compressed(), "and of a packed page as well")
	UploadGuardScript.begin()
	_assert_true(UploadGuardScript.send(func() -> int: return 7) == 7 and not UploadGuardScript.was_too_busy(), "what left at once should be taken for sent")
	UploadGuardScript.send(OS.delay_msec.bind(UploadGuardScript.GIVES_UP + 5))
	_assert_true(UploadGuardScript.was_too_busy(), "after a wait as long as the engine's patience it should not")
	UploadGuardScript.begin()


func _test_leaning_over(visit: HotelVisit) -> void:
	var at_the_edge := Vector3(0.4, 0.0, -3.2)
	var over := visit.lean(at_the_edge, 0.0, -50.0)
	_assert_true(-(at_the_edge + over).z > HotelVisitScript.WELL.position.y + HotelVisitScript.PARAPET, "somebody who looks down at the parapet sees past it: %s" % str(over))
	_assert_true(visit.lean(at_the_edge, 0.0, 0.0) == Vector3.ZERO, "somebody who looks ahead stands straight")
	_assert_true(visit.lean(at_the_edge, 180.0, -50.0) == Vector3.ZERO, "and so does somebody who has it behind them")
	_assert_true(visit.lean(Vector3(0.4, 0.0, -1.5), 0.0, -50.0) == Vector3.ZERO, "or stands further away")
	var from_the_left := visit.lean(Vector3(-3.75, 0.0, -6.0), -90.0, -50.0)
	_assert_true(from_the_left.x > 0.5 and absf(from_the_left.z) < 0.01, "it is the same on the sides: %s" % str(from_the_left))


func _test_there_is_a_floor_everywhere(visit: HotelVisit) -> void:
	await physics_frame
	await physics_frame
	var space := visit.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = BODY_RADIUS
	body.height = BODY_HEIGHT
	var motion := PhysicsShapeQueryParameters3D.new()
	motion.shape = body
	motion.margin = 0.0
	var start := Vector2i(0, 16)
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	var low := Vector2.INF
	var high := -Vector2.INF
	var holes: Array[Vector2] = []
	while not todo.is_empty() and seen.size() < 60000:
		var cell: Vector2i = todo.pop_back()
		var at := Vector2(cell) * CELL
		low = low.min(at)
		high = high.max(at)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 0.5, -at.y), Vector3(at.x, -0.5, -at.y))
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or absf(ground["position"].y) > 0.06:
			holes.append(at)
			continue
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := cell + step
			if seen.has(next):
				continue
			motion.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 0.03 + BODY_HEIGHT * 0.5, -at.y))
			motion.motion = Vector3(step.x, 0.0, -step.y) * CELL
			if space.cast_motion(motion)[1] >= 1.0:
				seen[next] = true
				todo.append(next)
	_assert_true(holes.is_empty(), "there is no floor at %d places, such as %s" % [holes.size(), str(holes.slice(0, 5))])
	_assert_true(low.x > -23.0 and high.x < 24.0 and low.y > -4.0 and high.y < 40.0, "a body gets out of the hotel: %s to %s" % [low, high])
	for place: String in PLACES:
		var cell := Vector2i((PLACES[place] / CELL).round())
		_assert_true(seen.has(cell), "%s cannot be reached" % place)
	if OS.get_cmdline_user_args().has("--map"):
		for y in range(roundi(3.4 / CELL), roundi(-3.4 / CELL), -1):
			var line := ""
			for x in range(roundi(9.0 / CELL), roundi(15.0 / CELL)):
				line += "#" if seen.has(Vector2i(x, y)) else "."
			print("%5.1f %s" % [y * CELL, line])
	print("a body reaches %d m2, from %s to %s" % [roundi(seen.size() * CELL * CELL), low.snapped(Vector2.ONE * 0.1), high.snapped(Vector2.ONE * 0.1)])


## All storeys but the first share their meshes; each copy must know which part of the baked light is its own.
func _test_every_copy_has_its_own_light() -> void:
	var level := (load("res://assets/floor_two_hotel/level.scn") as PackedScene).instantiate()
	var seen := {}
	for part: MeshInstance3D in level.get_children():
		var place := "%s %s" % [part.mesh.resource_path, part.get_meta("light_at", Vector4.ZERO)]
		_assert_true(part.has_meta("light_at") and not seen.has(place), "%s reads its own part of the light" % part.name)
		seen[place] = true
		for index in part.mesh.get_surface_count():
			_assert_true((part.mesh as ArrayMesh).surface_get_format(index) & Mesh.ARRAY_FORMAT_CUSTOM3 != 0, "%s knows where its patches of light end" % part.name)
	level.free()


func _test_every_place_has_its_sound() -> void:
	var sounds := HotelSoundsScript.new()
	root.add_child(sounds)
	await process_frame
	sounds.let_in(1.0)
	var loudest := {"air_hall": Vector3(-6.0, 0.0, -1.0), "air_well": Vector3(0.0, 0.0, -3.4), "air_corridor": Vector3(0.0, 0.0, -20.0), "air_room": Vector3(12.2, 0.0, 0.8)}
	for key: String in loudest:
		for tick in 90:
			sounds.hear(loudest[key], TICK)
		for other: String in loudest:
			var here := sounds._beds[key] as AudioStreamPlayer
			var there := sounds._beds[other] as AudioStreamPlayer
			_assert_true(other == key or here.volume_db > there.volume_db, "%s should be heard over %s in its place" % [key, other])
	sounds.let_in(0.0)
	sounds.hear(loudest["air_room"], TICK)
	_assert_true((sounds._beds["air_room"] as AudioStreamPlayer).volume_db < -50.0, "nothing of it is heard before the player is out of the elevator")
	sounds.queue_free()
	await process_frame


func _test_the_breath_follows_the_camera() -> void:
	var sound := BodySoundScript.new()
	root.add_child(sound)
	await process_frame
	const TURNS := 60
	for effort: float in [0.0, 1.0]:
		var heard: Array[String] = []
		var loud: Array[float] = []
		sound._breath.stream = null
		for tick in TURNS * 100:
			sound.breathe(fmod(0.9 + tick * 0.01, 1.0), effort)
			if sound._breath.stream != null:
				var take := sound._breath.stream.resource_path.get_file()
				heard.append(take.get_slice("_", 1) + " " + take.get_slice("_", 2))
				loud.append(sound._breath.volume_db)
				sound._breath.stream = null
		var way := "hard" if effort > 0.5 else "calm"
		var times := heard.size() / 2.0
		var often: float = BodySoundScript.HEARD_ONE_IN.y if effort > 0.5 else BodySoundScript.HEARD_ONE_IN.x
		_assert_true(times <= TURNS / often + 1.0 and times >= TURNS / (often + 1.0) - 1.0, "%s: only one breath in %d or so should be heard: %.1f of %d" % [way, int(often), times, TURNS])
		for index in heard.size():
			_assert_true(heard[index] == ("in " if index % 2 == 0 else "out ") + way, "the breath should go in, then out, %s: %s" % [way, heard[index]])
		_assert_true(loud[0] < loud[1] and loud[1] <= BodySoundScript.BREATH_DB.y, "softer in than out: %.1f, %.1f dB" % [loud[0], loud[1]])
	sound.strike(0.9)
	_assert_true(sound._breath.stream.resource_path.contains("caught"), "a blow takes the breath away")
	sound.queue_free()
	await process_frame


func _test_feet_know_the_carpet_from_the_wood() -> void:
	var sounds := HotelSoundsScript.new()
	root.add_child(sounds)
	await process_frame
	sounds.let_in(1.0)
	for place: Array in [[Vector3(0.0, 0.0, -20.0), 0.0, "carpet_walk"], [Vector3(-6.0, 0.0, -1.0), 1.0, "carpet_run"], [Vector3(12.2, 0.0, 0.8), 0.0, "carpet_step"]]:
		sounds.hear(place[0], TICK)
		var last := ""
		for step in 40:
			sounds.step(1.0, place[1])
			var take := sounds._hits[sounds._hit].stream.resource_path.get_file()
			_assert_true(take.begins_with(place[2]) and take != last, "a foot at %s should sound like %s, never twice the same: %s after %s" % [place[0], place[2], take, last])
			last = take
	for tick in 90:
		sounds.hear(Vector3(12.2, 0.0, 0.8), TICK)
	_assert_true(sounds._rain.volume_db < (sounds._beds["air_room"] as AudioStreamPlayer).volume_db + 0.5, "behind the shut window the rain should not cover the room's own air")
	sounds.queue_free()
	await process_frame


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)
