extends RefCounted
## What the realistic pieces of floor two share: the pages of light that was reckoned in Blender. They are the largest thing of
## the whole floor, so they are kept once, page by page, and lent to every material (`lend`). Whatever stands before the maze has
## been read has a small book of its own, in a folder of its own (`home`).
## `read` brings the whole floor in from the disk, pages and pieces, on whatever thread asks for it, and makes sure that all of
## it arrives on the graphics card (`upload_guard.gd` says why that needs watching). What was read is held until this object goes.
## (No class_name: whoever wants it preloads it.)

const Guard = preload("res://scripts/world/upload_guard.gd")
const OneFile = preload("res://scripts/world/one_file.gd")
const Stock = preload("res://scripts/world/hotel_stock.gd")

const HOME := "res://assets/floor_two/real/"
const MODELS := "res://assets/floor_two/models/"
## What is kept of the pages (`tools/cut_light_pages.gd`), by the name of the uniform that wants it.
const PAGES := {"lm_light": "light_sheet", "lm_dir": "direction_sheet", "lm_looks": "looks_sheet"}
## Where on those sheets a place of a page lies, and which lamps it sees (`seen_around()` in the shaders): the different squares, and which lies where.
const SEEN := {"lm_where": "light_where.res", "lm_looks_where": "looks_where.res", "lm_seen": "seen_tiles.res", "lm_seen_where": "seen_where.res"}
## A row of those squares in texels, and how many rows go on one sheet at most (8 MB).
const SEEN_ROW := 9
const SHEET_ROWS := 113
## What there is to know of the looks' pages (`tools/build_floor_two_looks.gd`).
const LOOKS := "looks.res"
## The rain and the town behind the panes are the same as behind the hotel's own window; only these shaders look out.
const WINDOWS := "res://assets/floor_two_hotel"
const LOOKS_OUT: PackedStringArray = ["window", "pane", "mist"]

## The books that have been read, by their folder.
static var _books := {}
static var _door := Mutex.new()

var _held: Array[Resource] = []


## A floor that nobody waits for any more is still being read: it goes once that is over.
class Farewell extends Node:
	var _light: RefCounted
	var _reading: OneFile
	var _finish: Callable

	func _init(light: RefCounted, reading: OneFile, finish: Callable) -> void:
		_light = light
		_reading = reading
		_finish = finish

	func _process(_delta: float) -> void:
		if _reading.is_over():
			queue_free()

	func _exit_tree() -> void:
		_finish.call(_reading)


## Everything that takes time and does not need the tree: the pages of light in one folder, the models in another.
func read(home := HOME, models := MODELS) -> void:
	for attempt in Guard.ATTEMPTS:
		Guard.begin()
		pages(home)
		for file in ResourceLoader.list_directory(models):
			_held.append(Guard.read(models + file))
			if Guard.hurry:
				return
		if not Guard.was_too_busy():
			return
		_held.clear()
		forget()


## The pages of light by their uniform's name; read at the first call.
static func pages(home := HOME) -> Dictionary:
	_door.lock()
	if not _books.has(home):
		var book := {}
		for uniform: String in PAGES:
			book[uniform] = _bring(home + PAGES[uniform])
		for uniform: String in SEEN:
			book[uniform] = _sheets(home + SEEN[uniform]) if uniform == "lm_seen" else Guard.picture(home + SEEN[uniform])
		if home == HOME:
			book.merge(Stock.window(WINDOWS))
		_books[home] = book
	var here: Dictionary = _books[home]
	_door.unlock()
	return here


static func lend(material: ShaderMaterial, home := HOME) -> void:
	var here := pages(home)
	var file := material.shader.resource_path.get_file()
	var looks_out := Array(LOOKS_OUT).any(func(word: String) -> bool: return file.contains(word))
	for uniform: String in here:
		if looks_out or not uniform.begins_with("win_"):
			material.set_shader_parameter(uniform, here[uniform])
	material.set_shader_parameter("looks_baked", 1.0 if here["lm_looks"] != null else 0.0)


## Which of the pages were lit for the other looks too, the materials' colours in them, and what shines there besides the lamps:
## `pages`, `dyes` and `shines` are its metas. Null where nothing of that was made.
static func of_looks(home := HOME) -> Resource:
	return load(home + LOOKS) if ResourceLoader.exists(home + LOOKS) else null


## Gives the memory back; whoever still wears the materials keeps their pages.
static func forget() -> void:
	_door.lock()
	_books = {}
	_door.unlock()


## Nobody will look at the floor of that folder any more: the steps in which its own pages go from the card, whoever still wears them. A new floor reads
## new ones.
static func let_go(home := HOME) -> Array[Callable]:
	_door.lock()
	var book: Dictionary = _books.get(home, {})
	_books.erase(home)
	_door.unlock()
	var steps: Array[Callable] = []
	for uniform: String in book:
		if PAGES.has(uniform) or SEEN.has(uniform):
			steps.append(Guard.empty.bind(book[uniform]))
	return steps


## Waits for a floor that is being read; the game stands still meanwhile.
static func finish(reading: OneFile) -> void:
	Guard.hurry = true
	reading.wait()
	Guard.hurry = false


static func see_off(light: RefCounted, reading: OneFile, tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(Farewell.new(light, reading, finish))


## The squares, cut into sheets. The engine keeps a buffer as large as the largest picture it ever took to the card in one go, so none may be large.
static func _sheets(path: String) -> Texture2DArray:
	var tall: Image = load(path) if ResourceLoader.exists(path) else null
	if tall == null:
		return null
	var rows := ceili(tall.get_height() / float(SEEN_ROW))
	var high := ceili(rows / ceilf(rows / float(SHEET_ROWS))) * SEEN_ROW
	var images: Array[Image] = []
	for from in range(0, tall.get_height(), high):
		images.append(tall.get_region(Rect2i(0, from, tall.get_width(), high)))
	return _made_of(images, func(sheet: int) -> Image: return images[sheet], path)


static func _bring(kind: String) -> Texture2DArray:
	var one := func(page: int) -> String: return "%s_%d.res" % [kind, page]
	var images: Array[Image] = []
	while ResourceLoader.exists(one.call(images.size())):
		images.append(load(one.call(images.size())))
	if images.is_empty() or null in images:
		return null
	return _made_of(images, func(page: int) -> Image: return load(one.call(page)), kind)


## The pictures as one array that has arrived on the card; `once_more` brings one of them anew.
static func _made_of(images: Array[Image], once_more: Callable, what: String) -> Texture2DArray:
	var made := Texture2DArray.new()
	made.create_from_images(images)
	var again := Guard.settle(made, images, once_more)
	if again > 0:
		print("The graphics card was busy: %d pages of %s sent again." % [again, what])
	return made
