extends SceneTree
## Turns the reckoned sounds of floor two (`source_assets/floor_two_models/sound/way_sounds.py`) into resources, so that the
## project need not be opened in the editor for them:
##   Godot --headless --path . --script res://tools/build_way_sounds.gd -- from=DIR [to=res://assets/elevator_ride/]

const TO := "res://assets/floor_two_way/sound/"
const LOOPS := ["lobby_hum", "vend_hum", "water", "tower_turns"]


func _initialize() -> void:
	var from := ""
	var to := TO
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("from="):
			from = arg.trim_prefix("from=")
		elif arg.begins_with("to="):
			to = arg.trim_prefix("to=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to))
	var made := 0
	for file in DirAccess.get_files_at(from):
		if file.get_extension() != "wav":
			continue
		var sound := AudioStreamWAV.load_from_file(from.path_join(file))
		if file.get_basename() in LOOPS:
			sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sound.loop_end = roundi(sound.get_length() * sound.mix_rate)
		if ResourceSaver.save(sound, to + file.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS) == OK:
			made += 1
	print("%d sounds" % made)
	quit()
