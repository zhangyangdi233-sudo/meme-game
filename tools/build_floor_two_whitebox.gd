extends SceneTree
## Makes floor two's white box out of what `source_assets/floor_two_whitebox/export.js` wrote: every piece as a mesh of
## its own (`assets/floor_two/whitebox/<piece>.res`), the exit signs' picture and the sounds. The game reads these
## directly; nothing here needs the editor's import. A piece modelled for real later takes the place of its file.
##   node source_assets/floor_two_whitebox/export.js <folder>
##   Godot --headless --path . --script res://tools/build_floor_two_whitebox.gd -- <folder>
## With names of pieces after the folder only those are made anew, with `sounds` for the folder only the sounds.

const PIECES := "res://assets/floor_two/whitebox/"
const SIGNS_FROM := "res://source_assets/floor_two_whitebox/signs.png"
const SIGNS_TO := "res://assets/floor_two/exit_signs.res"
const SOUNDS := "res://assets/floor_two/whitebox_sounds/"
## Placeholder sounds, the web version's numbers: [Hz, begins at, lasts, loudness, shape, Hz at its end or 0] each.
const TONES := {
	"chime": [[660.0, 0.0, 1.5, 0.10, "sine", 0.0], [528.0, 0.42, 1.9, 0.10, "sine", 0.0]],
	"stick": [[190.0, 0.0, 0.09, 0.22, "triangle", 0.0], [95.0, 0.0, 0.16, 0.20, "sine", 0.0]],
	"lock": [[54.0, 0.0, 0.55, 0.34, "sine", 0.0], [118.0, 0.0, 0.10, 0.10, "triangle", 0.0]],
	"clack": [[1450.0, 0.0, 0.03, 0.05, "square", 0.0], [170.0, 0.0, 0.10, 0.16, "triangle", 0.0]],
	"slam": [[62.0, 0.0, 0.45, 0.50, "sine", 0.0], [210.0, 0.0, 0.06, 0.16, "triangle", 0.0]],
	"buzz": [[148.0, 0.0, 0.17, 0.07, "square", 0.0], [148.0, 0.26, 0.17, 0.07, "square", 0.0]],
	"stretch": [[44.0, 0.0, 6.4, 0.30, "sine", 33.0], [66.0, 0.0, 6.4, 0.12, "triangle", 47.0]],
	"grow": [[70.0, 0.0, 2.6, 0.34, "sine", 31.0], [52.0, 0.0, 2.6, 0.14, "triangle", 29.0]],
	"haul": [[38.0, 0.0, 3.3, 0.32, "sine", 46.0], [83.0, 0.0, 3.3, 0.05, "sawtooth", 97.0]],
	# The X-ray's lesson: a step done, and all of them, the exit's two notes going up instead of down.
	"step": [[190.0, 0.0, 0.05, 0.10, "triangle", 0.0], [660.0, 0.0, 0.26, 0.10, "sine", 0.0], [1320.0, 0.0, 0.11, 0.03, "sine", 0.0]],
	"taught": [[528.0, 0.0, 0.8, 0.10, "sine", 0.0], [660.0, 0.13, 0.9, 0.10, "sine", 0.0], [792.0, 0.26, 1.5, 0.10, "sine", 0.0]],
}
const SOUND_RATE := 22050
## The loudest of them comes near the top, so that all keep their share.
const SOUND_GAIN := 1.5
const AIR_SECONDS := 4.0
## Bytes a vertex takes in a piece's file: place, normal, light and what it is, picture.
const STRIDES := [12, 12, 16, 8]


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		push_error("Give the folder export.js wrote to, or `sounds`")
		quit(2)
		return
	if arguments[0] == "sounds":
		quit(1 if _save_sounds() > 0 else 0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PIECES))
	var pieces: Array = JSON.parse_string(FileAccess.get_file_as_string(arguments[0].path_join("pieces.json")))
	var failed := 0
	# Names after the folder: only those pieces are made again.
	var only := arguments.slice(1)
	for piece: Dictionary in pieces:
		if not only.is_empty() and not piece["name"] in only:
			continue
		var mesh := _mesh(FileAccess.get_file_as_bytes(arguments[0].path_join(str(piece["name"]) + ".bin")), int(piece["vertices"]))
		if ResourceSaver.save(mesh, PIECES + str(piece["name"]) + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
			failed += 1
	if only.is_empty():
		failed += _save_signs()
		failed += _save_sounds()
	print("%d pieces, %d failed" % [pieces.size() if only.is_empty() else only.size(), failed])
	quit(1 if failed > 0 else 0)


func _mesh(bytes: PackedByteArray, count: int) -> ArrayMesh:
	var parts: Array[PackedByteArray] = []
	var at := 0
	for stride: int in STRIDES:
		parts.append(bytes.slice(at, at + stride * count))
		at += stride * count
	var places := parts[0].to_float32_array()
	var normals := parts[1].to_float32_array()
	var light := parts[2].to_float32_array()
	var picture := parts[3].to_float32_array()
	var vertices := PackedVector3Array()
	var facing := PackedVector3Array()
	var uvs := PackedVector2Array()
	var lit := PackedByteArray()
	vertices.resize(count)
	facing.resize(count)
	uvs.resize(count)
	lit.resize(count * 8)
	for i in count:
		vertices[i] = Vector3(places[i * 3], places[i * 3 + 1], places[i * 3 + 2])
		facing[i] = Vector3(normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2])
		uvs[i] = Vector2(picture[i * 2], picture[i * 2 + 1])
		for channel in 4:
			lit.encode_half((i * 4 + channel) * 2, light[i * 4 + channel])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = facing
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = lit
	arrays[Mesh.ARRAY_INDEX] = bytes.slice(at).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	)
	return mesh


func _save_signs() -> int:
	var image := Image.load_from_file(ProjectSettings.globalize_path(SIGNS_FROM))
	if image == null:
		return 1
	image.convert(Image.FORMAT_RGB8)
	image.generate_mipmaps()
	var texture := PortableCompressedTexture2D.new()
	# Without it the picture is gone by the time it is saved.
	texture.keep_compressed_buffer = true
	texture.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	return 0 if ResourceSaver.save(texture, SIGNS_TO) == OK else 1


func _save_sounds() -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SOUNDS))
	var failed := 0
	for sound: String in TONES:
		var lasts := 0.0
		for tone: Array in TONES[sound]:
			lasts = maxf(lasts, tone[1] + tone[2])
		var samples := PackedFloat32Array()
		samples.resize(ceili((lasts + 0.02) * SOUND_RATE))
		for tone: Array in TONES[sound]:
			_add_tone(samples, tone[0], tone[1], tone[2], tone[3], tone[4], tone[5])
		failed += _save_sound(sound, samples, false)
	return failed + _save_sound("air", _air(), true)


## One tone: up to its loudness at once (slowly if it glides), then dying away.
func _add_tone(samples: PackedFloat32Array, hertz: float, begins: float, lasts: float, loud: float, shape: String, to: float) -> void:
	var rises := minf(0.012 + (lasts * 0.3 if to > 0.0 else 0.0), lasts * 0.5)
	var phase := 0.0
	var first := roundi(begins * SOUND_RATE)
	for i in roundi(lasts * SOUND_RATE):
		var at := float(i) / SOUND_RATE
		var level := loud * at / rises if at < rises else loud * pow(0.0004 / loud, (at - rises) / (lasts - rises))
		phase = fmod(phase + (lerpf(hertz, to, at / lasts) if to > 0.0 else hertz) / SOUND_RATE, 1.0)
		var wave := sin(phase * TAU)
		match shape:
			"triangle":
				wave = 1.0 - 4.0 * absf(phase - 0.5)
			"square":
				wave = 1.0 if phase < 0.5 else -1.0
			"sawtooth":
				wave = 2.0 * phase - 1.0
		samples[first + i] += wave * level


## The floor's own still air: low noise, joined end to end.
func _air() -> PackedFloat32Array:
	var chance := RandomNumberGenerator.new()
	chance.seed = 2
	var count := roundi(AIR_SECONDS * SOUND_RATE)
	var joins := SOUND_RATE / 2
	var noise := PackedFloat32Array()
	noise.resize(count + joins)
	var level := 0.0
	for i in noise.size():
		level = level * 0.985 + chance.randf_range(-1.0, 1.0) * 0.015
		noise[i] = level * 3.0
	for i in joins:
		var share := float(i) / joins
		noise[i] = noise[i] * sqrt(share) + noise[count + i] * sqrt(1.0 - share)
	return noise.slice(0, count)


func _save_sound(sound: String, samples: PackedFloat32Array, loops: bool) -> int:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, roundi(clampf(samples[i] * SOUND_GAIN, -1.0, 1.0) * 32767.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = SOUND_RATE
	wave.data = bytes
	if loops:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = samples.size()
	return 0 if ResourceSaver.save(wave, SOUNDS + sound + ".res", ResourceSaver.FLAG_COMPRESS) == OK else 1
