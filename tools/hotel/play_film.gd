extends SceneTree
## Walks the camera of the film's second shot through the level, picture by picture at 24 a second, with the player's own lens on, and keeps the
## pictures that lie beside the film as stills. The film's corridor is the one behind the right mouth here; its hall is this hall. Runs hidden.
##   -- OUTDIR POSES.json FRAME,FRAME,... [--size 1920x1080]

const HotelFloorScript = preload("res://scripts/world/hotel_floor.gd")
const BodyCameraScript = preload("res://scripts/world/body_camera.gd")

var _drawn := 0


func _init() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var poses: Array = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var wanted := args[2].split_floats(",")
	var size := Vector2i(1920, 1080)
	if args.size() > 4 and args[3] == "--size":
		size = Vector2i(int(args[4].get_slice("x", 0)), int(args[4].get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(args[0])
	root.visible = false
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X											# as the viewer has it
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var back := OS.get_environment("CAPTURE_RETURN_APP")
	if back != "":
		OS.execute("/usr/bin/open", ["-a", back])
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	world.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	view.add_child(world)
	var level: HotelFloor = HotelFloorScript.new()
	level.load_level()
	view.add_child(level)
	level.place()
	var camera := Camera3D.new()
	camera.near = 0.02
	camera.far = 160.0
	view.add_child(camera)
	camera.make_current()
	var filming: BodyCamera = BodyCameraScript.new()
	filming.carries = false
	view.add_child(filming)
	filming.wear(camera, world.environment)
	var delta := 1.0 / 24.0
	for index in range(-100, poses.size()):									# a while at the first place, until everything has come and the exposure rests
		var pose := _place(poses[maxi(index, 0)])
		camera.global_transform = pose
		var look := pose.basis.get_euler()
		filming.follow(rad_to_deg(look.y), rad_to_deg(look.x), delta)
		await _frame()
		if float(index) in wanted:
			view.get_texture().get_image().save_png(args[0].path_join("B_%03d.png" % index))
			print("saved ", index)
	print("DONE")
	quit()


## From the film's plan (x right, y ahead into the hall, z up) to where it lies here.
func _place(pose: Array) -> Transform3D:
	var at := Vector3(pose[0], pose[1], pose[2])
	var turn := Basis(Quaternion(pose[4], pose[5], pose[6], pose[3]).normalized())
	if pose[1] < -0.25:
		turn = Basis(Vector3(0.0, 0.0, 1.0), PI / 2.0) * turn
		at = Vector3(8.1 - pose[1], 2.55 + pose[0], pose[2])
	var plan := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
	return Transform3D(plan * turn, plan * at)


func _frame() -> void:
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var now := Engine.get_frames_drawn()
	if now == _drawn:
		RenderingServer.force_draw(true, 1.0 / 60.0)
	_drawn = Engine.get_frames_drawn()
