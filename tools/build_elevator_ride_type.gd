extends SceneTree
## godot --headless --path . --script res://tools/build_elevator_ride_type.gd -- <dir>
## The worn type that `source_assets/elevator_ride_v1/broken_type.py <dir>` printed -> assets/elevator_ride/broken_type.res, with where which character is.

const TO := "res://assets/elevator_ride/broken_type.res"


func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("broken_type.json")))
	var picture := Image.create_from_data(int(told["size"][0]), int(told["size"][1]), false, Image.FORMAT_L8, FileAccess.get_file_as_bytes(dir.path_join("broken_type.raw")))
	picture.generate_mipmaps()
	var type := ImageTexture.create_from_image(picture)
	for key: String in ["cells", "cell", "across", "em"]:
		type.set_meta(StringName(key), told[key])
	print("saved ", ResourceSaver.save(type, TO, ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes(TO).size() / 1024, " KB")
	quit()
