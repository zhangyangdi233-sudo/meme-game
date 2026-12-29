extends SceneTree
## seen_save.gd -- DIR HOME ...   saves the tiles and their map where the level looks for its pages of light
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var i := 0
	while i + 1 < a.size():
		var s := FileAccess.get_file_as_string(a[i] + "/size.txt").split_floats(" ")
		var tiles := Image.create_from_data(int(s[0]), int(s[1]), false, Image.FORMAT_RG8, FileAccess.get_file_as_bytes(a[i] + "/tiles.raw"))
		var where := Image.create_from_data(int(s[2]), int(s[3]), false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(a[i] + "/where.raw"))
		print(ResourceSaver.save(tiles, a[i + 1] + "seen_tiles.res", ResourceSaver.FLAG_COMPRESS), " ", ResourceSaver.save(where, a[i + 1] + "seen_where.res", ResourceSaver.FLAG_COMPRESS), " ", a[i + 1]); i += 2
	quit()
