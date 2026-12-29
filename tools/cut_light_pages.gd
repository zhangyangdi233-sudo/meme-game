extends SceneTree
## Most of a page of light is empty. This keeps what is not: squares of 128 x 128 texels, each with the four texels beyond its right and its lower edge, side by
## side on sheets of 8 MB at most, and a small picture that says where each of them lies (`on_sheet()` in the shaders). Nothing is reckoned anew: the blocks of
## the compressed pictures are copied as they are. The very first square is the empty one.
##   godot --headless --path . --script res://tools/cut_light_pages.gd -- FROM TO
## FROM has light_N.res and direction_N.res, and looks_N.res if there are any (the bake tools write them). TO gets light_sheet_N.res, direction_sheet_N.res
## and light_where.res, looks_sheet_N.res and looks_where.res. The game reads only those; the pages themselves stay outside of it.

const SQUARE := 128
const ROOM := SQUARE + 4
const SHEET := 8388608
## Four by four texels of nothing (one texel, where a picture is not compressed): no light, and it comes from nowhere.
const NOTHING := {
	Image.FORMAT_BPTC_RGBFU: "03000000000000000000000000000000",
	Image.FORMAT_BPTC_RGBA: "010f0f0f0f0f0f0f0f4f7d7bdbb66ddb",
	Image.FORMAT_RGBE9995: "00000000",
}


## The pages of one kind as they lie on the disk.
class Pages extends RefCounted:
	var name: String
	var bytes: Array[PackedByteArray] = []
	var wide: int
	var high: int
	var format: Image.Format
	var unit: int					# texels a side of what is copied as one
	var nothing: PackedByteArray
	var _nothing_wide: PackedByteArray

	func _init(from: String, kind: String) -> void:
		name = kind
		while ResourceLoader.exists("%s%s_%d.res" % [from, kind, bytes.size()]):
			var page: Image = load("%s%s_%d.res" % [from, kind, bytes.size()])
			wide = page.get_width()
			high = page.get_height()
			format = page.get_format()
			bytes.append(page.get_data())
		if bytes.is_empty():
			return
		nothing = (NOTHING[format] as String).hex_decode()
		unit = 4 if Image.create_empty(4, 4, false, format).is_compressed() else 1
		for i in ROOM / unit:
			_nothing_wide.append_array(nothing)

	## Row `y` (in units) of a square with its rim; beyond the page there is nothing.
	func row(page: int, column: int, line: int, y: int) -> PackedByteArray:
		var many := wide / unit
		var top := line * SQUARE / unit + y
		if page < 0 or top >= high / unit:
			return _nothing_wide
		var left := column * SQUARE / unit
		var there := mini(ROOM / unit, many - left)
		var part := bytes[page].slice((top * many + left) * nothing.size(), (top * many + left + there) * nothing.size())
		for i in ROOM / unit - there:
			part.append_array(nothing)
		return part

	func is_empty(page: int, column: int, line: int) -> bool:
		for y in ROOM / unit:
			if row(page, column, line, y) != _nothing_wide:
				return false
		return true


func _init() -> void:
	var asked := OS.get_cmdline_user_args()
	_cut(asked[0], asked[1], ["light", "direction"], "light_where")
	_cut(asked[0], asked[1], ["looks"], "looks_where")
	quit()


func _cut(from: String, to: String, kinds: Array[String], map: String) -> void:
	var books: Array[Pages] = []
	for kind in kinds:
		books.append(Pages.new(from, kind))
	var first := books[0]
	if first.bytes.is_empty():
		return
	for book in books:
		assert(book.wide == first.wide and book.high == first.high and book.bytes.size() == first.bytes.size() and book.wide == 2 * book.high)
	var kept: Array[Vector3i] = [Vector3i(0, 0, -1)]
	var where := Image.create_empty(first.wide / SQUARE, first.bytes.size() * first.high / SQUARE, false, Image.FORMAT_RGB8)
	for page in first.bytes.size():
		for line in first.high / SQUARE:
			for column in first.wide / SQUARE:
				if books.any(func(book: Pages) -> bool: return not book.is_empty(page, column, line)):
					kept.append(Vector3i(column, line, page))
	var most := 1
	for book in books:
		most = maxi(most, book.nothing.size() * ROOM * ROOM / (book.unit * book.unit))
	var sheets := ceili(kept.size() / float(SHEET / most))
	var shape := _shape(ceili(kept.size() / float(sheets)))
	for number in range(1, kept.size()):
		var at := kept[number]
		var place := number % (shape.x * shape.y)
		where.set_pixel(at.x, at.z * first.high / SQUARE + at.y, Color8(place % shape.x, place / shape.x, number / (shape.x * shape.y)))
	ResourceSaver.save(where, to + map + ".res", ResourceSaver.FLAG_COMPRESS)
	for book in books:
		for sheet in sheets:
			var made := PackedByteArray()
			for line in shape.y:
				for y in ROOM / book.unit:
					for column in shape.x:
						var number := (sheet * shape.y + line) * shape.x + column
						var at := kept[number] if number < kept.size() else kept[0]
						made.append_array(book.row(at.z, at.x, at.y, y))
			var picture := Image.create_from_data(shape.x * ROOM, shape.y * ROOM, false, book.format, made)
			ResourceSaver.save(picture, "%s%s_sheet_%d.res" % [to, book.name, sheet], ResourceSaver.FLAG_COMPRESS)
		print("%s: %d squares of %d, %d sheets of %s x %d texels, %.1f MB instead of %.1f" % [book.name, kept.size(), first.bytes.size() * first.wide * first.high / (SQUARE * SQUARE),
				sheets, shape.x * ROOM, shape.y * ROOM, sheets * shape.x * shape.y * ROOM * ROOM / (book.unit * book.unit) * book.nothing.size() / 1e6,
				first.bytes.size() * first.bytes[0].size() / 1e6 if book == first else book.bytes.size() * book.bytes[0].size() / 1e6])


## Columns and rows of a sheet for so many squares, with the fewest left over.
func _shape(many: int) -> Vector2i:
	var best := Vector2i(many, 1)
	for columns in range(8, 41):
		var rows := ceili(many / float(columns))
		if columns * rows < best.x * best.y or best.y == 1:
			best = Vector2i(columns, rows)
	return best
