class_name HotelFloor
extends Node3D
## The hotel's floor two: hall round the well, the corridors, the open room with the rainy window, and the other storeys above and below.
## Everything one sees was built and lit in Blender (tools/hotel): each surface carries its baked light, so nothing here costs a shadow.
## What stays alive is added on top: highlights of the lamps, reflections, the rain on the window, the thick pile of the carpet near the feet.
##
## The level's axes: x right, y up, -z ahead; the origin lies on the floor in the middle of the hall's near wall, where the elevator opens.
## load_level() may run on a thread; place() then puts it into the tree.
##
## The other storeys can be turned about the well and put out one by one, ours put out: storeys(), set_storey(). Each was cut out of the building between its
## ceiling and the slab above it, and both ends closed with concrete, so nothing shows between them at any angle (source_assets: tools/slabs.py).

signal ready_to_walk

const Stock = preload("res://scripts/world/hotel_stock.gd")
const Guard = preload("res://scripts/world/upload_guard.gd")

const HOME := "res://assets/floor_two_hotel"
const HIGHLIGHT_STOREYS := 1					## lamps this far above and below are mirrored in anything near them
const WELL_STOREYS := 7							## and up to here those beside the well in the tiles across it (hotel_hall_tile.gdshader)
const WELL_SHOWS := 3							## a lamp further above than this hides behind its own parapet
const STOREY := 3.0
const AXIS := Vector3(0.0, 0.0, -6.05)			## the middle of the well: the storeys turn about it
const LOOK_AGAIN := 0.5							## seconds all has to be still before the hall's mirrors take a new picture of the well
## Of what the other storeys shed on ours: how much comes from which.
const SHED := {1: 0.43, 2: 0.24, 3: 0.08, -1: 0.18, -2: 0.05, -3: 0.02}
const PROBE_FADE := 0.3
## From inside the elevator no more storeys than this can be seen above and below: the hall's ceiling and the parapet hide the others.
const SEEN_FROM_THE_CAR := 2
## The middle of the capture and the size along x, y and z: boxes in which reflections are true, by room.
## (Each takes a place in the engine's store of such pictures; project.godot keeps 24 of them, not the usual 64.)
const ROOMS := {
	"hall": [
		[Vector3(-5.6, 1.25, -5.1), Vector3(5.0, 2.9, 10.3)], [Vector3(5.6, 1.25, -5.1), Vector3(5.0, 2.9, 10.3)],
		[Vector3(0.0, 1.25, -1.8), Vector3(8.0, 2.9, 3.7)], [Vector3(0.0, 1.25, -9.3), Vector3(8.0, 2.9, 1.95)],
		[Vector3(0.0, 1.25, -6.05), Vector3(6.4, 9.0, 4.6)]],
	"right": [
		[Vector3(10.6, 1.15, -2.55), Vector3(5.0, 2.5, 1.6)], [Vector3(15.4, 1.15, -2.55), Vector3(5.0, 2.5, 1.6)],
		[Vector3(20.3, 1.15, -2.55), Vector3(5.2, 2.5, 1.6)]],
	"room": [[Vector3(12.2, 1.15, 0.75), Vector3(4.4, 2.5, 4.4)]],
	"far": [
		[Vector3(0.0, 1.15, -12.8), Vector3(1.6, 2.5, 5.2)], [Vector3(0.0, 1.15, -18.0), Vector3(1.6, 2.5, 5.4)],
		[Vector3(0.0, 1.15, -23.4), Vector3(1.6, 2.5, 5.6)], [Vector3(0.0, 1.15, -29.0), Vector3(1.6, 2.5, 5.8)],
		[Vector3(0.0, 1.15, -34.8), Vector3(1.6, 2.5, 6.0)]],
	"left": [
		[Vector3(-10.6, 1.15, -7.65), Vector3(5.0, 2.5, 1.6)], [Vector3(-15.4, 1.15, -7.65), Vector3(5.0, 2.5, 1.6)],
		[Vector3(-19.9, 1.15, -7.65), Vector3(4.4, 2.5, 1.6)]],
}
## The level's pieces that do not belong to the hall.
const PIECE_ROOMS := {"corridor": "right", "branch_right": "right", "plates_right": "right", "room": "room", "branch_far": "far", "plates_far": "far",
		"branch_left": "left", "plates_left": "left"}


## A piece with its baked light: whose lamps shed it and where it lies on the pages; where what is left of it without them, if anything is; and, if they are
## ours, where what the lamps of the other storeys shed on it.
class Baked:
	var part: MeshInstance3D
	var by: int
	var at: Vector4
	var rest: Vector4
	var lack: Vector4
	var knows_the_dark: bool

	func _init(piece: MeshInstance3D) -> void:
		part = piece
		by = piece.get_meta("lit_by", piece.get_meta("storey"))
		at = piece.get_meta("light_at")
		knows_the_dark = piece.has_meta("rest_at")
		rest = piece.get_meta("rest_at", Vector4.ZERO)
		lack = piece.get_meta("lack_at", Vector4.ZERO)

	## `own`: how bright the lamps burn that light it; `ours`: those of our storey. Next to us what is left is what ours shed on it, on ours what the exit signs do.
	func shine(own: float, ours: float) -> void:
		at.w = own
		part.set_instance_shader_parameter("lm_shift", at)
		if knows_the_dark:
			rest.w = 1.0 - own if by == 0 else ours - own
			part.set_instance_shader_parameter("lm_rest", rest)

	func miss(share: float) -> void:
		lack.w = share
		part.set_instance_shader_parameter("lm_lack", lack)


## One storey: what turns with it, and what its lamps light.
class Storey:
	var turn := 0.0
	var light := 1.0
	var turning: Array[Node3D] = []					## its pieces and lamps,
	var stood: Array[Transform3D] = []				## and how each was built
	var lit: Array[Baked] = []
	var rings: Array[MeshInstance3D] = []			## closed ends that face another storey: its own, and those of its neighbours that face it
	var discs: MultiMeshInstance3D
	var lamps: Array[SpotLight3D] = []				## they only make highlights
	var strength: Array[float] = []

	func take(node: Node3D) -> void:
		turning.append(node)
		stood.append(node.transform)


var level: Node3D
var shape: ConcavePolygonShape3D
## How far above and below are the storeys that are not drawn yet, the nearest last.
var _left_out: Array[int] = []
## The pages of light and the pictures of the window, as `Stock.of` gives them.
var stock := {}
var _storeys := {}								# Storey by number: ours is 0
var _by_our_light: Array[Baked] = []			# what other storeys still get from our hall when their own lamps are out
var _mirrors: Array[ReflectionProbe] = []
var _well_mirrors: Array[ReflectionProbe] = []	# those that see into the well
var _tiles: Array[ShaderMaterial] = []
var _tiles_know := true
var _still := 0.0


## Everything that takes time and does not need the tree.
func load_level() -> void:
	var scene: PackedScene
	for attempt in Guard.ATTEMPTS:
		Guard.begin()
		stock = Stock.of(HOME)
		scene = Guard.read(HOME + "/level.scn") as PackedScene
		if not Guard.was_too_busy() or attempt == Guard.ATTEMPTS - 1:
			break
		scene = null
		stock = {}
		Stock.forget(HOME)
	if scene == null:															# nothing can be read any more while the program is being closed
		return
	level = scene.instantiate()
	if ResourceLoader.exists(HOME + "/collision.res"):
		shape = load(HOME + "/collision.res")


func place() -> void:
	set_process(false)
	add_child(level)
	Stock.lend(HOME, level, stock)
	_know_the_storeys()
	_add_lamps()
	Stock.darken_the_void()
	for part: MeshInstance3D in level.get_children():
		part.layers = Stock.layer(PIECE_ROOMS.get(part.get_meta("piece"), "hall"))
	for room: String in ROOMS:
		for box: Array in ROOMS[room]:
			var mirror := Stock.mirror(box[0], box[1], PROBE_FADE, 0.25 if box[1].y < 5.0 else 0.0, room)
			add_child(mirror)
			_mirrors.append(mirror)
			if room == "hall":
				_well_mirrors.append(mirror)
	_add_ground()
	ready_to_walk.emit()


## Which storeys there are, from the lowest up; ours is 0. Known once the hotel stands (`place`).
func storeys() -> Array:
	var known := _storeys.keys()
	known.sort()
	return known


## Turns storey `k` about the middle of the well by `turn` radians, counter-clockwise seen from above, and sets how bright its lamps are: 1 as built, 0 out.
## Ours never turns. Whatever else gives light shines on: the exit signs, the lamp of the fire box, the window. The storeys next to our hall keep what falls on
## them from it, and our hall loses what fell on it from them: `light` is that of the lamps alone, so nothing has to be left over for that.
## Makes nothing new, so it may be called for many storeys in every frame.
func set_storey(k: int, turn: float, light: float) -> void:
	var storey: Storey = _storeys.get(k)
	if storey == null:
		return
	var turns := k != 0 and turn != storey.turn
	if not turns and light == storey.light:
		return
	if turns:
		storey.turn = turn
		var about := Transform3D(Basis(Vector3.UP, turn), AXIS) * Transform3D(Basis.IDENTITY, -AXIS)
		for index in storey.turning.size():
			storey.turning[index].transform = about * storey.stood[index]
		for ring in storey.rings:
			_open(ring)
	if light != storey.light:
		storey.light = light
		var ours: float = _storeys[0].light
		for piece in storey.lit:
			piece.shine(light, ours)
		if storey.discs != null:
			storey.discs.set_instance_shader_parameter("light", light)
		for index in storey.lamps.size():
			storey.lamps[index].light_energy = storey.strength[index] * light
			storey.lamps[index].visible = light > 0.0
		if k == 0:
			for piece in _by_our_light:
				piece.shine(_storeys[piece.by].light, light)
			for mirror in _mirrors:											# they were taken with the lamps burning
				mirror.intensity = light
		if k == 0 or SHED.has(k):
			_dim_ours()
	_still = 0.0
	set_process(true)
	if _tiles_know:
		_tiles_know = false
		_tell_the_tiles.call_deferred()


## Once all is still, and our hall is lit, its mirrors look into the well again. A probe that takes one picture only takes another when it was moved. The engine
## does one in a frame, which takes some 15 ms more.
func _process(delta: float) -> void:
	_still += delta
	if _still < LOOK_AGAIN or _storeys[0].light < 1.0:
		return
	set_process(false)
	for mirror in _well_mirrors:
		mirror.position.y += 0.001 if mirror.position.y < 1.2505 else -0.001


## What the other storeys shed on ours goes with their lamps.
func _dim_ours() -> void:
	var gone := 0.0
	for k: int in SHED:
		gone += SHED[k] * (1.0 - _storeys[k].light)
	for piece in _storeys[0].lit:
		piece.miss(gone * _storeys[0].light)


func _know_the_storeys() -> void:
	for part: MeshInstance3D in level.get_children():
		var number: int = part.get_meta("storey")
		if not _storeys.has(number):
			_storeys[number] = Storey.new()
		_storeys[number].take(part)
	for part: MeshInstance3D in level.get_children():
		var piece := Baked.new(part)
		piece.shine(1.0, 1.0)
		_storeys[piece.by].lit.append(piece)
		if piece.by != 0 and piece.knows_the_dark:
			_by_our_light.append(piece)
		if part.has_meta("over"):
			_storeys[part.get_meta("storey")].rings.append(part)
			_storeys[part.get_meta("over")].rings.append(part)
			_open(part)


## A closed end shows as soon as its storey stands otherwise than the one it lies on, or under.
func _open(ring: MeshInstance3D) -> void:
	var apart: float = _storeys[ring.get_meta("storey")].turn - _storeys[ring.get_meta("over")].turn
	ring.visible = absf(apart) > 0.0001
	ring.set_instance_shader_parameter("turned", apart)


func _tell_the_tiles() -> void:
	_tiles_know = true
	var turns := PackedVector4Array()
	for number in WELL_STOREYS + 1:
		var storey: Storey = _storeys.get(number)
		turns.append(Vector4(cos(storey.turn), sin(storey.turn), storey.light, 0.0) if storey != null else Vector4(1.0, 0.0, 1.0, 0.0))
	for tiles in _tiles:
		tiles.set_shader_parameter("well_turns", turns)


func _exit_tree() -> void:
	Stock.darken_the_void(false)


func _notification(what: int) -> void:
	# A level that was read and never stood anywhere.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(level) and level.get_parent() == null:
		level.free()


## Draws no more storeys than can be seen from inside the elevator. The others would be drawn behind the car's own floor and ceiling all the same, and
## twice while the picture of its security camera clears up into the player's own.
func leave_out_far_storeys() -> void:
	for part: MeshInstance3D in level.get_children():
		var away := absi(int(part.get_meta("storey")))
		if away > SEEN_FROM_THE_CAR:
			part.visible = false
			if not _left_out.has(away):
				_left_out.append(away)
	_left_out.sort()
	_left_out.reverse()


## Draws the nearest of them again, one above and one below. Called once a frame: all of them at once take longer than a frame has.
func draw_next_storeys() -> void:
	if _left_out.is_empty():
		return
	var away: int = _left_out.pop_back()
	for part: MeshInstance3D in level.get_children():
		if absi(int(part.get_meta("storey"))) == away:
			part.visible = true
			if part.has_meta("over"):
				_open(part)


## Every lit lamp gets its bright disc, and the ones whose reflection can be seen from here a light that only makes highlights.
func _add_lamps() -> void:
	var lamps: Array = level.get_meta("lamps", []).filter(func(lamp: Dictionary) -> bool: return lamp["piece"].begins_with("lamp_"))
	for number: int in _storeys:
		var storey: Storey = _storeys[number]
		var its := lamps.filter(func(lamp: Dictionary) -> bool: return lamp["storey"] == number)
		storey.discs = Stock.discs(its)
		add_child(storey.discs)
		storey.take(storey.discs)
		if absi(number) <= HIGHLIGHT_STOREYS:
			for light in Stock.highlights(its):
				add_child(light)
				storey.take(light)
				storey.lamps.append(light)
				storey.strength.append(light.light_energy)
	_hang_lamps_in_the_glaze(lamps)


## Tells the tiles of the storeys above which lamps they mirror.
func _hang_lamps_in_the_glaze(lamps: Array) -> void:
	var rows := lamps.filter(func(lamp: Dictionary) -> bool:
		var at: Vector3 = lamp["at"]
		var beside_well := absf(at.x) < 8.0 and (absf(at.z + 3.04) < 0.1 or absf(at.z + 9.54) < 0.1)
		return lamp["seen"] and lamp["spread"] > 170.0 and beside_well and lamp["storey"] > HIGHLIGHT_STOREYS and lamp["storey"] <= WELL_STOREYS)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["storey"] < b["storey"])
	var places := PackedVector4Array()
	for lamp: Dictionary in rows:
		places.append(Vector4(lamp["at"].x, -lamp["at"].z, lamp["at"].y, lamp["watts"] / PI))
	places.resize(64)
	var tint: Color = rows[0]["colour"]
	for part: MeshInstance3D in level.get_children():
		var storey: int = part.get_meta("storey")
		var mirrored := range(rows.size()).filter(func(index: int) -> bool: return rows[index]["storey"] >= storey and rows[index]["storey"] <= storey + WELL_SHOWS)
		if storey < 1 or mirrored.is_empty():
			continue
		for index in part.mesh.get_surface_count():
			var tiles := part.mesh.surface_get_material(index) as ShaderMaterial
			if tiles != null and tiles.shader.resource_path.ends_with("hotel_hall_tile.gdshader"):
				tiles.set_shader_parameter("well_lamps", places)
				tiles.set_shader_parameter("well_tint", Vector3(tint.r, tint.g, tint.b))		# a Color would be taken for sRGB
				if tiles not in _tiles:
					_tiles.append(tiles)
				part.set_instance_shader_parameter("well_share", Vector3(STOREY * storey, mirrored[0], mirrored.size()))
	_tell_the_tiles()


func _add_ground() -> void:
	if shape == null:
		return
	var body := StaticBody3D.new()
	body.name = "Walls"
	var solid := CollisionShape3D.new()
	solid.shape = shape
	body.add_child(solid)
	add_child(body)
