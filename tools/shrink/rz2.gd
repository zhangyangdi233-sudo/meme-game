extends SceneTree
## rz2.gd -- BLOCK LIST   packs compressed resources again in large pieces instead of 4 KB ones, without losing a byte: what comes out again is compared with what went in, and only then the file is exchanged
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var block := int(a[0]); var was := 0; var now := 0; var many := 0
	for f: String in FileAccess.get_file_as_string(a[1]).split("\n", false):
		var b := FileAccess.get_file_as_bytes(f); var raw := unpack(b)
		if raw.is_empty():
			print("SKIP ", f); continue
		var p := pack(raw, mini(block, maxi(4096, raw.size())))
		if unpack(p) != raw:
			print("BAD ", f); continue
		was += b.size(); now += mini(p.size(), b.size())
		if p.size() < b.size():
			var o := FileAccess.open(f + ".tmp", FileAccess.WRITE); o.store_buffer(p); o.close(); DirAccess.rename_absolute(f + ".tmp", f); many += 1
		print("%10d %10d %10d %s" % [raw.size(), b.size(), p.size(), f])
	print("SUM was %.1f MB now %.1f MB, %d files written" % [was / 1e6, now / 1e6, many]); quit()


static func unpack(b: PackedByteArray) -> PackedByteArray:
	if b.slice(0, 4).get_string_from_ascii() != "RSCC" or b.decode_u32(4) != FileAccess.COMPRESSION_ZSTD: return PackedByteArray()
	var bs := b.decode_u32(8); var total := b.decode_u32(12); var n := total / bs + 1; var at := 16 + n * 4; var parts: Array[PackedByteArray] = []; var raw := PackedByteArray()
	for i in n:
		var c := b.decode_u32(16 + i * 4); var size := bs if i < n - 1 else total % bs
		if size > 0: raw.append_array(b.slice(at, at + c).decompress(size, FileAccess.COMPRESSION_ZSTD))
		at += c
	return raw if raw.size() == total else PackedByteArray()


static func pack(raw: PackedByteArray, bs: int) -> PackedByteArray:
	var n := raw.size() / bs + 1; var head := PackedByteArray("RSCC".to_ascii_buffer()); head.resize(16 + n * 4); var body := PackedByteArray()
	head.encode_u32(4, FileAccess.COMPRESSION_ZSTD); head.encode_u32(8, bs); head.encode_u32(12, raw.size())
	for i in n:
		var c := raw.slice(i * bs, mini((i + 1) * bs, raw.size())).compress(FileAccess.COMPRESSION_ZSTD); head.encode_u32(16 + i * 4, c.size()); body.append_array(c)
	head.append_array(body); head.append_array("RSCC".to_ascii_buffer()); return head
