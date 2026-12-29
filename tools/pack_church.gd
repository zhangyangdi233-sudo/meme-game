extends SceneTree
## Puts together what Blender wrote (source_assets/church_v1/game): meshes, pages of light and textures become resources the level reads without an import.
## godot --headless --path . --script res://tools/pack_church.gd -- <folder with mesh/, light/ and tex/> [quick] [mesh] [light] [sound] [tex] [spring]

const HOME := "res://assets/floor_three_church"
const Floor := preload("res://scripts/church/church_floor.gd")


func _init() -> void:
	var words := OS.get_cmdline_user_args()
	var from: String = words[0]
	var all := words.size() == 1 or words[1] == "quick"
	var note: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/mesh/mesh.json"))
	for part: String in note["meshes"] if all or "mesh" in words else {}:
		var facts: Dictionary = note["meshes"][part]
		var mesh := _mesh(from, part, int(facts["stride"]))
		mesh.set_meta("materials", facts["materials"])
		_save(mesh, "%s/%s.res" % [HOME, part.to_lower()])
	for page: String in ["a", "b", "c", "things", "edges", "aloft", "floor", "steps"] if all or "light" in words else []:
		var path := "%s/light/%s.exr" % [from, page]
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(path)
			image.convert(Image.FORMAT_RGBH)
			if page in ["things", "edges", "aloft"]:
				image.generate_mipmaps()
			if not "quick" in words:										# for a first look: larger, but at once
				image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
			_save(ImageTexture.create_from_image(image), "%s/light_%s.res" % [HOME, page])
			print("%s %s %d ms" % [page, image.get_size(), Time.get_ticks_msec()])
	for name: String in ["concrete_colour", "concrete_normal", "carpet", "wander"] if all or "tex" in words else []:
		var image := Image.load_from_file("%s/tex/%s.png" % [from, name])
		if name == "concrete_normal":
			image.generate_mipmaps(true)
			image.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL)
		else:
			image.generate_mipmaps()
			image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB if name == "concrete_colour" else Image.COMPRESS_SOURCE_GENERIC)
		_save(ImageTexture.create_from_image(image), "%s/%s.res" % [HOME, name])
	if all or "sound" in words:
		DirAccess.make_dir_recursive_absolute(HOME + "/sound")
		for file in DirAccess.get_files_at(from + "/sound"):
			var sound := AudioStreamWAV.load_from_file(from + "/sound/" + file, {"compress/mode": 2})			# QOA: a fifth of the size
			if file in ["air.wav", "gush.wav", "ball_wake.wav", "hum.wav"]:
				sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
				sound.loop_end = int(sound.get_length() * sound.mix_rate)
			_save(sound, "%s/sound/%s.res" % [HOME, file.get_basename()])
			print("%s %.1f s" % [file, sound.get_length()])
	if all or "spring" in words:
		_pack_spring(from + "/spring")
	if not (all or "tex" in words):
		quit()
		return
	var ring := Image.create_from_data(1024, 256, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes(from + "/tex/ring_1024x256.f32"))
	ring.convert(Image.FORMAT_RH)
	_save(ImageTexture.create_from_image(ring), HOME + "/ring.res")
	quit()


## The spring: a mesh for each 24th of a second, the drops, and the moments at which the altar cloth is hit.
func _pack_spring(from: String) -> void:
	var note: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/spring.json"))
	var frames: Array[ArrayMesh] = []
	var corners := 0
	for number in range(int(note["first"]), int(note["last"]) + 1):
		var path := "%s/s_%04d" % [from, number]
		if number < int(note["broken"]) or not FileAccess.file_exists(path + ".v.bin"):
			frames.append(null)														# until then there is only the heap
			continue
		var numbers := FileAccess.get_file_as_bytes(path + ".v.bin").to_float32_array()
		var places := PackedVector3Array()
		var normals := PackedVector3Array()
		var extra := PackedByteArray()
		var count := numbers.size() / 10
		extra.resize(count * 4)
		for i in count:
			var k := i * 10
			places.append(Vector3(numbers[k], numbers[k + 1], numbers[k + 2]))
			normals.append(Vector3(numbers[k + 3], numbers[k + 4], numbers[k + 5]))
			for channel in 4:
				extra.encode_s8(i * 4 + channel, int(roundf(clampf(numbers[k + 6 + channel] / (8.0 if channel < 3 else 1.0), -1.0, 1.0) * 127.0)))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = places
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_CUSTOM0] = extra
		arrays[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(path + ".i.bin").to_int32_array()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		frames.append(mesh)
		corners += count
	var rows := FileAccess.get_file_as_bytes(from + "/drops.bin").to_float32_array()
	var drops := PackedFloat32Array()										# as MultiMesh.buffer wants it; without a window a MultiMesh keeps nothing
	for k in range(0, rows.size(), 10):
		drops.append_array([rows[k + 3], 0.0, 0.0, rows[k], rows[k + 4], 1.0, 0.0, rows[k + 1], rows[k + 5], 0.0, 1.0, rows[k + 2], rows[k + 6], rows[k + 7], rows[k + 8], rows[k + 9]])
	var kept := Resource.new()
	kept.set_meta("frames", frames)
	kept.set_meta("loop_from", int(note["loop"]) - int(note["first"]))
	kept.set_meta("drops", drops)
	kept.set_meta("ball", _ball())
	_save(kept, HOME + "/spring.res")
	var stain := Image.load_from_file(from + "/stain.png")
	stain.convert(Image.FORMAT_R8)
	_save(ImageTexture.create_from_image(stain), HOME + "/stain.res")
	print("spring: %d meshes, %d corners, %d drops" % [frames.size(), corners, drops.size() / 16])


## A small ball, round enough to be looked at from a step away.
func _ball() -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 4
	return ball


func _mesh(from: String, part: String, stride: int) -> ArrayMesh:
	var numbers := FileAccess.get_file_as_bytes("%s/mesh/%s.v.bin" % [from, part]).to_float32_array()
	var count := numbers.size() / stride
	var places := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var tile := PackedVector2Array()
	var page := PackedVector2Array()
	var extra := PackedFloat32Array()
	for i in count:
		var k := i * stride
		places.append(Vector3(numbers[k], numbers[k + 1], numbers[k + 2]))
		normals.append(Vector3(numbers[k + 3], numbers[k + 4], numbers[k + 5]))
		tile.append(Vector2(numbers[k + 10], numbers[k + 11]))
		page.append(Vector2(numbers[k + 12], 1.0 - numbers[k + 13]))
		if part == "CONC":
			tangents.append_array([numbers[k + 6], numbers[k + 7], numbers[k + 8], numbers[k + 9]])
		elif part == "SKY":
			extra.append_array([numbers[k + 6], numbers[k + 7], numbers[k + 8], 1.0])
		else:
			extra.append_array([numbers[k + 14], 0.0, 0.0, 0.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = tile
	arrays[Mesh.ARRAY_TEX_UV2] = page
	arrays[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes("%s/mesh/%s.i.bin" % [from, part]).to_int32_array()
	var flags := 0
	if part == "CONC":
		arrays[Mesh.ARRAY_TANGENT] = tangents
	else:
		arrays[Mesh.ARRAY_CUSTOM0] = extra
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	print("%s: %d corners, %d triangles, %s" % [part, count, arrays[Mesh.ARRAY_INDEX].size() / 3, mesh.get_aabb()])
	return mesh


func _save(what: Resource, path: String) -> void:
	var error := ResourceSaver.save(what, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("%s: %s" % [path, error_string(error)])
