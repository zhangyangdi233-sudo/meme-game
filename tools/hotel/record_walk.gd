extends SceneTree
## Walks through floor two by itself, as a player would, and keeps pictures of what they see. Runs hidden: no window in front, no sound, no pointer.
## Start it with godot_shot.sh and GODOT_ARGS="--fixed-fps 30", so that slow pictures do not make a slow walk.
##   -- OUTDIR WAY [--size 1600x900] [--every N] [--from SECONDS] [--to SECONDS] [--skip] [--plain] [--measure] [--sound] [--walk-out]
## --skip holds the skip key through the ride, --walk-out the one that walks ahead, --plain leaves out the camera's lens and shake, --measure only
## prints how long the pictures take. --from and --to count from the first step in the hotel, or from the beginning without --skip.

const VIEWER := "res://scenes/tools/hotel_viewer.tscn"
## Places in the plan (x right, y ahead). "to" where the feet go, "at" what is looked at (x, y, z), else the way ahead; "run"; "wait" seconds.
const WAYS := {
	"tour": [
		{"wait": 0.6}, {"to": Vector2(0.0, 1.5)}, {"to": Vector2(0.5, 3.05), "at": Vector3(1.0, 8.0, 1.0)}, {"wait": 1.2, "at": Vector3(1.2, 6.4, -4.5)},
		{"wait": 0.8, "at": Vector3(-1.0, 8.4, 4.4)}, {"to": Vector2(5.4, 1.9)}, {"to": Vector2(7.6, 2.5)}, {"to": Vector2(10.6, 2.6)}, {"wait": 0.4, "at": Vector3(12.2, -1.0, 1.1)},
		{"to": Vector2(12.02, 2.2), "at": Vector3(12.4, -2.0, 1.2)}, {"to": Vector2(12.02, 0.4), "at": Vector3(12.5, -2.8, 1.45)}, {"to": Vector2(12.0, -1.0), "at": Vector3(12.55, -3.0, 1.45)},
		{"wait": 2.5, "at": Vector3(12.55, -3.0, 1.45)},
	],
	"car": [{"wait": 60.0}],
	"hall": [{"wait": 0.2}, {"to": Vector2(0.0, 2.0)}, {"to": Vector2(-5.6, 2.0), "run": true}, {"to": Vector2(-5.6, 8.0), "run": true}, {"to": Vector2(-5.0, 9.35)}, {"to": Vector2(1.0, 9.3), "at": Vector3(0.0, 0.0, 1.3)},
		{"wait": 1.5, "at": Vector3(0.0, 0.0, 1.2)}],
	"landing": [{"wait": 0.1}, {"to": Vector2(0.3, 2.9)}, {"wait": 1.0, "at": Vector3(0.0, 0.0, 1.2)}, {"wait": 2.6, "at": Vector3(0.0, 0.0, 1.2)}, {"to": Vector2(-0.9, 1.6), "at": Vector3(0.0, 0.0, 1.2)},
		{"wait": 1.0, "at": Vector3(0.0, 0.0, 1.4)}],
	"run": [{"wait": 0.1}, {"to": Vector2(3.0, 1.9), "run": true}, {"to": Vector2(7.6, 2.55), "run": true}, {"to": Vector2(21.0, 2.6), "run": true}, {"wait": 1.0}],
	"breath": [{"wait": 0.1}, {"to": Vector2(3.0, 1.9), "run": true}, {"to": Vector2(7.6, 2.55), "run": true}, {"to": Vector2(21.0, 2.6), "run": true}, {"to": Vector2(9.5, 2.6), "run": true}, {"wait": 24.0}],
	"listen": [{"wait": 0.1}, {"to": Vector2(3.0, 1.9)}, {"to": Vector2(7.6, 2.55)}, {"to": Vector2(15.0, 2.6)}, {"to": Vector2(21.0, 2.6), "run": true}, {"to": Vector2(9.5, 2.6), "run": true},
		{"to": Vector2(15.0, 2.6), "run": true}, {"wait": 12.0}, {"to": Vector2(12.02, 2.2)}, {"to": Vector2(12.02, 0.4)}, {"to": Vector2(12.0, -1.0), "at": Vector3(12.55, -3.0, 1.45)}, {"wait": 12.0, "at": Vector3(12.55, -3.0, 1.45)}],
}
const TURN := 4.2					## how eagerly the look goes to where it wants to be (1/s)
const TURN_MOST := 150.0			## degrees a second

var view: SubViewport
var scene: Node3D
var steps: Array = []
var step := 0
var waited := 0.0
var time := 0.0
var _look := Vector2.ZERO
var _drawn := 0
var skips := false
var walks_out := false


func _init() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var heard: AudioEffectRecord = null
	if "--sound" in args:												# keeps the muted mix in sound.wav; only true to time without --fixed-fps
		heard = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, heard)
		heard.set_recording_active(true)
	var out_dir := args[0]
	steps = WAYS[args[1]]
	skips = "--skip" in args
	walks_out = "--walk-out" in args
	var size := Vector2i(1600, 900)
	var every := 15
	var from := 0.0
	var to := 60.0
	for i in range(2, args.size()):
		match args[i]:
			"--size":
				size = Vector2i(int(args[i + 1].get_slice("x", 0)), int(args[i + 1].get_slice("x", 1)))
			"--every":
				every = int(args[i + 1])
			"--from":
				from = float(args[i + 1])
			"--to":
				to = float(args[i + 1])
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.visible = false
	view = SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.audio_listener_enable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var back := OS.get_environment("CAPTURE_RETURN_APP")
	if back != "":
		OS.execute("/usr/bin/open", ["-a", back])
	scene = (load(VIEWER) as PackedScene).instantiate()
	scene.hands = _hands
	view.add_child(scene)
	scene.show_help(false)
	# The recorder's time runs faster than the clock: nothing moves until the hotel has been read.
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	while not scene.visit.is_built():
		await process_frame
	scene.process_mode = Node.PROCESS_MODE_INHERIT
	await _frame()
	var frame := 0
	var slowest := 0.0
	var sum := 0.0
	var many := 0
	while time < to and step < steps.size():
		var t := Time.get_ticks_usec()
		if "--plain" in args and scene.arrived():
			scene.visit.wear_lens(false)
		await _frame()
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if time >= from:
			if "--measure" in args:
				sum += ms
				many += 1
				slowest = maxf(slowest, ms)
			elif frame % every == 0:
				view.get_texture().get_image().save_jpg(out_dir.path_join("w_%04d.jpg" % frame), 0.93)
		if frame % 30 == 0:
			print("%5.1f s step %d %s at %s doors %.2f ev %.2f %.1f ms" % [time, step, scene.crossing.ride.part() if scene.crossing.riding() else &"walks", scene.player.position.snapped(Vector3.ONE * 0.01), scene.crossing.car.doors_open, _exposure(), ms])
		frame += 1
	if many > 0:
		print("MEASURED %d pictures of %s: %.2f ms on average, %.1f ms the slowest" % [many, size, sum / many, slowest])
	if heard != null:
		heard.set_recording_active(false)
		heard.get_recording().save_to_wav(out_dir.path_join("sound.wav"))
	print("DONE ", frame, " frames")
	quit()


func _exposure() -> float:
	var lens: BodyLens = scene.visit.filming.lens if scene.arrived() else null
	if lens == null or lens._device == null or not lens._sensor.is_valid():
		return -1.0
	var bytes := lens._device.buffer_get_data(lens._sensor)
	return bytes.to_float32_array()[0]


func _hands(delta: float) -> Dictionary:
	if not skips or scene.arrived():
		time += delta
	var walk := Vector2.ZERO
	var sprint := false
	var feet: Vector3 = scene.player.position
	var place := Vector2(feet.x, -feet.z)
	if not scene.arrived():
		return {"walk": Vector2(0.0, -1.0) if walks_out else Vector2.ZERO, "sprint": false, "yaw": scene.yaw, "pitch": scene.pitch, "skip": skips}
	if step < steps.size():
		var s: Dictionary = steps[step]
		var wanted := Vector2(scene.yaw, scene.pitch)
		if s.has("to"):
			var way: Vector2 = s["to"] - place
			if way.length() < 0.25:
				step += 1
			else:
				sprint = s.get("run", false)
				var heading := rad_to_deg(atan2(-way.x, way.y))
				wanted = Vector2(heading, -3.0)
				var turn := deg_to_rad(heading - scene.yaw)
				walk = Vector2(-sin(turn), -cos(turn))
		else:
			waited += delta
			if waited > float(s["wait"]):
				waited = 0.0
				step += 1
		if s.has("at"):
			var at: Vector3 = s["at"]
			var to_it := Vector3(at.x - place.x, at.y - place.y, at.z - feet.y - 1.56)
			wanted = Vector2(rad_to_deg(atan2(-to_it.x, to_it.y)), rad_to_deg(atan2(to_it.z, Vector2(to_it.x, to_it.y).length())))
		var off := Vector2(wrapf(wanted.x - scene.yaw, -180.0, 180.0), wanted.y - scene.pitch)
		_look = _look.lerp((off * TURN).limit_length(TURN_MOST), 1.0 - exp(-7.0 * delta))
	else:
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
	return {"walk": walk, "sprint": sprint, "yaw": scene.yaw + _look.x * delta, "pitch": scene.pitch + _look.y * delta, "skip": false}


func _frame() -> void:
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var now := Engine.get_frames_drawn()
	if now == _drawn:
		RenderingServer.force_draw(true, 1.0 / 60.0)
	_drawn = Engine.get_frames_drawn()
