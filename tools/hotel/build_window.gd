extends SceneTree
## Turns the arrays of window_pack.py into compressed pictures for the rain window. Sequences are one file each: a resource whose meta "layers"
## holds the frames.   godot --headless --path PROJECT --script res://tools/hotel/build_window.gd -- SRC_DIR [OUT_DIR]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var src := args[0]
	var out: String = args[1] if args.size() > 1 else "res://assets/floor_two_hotel/window"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join("window.json")))
	var t := Time.get_ticks_msec()
	_sequence(src.path_join("rain.bin"), out.path_join("rain.res"), int(info["frames"]), int(info["rain"][0]), int(info["rain"][1]), 2)
	_sequence(src.path_join("air.bin"), out.path_join("air.res"), int(info["frames"]), int(info["air"][0]), int(info["air"][1]), 1)
	_still(src.path_join("haze.bin"), out.path_join("haze.res"), int(info["rain"][0]), int(info["rain"][1]), Image.FORMAT_L8, false)
	_still(src.path_join("city.bin"), out.path_join("city.res"), int(info["city"]), int(info["city"]), Image.FORMAT_RGBH, true)
	_still(src.path_join("red.bin"), out.path_join("red.res"), int(info["red"]), int(info["red"]), Image.FORMAT_RGBH, true)
	_still(src.path_join("soft.bin"), out.path_join("soft.res"), int(info["soft"]), int(info["soft"]), Image.FORMAT_RGBH, false)
	print("window built in ", (Time.get_ticks_msec() - t) / 1000.0, " s")
	quit()


func _sequence(from: String, to: String, frames: int, w: int, h: int, channels: int) -> void:
	if ResourceLoader.exists(to):
		return
	var f := FileAccess.open(from, FileAccess.READ)
	var layers: Array[Image] = []
	for i in frames:
		var image := Image.create_from_data(w, h, false, Image.FORMAT_RG8 if channels == 2 else Image.FORMAT_L8, f.get_buffer(w * h * channels))
		image.generate_mipmaps()
		var err := image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if channels == 2 else Image.COMPRESS_SOURCE_GENERIC)
		if err != OK:
			push_error("compress %d" % err)
		layers.append(image)
	var r := Resource.new()
	r.set_meta("layers", layers)
	ResourceSaver.save(r, to, ResourceSaver.FLAG_COMPRESS)
	print(to, " ", frames, " x ", layers[0].get_size(), " format ", layers[0].get_format(), " mips ", layers[0].has_mipmaps())


func _still(from: String, to: String, w: int, h: int, format: Image.Format, half: bool) -> void:
	var image := Image.create_from_data(w, h, false, format, FileAccess.get_file_as_bytes(from))
	if half:
		image.resize(w / 2, h / 2, Image.INTERPOLATE_TRILINEAR)				# errs by 1.6 percent: the city lies out of focus anyway
	image.generate_mipmaps()
	if format == Image.FORMAT_RGBH:
		image.convert(Image.FORMAT_RGBE9995)
	ResourceSaver.save(image, to, ResourceSaver.FLAG_COMPRESS)
	print(to, " ", image.get_size(), " format ", image.get_format())
