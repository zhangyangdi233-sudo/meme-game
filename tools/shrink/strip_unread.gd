extends SceneTree
## strip_unread.gd READS.json DIR...   takes from every shape (ArrayMesh .res) what no shader of its own reads: texture coordinates, tangents, custom data. What stays, stays byte by byte.
var reads := {}; var saved := 0; var files := 0; var bad := 0
const FIRST := {"COLOR": Mesh.ARRAY_FORMAT_COLOR, "UV": Mesh.ARRAY_FORMAT_TEX_UV, "UV2": Mesh.ARRAY_FORMAT_TEX_UV2}
func _init() -> void:
	var a := OS.get_cmdline_user_args(); reads = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	for d in a.slice(1): _walk(d)
	print("STRIPPED %d files, %.1f MB less on the card, %d wrong" % [files, saved / 1e6, bad]); quit()
func _walk(d: String) -> void:
	for f in DirAccess.get_files_at(d):
		if f.get_extension() == "res":
			var path := d.path_join(f); var r = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REUSE)
			if r is ArrayMesh: _strip(r, path)
	for s in DirAccess.get_directories_at(d): _walk(d.path_join(s))
func _wide(format: int, c: int) -> int:
	return [4, 4, 4, 8, 4, 8, 12, 16][(format >> (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK]
func _strip(mesh: ArrayMesh, path: String) -> void:
	var raws: Array = mesh.get("_surfaces"); var made := []; var less := 0
	for raw: Dictionary in raws:
		var now := raw.duplicate(); made.append(now)
		var format: int = raw["format"]; var n: int = raw["vertex_count"]; var mat = raw.get("material"); var known = reads.get((mat as ShaderMaterial).shader.resource_path, null) if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null else null
		if known == null or format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES or format & Mesh.ARRAY_FORMAT_BONES or raw.has("blend_shapes") or raw.has("blend_shape_data"): continue
		known = known + ["UV2", "CUSTOM3"]												# where its light lies every surface must know (tests/test_hotel_visit.gd)
		var keep := []; var gone := 0; var at := 0; var to := format
		for w: String in FIRST:
			if format & FIRST[w]:
				var wide := 4 if w == "COLOR" else 8
				if w in known: keep.append([at, wide])
				else: gone += wide; to &= ~int(FIRST[w])
				at += wide
		for c in 4:
			if format & (Mesh.ARRAY_FORMAT_CUSTOM0 << c):
				var wide := _wide(format, c)
				if "CUSTOM%d" % c in known: keep.append([at, wide])
				else: gone += wide; to &= ~(Mesh.ARRAY_FORMAT_CUSTOM0 << c); to &= ~(Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
				at += wide
		var old: PackedByteArray = raw.get("attribute_data", PackedByteArray())
		if old.size() != at * n: bad += 1; print("not as expected: ", path, " ", old.size(), " ", at * n); continue
		if gone > 0:
			var from := old.to_int32_array(); var rest := PackedInt32Array(); rest.resize((at - gone) / 4 * n); var step := at / 4; var k := 0; var words := PackedInt32Array()
			for part: Array in keep:
				for x in part[1] / 4: words.append(part[0] / 4 + x)
			for v in n:
				var base := v * step
				for x in words: rest[k] = from[base + x]; k += 1
			if rest.is_empty(): now.erase("attribute_data")
			else: now["attribute_data"] = rest.to_byte_array()
		var ways := 0
		if format & Mesh.ARRAY_FORMAT_TANGENT and format & Mesh.ARRAY_FORMAT_NORMAL and not ("TANGENT" in known or "BINORMAL" in known or "NORMAL_MAP" in known):
			var all: PackedByteArray = raw["vertex_data"]
			if all.size() != n * 20: bad += 1; print("not as expected: ", path, " ", all.size(), " ", n * 20); continue
			var pairs := all.slice(n * 12).to_int32_array(); var own := PackedInt32Array(); own.resize(n)
			for v in n: own[v] = pairs[v * 2]
			now["vertex_data"] = all.slice(0, n * 12) + own.to_byte_array(); to &= ~int(Mesh.ARRAY_FORMAT_TANGENT); ways = 4
		now["format"] = to; less += (gone + ways) * n
	if less == 0: return
	var uid := ResourceLoader.get_resource_uid(path); mesh.clear_surfaces(); mesh.set("_surfaces", made)
	var back: Array = mesh.get("_surfaces"); var same := back.size() == made.size()
	for i in made.size():
		for key in made[i]:
			if back[i].get(key) != made[i][key]: same = false; print("came back otherwise: ", path, " ", i, " ", key)
	if not same: bad += 1; return
	var e := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if e != OK: bad += 1; print("not saved: ", path, " ", e); return
	if uid != -1: ResourceSaver.set_uid(path, uid)
	files += 1; saved += less
