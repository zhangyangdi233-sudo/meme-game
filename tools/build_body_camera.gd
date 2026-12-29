extends SceneTree
## Makes assets/body_camera/ from source_assets/body_camera/: the lens's shaders compiled and the three pictures of its
## glass and its sensor, as resources that need no import. Run it after one of them has changed; it needs the renderer,
## so not --headless:
##     Godot --path . --script res://tools/build_body_camera.gd

const FROM := "res://source_assets/body_camera/"
const TO := "res://assets/body_camera/"
const SHADERS := ["body_lens", "motion_blur", "floor_two_xray"]
const PICTURES := ["lens_dirt", "grain", "ghost"]


func _initialize() -> void:
	call_deferred("_build")


func _build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	var device := RenderingServer.create_local_rendering_device()
	var failed := device == null
	if failed:
		push_error("There is no rendering device here: run it without --headless.")
	else:
		for shader: String in SHADERS:
			var made := compiled(FileAccess.get_file_as_string(FROM + shader + ".glsl"), device)
			failed = made == null or ResourceSaver.save(made, TO + shader + ".res") != OK or failed
		device.free()
	for picture: String in PICTURES:
		var image := Image.load_from_file(ProjectSettings.globalize_path(FROM + picture + ".png"))
		failed = image == null or ResourceSaver.save(ImageTexture.create_from_image(image), TO + picture + ".res", ResourceSaver.FLAG_COMPRESS) != OK or failed
	print("body camera: %s" % ("failed" if failed else "built"))
	quit(1 if failed else 0)


## A compute shader as Godot's own importer reads it: its versions, if it has any, stand before `#[compute]` as
## `name = "#define NAME";`.
static func compiled(text: String, device: RenderingDevice) -> RDShaderFile:
	var parts := text.split("#[compute]")
	var versions := {}
	for line in parts[0].split("\n"):
		var at := line.find("=")
		if at > 0:
			versions[line.left(at).strip_edges()] = line.substr(at + 1).strip_edges().trim_suffix(";").trim_prefix("\"").trim_suffix("\"")
	if versions.is_empty():
		versions[""] = ""
	var file := RDShaderFile.new()
	for version: String in versions:
		var source := RDShaderSource.new()
		source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
		source.source_compute = parts[1].strip_edges().replace("#VERSION_DEFINES", versions[version])
		var made := device.shader_compile_spirv_from_source(source)
		if not made.compile_error_compute.is_empty():
			push_error("%s: %s" % [version, made.compile_error_compute])
			return null
		file.set_bytecode(made, version)
	return file
