extends SceneTree
## pack_light64.gd -- IN OUT RAW ...   packs pages of light for the card (BC6HU), held 64 times as bright: so the nearly dark places keep their shades. Leaves old and new (divided again) as raw numbers for a comparison
const UNIT := 64.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var i := 0
	while i + 2 < a.size():
		var began := Time.get_ticks_msec(); var was := ResourceLoader.load(a[i], "", ResourceLoader.CACHE_MODE_IGNORE) as Image; var plain: Image = was.duplicate(); plain.convert(Image.FORMAT_RGBF)
		var n := plain.get_data().to_float32_array(); var most := 0.0
		for k in n.size():
			n[k] *= UNIT
			most = maxf(most, n[k])
		if most > 60000.0:
			print("TOO BRIGHT ", a[i]); quit(1); return
		var now := Image.create_from_data(was.get_width(), was.get_height(), false, Image.FORMAT_RGBF, n.to_byte_array()); now.convert(Image.FORMAT_RGBH)
		if now.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC) != OK or now.get_format() != Image.FORMAT_BPTC_RGBFU:
			print("FAILED ", a[i], now.get_format()); quit(1); return
		ResourceSaver.save(now, a[i + 1], ResourceSaver.FLAG_COMPRESS)
		var back: Image = now.duplicate(); back.decompress(); back.convert(Image.FORMAT_RGBF); var b := back.get_data().to_float32_array()
		for k in b.size(): b[k] /= UNIT
		var out := FileAccess.open(a[i + 2] + ".was", FileAccess.WRITE); out.store_buffer(plain.get_data()); out.close(); out = FileAccess.open(a[i + 2] + ".now", FileAccess.WRITE); out.store_buffer(b.to_byte_array()); out.close()
		print("PACKED %s %dx%d brightest %.3f in %.1f s" % [a[i], was.get_width(), was.get_height(), most / UNIT, (Time.get_ticks_msec() - began) / 1000.0]); i += 3
	quit()
