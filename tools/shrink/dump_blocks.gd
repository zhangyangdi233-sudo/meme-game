extends SceneTree
## dump_blocks.gd DIR OUT NAME...   the blocks of the pages as the card holds them
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for name in a.slice(2):
		var n := 0; var f := FileAccess.open(a[1] + "/" + name + ".raw", FileAccess.WRITE); var i: Image = null
		while FileAccess.file_exists("%s/%s_%d.res" % [a[0], name, n]): i = ResourceLoader.load("%s/%s_%d.res" % [a[0], name, n], "", ResourceLoader.CACHE_MODE_IGNORE); f.store_buffer(i.get_data()); n += 1
		f.close(); print(name, " ", n, " ", i.get_size(), " format ", i.get_format())
	quit()
