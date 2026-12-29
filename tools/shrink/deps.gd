extends SceneTree
## deps.gd -- OUT   every resource of the project with what it needs (paths), one line each
func _initialize() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	_walk("res://", out)
	out.close()
	quit()


func _walk(folder: String, out: FileAccess) -> void:
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.ends_with(".import") or file.ends_with(".uid") or not ResourceLoader.exists(path):
			continue
		var needs := PackedStringArray()
		for need in ResourceLoader.get_dependencies(path):
			var parts := need.split("::")
			var named := parts[parts.size() - 1]
			if parts[0].begins_with("uid://"):
				var id := ResourceUID.text_to_id(parts[0])
				if ResourceUID.has_id(id):
					named = ResourceUID.get_id_path(id)
			needs.append(named)
		out.store_line(path + "\t" + "\t".join(needs))
	for inner in DirAccess.get_directories_at(folder):
		if inner.begins_with(".") or inner in ["source_assets", "docs", "tests", "tools", "电梯版"]:
			continue
		_walk(folder.path_join(inner), out)
