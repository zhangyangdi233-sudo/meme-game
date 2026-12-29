extends RefCounted
## A compute shader as Godot's own importer reads it, made into a resource that needs no import: its versions, if it has any, stand before `#[compute]` as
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
