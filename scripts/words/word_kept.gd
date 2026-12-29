extends Control
## What she has taken along, stuck into her notebook beside the frame: a sheet as it is, anything else as a snapshot of it. A thing needs
## nothing for that but its `takes` (`word_thing.gd`); it is pictured once, in a small studio of its own, and a press on it brings it before her
## eyes again. As soon as one of a set is there, the places of the others are waiting for them.

const Holding = preload("res://scripts/words/word_holding.gd")
const Sheet = preload("res://scripts/words/word_sheet.gd")
const Paper = preload("res://scripts/words/word_paper.gd")
const MODEL := "res://assets/special/%s.scn"
## What stands on a floor and has no model of its own for the hand: the floor's, and which way that looks.
const STOOD := "res://assets/floor_two/models/%s.scn"
const LOOKS := Vector3(-1.0, 0.0, 1.0)

## Where on the page something has its place: the middle, how tall it is there, how it is turned.
const PLACES := {
	&"red_post": [Vector2(108.0, 206.0), 182.0, -0.060],
	&"logos": [Vector2(246.0, 176.0), 168.0, 0.050],
	&"enoch": [Vector2(236.0, 350.0), 132.0, -0.035],
	&"monkey_see": [Vector2(1322.0, 118.0), 116.0, -0.045],
	&"monkey_hear": [Vector2(1424.0, 128.0), 116.0, 0.030],
	&"monkey_speak": [Vector2(1526.0, 116.0), 116.0, -0.015],
	&"slip_1": [Vector2(1318.0, 262.0), 96.0, 0.050],
	&"slip_2": [Vector2(1412.0, 270.0), 96.0, -0.035],
	&"slip_3": [Vector2(1506.0, 260.0), 96.0, 0.020],
	&"slip_4": [Vector2(1312.0, 376.0), 96.0, -0.030],
	&"slip_5": [Vector2(1406.0, 382.0), 96.0, 0.045],
	&"slip_6": [Vector2(1500.0, 372.0), 96.0, -0.050],
}
## And whatever comes that has none.
const REST: Array[Vector2] = [Vector2(74.0, 372.0), Vector2(152.0, 380.0), Vector2(74.0, 470.0), Vector2(152.0, 476.0), Vector2(230.0, 474.0)]
const REST_TALL := 86.0
const SETS: Array = [[&"monkey_see", &"monkey_hear", &"monkey_speak"], [&"slip_1", &"slip_2", &"slip_3", &"slip_4", &"slip_5", &"slip_6"]]

## A snapshot is so wide for its height, and has so much white round it.
const PHOTO_WIDE := 0.84
const RIM := 0.05
const FOOT := 0.15
const SHARP := 1.7
## How tall something is in its snapshot (that is a little over one tall), and how bright the flash.
const FILLS := 0.80
const FLASH := 2.6
## The strip of tape in the picture of the page that holds them.
const TAPE := Rect2(706.0, 449.0, 128.0, 60.0)
const BY_LAMP := Color(0.84, 0.81, 0.74)

var _page: Texture2D
var _has: Array[StringName] = []
var _locale := "zh"
## What stood in a room, for things that have no scene of their own: as long as the game runs.
var _seen := {}
## id -> its picture, whether it is a sheet, how wide it is for its height.
static var _pictures := {}
var _waiting: Array[StringName] = []
var _studio: SubViewport
var _pointed := &""


func _init(page: Texture2D = null) -> void:
	name = "Kept"
	_page = page
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _exit_tree() -> void:
	for id: StringName in _seen:
		if is_instance_valid(_seen[id]):
			(_seen[id] as Node3D).free()
	_seen.clear()


## What she holds just now, before it is hers and gone from the room.
func remember(id: StringName, model: Node3D) -> void:
	if model == null or _seen.has(id) or ResourceLoader.exists(MODEL % id):
		return
	_seen[id] = model.duplicate()


func show_all(ids: Array, locale: String) -> void:
	_locale = locale
	_has.assign(ids)
	for id in _has:
		if not _pictures.has(id) and id not in _waiting:
			_waiting.append(id)
	queue_redraw()
	_develop()


## `takes` for looking at it once more (`word_holding.gd`); empty for what is read, or can be shown no more.
func takes(id: StringName) -> Dictionary:
	if ResourceLoader.exists(MODEL % id):
		return {"model": MODEL % id}
	if _seen.has(id):
		return {"made": _seen[id]}
	return {"stood": STOOD % id, "front": LOOKS} if ResourceLoader.exists(STOOD % id) else {}


static func is_read(id: StringName) -> bool:
	return Paper.page_count(str(id)) > 0


func thing_at(point: Vector2) -> StringName:
	for id in _has:
		if _area_of(id).has_point((point - _place_of(id)[0] as Vector2).rotated(-float(_place_of(id)[2]))):
			return id
	return &""


## What the hand is over lifts a little off the page.
func point_at(point: Vector2) -> void:
	var now := thing_at(point) if point.is_finite() else &""
	if now != _pointed:
		_pointed = now
		queue_redraw()


# --- where and how it sticks --------------------------------------------------------------------------------------------------


func _place_of(id: StringName) -> Array:
	if PLACES.has(id):
		return PLACES[id]
	var others := _has.filter(func(one: StringName) -> bool: return not PLACES.has(one))
	return [REST[others.find(id) % REST.size()], REST_TALL, 0.03]


func _area_of(id: StringName) -> Rect2:
	var tall: float = _place_of(id)[1]
	var seen: Array = _pictures.get(id, [null, false, PHOTO_WIDE])
	var wide: float = tall * (float(seen[2]) if seen[1] else PHOTO_WIDE)
	return Rect2(-wide * 0.5, -tall * 0.5, wide, tall)


func _draw() -> void:
	for a_set: Array in SETS:
		if a_set.any(func(id: StringName) -> bool: return id in _has):
			for id: StringName in a_set:
				if id not in _has:
					_draw_awaited(id)
	for id in _has:
		_draw_thing(id)
	draw_set_transform(Vector2.ZERO)


func _draw_thing(id: StringName) -> void:
	var place := _place_of(id)
	var area := _area_of(id)
	var lifted := 1.05 if id == _pointed else 1.0
	draw_set_transform(place[0] as Vector2, place[2], Vector2.ONE * lifted)
	var seen: Array = _pictures.get(id, [null, false, PHOTO_WIDE])
	var picture := seen[0] as Texture2D
	var falls := 1.0 + (lifted - 1.0) * 26.0
	if seen[1] and picture != null:
		for far: float in [2.0, 4.0, 6.5]:
			draw_texture_rect(picture, Rect2(area.position + Vector2(0.7, 1.0) * far * falls, area.size), false, Color(0.0, 0.0, 0.0, 0.13))
		draw_texture_rect(picture, area, false, BY_LAMP)
	else:
		for far: float in [2.0, 4.0, 6.5]:
			draw_rect(Rect2(area.position + Vector2(0.7, 1.0) * far * falls, area.size), Color(0.0, 0.0, 0.0, 0.12))
		draw_rect(area, Color(0.70, 0.67, 0.59))
		var inside := area.grow_individual(-area.size.y * RIM, -area.size.y * RIM, -area.size.y * RIM, -area.size.y * FOOT)
		draw_rect(inside, Color(0.050, 0.044, 0.038))
		if picture != null:
			draw_texture_rect(picture, inside, false, BY_LAMP)
	if area.size.x < 0.3 * area.size.y:
		_draw_tape(Vector2(0.0, area.position.y * 0.36), maxf(46.0, area.size.x * 2.6), 0.07)
	else:
		_draw_tape(Vector2(0.0, area.position.y), minf(58.0, area.size.x * 0.62), -0.05 if place[2] > 0.0 else 0.06)


func _draw_tape(at: Vector2, wide: float, turn: float) -> void:
	if _page == null:
		return
	var tape := Rect2(at - Vector2(wide, wide * 0.42) * 0.5, Vector2(wide, wide * 0.42))
	var ends := PackedVector2Array()
	for corner: Vector2 in [tape.position, Vector2(tape.end.x, tape.position.y), tape.end, Vector2(tape.position.x, tape.end.y)]:
		ends.append(at + (corner - at).rotated(turn))
	var under := PackedVector2Array()
	for corner in ends:
		under.append(corner + Vector2(1.2, 2.0))
	draw_colored_polygon(under, Color(0.0, 0.0, 0.0, 0.16))
	var whole := _page.get_size()
	draw_polygon(ends, PackedColorArray([Color(1.0, 1.0, 1.0, 0.95)]),
			PackedVector2Array([TAPE.position / whole, Vector2(TAPE.end.x, TAPE.position.y) / whole, TAPE.end / whole, Vector2(TAPE.position.x, TAPE.end.y) / whole]), _page)


## The rest of a set: drawn round in pencil, twice, as nobody draws a straight line at one go.
func _draw_awaited(id: StringName) -> void:
	var place := _place_of(id)
	var area := _area_of(id).grow(-3.0)
	draw_set_transform(place[0] as Vector2, place[2])
	var dice := RandomNumberGenerator.new()
	dice.seed = str(id).hash()
	for stroke in 2:
		var line := PackedVector2Array()
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y), area.position]
		for side in 4:
			for step in 7:
				line.append(corners[side].lerp(corners[side + 1], step / 6.0) + Vector2(dice.randf_range(-0.9, 0.9), dice.randf_range(-0.9, 0.9)))
		draw_polyline(line, Color(0.16, 0.15, 0.14, 0.30), 1.1, true)


# --- the studio ---------------------------------------------------------------------------------------------------------------


## One after the other, each in a picture or two of the game's own; without a picture (headless) nothing is to be seen anyway.
func _develop() -> void:
	if _studio != null or _waiting.is_empty() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_studio = SubViewport.new()
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.positional_shadow_atlas_size = 1024
	_studio.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	var world := WorldEnvironment.new()
	world.environment = Holding.air()
	world.environment.ambient_light_energy = 0.42
	_studio.add_child(world)
	var lamp := SpotLight3D.new()
	lamp.name = "Lamp"
	lamp.look_at_from_position(Vector3(-0.55, 0.75, 0.95), Vector3.ZERO)
	lamp.light_color = Color(1.0, 0.96, 0.89)
	lamp.light_energy = 1.0
	lamp.spot_range = 4.0
	lamp.spot_angle = 34.0
	lamp.spot_attenuation = 0.4
	lamp.shadow_enabled = true
	_studio.add_child(lamp)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0.0, 0.0, 2.0)
	camera.near = 0.1
	camera.far = 5.0
	_studio.add_child(camera)
	while not _waiting.is_empty():
		var id: StringName = _waiting.pop_front()
		await _take_picture(id, camera)
		if not is_inside_tree():
			return
	_studio.queue_free()
	_studio = null


func _take_picture(id: StringName, camera: Camera3D) -> void:
	var stand := Node3D.new()
	_studio.add_child(stand)
	var model: Node3D
	if is_read(id):
		var sheet := Sheet.new()
		sheet.lay(str(id))
		model = Node3D.new()
		model.add_child(sheet)
		sheet.rotation.x = PI * 0.5
		stand.add_child(model)
		await sheet.print_it(_locale, [])
		if not is_instance_valid(sheet):
			return
	else:
		var how := takes(id)
		if how.is_empty():
			stand.queue_free()
			return
		model = Holding.model_of(how)
		stand.add_child(model)
	var box := Holding.box_of(model)
	model.position -= box.get_center()
	var flat := box.size.z < 0.22 * maxf(box.size.x, box.size.y)
	var long := flat and box.size.x > 3.0 * box.size.y
	# In front of the lamp everything is about as large. What stands for itself is lit as the flash of a camera does.
	stand.scale = Vector3.ONE * (0.6 / maxf(box.size.x, box.size.y) if flat else FILLS / maxf(box.size.y, box.size.x * 0.7))
	(_studio.get_node("Lamp") as SpotLight3D).light_energy = 1.0 if flat else FLASH
	(_studio.get_child(0) as WorldEnvironment).environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if flat and not long else Environment.REFLECTION_SOURCE_SKY
	var seen := box.size * stand.scale
	if long:
		# What is as long as a pen is taped in upright.
		stand.rotation.z = PI * 0.5
		seen = Vector3(seen.y, seen.x, 0.0)
	elif not flat:
		stand.rotation = Vector3(0.16, -0.42, 0.0)
		seen = Vector3(1.0, (1.0 - RIM - FOOT) / (PHOTO_WIDE - 2.0 * RIM), 0.0)
	var tall: float = float(_place_of(id)[1]) * SHARP
	_studio.size = Vector2i(maxi(8, roundi(tall * seen.x / seen.y)), maxi(8, roundi(tall)))
	camera.size = seen.y
	_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(stand) or not is_inside_tree():
		return
	var picture := _studio.get_texture().get_image()
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	stand.queue_free()
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps()
	_pictures[id] = [ImageTexture.create_from_image(picture), flat, seen.x / seen.y]
	queue_redraw()
