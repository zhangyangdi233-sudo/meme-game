extends SceneTree
## wrap.gd -- CTEX OUT ...   an imported picture that was not recoded, byte for byte the same, as an ImageTexture in a packed .res
const Rz := preload("res://rz2.gd")
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(0, a.size(), 2):
		var t := load(a[i]) as Texture2D; var im := t.get_image(); var raw := FileAccess.get_file_as_bytes(a[i]); var d := im.get_data()
		if d.is_empty() or raw.slice(raw.size() - d.size()) != d: print("BAD ", a[i]); continue
		ResourceSaver.save(ImageTexture.create_from_image(im), a[i + 1] + ".tmp.res", ResourceSaver.FLAG_COMPRESS); var plain: PackedByteArray = Rz.unpack(FileAccess.get_file_as_bytes(a[i + 1] + ".tmp.res")); DirAccess.remove_absolute(a[i + 1] + ".tmp.res")
		var p: PackedByteArray = Rz.pack(plain, mini(33554432, maxi(4096, plain.size())))
		if Rz.unpack(p) != plain: print("BAD ", a[i]); continue
		var f := FileAccess.open(a[i + 1], FileAccess.WRITE); f.store_buffer(p); f.close(); print("WRAPPED\t%d\t%d\t%s" % [raw.size(), p.size(), a[i]])
	quit()
