extends SceneTree
## Pictures of the hotel level from the places of tools/views.py, scene linear (EXR), to be laid beside the Blender renders. Runs hidden: no
## window in front, no sound, no pointer. Start it with godot_shot.sh.
##   -- OUTDIR [NAME ...] [--eye x,y,z --at x,y,z --name NAME] [--size 1600x900] [--time N] [--pieces LIGHT]
## --pieces puts the scenes of build_pieces.gd together the way the maze does, all of them at that light, in place of the whole level.

const VIEWS := {	# eye, look at: axes of the Blender level
	"door": [Vector3(0.0, 0.15, 1.62), Vector3(0.6, 5.0, 1.35)], "well": [Vector3(-4.6, 1.7, 1.62), Vector3(1.2, 6.3, -0.2)],
	"right": [Vector3(3.2, 1.6, 1.62), Vector3(9.5, 2.5, 1.35)], "corr": [Vector3(8.9, 2.45, 1.62), Vector3(14.0, 2.62, 1.25)],
	"room": [Vector3(11.2, 2.55, 1.62), Vector3(12.6, -0.8, 1.15)], "far": [Vector3(0.35, 9.2, 1.62), Vector3(-0.1, 16.0, 1.3)],
	"back": [Vector3(1.2, 9.6, 1.62), Vector3(0.0, 0.0, 1.2)], "window": [Vector3(11.95, -1.2, 1.55), Vector3(12.55, -3.0, 1.45)],
}

var view: SubViewport
var _drawn := 0
var _clock := 0


func _init() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0]
	var names: Array[String] = []
	var size := Vector2i(1600, 900)
	var timed := 0
	var eye := Vector3.ZERO
	var at := Vector3.ZERO
	var own := {}
	var pieces := -1.0
	var i := 1
	while i < args.size():
		match args[i]:
			"--size":
				size = Vector2i(int(args[i + 1].get_slice("x", 0)), int(args[i + 1].get_slice("x", 1)))
				i += 1
			"--time":
				timed = int(args[i + 1])
				i += 1
			"--pieces":
				pieces = float(args[i + 1])
				i += 1
			"--eye":
				eye = _point(args[i + 1])
				i += 1
			"--at":
				at = _point(args[i + 1])
				i += 1
			"--name":
				own[args[i + 1]] = [eye, at]
				names.append(args[i + 1])
				i += 1
			_:
				names.append(args[i])
		i += 1
	if names.is_empty():
		names.assign(VIEWS.keys())
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.visible = false
	view = SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.use_hdr_2d = true
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = e
	view.add_child(world)
	var camera := Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 100.0
	camera.near = 0.02
	camera.far = 160.0
	view.add_child(camera)
	camera.make_current()
	var back := OS.get_environment("CAPTURE_RETURN_APP")
	if back != "":
		OS.execute("/usr/bin/open", ["-a", back])
	var t := Time.get_ticks_msec()
	if pieces >= 0.0:
		_put_pieces(pieces)
	else:
		var level := HotelFloor.new()
		level.load_level()
		print("loaded in ", Time.get_ticks_msec() - t, " ms")
		t = Time.get_ticks_msec()
		view.add_child(level)
		level.place()
	print("placed in ", Time.get_ticks_msec() - t, " ms")
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	for name in names:
		var v: Array = own.get(name, VIEWS.get(name, []))
		if v.is_empty():
			push_error("no view " + name)
			continue
		var from := Vector3(v[0].x, v[0].z, -v[0].y)
		camera.look_at_from_position(from, Vector3(v[1].x, v[1].z, -v[1].y))
		await _frames(160 if name == names[0] else 12)
		var image := view.get_texture().get_image()
		image.save_exr(out_dir.path_join(name + ".exr"))
		var gpu := 0.0
		if timed > 0:
			t = Time.get_ticks_usec()
			for k in timed:
				await _frames(1)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
			print("%s: %.2f ms a frame, gpu %.2f ms, %d draws, %d k triangles" % [name, (Time.get_ticks_usec() - t) / 1000.0 / timed, gpu / timed,
					RenderingServer.viewport_get_render_info(view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					RenderingServer.viewport_get_render_info(view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
		print("saved ", name)
	quit()


func _put_pieces(light: float) -> void:
	var plan := Node3D.new()
	plan.basis = Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
	view.add_child(plan)
	for storey in range(-4, 5):
		var piece := (load("res://assets/floor_two/models/%s.scn" % ("hall" if storey == 0 else "storey")) as PackedScene).instantiate() as FloorTwoPiece
		piece.position = Vector3(0.0, 0.0, 3.0 * storey)
		piece.set_light(light)
		plan.add_child(piece)


func _point(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _frames(n: int) -> void:
	for k in n:
		await process_frame
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var now := Engine.get_frames_drawn()
		if now == _drawn:
			RenderingServer.force_draw(true, 1.0 / 60.0)
		_drawn = Engine.get_frames_drawn()
