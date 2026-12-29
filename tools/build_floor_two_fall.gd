extends SceneTree
## Packs how the medicine bottles fall out of the drinks machine for the game (`FloorTwoSide`):
##   godot --headless --path . --script res://tools/build_floor_two_fall.gd -- from=FALL.json
## The recording is a run of Blender's rigid bodies in the machine's own axes: for every bottle its mesh, the picture it
## starts in and its place and turn in every second picture; the flap's angle in every picture; and what hits what, when and
## how hard, for the ears.

const TO := "res://assets/floor_two/real/fall.res"


func _init() -> void:
	var from := ""
	for word in OS.get_cmdline_user_args():
		if word.begins_with("from="):
			from = word.trim_prefix("from=")
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
	var fps := float(read["fps"])
	var bottles := []
	var lasts := (read["flap"] as Array).size() / fps
	for bottle: Dictionary in read["bottles"]:
		var track := PackedFloat32Array()
		for key: Array in bottle["track"]:
			track.append_array(PackedFloat32Array(key))
		bottles.append([String(bottle["mesh"]).right(1), int(bottle["from"]), track])
		lasts = maxf(lasts, (int(bottle["from"]) + 2.0 * (track.size() / 7 - 1)) / fps)
	var hits := []
	for hit: Array in read["hits"]:
		hits.append([float(hit[0]), float(hit[1]), StringName(hit[2])])
	var fall := Resource.new()
	fall.set_meta("fps", fps)
	fall.set_meta("lasts", lasts)
	fall.set_meta("flap", PackedFloat32Array(read["flap"]))
	fall.set_meta("bottles", bottles)
	fall.set_meta("hits", hits)
	DirAccess.make_dir_recursive_absolute(TO.get_base_dir())
	var error := ResourceSaver.save(fall, TO, ResourceSaver.FLAG_COMPRESS)
	print("the fall: %d bottles, %.2f s, %d hits, error %d" % [bottles.size(), lasts, hits.size(), error])
	quit(error)
