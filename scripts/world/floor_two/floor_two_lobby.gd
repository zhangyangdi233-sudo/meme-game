class_name FloorTwoLobby
extends Node3D
## The small lobby between the hotel's long corridor and the maze, with a fire door at either end. Its origin is the middle
## of the first door on the corridor's side, on the floor; x to the right, -z ahead.
##
## Whoever walks at a door pushes it open. The first one falls shut behind them by itself, and only then does the second one
## open: it is the maze's own (`FloorTwoRules.lobby_door`), this only hangs its leaf.

const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Sounds = preload("res://scripts/world/floor_two/floor_two_way_sounds.gd")
const Side = preload("res://scripts/world/floor_two/floor_two_side.gd")

## Its pieces have light of their own, so that it stands before the maze has been read.
const HOME := "res://assets/floor_two_way/"
## The lamps that the lobby's surfaces mirror, and where among them the phone's screen stands (in the plan's axes, z up).
const LAMPS := HOME + "real/lamps.res"
const PHONE_GLOW := Vector3(-0.81, 1.45, 0.96)

const HALF_WIDTH := 0.95
const DEEP := 2.5
## The phone lies on the cabinet here.
const PHONE := Vector3(-0.815, 0.9502, -1.45)
const PHONE_TURN := 0.42
const WALL := 0.15
## Where the leaves hang, and how far they open (radians).
const HINGE_A := Vector3(-0.45, 0.0, -0.15)
const HINGE_B := Vector3(0.45, 0.0, -2.5)
const OPEN := deg_to_rad(88.0)
## The second one swings to the wall, so that it hides nothing of the first corridor from whoever stands in here.
const OPEN_B := deg_to_rad(105.0)
## A body this near the first door and walking at it pushes it; so long it takes until the door stands open, and until it
## has fallen shut (seconds). Past this share a body fits through.
const PUSH_FROM := 0.72
const AT_THE_LEAF := 0.5
const OPENS_IN := 0.95
const SHUTS_IN := 1.7
const FITS := 0.55
## So deep in the lobby the player is out of the leaf's way.
const OUT_OF_THE_WAY := 1.25
## What walls the player's own body meets here: from, to.
const SOLIDS := [
	[Vector3(-1.05, 0.0, -2.5), Vector3(-0.95, 2.4, -0.15)], [Vector3(0.95, 0.0, -2.5), Vector3(1.05, 2.4, -0.15)],
	[Vector3(-1.05, 0.0, -0.15), Vector3(-0.45, 2.4, 0.0)], [Vector3(0.45, 0.0, -0.15), Vector3(1.05, 2.4, 0.0)],
	[Vector3(-1.05, 0.0, -2.5), Vector3(1.05, 2.4, -2.4)], [Vector3(-0.95, 0.0, -1.70), Vector3(-0.70, 0.95, -1.20)],
	[Vector3(-1.05, -0.2, -2.6), Vector3(1.05, 0.0, 0.3)],
]
## The light behind the wired glass comes on in these steps: seconds after the door has shut, and how bright.
const COMES_ON := [[0.0, 0.0], [0.9, 0.55], [0.96, 0.0], [1.3, 0.8], [1.36, 0.1], [1.55, 1.0]]

## How far the two doors stand open, 0 to 1.
var door_a := 0.0
var door_b := 0.0

var _leaf_a := Node3D.new()
var _leaf_b := Node3D.new()
var _doorway := CollisionShape3D.new()
var _falling := 0.0
var _been_open := false
var _sealed := false
var _lit_for := -1.0
var _lights: Callable
var _paused := false
var _sounds: Sounds
var _phone: Node3D


static func is_here() -> bool:
	return ResourceLoader.exists(HOME + "models/lobby.scn")


## The lobby's own axes on the maze's plan: its first door looks along the maze's first corridor.
static func in_maze() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(6.90, 0.0, -2.55))


func build(sounds: Sounds) -> void:
	name = "Lobby"
	_sounds = sounds
	var pieces := Pieces.new()
	pieces.set_home(HOME)
	pieces.own_curve = false															# whoever walks here films it
	for part: String in ["end_wall", "lobby"]:
		_hang(pieces.piece(part), self)
	_leaf_a.position = HINGE_A
	_leaf_b.position = HINGE_B
	_hang(pieces.piece("lobby_a"), _leaf_a)
	for part: String in ["lobby_b", "lobby_pane"]:									# its far face is the maze's, and lit by it
		_hang(pieces.piece(part), _leaf_b)
	add_child(_leaf_a)
	add_child(_leaf_b)
	_phone = Node3D.new()
	_phone.position = PHONE
	_phone.rotation.y = PHONE_TURN
	_hang(pieces.piece("lobby_phone"), _phone)
	add_child(_phone)
	var body := StaticBody3D.new()
	for box: Array in SOLIDS:
		body.add_child(_solid(box[0], box[1]))
	_doorway = _solid(Vector3(-0.45, 0.0, -0.15), Vector3(0.45, 2.05, -0.11))
	body.add_child(_doorway)
	add_child(body)
	_sounds.ring_from(_phone.position + position, true)
	_mirror_the_phone(true)


## One tick of the player's own walk: where they stand and how fast, in this node's axes.
func advance(delta: float, here: Vector3, velocity: Vector3) -> void:
	_sounds.through_the_door(door_a)
	if _sealed or _paused:
		return
	var deep := -here.z
	var before := door_a
	# The leaf stops the body before it gives way, so whoever has begun to push and stands at it still pushes.
	var leans := door_a > 0.0 and deep > -AT_THE_LEAF and velocity.z < 0.15
	var pushes := (velocity.z < -0.1 or leans) and absf(here.x) < 0.8 and deep > -PUSH_FROM and deep < OUT_OF_THE_WAY
	if pushes:
		_falling = 0.0
		door_a = minf(1.0, door_a + delta / OPENS_IN * lerpf(0.55, 1.25, smoothstep(0.0, 0.35, door_a)))
		if before == 0.0:
			_sounds.at_the_door(&"handle", 0)
	elif deep > OUT_OF_THE_WAY or deep < -PUSH_FROM - 0.35:
		# Its springs start slowly and end with a blow.
		_falling = minf(_falling + delta / SHUTS_IN, 1.0)
		door_a = maxf(0.0, door_a - delta / SHUTS_IN * lerpf(0.35, 2.2, _falling * _falling))
		if before > 0.0 and door_a == 0.0:
			_sounds.at_the_door(&"slam", 0)
	_been_open = _been_open or door_a > FITS
	_doorway.set_deferred("disabled", door_a > FITS)
	_leaf_a.rotation.y = OPEN * Side.leaf_swings(door_a)
	if deep > OUT_OF_THE_WAY and door_a == 0.0 and _been_open:
		_sealed = true


## The player is put behind the first door without having come through it.
func shut() -> void:
	door_a = 0.0
	_leaf_a.rotation.y = 0.0
	_doorway.set_deferred("disabled", false)
	_sealed = true


## The player is in here and the door behind them is shut.
func is_sealed() -> bool:
	return _sealed


## Behind the second door's glass the maze's first lamps come on; until then it is dark there. The phone is the maze's own now.
func light_comes_on(floor_two: Floor) -> void:
	_lights = floor_two.light_first_corridor
	_lit_for = 0.0
	_lights.call(0.0)
	_phone.visible = false
	_sounds.ring_from(Vector3.ZERO, false)
	floor_two.rules.phone_taken.connect(_mirror_the_phone.bind(false))


func open_into_maze(ratio: float) -> void:
	if door_b == 0.0 and ratio > 0.0:
		_sounds.at_the_door(&"handle", 1)
	elif door_b > 0.0 and ratio == 0.0:
		_sounds.at_the_door(&"slam", 1)
	door_b = ratio
	_leaf_b.rotation.y = -OPEN_B * Side.leaf_swings(door_b)


func set_paused(paused: bool) -> void:
	_paused = paused


func _process(delta: float) -> void:
	if _lit_for < 0.0 or _paused:
		return
	var before := _lit_for
	_lit_for += delta
	for step: Array in COMES_ON:
		if before < step[0] and _lit_for >= step[0]:
			_lights.call(step[1])
			if float(step[1]) > 0.0:
				_sounds.at_the_door(&"lamp", 1)
	if _lit_for > float(COMES_ON[-1][0]) + 0.1:
		_lit_for = -1.0


## The pieces have the plan's axes: x to the right, y ahead, z up.
## The tiles mirror the phone's screen as long as it lies on the cabinet.
static func _mirror_the_phone(lies_there: bool) -> void:
	var lamps := load(LAMPS) as ImageTexture
	var list := lamps.get_image()
	for row in list.get_height():
		for lamp in range(0, list.get_width(), 3):
			var place := list.get_pixel(lamp, row)
			if Vector3(place.r, place.g, place.b).distance_to(PHONE_GLOW) < 0.05:
				var light := list.get_pixel(lamp + 2, row)
				list.set_pixel(lamp + 2, row, Color(light.r, light.g, light.b, 1.0 if lies_there else 0.0))
	lamps.update(list)


static func _hang(piece: Node3D, on: Node3D) -> void:
	piece.basis = Pieces.PLAN
	on.add_child(piece)


static func _solid(from: Vector3, to: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = to - from
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position = (from + to) * 0.5
	return solid
