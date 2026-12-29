extends RefCounted
## What the film floors are made of, read from the disk: for the hotel's storeys and for every film the pieces and the pages of light that belong to them.
## `read` does it on whatever thread asks, and makes sure that all of it arrives on the graphics card (`upload_guard.gd`). What was read is held until this
## object goes. (No class_name: whoever wants it preloads it.)

const Guard = preload("res://scripts/world/upload_guard.gd")
const Looks = preload("res://scripts/world/film_floors/film_looks.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const HOME := "res://assets/film_floors/"
const BASE := &"base"
## The pages of light by the name of the uniform that wants them.
const PAGES := {"lm_light": "light", "lm_dir": "direction"}
## Which lamps the places of those pages see (`seen_around()` in the shaders): the different squares, and which lies where.
const SEEN := {"lm_seen": "seen_tiles.res", "lm_seen_where": "seen_where.res"}

## The pieces by name, and the pages of light by map and uniform.
var pieces := {}
var pages := {}
## The maps to read: all of them, unless somebody wants only some.
var wanted := maps()


static func maps() -> Array[StringName]:
	var found: Array[StringName] = [BASE]
	found.append_array(Looks.FILMS)
	return found


static func is_here() -> bool:
	return maps().all(func(map: StringName) -> bool: return DirAccess.dir_exists_absolute(HOME + map + "/models") or not ResourceLoader.list_directory(HOME + map + "/models/").is_empty())


## Everything that takes time and does not need the tree.
func read() -> void:
	for attempt in Guard.ATTEMPTS:
		Guard.begin()
		for map in wanted:
			var book := {}
			for uniform: String in PAGES:
				book[uniform] = _bring(HOME + map + "/real/" + PAGES[uniform])
			for uniform: String in SEEN:
				book[uniform] = Guard.picture(HOME + map + "/real/" + SEEN[uniform])
			pages[map] = book
			for file in ResourceLoader.list_directory(HOME + map + "/models/"):
				pieces[file.get_basename()] = Guard.read(HOME + map + "/models/" + file)
				if Guard.hurry:
					return
		if not Guard.was_too_busy():
			return
		pieces.clear()
		pages.clear()


## Whether this copy of the game has the film: its light was read.
func has(film: StringName) -> bool:
	return pages.has(film) and pages[film]["lm_light"] != null


## None of it will be looked at any more: the steps in which it is given back. The pages of light go from the card, whoever still wears them.
func let_go() -> Array[Callable]:
	var steps: Array[Callable] = []
	for name: String in pieces:
		steps.append(func() -> void: pieces.erase(name))
	for map: StringName in pages:
		for uniform: String in pages[map]:
			steps.append(Guard.empty.bind(pages[map][uniform]))
	pages.clear()
	return steps


## A new piece with its light, drawn on this layer. It lies in the plan's axes.
func piece(name: String, map: StringName, layer: int) -> RealPiece:
	var made := (pieces[name] as PackedScene).instantiate() as RealPiece
	for part in made.parts():
		part.layers = layer
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for material in made.materials():
		for uniform: String in pages[map]:
			material.set_shader_parameter(uniform, pages[map][uniform])
		material.set_shader_parameter("lit", 1.0)
		material.set_shader_parameter("for_eye", Vector3.ZERO)
	return made


static func _bring(kind: String) -> Texture2DArray:
	var one := func(page: int) -> String: return "%s_%d.res" % [kind, page]
	var images: Array[Image] = []
	while ResourceLoader.exists(one.call(images.size())):
		images.append(load(one.call(images.size())))
	if images.is_empty() or images.any(func(image: Image) -> bool: return image == null):
		return null
	var made := Texture2DArray.new()
	made.create_from_images(images)
	Guard.settle(made, images, func(page: int) -> Image: return load(one.call(page)))
	return made
