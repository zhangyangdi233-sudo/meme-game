extends SceneTree
## check_strip.gd LIST OLD_ROOT   every stripped shape against its original, byte by byte: places, normals, light coordinates, everything that is kept; and what went
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var wrong := 0; var files := 0; var less := 0; var gone := {}; var untouched := 0
	for f: String in FileAccess.get_file_as_string(a[0]).split("\n", false):
		var here := "res://" + f.get_slice("/wn/", 1); var now: ArrayMesh = ResourceLoader.load(here, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh; var old: ArrayMesh = ResourceLoader.load(a[1] + "/" + f.get_slice("/wn/", 1), "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
		if now == null or old == null: print("not read: ", f); wrong += 1; continue
		files += 1; var x: Array = old.get("_surfaces"); var y: Array = now.get("_surfaces"); var changed := false
		if x.size() != y.size() or old.get_meta_list() != now.get_meta_list(): print("other surfaces or notes: ", f); wrong += 1; continue
		for m in old.get_meta_list():
			if var_to_bytes(old.get_meta(m)) != var_to_bytes(now.get_meta(m)) and not old.get_meta(m) is Object: print("other note: ", f, " ", m); wrong += 1
		for i in x.size():
			var p: Dictionary = x[i]; var q: Dictionary = y[i]; var n: int = p["vertex_count"]
			for k in ["primitive", "vertex_count", "aabb", "uv_scale", "index_data", "index_count", "lods", "name"]:
				if p.get(k) != q.get(k): print("other ", k, ": ", f, " ", i); wrong += 1
			var u: Material = p.get("material"); var v: Material = q.get("material")
			if (u == null) != (v == null) or (u != null and u.resource_path.get_file() != v.resource_path.get_file()): print("other material: ", f, " ", i); wrong += 1
			var pf: int = p["format"]; var qf: int = q["format"]
			if pf == qf:
				if p["vertex_data"] != q["vertex_data"] or p.get("attribute_data") != q.get("attribute_data"): print("other data: ", f, " ", i); wrong += 1
				continue
			changed = true
			if (p["vertex_data"] as PackedByteArray).slice(0, 12 * n) != (q["vertex_data"] as PackedByteArray).slice(0, 12 * n): print("other places: ", f, " ", i); wrong += 1
			for part: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				var bit := 1 << part; if not pf & bit: continue
				if not qf & bit: gone[part] = gone.get(part, 0) + 1; continue
				var in_vertex: bool = part <= Mesh.ARRAY_TANGENT; var ps := RenderingServer.mesh_surface_get_format_normal_tangent_stride(pf, n) if in_vertex else RenderingServer.mesh_surface_get_format_attribute_stride(pf, n); var qs := RenderingServer.mesh_surface_get_format_normal_tangent_stride(qf, n) if in_vertex else RenderingServer.mesh_surface_get_format_attribute_stride(qf, n)
				var po := RenderingServer.mesh_surface_get_format_offset(pf, n, part); var qo := RenderingServer.mesh_surface_get_format_offset(qf, n, part); var wide := 4 if in_vertex or part == Mesh.ARRAY_COLOR else 8
				var pw: PackedInt32Array = (p["vertex_data"] if in_vertex else p["attribute_data"]).to_int32_array(); var qw: PackedInt32Array = (q["vertex_data"] if in_vertex else q["attribute_data"]).to_int32_array(); var same := true
				for v2 in n:
					for w in wide / 4:
						if pw[(po + v2 * ps) / 4 + w] != qw[(qo + v2 * qs) / 4 + w]: same = false
				if not same: print("other ", part, ": ", f, " ", i); wrong += 1
			less += p["vertex_data"].size() + (p.get("attribute_data", PackedByteArray()) as PackedByteArray).size() - q["vertex_data"].size() - (q.get("attribute_data", PackedByteArray()) as PackedByteArray).size()
		if not changed: untouched += 1
	print("CHECKED %d files, %d wrong, %d as they were, %.1f MB less, gone (kind: surfaces) %s" % [files, wrong, untouched, less / 1e6, gone]); quit()
