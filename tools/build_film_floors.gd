extends SceneTree
## Makes the small files of assets/film_floors/ from source_assets/film_floors/: where one can walk (plan.res), the shader that lays two films into one
## picture (film_mix.res), and the record's versions as resources that need no import. The pieces and their light come from
## `tools/build_floor_two_models.gd`. The shader needs the renderer, so not --headless; `-- plan` makes the plan and the sounds only, and may be:
##     Godot --path . --script res://tools/build_film_floors.gd [-- plan]

const FROM := "res://source_assets/film_floors/"
const TO := "res://assets/film_floors/"
const FILMS := ["wes", "ret", "sub", "ds", "pt"]
const Compiler = preload("res://tools/compute_shader.gd")
## The lift as something to stand in, in the axes of its own gate: x to the right for whoever comes out, y out of its doors.
const CAR := {
	"floor": [[[-0.88, -1.62, 0.0], [0.64, -1.62, 0.0], [0.64, 0.06, 0.0], [-0.88, 0.06, 0.0]]],
	"wall": [
		[-0.88, -1.62, 0.0, -0.88, -0.11, 0.0, 2.4], [-0.88, -0.11, 0.0, -0.62, -0.11, 0.0, 2.4], [-0.62, -0.11, 0.0, -0.62, 0.0, 0.0, 2.4],
		[0.64, 0.0, 0.0, 0.64, -1.62, 0.0, 2.4], [0.64, -1.62, 0.0, -0.88, -1.62, 0.0, 2.4],
	],
	"gates": {},
}


func _initialize() -> void:
	call_deferred("_build")


func _build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO + "music"))
	var failed := not _plan() or not _sounds()
	if not OS.get_cmdline_user_args().has("plan"):
		var device := RenderingServer.create_local_rendering_device()
		if device == null:
			push_error("There is no rendering device here: run it without --headless.")
			failed = true
		else:
			var made := Compiler.compiled(FileAccess.get_file_as_string(FROM + "film_mix.glsl"), device)
			failed = made == null or ResourceSaver.save(made, TO + "film_mix.res") != OK or failed
			device.free()
	print("film floors: %s" % ("failed" if failed else "built"))
	quit(1 if failed else 0)


func _plan() -> bool:
	var worlds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM + "plans/base_plan.json"))
	for film: String in FILMS:
		worlds[film] = JSON.parse_string(FileAccess.get_file_as_string(FROM + "plans/%s_plan.json" % film))
	worlds["car"] = CAR
	var kept := Resource.new()
	kept.set_meta("worlds", worlds)
	return ResourceSaver.save(kept, TO + "plan.res", ResourceSaver.FLAG_COMPRESS) == OK


func _sounds() -> bool:
	var fine := true
	for kind: String in ["music", "sound"]:
		var from := ProjectSettings.globalize_path(FROM + kind)
		if not DirAccess.dir_exists_absolute(from):
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO + kind))
		for file in DirAccess.get_files_at(from):
			var stream: AudioStream
			if file.ends_with(".ogg"):
				stream = AudioStreamOggVorbis.load_from_file(from + "/" + file)
			elif file.ends_with(".wav"):
				stream = AudioStreamWAV.load_from_file(from + "/" + file)
			else:
				continue
			fine = stream != null and ResourceSaver.save(stream, TO + kind + "/" + file.get_basename() + ".res") == OK and fine
	return fine
