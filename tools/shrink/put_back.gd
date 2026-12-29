extends SceneTree
## put_back.gd -- LIST   puts recoded pictures back: TARGET OLD NEW WIDTH HEIGHT MIPMAPS FORMAT OUT per line. A .res keeps everything but the bytes of its picture; an imported .ctex becomes an ImageTexture in a
## compressed .res. Both are packed in large pieces, once as they were and once recoded; the recoded one is taken only where that saves 7 % or more.
const Rz := preload("res://rz2.gd")
const BLOCK := 33554432


func _initialize() -> void:
	for line: String in FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).split("\n", false):
		var a := line.split("\t"); var old := FileAccess.get_file_as_bytes(a[1]); var new := FileAccess.get_file_as_bytes(a[2])
		if old.size() != new.size() or old.is_empty():
			print("BAD ", a[0]); continue
		var plain := PackedByteArray(); var at := -1
		if a[0].ends_with(".ctex"):
			var made := ImageTexture.create_from_image(Image.create_from_data(int(a[3]), int(a[4]), int(a[5]) > 0, int(a[6]) as Image.Format, old)); var there := a[7] + ".tmp.res"
			ResourceSaver.save(made, there, ResourceSaver.FLAG_COMPRESS); plain = Rz.unpack(FileAccess.get_file_as_bytes(there)); DirAccess.remove_absolute(there)
		else:
			plain = Rz.unpack(FileAccess.get_file_as_bytes(a[0]))
		for o in mini(65536, plain.size() - old.size() + 1):
			if plain[o] == old[0] and plain[o + 1] == old[1] and plain[o + 2] == old[2] and plain.slice(o, o + 256) == old.slice(0, 256) and plain.slice(o, o + old.size()) == old:
				at = o; break
		if at < 0:
			print("NOT FOUND ", a[0]); continue
		var recoded := plain.slice(0, at); recoded.append_array(new); recoded.append_array(plain.slice(at + old.size()))
		var p0 := Rz.pack(plain, mini(BLOCK, maxi(4096, plain.size()))); var p1 := Rz.pack(recoded, mini(BLOCK, maxi(4096, recoded.size()))); var take := p1.size() < p0.size() * 0.93
		if Rz.unpack(p1 if take else p0) != (recoded if take else plain):
			print("BAD ", a[0]); continue
		DirAccess.make_dir_recursive_absolute(a[7].get_base_dir()); var f := FileAccess.open(a[7], FileAccess.WRITE); f.store_buffer(p1 if take else p0); f.close()
		print("OK\t%d\t%d\t%d\t%s\t%s" % [old.size(), p0.size(), p1.size(), "recoded" if take else "as it was", a[0]])
	print("PUT BACK DONE"); quit()
