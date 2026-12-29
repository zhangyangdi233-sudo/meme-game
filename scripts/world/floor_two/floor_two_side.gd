class_name FloorTwoSide
extends Node3D
## All of floor two as it stands, in all of its looks at once (`FloorTwoLooks`). Whatever is wrong in some of them stands there twice, as it is and
## as it should be, in the same place, each in its own looks (`Piece.be_seen`); how a look is lit is the materials' business. The portals between them
## have an edge to be seen by. `show_floor` dresses all of it for this moment from what the rules say; it decides nothing itself.
## Its children lie in the plan's axes (x to the right, y ahead, z up), so every place in here is the plan's.

## Takes a monkey's shadow off the walls of its corner once it is gone, and by how much the light is raised for that.
const BARE := preload("res://shaders/floor_two_bare_corner.gdshader")
const BARE_LIGHT := "res://assets/floor_two/bare_corners.res"
## The part of those walls that is known: a square from the corner and from the pedestal's top (metres).
const BARE_WIDE := 0.64
const PEDESTAL_TOP := 0.66
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Piece = preload("res://scripts/world/floor_two/floor_two_piece.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Car = preload("res://scripts/world/elevator_car.gd")
const Well = preload("res://scripts/world/floor_two/floor_two_well.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Portal = preload("res://scripts/world/floor_two/floor_two_portal.gd")
const Lobby = preload("res://scripts/world/floor_two/floor_two_lobby.gd")
const Doubles = preload("res://scripts/world/floor_two/floor_two_doubles.gd")
const EDGE := preload("res://shaders/floor_two_portal_edge.gdshader")
const SHINES := preload("res://shaders/floor_two_look_light.gdshader")
const VOID := preload("res://shaders/floor_two_void.gdshader")

## The height a twisted corridor's rings are turned about.
const AXIS_HEIGHT := Plan.CEILING * 0.5
## A ring's end is closed by a flange, a hair before it; turned rings are darker than straight ones.
const FLANGE_GAP := 0.012
const RING_GAP := 0.006
const RING_DIM := 0.34
const PILE := "hotel_mobile_pile.gdshader"
## The wrung corridor right behind the lobby, and what of the maze is lit with it.
const FIRST_TWIST := "crooked"
## The leaf of the door by which one comes up from the vanished road through a film (`FloorTwoPassage`), if it has been
## modelled: the film's own doorway shows in its place while somebody comes through.
const ROAD_LEAF := "road_leaf"
## Until then one comes out of the wall there: the maze's mesh it belongs to, and where in the plan it stands.
const ROAD_END := ["n1_3", Rect2(4.2, 17.0, 1.8, 0.061)]
## The film ends a little way behind that, where the door will be: whose eye is there still has the wall before them.
const ROAD_THICK := Rect2(4.2, 16.6, 1.8, 0.5)
## The walls that give way to a film and are built into the maze: the mesh each is in, and where it stands (`RealPiece.set_apart`).
const GIVES_WAY := {"doors": ["n-2_4", Rect2(-11.04, 22.08, 1.68, 0.12)], "sunk": ["n1_7", Rect2(4.26, 38.99, 1.68, 0.12)]}
const FIRST_CELLS := ["n2,0"]
## The two walls where the road ran (one piece): each closes the side of a crossing, and stands like that elsewhere too
## (`Plan.side_way`). What part of the plan each lies in, and it seen by whoever stands before it: x to their right,
## y to the wall. The one at the crossing one comes from has the storey's number on it.
const ROAD_WALLS := "road_walls"
const NUMBERED_WALL := [Rect2(14.0, 16.0, 1.0, 4.0), Vector3(14.5, 17.85, 0.0), PI / 2.0]
const PLAIN_WALL := [Rect2(5.4, 16.0, 1.0, 4.0), Vector3(5.9, 17.85, 0.0), -PI / 2.0]
## The walls that stand in the corridors have two faces, so far apart.
const WALL_FACES := 0.03
## A hotel room's doors: how far the hinge is from the middle, how far they open, how dark they are.
const HINGE := 0.495
const DOOR_OPEN := -96.0
## The leaves were lit before the first room. In the white look it is far brighter there than beyond a room: seen from there, and as soon as it opens,
## the far door is so much darker.
const WHITE := Looks.SUB
const BEYOND := 0.3
## How much less light than on its other side there is on the room's side of a leaf, in each look: whoever comes out sees the near door leave that behind
## within so many seconds.
const ROOM_SIDE: Array[float] = [0.9, 0.6, 0.43, 0.01, 1.0, 0.01]
const COMES_OUT := 0.5
const DOOR_DIM := 0.62
## The hall's storeys: how many up and down, how far each is turned past the one below. They are dark, as the player has
## left them in the hall they came in by (`FloorTwoWell`); once the exit has come round they turn straight one after
## another, and each lights up again as it stands.
const STOREYS := 14
const STOREYS_FROM_AFAR := 2
const STOREY_TURN := 15.0
const STOREY_WAIT := 0.5
const STOREY_GAP := 0.25
const STOREY_SECONDS := 1.7
const STOREY_FADE := 0.045
## How far a storey has turned straight when its lamps strike, and in what steps: seconds after that, and how bright.
const LIT_AT := 0.90
const STRIKES := [[0.0, 0.45], [0.05, 0.08], [0.16, 0.7], [0.21, 0.25], [0.30, 1.0]]
## So far up and down one can look into the corridors of the other storeys.
const STOREYS_OPEN := 2
## The lamps of a room or a road go out to this, not to nothing.
const LEAST := 0.012
const RING_LIGHT := 1.5
const RING_FLICKER := 0.6
const PHONE_LIGHT := 0.55
## How far the lobby's door swings into the maze, and its far face where the lobby has been modelled.
const LOBBY_DOOR_OPEN := -105.0
const LOBBY_LEAF := "lobby_b_out"
## That one is made in the hotel's axes, in which the lobby stands: so it lies shut.
const LOBBY_LEAF_TURNED := -90.0
## What one sees in its window once the lobby behind it is gone.
const LOBBY_PANE := "lobby_pane_shut"
## The lifts' own place in the plan: a car is made y up with its doorway in front. The shut one stands behind the hall's
## near wall, the exit in the well with its doorway to the near side at 0 degrees.
const ARRIVAL_CAR := Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0)), Vector3.ZERO)
const TOWER_CAR := Transform3D(
	Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0)), Vector3(0.0, Plan.TOWER_Y - Plan.TOWER_HALF, 0.0)
)
## The cars were made for a graded picture: this is the white box's own curve, as their shader takes it.
const CAR_LIGHT := 1.28
const CAR_DOORWAY := Vector2(0.6, 2.28)
const CAR_HAZE := 0.026
## On a filmed floor the car's lamp has to dazzle the lens: its last steps rise faster than its light does.
const CAR_LAMP := 6.0
## The hall can be seen from here, from behind the grille and down the turning corridor; from anywhere else it is left out.
const HALL_SEEN: Array[Rect2] = [
	Rect2(-Plan.HALL_X, 0.0, 2.0 * Plan.HALL_X, Plan.HALL_Y), Rect2(-28.0, 6.7, 28.0, 1.9), Rect2(-3.0, 8.0, 6.0, 19.0),
]

## How a drinks machine's medicine falls: for every bottle its mesh, the frame it comes out in and its way (x, y, z and a
## quaternion for each second frame, in the machine's own frame), and the flap's angle for each frame.
const FALL := "res://assets/floor_two/real/fall.res"
const FALL_STEP := 2
## The flap hangs here in the machine's own frame.
const FLAP := Vector3(0.0, 0.1835, 0.402)

## Things words can change (`part`): the piece, the thing's name, where it stands or hangs. The rest of them are found
## in the plan. A thing that has been built into the maze has no part of its own.
const HUNG := {
	"window_0": ["window_w", Vector3(-26.30, 43.35, 1.47)],
	"window_1": ["window_s", Vector3(-20.40, 17.05, 1.47)],
	"window_2": ["window_2", Vector3(19.60, 12.75, 1.47)],
	"window_3": ["window_3", Vector3(25.50, 32.35, 1.47)],
	"window_4": ["window_4", Vector3(-25.50, 1.75, 1.47)],
	"chair": ["chair", Vector3(25.50, 17.85, 0.0)],
	"chair_2": ["chair_2", Vector3(Plan.PILLAR_CHAIR.x, Plan.PILLAR_CHAIR.y, 0.0)],
	"photo": ["photo", Vector3(16.10, 43.35, 1.42)],
}
## Where a machine and the cart stand on the carpet, in the frame of their crossing.
const MACHINE_FEET := Vector3(0.0, 0.478, 0.0)
const CART_FEET := Vector3(0.0, 0.50, 0.0)

## A room of which only the doors' ends grow tall (`cut` in the shaders), and from how far before them.
const GROWS_TALL := 128
const TALL_FROM := 2.9
## The dark in the corridor that has a piece missing: across, along and up; and the corridor's own cross-section, open in its two ends.
const DARK := AABB(Vector3(4.115, 20.35, -16.0), Vector3(1.97, 5.2, 24.0))
const DARK_OPENS := Rect2(4.14, -0.06, 1.92, 2.34)
## The light beside an edge reaches so far.
const EDGE_ROUND := 0.24
## What shines in a look and lies in a corridor that turns, or in the lift's hall, is left out: x and y in the plan.
const NO_LIGHTS: Array[Rect2] = [Rect2(-1.0, 10.4, 2.0, 12.0)]
## How soft a light's rim is. A line of light let into the ceiling has a lip of metal round it instead, so wide (`floor_two_look_light.gdshader` has it too).
const SOFT := {"leaf": 0.5, "door": 1.0, "end": 1.0, "sky": 0.7, "line": -1.0}
const LIP := 0.007

## How bright the first corridor is, where the player comes in: its lamps strike behind the lobby's door.
var first_light := 1.0
## Whether the lift the player came by is this floor's own to show; off, the game's stands in its place.
var has_arrival_car := true
## The two lifts, for whoever gives them their sound.
var arrival_car: Car
var exit_car: Car

var _plan: Plan
var _pieces: Pieces
var _at := {}
var _lobby: Piece
var _leaf: Piece
var _pane: Piece
## The piece with the looking glass, if it is modelled.
var mirror: Piece

## The walls that stand in the corridors (`Plan.BESIDE_SUNK`, `Plan.WALLED`), each as its two faces: towards whoever comes to
## it from its crossing, and away from them. And the one behind whoever has come up by the sunken door: towards them, and
## towards the crossing it shuts off.
var _walls: Dictionary[String, Array] = {}
var _behind_sunk: Piece
var _behind_sunk_back: Piece
var _cut := {}
var _road_end: MeshInstance3D
var _gives_way: Dictionary[String, MeshInstance3D] = {}

## What belongs to the maze: it moves away behind the stretched room's far door.
var _maze := Node3D.new()
var _hall := Node3D.new()
var _storeys := {}
## Rooms and wrung corridors, as they are and as they should be.
var _rooms: Dictionary[String, RoomNodes] = {}
var _right_rooms: Dictionary[String, RoomNodes] = {}
var _rings := {}
var _right_rings := {}
## What the giant's room is doing, for the materials: the plan's y of its two door walls, so many times as high, from so far before them.
var grows := Vector4(0.0, 0.0, 1.0, TALL_FROM)
## The dark, the lights of the looks by the look, the portals' edges, and what is seen over and over.
var _dark: MeshInstance3D
## Somebody falls through the well: all of its lamps are on.
var falls := false
var _shines: Dictionary[int, MultiMeshInstance3D] = {}
var _edges: Array[MeshInstance3D] = []
var _edge := ShaderMaterial.new()
## The three monkeys, by name; a pedestal whose monkey has been taken along stays where it is.
var _statues: Dictionary[StringName, Piece] = {}
## Their shadows are baked into the two walls of their corner: what is drawn over those once a monkey is gone.
var _bare_corners: Dictionary[StringName, Array] = {}
## The paper slips, by name; each is there in one look only.
var _papers: Dictionary[StringName, Piece] = {}
## The things that have got stuck and draw their copies along the corridor; none without the real pieces.
var doubles: Doubles
## The looks that are to be seen from here, 2 to each, added up.
var _seen := Looks.EVERY
var _signs: Array[Dictionary] = []
var _machines: Array[MachineNodes] = []
var _cart: Piece
var _trolley: Piece
var _fall: Resource
## Everything that stands or hangs by itself, by its name (`part`).
var _things: Dictionary[String, Thing] = {}
## What the pile round the phone wears where it is not seen, and what it wore before.
var _pile_away: StandardMaterial3D
var _pile_wore: Material
var _rings_at := -1


## Something that stands or hangs in the maze by itself, the same in every look.
class Thing:
	## The node that words may move, turn and make bigger or smaller, and what its pieces hang on.
	var shell := Node3D.new()
	var holder := Node3D.new()
	var rest := Transform3D.IDENTITY
	var pieces: Array[Piece] = []


## One hotel room: the room itself and its two doors.
class RoomNodes:
	var inside: Piece
	var near_door: Piece
	var far_door: Piece
	## The near door again as it is for whoever stands before the room: it opens towards them, and then the corridor lights the room's side of it too.
	var near_outside: Piece
	## When they came out of the room (`FloorTwoRules.time`).
	var out_since := -INF
	var was_behind := false

	func all() -> Array[Piece]:
		return [inside, near_door, far_door, near_outside]


## One drinks machine: what is always there, what it sells, and what comes out of it.
class MachineNodes:
	var steady: Array[Piece] = []
	var flap: Piece
	var drinks: Piece
	var medicine: Piece
	var flow: Piece
	var pool: Piece
	var bottles: Array[Piece] = []
	var thing: Thing
	## The fall is shown up to here (seconds); below zero its bottles are put away.
	var shown := -1.0


## One storey of the well, the shut lift tower on it, and the corridors one can look into, if they have been modelled.
class StoreyNodes:
	var storey: Piece
	var tower: Piece
	var corridors: Piece


func build(plan: Plan, pieces: Pieces) -> void:
	_plan = plan
	_pieces = pieces
	name = "FloorTwoOutside"
	basis = Pieces.PLAN
	add_child(_maze)
	_maze.add_child(_hall)
	_add("maze", _maze)
	for piece_name: String in ["upside_right", "doors_right", "narrow_wrong", "narrow_right", "road_0", "road_1", "road_2", "road_walls"]:
		_add(piece_name, _maze, true)
	if _pieces.modelled(ROAD_LEAF):
		_add(ROAD_LEAF, _maze)
		if _piece("maze") is RealPiece:
			# The number of the wall that has the door in it now hangs before that.
			(_piece("maze") as RealPiece).leave_out(ROAD_END[0], "digits")
	elif _piece("maze") is RealPiece:
		_road_end = (_piece("maze") as RealPiece).set_apart(ROAD_END[0], ROAD_END[1])
	if _piece("maze") is RealPiece:
		for place: String in GIVES_WAY:
			var wall := (_piece("maze") as RealPiece).set_apart(GIVES_WAY[place][0], GIVES_WAY[place][1])
			if wall != null:
				_gives_way[place] = wall
	if _pieces.modelled(ROAD_WALLS):
		_build_walls()
	_at["phone"] = _put(_stand("phone", Transform3D.IDENTITY), "phone")
	# Modelled, the lobby stands before the rest of this floor does (`FloorTwoLobby`): only its door's far face is this side's.
	if _pieces.modelled(LOBBY_LEAF):
		_leaf = _new(LOBBY_LEAF, _maze)
		if _pieces.modelled(LOBBY_PANE):
			_pane = _new(LOBBY_PANE, _maze)
	elif _pieces.has("lobby") and not Lobby.is_here():
		_lobby = _new("lobby", _maze)
		_leaf = _new("lobby_door", _maze)
	for id: String in _plan.twists:
		_rings[id] = _new_rings(id)
		_right_rings[id] = _new_rings(id)
	for index in Plan.SIGNS.size():
		var row: Array = Plan.SIGNS[index]
		var place := Plan.sign_at(index, row[3])
		var hangs := _stand("sign_%d" % index, place)
		var lamps := {}
		for way: String in ["left", "right", "ahead"]:
			if way == row[3] or way == row[4] or way == "ahead" and Plan.is_before_sunk(index):
				lamps[way] = _put(hangs, "sign_" + Plan.sign_arrow(index, way), place.affine_inverse() * Plan.sign_at(index, way), row[3] != row[4])
		_signs.append(lamps)
	for here in _plan.rooms:
		_rooms[here.id] = _new_room()
		_right_rooms[here.id] = _new_room()
	_add("hall", _hall)
	_add("luggage_cart", _hall)
	_add("tower", _hall)
	_add("well_gate", _hall)
	for step in range(-STOREYS, STOREYS + 1):
		if step != 0:
			var nodes := StoreyNodes.new()
			nodes.storey = _new("storey", _hall)
			nodes.tower = _new("storey_tower", _hall)
			if absi(step) <= STOREYS_OPEN and _pieces.modelled("branches"):
				nodes.corridors = _new("branches", _hall)
			_storeys[step] = nodes
	_put_things_up()
	_make_dark()
	_light_looks()
	_edge.shader = EDGE
	_pieces.let_know(_edge)
	doubles = Doubles.new()
	_maze.add_child(doubles)
	doubles.build(_pieces)
	arrival_car = _add_car("ArrivalLift")
	arrival_car.visible = has_arrival_car
	exit_car = _add_car("Exit")


## Dresses the floor.
func show_floor(rules: Rules) -> void:
	_seen = rules.looks_in_sight()
	var places := rules.places
	_show_rooms(rules)
	_show_portals(rules)
	if not _maze.visible:
		return
	_piece("maze").look_from(_stands_at(rules))
	for cell: String in FIRST_CELLS:
		_piece("maze").set_light_of(cell, first_light)
	var gap := wrong_looks(rules, "upside")
	_dark.visible = gap & _seen != 0
	_dark.set_instance_shader_parameter("cut", float(gap))
	_either("narrow_wrong", "narrow_right", wrong_looks(rules, "narrow"))
	for look: int in _shines:
		_shines[look].visible = (_seen >> look) & 1 == 1
	_show_road(rules)
	_show_walls(rules, places)
	for id: String in _rings:
		_show_twist(rules, id)
	for index in _signs.size():
		var lies := rules.sign_points(index, false)
		var truly := rules.sign_points(index, true)
		var wrong: int = rules.wrong_in["signs"] if lies != truly else 0
		for way: String in _signs[index]:
			_in_looks(_signs[index][way], (Looks.EVERY & ~wrong if way == truly else 0) | (wrong if way == lies else 0))
	if doubles != null:
		doubles.show_now(rules, _seen)
	for id in _statues:
		_statues[id].visible = not rules.taken.has(id)
		for wall: MeshInstance3D in _bare_corners[id]:
			wall.visible = rules.taken.has(id)
	for row: Array in Plan.SLIPS:
		var id := StringName(row[0])
		if _papers.has(id):
			_in_looks(_papers[id], 0 if rules.taken.has(id) else 1 << int(row[4]))
	_show_phone(rules)
	# The lobby lies where the hall is: only one of the two is there at a time.
	if _lobby != null:
		_lobby.visible = rules.in_lobby or rules.lobby_door > 0.0
	if _leaf != null:
		_leaf.transform = Transform3D(
			Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(LOBBY_DOOR_OPEN * leaf_swings(rules.lobby_door) + (0.0 if _lobby != null else LOBBY_LEAF_TURNED))),
			Vector3(Plan.LOBBY_HINGE.x, Plan.LOBBY_HINGE.y, 0.0)
		)
	if _pane != null:
		_pane.transform = _leaf.transform
		_pane.visible = not rules.in_lobby and rules.lobby_door == 0.0
	_hall.visible = falls or _hall_in_sight(rules)
	if _hall.visible:
		_show_hall(rules)
	if falls:
		_light_well()


## The looks in which something is the matter with a place now, 2 to each, added up: the corridor that has a piece missing among them, for the materials.
static func wrong_looks(rules: Rules, place: String) -> int:
	var found := 0
	for look in Looks.NAMES.size():
		if not rules.is_right_in(place, look):
			found |= 1 << look
	return found


## Shows a piece in these looks only. `more`: what else the shaders are told by the same number.
func _in_looks(piece: Piece, looks: int, more := 0) -> void:
	var there := looks & _seen
	piece.visible = there != 0
	if there != 0:
		piece.be_seen(more if there == _seen else looks | more)


## The drinks machines and the cart, as the player sees them (`slips`), or as they are.
func show_slips(slips: Slips) -> void:
	for index in _machines.size():
		_show_machine(_machines[index], slips.machines[index] if slips != null else null)
	if _cart != null:
		var trolley := slips != null and slips.trolley
		_cart.visible = not trolley
		_trolley.visible = trolley
		for piece: Piece in [_cart, _trolley]:
			piece.set_light(slips.cart_light if slips != null else 1.0)


func _show_machine(nodes: MachineNodes, now: Slips.Machine) -> void:
	var medicine := now != null and now.medicine
	nodes.drinks.visible = not medicine
	nodes.medicine.visible = medicine
	nodes.flow.visible = now != null and now.water >= 0.0
	nodes.pool.visible = now != null and now.pool >= 0.0
	if nodes.flow.visible:
		nodes.flow.set_share(now.water)
	if nodes.pool.visible:
		nodes.pool.set_share(now.pool)
	var light := now.light if now != null else 1.0
	for piece in nodes.steady + [nodes.drinks, nodes.medicine, nodes.flow, nodes.pool]:
		piece.set_light(light)
	var fall := now.fall if now != null else -1.0
	if fall == nodes.shown or (fall < 0.0 and nodes.shown < 0.0):
		return
	if _fall != null and (nodes.shown < float(_fall.get_meta("lasts")) or fall < nodes.shown):
		_let_fall(nodes, fall)
	nodes.shown = fall


## The bottles as they lie so long after the first one fell, and the flap they push open.
func _let_fall(nodes: MachineNodes, since: float) -> void:
	var frame := since * float(_fall.get_meta("fps"))
	var flap: PackedFloat32Array = _fall.get_meta("flap")
	var angle := flap[clampi(roundi(frame), 0, flap.size() - 1)] if since >= 0.0 else 0.0
	nodes.flap.transform = Transform3D(Basis(Vector3(1.0, 0.0, 0.0), angle), FLAP)
	var tracks: Array = _fall.get_meta("bottles")
	if nodes.bottles.is_empty() and since >= 0.0:
		for track: Array in tracks:
			nodes.bottles.append(_put(nodes.thing, "vend_bottle_" + String(track[0])))
	for index in nodes.bottles.size():
		var bottle := nodes.bottles[index]
		var from: float = tracks[index][1]
		bottle.visible = since >= 0.0 and frame >= from
		if bottle.visible:
			bottle.transform = _on_its_way(tracks[index][2], (frame - from) / FALL_STEP)


static func _on_its_way(track: PackedFloat32Array, at: float) -> Transform3D:
	var last := track.size() / 7 - 1
	var step := mini(int(at), last)
	var next := mini(step + 1, last)
	var share := clampf(at - step, 0.0, 1.0)
	var a := step * 7
	var b := next * 7
	var turn := Quaternion(track[a + 3], track[a + 4], track[a + 5], track[a + 6]).normalized()
	turn = turn.slerp(Quaternion(track[b + 3], track[b + 4], track[b + 5], track[b + 6]).normalized(), share)
	var place := Vector3(track[a], track[a + 1], track[a + 2]).lerp(Vector3(track[b], track[b + 1], track[b + 2]), share)
	return Transform3D(Basis(turn), place)


## A place facing `heading` (an index of Plan.HEADINGS): x to its right, y ahead of it, so far ahead and so far up.
static func facing(at: Vector2, heading: int, ahead: float = 0.0, up: float = 0.0) -> Transform3D:
	var way: Vector2 = Plan.HEADINGS[heading]
	return Transform3D(
		Basis(Vector3(way.y, -way.x, 0.0), Vector3(way.x, way.y, 0.0), Vector3(0.0, 0.0, 1.0)),
		Vector3(at.x + way.x * ahead, at.y + way.y * ahead, up)
	)


## Turned about the well's middle, and so far up.
static func round_the_well(degrees: float, up: float = 0.0) -> Transform3D:
	var turn := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(degrees))
	var middle := Vector3(0.0, Plan.TOWER_Y, 0.0)
	return Transform3D(turn, middle - turn * middle + Vector3(0.0, 0.0, up))


## A corridor's ring turned about the corridor's own middle line.
static func rolled(twist: Plan.Twist, degrees: float) -> Transform3D:
	var along_x := twist.heading % 2 == 1
	# Along y the web version turns the other way about; the two corridors twist alike seen from their mouths.
	var turn := Basis(Vector3(1.0, 0.0, 0.0) if along_x else Vector3(0.0, 1.0, 0.0), deg_to_rad(-degrees if along_x else degrees))
	var middle := Vector3(0.0 if along_x else twist.mouth.x, twist.mouth.y if along_x else 0.0, AXIS_HEIGHT)
	return Transform3D(turn, middle - turn * middle)


## How far a ring has turned straight, 0 to 1, so long after the first began.
static func ring_straight(ring: int, since: float) -> float:
	return Rules.ease_in_out((since - ring * Plan.RING_GAP) / Plan.RING_TURN)


## How far a fire door of the lobby has swung when it is so far open, both 0 to 1: heavy at first.
static func leaf_swings(open: float) -> float:
	return smoothstep(0.0, 1.0, open) * 0.35 + open * 0.65


static func storey_straight(step: int, since: float) -> float:
	return Rules.ease_in_out(_storey_turned(step, since))


## How bright a storey is, 0 to 1, so long after the exit was put right.
static func storey_light(step: int, since: float) -> float:
	var left := Well.left_over(step)
	var after := (_storey_turned(step, since) - LIT_AT) * STOREY_SECONDS if since >= 0.0 else -1.0
	var light := 0.0
	for strike: Array in STRIKES:
		if after >= strike[0]:
			light = strike[1]
	return maxf(left, light * (1.0 - STOREY_FADE * absi(step)))


static func _storey_turned(step: int, since: float) -> float:
	return (since - STOREY_WAIT - (absi(step) - 1) * STOREY_GAP) / STOREY_SECONDS


## How far the exit stands turned, in degrees: 180 is to the far side, where it can be walked into. `home`: how far it has
## come round to that, 0 to 1.
static func exit_angle(rules: Rules, home: float) -> float:
	return lerpf(rules.exit_back, 180.0, home)


## As far as the X-ray has turned it, or by itself once words have put it right.
static func exit_home(rules: Rules) -> float:
	var since := rules.places.exit_time
	return Rules.comes_round(since / Rules.EXIT_TURN if since >= 0.0 else rules.pulled["exit"])


## Where in the plan the maze is seen from. A hotel room may have grown or lie further off: its own place stands for it.
func _stands_at(rules: Rules) -> Vector2:
	if rules.room.is_empty():
		return Vector2(rules.x, rules.y)
	var here := _plan.room(rules.room)
	return Vector2(here.x, (here.near + here.far) * 0.5)


# ---- the parts ---------------------------------------------------------------------------------------------------------

func _show_rooms(rules: Rules) -> void:
	var places := rules.places
	var own := places.room(rules.room) if not rules.room.is_empty() else null
	var from := _stands_at(rules)
	# How the room stands round the player in the looks in which it is wrong: grown still, though it is right in others.
	var grown := rules.shell if rules.shell != null else own
	_maze.visible = own == null or own.plain() and rules.shell == null
	_maze.position = Vector3.ZERO
	for here in _plan.rooms:
		var is_own := rules.room == here.id
		var state := grown if is_own else places.room(here.id)
		var shown := own == null or is_own
		var is_tall := is_own and state.tall > 1.0005
		var wrong: int = rules.wrong_in[here.id] if is_own and (rules.shell != null or is_tall) else Looks.EVERY
		var place := _grown(state)
		_hang_room(_rooms[here.id], here, place, state, wrong if shown else 0, is_own or shows_its_front(here, from))
		_hang_room(_right_rooms[here.id], here, Transform3D.IDENTITY, places.room(here.id), Looks.EVERY & ~wrong, true, false)
		_light_doors(_rooms[here.id], here, rules, is_own, state)
		_light_doors(_right_rooms[here.id], here, rules, is_own, state)
		if is_tall:
			grows = Vector4(here.near, here.far, state.tall, TALL_FROM)
		# Out of the stretched room's far door the maze goes on, as far away as the room has grown.
		if is_own and here.id == "stretched" and rules.shell == null and not state.plain() and state.far_door > 0.01:
			_maze.visible = true
			_maze.position.y = place.origin.y + here.far * place.basis.y.y - here.far


## The near door is another leaf for whoever stands before it than for whoever sees it from the room (`is_own`: they are in there) or through it.
func _light_doors(nodes: RoomNodes, here: Plan.Room, rules: Rules, is_own: bool, state: Places.RoomState) -> void:
	var behind := is_own or rules.y > here.near
	if nodes.was_behind and not behind:
		nodes.out_since = rules.time
	nodes.was_behind = behind
	nodes.near_outside.visible = nodes.near_door.visible and not behind
	nodes.near_door.visible = nodes.near_door.visible and behind
	var out := clampf((rules.time - nodes.out_since) / COMES_OUT, 0.0, 1.0)
	nodes.near_outside.set_light(DOOR_DIM * lerpf(ROOM_SIDE[rules.look], 1.0, out))
	nodes.far_door.set_light(DOOR_DIM * (lerpf(1.0, BEYOND, maxf(0.0 if is_own else 1.0, state.far_door)) if rules.look == WHITE else 1.0))


## Whether one of a room's doorways may be seen from there: along the corridor before it, or up the one that leads to it. Its frame and the wall
## round it are the room's own, so all of it has to be there, though its doors are shut.
static func shows_its_front(here: Plan.Room, from: Vector2) -> bool:
	const ROUND_THE_CORNER := 2.0
	var before := Plan.HALF
	return absf(from.x - here.x) < ROUND_THE_CORNER or absf(from.y - here.near + before) < ROUND_THE_CORNER or absf(from.y - here.far - before) < ROUND_THE_CORNER


## A room and its two doors in some of the looks, `place` being how it has grown; if it `may` be tall, it is as tall as it says. What is inside of
## it is only there if it is `in_sight` or a door stands open.
func _hang_room(nodes: RoomNodes, here: Plan.Room, place: Transform3D, state: Places.RoomState, looks: int, in_sight: bool, may := true) -> void:
	var tall := state.tall if may else 1.0
	_in_looks(nodes.inside, looks if in_sight or state.near_door > 0.01 or state.far_door > 0.01 else 0, GROWS_TALL if tall > 1.0005 else 0)
	for leaf: Piece in [nodes.near_door, nodes.near_outside, nodes.far_door]:
		_in_looks(leaf, looks)
	if looks == 0:
		return
	var first := _plan.rooms[0]
	# Both rooms are the same model, made where the first one lies.
	nodes.inside.transform = place * Transform3D(Basis.IDENTITY, Vector3(here.x - first.x, here.near - first.near, 0.0))
	_hang(nodes.near_door, here, place, here.near + 0.08, state.near_door, tall)
	_hang(nodes.near_outside, here, place, here.near + 0.08, state.near_door, tall)
	_hang(nodes.far_door, here, place, here.far - 0.08, state.far_door, tall)


## A room as it has grown round the player's feet, along y.
static func _grown(state: Places.RoomState) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(1.0, state.size, 1.0)), Vector3(0.0, state.shift_y, 0.0))


## A leaf on its hinge, as tall as the wall round it.
func _hang(leaf: Node3D, here: Plan.Room, place: Transform3D, y: float, open: float, tall: float) -> void:
	leaf.transform = Transform3D(
		Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(DOOR_OPEN * open)) * Basis.from_scale(Vector3(1.0, 1.0, tall)),
		Vector3(here.x - HINGE, place.origin.y + place.basis.y.y * y, 0.0)
	)


func _show_road(rules: Rules) -> void:
	var places := rules.places
	var gone := places.road_is_gone()
	for third in 3:
		var goes_dark: bool = places.road == Places.Road.GOING_DARK and places.road_time > Rules.ROAD_DARK[third]
		var length := _piece("road_%d" % third)
		length.visible = not gone
		length.set_light(LEAST if goes_dark else 1.0)
	_piece("road_walls").visible = gone
	if _at.has(ROAD_LEAF):
		_piece(ROAD_LEAF).visible = rules.door_open != "road"


func _show_walls(rules: Rules, places: Places) -> void:
	if _road_end != null:
		_road_end.layers = (_road_end.get_parent() as MeshInstance3D).layers
	for wall: MeshInstance3D in _gives_way.values():
		wall.layers = (wall.get_parent() as MeshInstance3D).layers
	for id in _walls:
		var looks := wrong_looks(rules, id) if places.walls.has(id) else (Looks.EVERY if places.sunk != Places.Side.UNTOUCHED else 0)
		for face: Piece in _walls[id]:
			_in_looks(face, looks)
	if _behind_sunk != null:
		_behind_sunk.visible = places.sunk == Places.Side.PASSED
		_behind_sunk_back.visible = places.sunk == Places.Side.PASSED and rules.door_open != "sunk"


## Whether one comes out of the film there through a plain wall and not by a door.
func comes_out_of_wall(place: String) -> bool:
	return Plan.OUT_OF_WALL.has(place) or place == "road" and _road_end != null


## Whoever looks at the maze out of a film, or comes out of it just now, sees no wall in the doorway: it only stands for those who are
## in the maze. Nor does whoever looks back see the wall they came in by, `opened`, from behind. `eye` is a place in the plan.
func leave_out_doorway(eye: Vector3, in_film: bool, opened: String) -> void:
	if in_film and opened == "road":
		_piece("road_walls").visible = false
	if in_film and _gives_way.has(opened):
		_gives_way[opened].layers = 0
	if _behind_sunk != null and in_film:
		_behind_sunk.visible = false
	if _road_end != null and (in_film or ROAD_THICK.has_point(Vector2(eye.x, eye.y))):
		_road_end.layers = 0


## A wrung corridor in the looks in which it is wrong, as far as the X-ray has turned it or straight if it was put right; and straight in the others.
func _show_twist(rules: Rules, id: String) -> void:
	var lasts := _plan.twist(id).seconds
	var since: float = rules.places.twist_times[id]
	if since < 0.0:
		since = rules.pulled.get(id, 0.0) * lasts
	var wrong := wrong_looks(rules, id)
	_turn_rings(id, _rings[id], since, wrong)
	_turn_rings(id, _right_rings[id], lasts, Looks.EVERY & ~wrong)


func _turn_rings(id: String, nodes: Array, since: float, looks: int) -> void:
	var twist := _plan.twist(id)
	var rings: Array[Piece] = nodes[0]
	var flanges: Array[Piece] = nodes[1]
	var ahead: Vector2 = Plan.HEADINGS[twist.heading]
	var shines := first_light if id == FIRST_TWIST else 1.0
	for ring in twist.rings:
		var straight := ring_straight(ring, since)
		var left := (twist.first + twist.each * ring) * (1.0 - straight)
		var turned := left > 0.05
		_in_looks(rings[ring], looks)
		_in_looks(flanges[ring], looks if turned else 0)
		if not turned:
			rings[ring].transform = Transform3D.IDENTITY
			rings[ring].set_light(shines)
			continue
		var turn := rolled(twist, left)
		rings[ring].transform = turn * Transform3D(Basis.IDENTITY, Vector3(ahead.x, ahead.y, 0.0) * RING_GAP)
		rings[ring].set_light((RING_DIM + (1.0 - RING_DIM) * straight) * shines)
		flanges[ring].transform = turn * facing(twist.mouth, twist.heading, ring * twist.ring_length + FLANGE_GAP)
		flanges[ring].set_light((RING_DIM + 0.5 * straight) * shines)


## The phone lies where it rings, and its screen flickers when it does.
func _show_phone(rules: Rules) -> void:
	var phone := _piece("phone")
	phone.visible = not rules.has_phone
	if rules.has_phone:
		return
	if _rings_at != rules.call_place:
		_rings_at = rules.call_place
		var thing := _things["phone"]
		thing.rest = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), 0.347), Rules.CALLS[rules.call_place] + Vector3(0.0, 0.0, 0.004))
		thing.shell.transform = thing.rest
		_stand_in_pile(phone, Rules.CALLS[rules.call_place].z == 0.0)
	phone.set_light(RING_LIGHT + RING_FLICKER * sin(rules.ring * 40.0) if fmod(rules.ring, 1.6) < 0.9 else PHONE_LIGHT)


## The carpet's pile stands up round the phone where it lies on the carpet. On the steel cabinet there is none.
func _stand_in_pile(phone: Node3D, on_carpet: bool) -> void:
	for part: MeshInstance3D in phone.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var made_of := part.mesh.surface_get_material(surface) as ShaderMaterial
			if made_of == null or made_of.shader.resource_path.get_file() != PILE:
				continue
			if _pile_away == null and not on_carpet:
				_pile_wore = part.get_surface_override_material(surface)
				_pile_away = StandardMaterial3D.new()
				_pile_away.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_pile_away.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_pile_away.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
				part.set_surface_override_material(surface, _pile_away)
			elif _pile_away != null and on_carpet:
				part.set_surface_override_material(surface, _pile_wore)
				_pile_away = null


func _show_hall(rules: Rules) -> void:
	var home := exit_home(rules)
	var turn := round_the_well(exit_angle(rules, home))
	_piece("tower").transform = turn
	exit_car.transform = turn * TOWER_CAR
	# It stands open, and shuts behind whoever has walked in.
	exit_car.set_doors_open(1.0 - Rules.ease_in_out((rules.end_time - 3.4) / 2.2))
	arrival_car.set_doors_open(rules.gate)
	_piece("well_gate").visible = home < 0.98 or rules.places.exit_time < 0.0
	var up := storey_straight(1, rules.rise)
	_piece("luggage_cart").transform = round_the_well(STOREY_TURN * (1.0 - up), Plan.STOREY) if rules.cart_upstairs else Transform3D.IDENTITY
	var reach := STOREYS if rules.y < 13.5 and absf(rules.x) < 13.0 else STOREYS_FROM_AFAR
	for step: int in _storeys:
		var nodes: StoreyNodes = _storeys[step]
		nodes.storey.visible = absi(step) <= reach
		nodes.tower.visible = absi(step) <= reach
		if absi(step) > reach:
			continue
		var straight := storey_straight(step, rules.rise)
		var angle := STOREY_TURN * step * (1.0 - straight)
		var light := storey_light(step, rules.rise)
		nodes.storey.transform = round_the_well(angle, step * Plan.STOREY)
		nodes.storey.set_light(light)
		nodes.tower.transform = round_the_well(180.0 + angle + Rules.EXIT_AWAY * (1.0 - straight), step * Plan.STOREY)
		nodes.tower.set_light(light)
		if nodes.corridors != null:
			nodes.corridors.transform = nodes.storey.transform
			nodes.corridors.set_light(light)
	for car: Car in [arrival_car, exit_car]:
		var from: Vector3 = (car.transform.origin - Vector3(rules.x, rules.y, Plan.EYE)) * Vector3(1.0, 1.0, 0.0)
		car.set_light_level(rules.lit * exp(-from.length() * CAR_HAZE))


## Every storey as straight and as bright as the one a guest would step out on.
func _light_well() -> void:
	for step: int in _storeys:
		var nodes: StoreyNodes = _storeys[step]
		for piece: Piece in [nodes.storey, nodes.tower, nodes.corridors]:
			if piece != null:
				piece.visible = true
				piece.transform = round_the_well(180.0 if piece == nodes.tower else 0.0, step * Plan.STOREY)
				piece.set_light(1.0)


func _hall_in_sight(rules: Rules) -> bool:
	if rules.in_lobby:
		return false
	for seen in HALL_SEEN:
		if seen.has_point(Vector2(rules.x, rules.y)):
			return true
	return false


# ---- making it ---------------------------------------------------------------------------------------------------------

## A wall with the storey's number on it is one the X-ray goes through.
func _build_walls() -> void:
	for id: String in Plan.BESIDE_SUNK.keys() + Plan.WALLED.keys():
		var stands := Plan.side_way(id)
		var away := stands * Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, WALL_FACES, 0.0))
		var faces: Array[Piece] = [_wall(NUMBERED_WALL if Plan.WALLED.has(id) else PLAIN_WALL, stands), _wall(PLAIN_WALL, away)]
		_walls[id] = faces
	var comes_out := Plan.passage("sunk", true)
	_behind_sunk = _wall(NUMBERED_WALL, comes_out * Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO))
	_behind_sunk_back = _wall(PLAIN_WALL, comes_out * Transform3D(Basis.IDENTITY, Vector3(0.0, -WALL_FACES, 0.0)))


## One of the two walls of the vanished road by itself, put where somebody walks into it: `place` is its middle on the
## floor, x to the right of whoever stands before it, y to the wall.
func _wall(which: Array, place: Transform3D) -> Piece:
	var made := _new(ROAD_WALLS, _maze)
	if made is RealPiece:
		(made as RealPiece).keep_only(which[0], _cut)
	_pieces.let_be_left_out(made)
	made.transform = place * Transform3D(Basis(Vector3.BACK, which[2]), which[1]).affine_inverse()
	return made


## The things that stand about, once they have been modelled: machines, cart, statues, words on the walls. The white box
## has the first two in the maze itself.
func _put_things_up() -> void:
	if _pieces.modelled("vend"):
		_fall = load(FALL) if ResourceLoader.exists(FALL) else null
		for row: Array in Slips.MACHINES:
			var nodes := MachineNodes.new()
			var machine := _stand("vending_%d" % _machines.size(), facing(Plan.at(row[0]), row[1]), MACHINE_FEET)
			nodes.thing = machine
			nodes.flap = _put(machine, "vend_flap", Transform3D(Basis.IDENTITY, FLAP))
			nodes.steady.assign([_put(machine, "vend"), nodes.flap])
			nodes.drinks = _put(machine, "vend_drinks")
			nodes.medicine = _put(machine, "vend_pills")
			nodes.flow = _put(machine, "vend_flow")
			nodes.pool = _put(machine, "vend_pool")
			_machines.append(nodes)
	if _pieces.modelled("cart_linen"):
		var cart := _stand("cart", facing(Plan.at(Slips.CART[0]), Slips.CART[1]), CART_FEET)
		_cart = _put(cart, "cart_linen")
		_trolley = _put(cart, "cart_medical")
	for index in Plan.STATUES.size():
		var row: Array = Plan.STATUES[index]
		var statue := String(row[0])
		if _pieces.modelled(statue):
			var stands := Plan.statue(row)
			var monkey := _stand("statue_%d" % index, Transform3D(Basis(Vector3.BACK, Plan.statue_turn(row)), Vector3(stands.x, stands.y, 0.0)))
			_statues[StringName(statue)] = _put(monkey, statue)
			_bare_corners[StringName(statue)] = _bare_corner(index, monkey.rest)
	for row: Array in Plan.SLIPS:
		var paper := String(row[0])
		if _pieces.modelled(paper):
			_papers[StringName(paper)] = _put_where_it_was_made(paper, paper, Vector3(row[1], row[2], 0.0), true)
	if _pieces.modelled("maze_mirror"):
		mirror = _put_where_it_was_made("mirror", "maze_mirror", Vector3(-5.10, 22.15, 1.40))
	# The one real door is part of the wall it is in: its shell is only the place.
	_stand("the_door", facing(Vector2(Plan.DOOR_X, Plan.DOOR_Y), 3))
	for thing: String in HUNG:
		if _pieces.modelled(HUNG[thing][0]):
			_put_where_it_was_made(thing, HUNG[thing][0], HUNG[thing][1])
	show_slips(null)


## Where the known part of the wall across (0) or along (1) lies behind a monkey, in the frame of its pedestal: x to the right, y up, z out of it.
static func bare_wall(wall: int) -> Transform3D:
	var middle := Plan.STATUE_FROM_WALL - BARE_WIDE * 0.5
	var before := Plan.STATUE_FROM_WALL - 0.002
	var up := PEDESTAL_TOP + BARE_WIDE * 0.5
	if wall == 0:
		return Transform3D(Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0)), Vector3(middle, before, up))
	return Transform3D(Basis(Vector3(0.0, -1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0)), Vector3(before, middle, up))


## What takes the shadow of the monkey `index` off the two walls behind it. `place`: where its pedestal is. They are the maze's own: with the
## monkey its shell goes too.
func _bare_corner(index: int, place: Transform3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if not ResourceLoader.exists(BARE_LIGHT):
		return out
	for wall in 2:
		var bare := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * BARE_WIDE
		bare.mesh = quad
		bare.transform = place * bare_wall(wall)
		var paint := ShaderMaterial.new()
		paint.shader = BARE
		paint.set_shader_parameter(&"raised", load(BARE_LIGHT))
		paint.set_shader_parameter(&"wall", index * 2 + wall)
		_pieces.let_know(paint)
		bare.material_override = paint
		bare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bare.visible = false
		_maze.add_child(bare)
		out.append(bare)
	return out


## One more piece of a thing, in the frame that the thing was made in. `by_looks`: it is not the same in all of them.
func _put(thing: Thing, piece_name: String, place := Transform3D.IDENTITY, by_looks := false) -> Piece:
	var made := _new(piece_name, thing.holder, by_looks)
	made.transform = place
	thing.pieces.append(made)
	return made


## A piece that was modelled in its own place in the plan, in a shell that stands where words would take hold of it.
func _put_where_it_was_made(thing: String, piece_name: String, holds: Vector3, by_looks := false) -> Piece:
	return _put(_stand(thing, Transform3D.IDENTITY, holds), piece_name, Transform3D.IDENTITY, by_looks)


## A thing with nothing in it yet. `place` is the frame its pieces were made in, `holds` where in that frame it is taken hold
## of: a machine by its feet.
func _stand(thing_name: String, place: Transform3D, holds := Vector3.ZERO) -> Thing:
	var thing := Thing.new()
	thing.shell.name = thing_name.to_pascal_case()
	_maze.add_child(thing.shell)
	thing.rest = place * Transform3D(Basis.IDENTITY, holds)
	thing.shell.transform = thing.rest
	thing.holder.position = -holds
	thing.shell.add_child(thing.holder)
	_things[thing_name] = thing
	return thing


## The shell of a thing that words can change, or nothing where this floor has none of that name: `vending_0`, `vending_1`,
## `cart`, `chair`, `photo`, `mirror`, `window_0`, `window_1`, `sign_0` to `sign_8`, `statue_0` to `statue_2`, `slip_1` to `slip_6`, `phone`,
## `the_door`. Everything in it is this floor's own to dress.
func part(thing: String) -> Node3D:
	return _things[thing].shell if _things.has(thing) else null


## The names `part` knows.
func parts() -> PackedStringArray:
	return PackedStringArray(_things.keys())


## What the fall of the medicine sounds like, for `FloorTwoSlips.hits`.
func hits() -> Array:
	return _fall.get_meta("hits") if _fall != null else []


func _new(piece_name: String, parent: Node3D, changes := false) -> Piece:
	var made := _pieces.piece(piece_name, changes)
	parent.add_child(made)
	return made


func _new_rings(id: String) -> Array:
	var rings: Array[Piece] = []
	var flanges: Array[Piece] = []
	for ring in _plan.twist(id).rings:
		rings.append(_new("%s_%d" % [id, ring], _maze, true))
		flanges.append(_new("%s_flange" % id, _maze, true))
	return [rings, flanges]


func _new_room() -> RoomNodes:
	var nodes := RoomNodes.new()
	nodes.inside = _new("room", self, true)
	nodes.near_door = _new("room_door", self, true)
	nodes.near_door.set_light(DOOR_DIM)
	# `tools/build_floor_two_leaves.gd`
	nodes.near_outside = _new(_or_plain("room_door_lit"), self, true)
	nodes.far_door = _new(_or_plain("room_door_left"), self, true)
	return nodes


## The white box has only one leaf for all of them.
func _or_plain(leaf: String) -> String:
	return leaf if _pieces.modelled(leaf) else "room_door"


func _add(piece_name: String, parent: Node3D, changes := false) -> void:
	_at[piece_name] = _new(piece_name, parent, changes)


func _piece(piece_name: String) -> Piece:
	return _at[piece_name]


## What is wrong, and what it should be, each in its own looks.
func _either(wrong_piece: String, right_piece: String, wrong: int) -> void:
	_in_looks(_piece(wrong_piece), wrong)
	_in_looks(_piece(right_piece), Looks.EVERY & ~wrong)


## The portals' edges: those that hang, and the one that is held up.
func _show_portals(rules: Rules) -> void:
	var shown := rules.portals_shown()
	while _edges.size() < shown.size():
		var edge := MeshInstance3D.new()
		edge.mesh = QuadMesh.new()
		edge.material_override = _edge
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(edge)
		_edges.append(edge)
	for index in _edges.size():
		_edges[index].visible = index < shown.size()
		if not _edges[index].visible:
			continue
		var portal := shown[index]
		var size := portal.size() * Vector2(maxf(smoothstep(0.0, Portal.OPENS, portal.age), 0.004), 1.0)
		var around := size + Vector2.ONE * EDGE_ROUND * 2.0
		var to_right := portal.right.normalized()
		_edges[index].transform = Transform3D(Basis(to_right * around.x, Vector3(0.0, 0.0, around.y), to_right.cross(Vector3.BACK)), portal.middle)
		_edges[index].set_instance_shader_parameter("cut", float(1 << portal.before | 1 << portal.behind))
		_edges[index].set_instance_shader_parameter("edge", Vector4(size.x, size.y, portal.age, 1.0 if portal.hung < 0.0 else 0.62))


## The dark where a corridor has a piece missing: a black shaft as wide as the corridor, for the rooms beside it are the maze's, open where the corridor comes in.
func _make_dark() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := DARK.position
	var c := DARK.end
	for side: float in [a.x, c.x]:
		_quad(tool, Vector3(side, a.y, a.z), Vector3(side, c.y, a.z), Vector3(side, c.y, c.z), Vector3(side, a.y, c.z))
	for floor_or_top: float in [a.z, c.z]:
		_quad(tool, Vector3(a.x, a.y, floor_or_top), Vector3(c.x, a.y, floor_or_top), Vector3(c.x, c.y, floor_or_top), Vector3(a.x, c.y, floor_or_top))
	var left := DARK_OPENS.position.x
	var right := DARK_OPENS.end.x
	for end: float in [a.y, c.y]:
		for part: Rect2 in [
			Rect2(a.x, a.z, left - a.x, c.z - a.z), Rect2(right, a.z, c.x - right, c.z - a.z),
			Rect2(left, a.z, right - left, DARK_OPENS.position.y - a.z), Rect2(left, DARK_OPENS.end.y, right - left, c.z - DARK_OPENS.end.y),
		]:
			_quad(tool, Vector3(part.position.x, end, part.position.y), Vector3(part.end.x, end, part.position.y), Vector3(part.end.x, end, part.end.y), Vector3(part.position.x, end, part.end.y))
	_dark = MeshInstance3D.new()
	_dark.name = "Dark"
	_dark.mesh = tool.commit()
	var nothing := ShaderMaterial.new()
	nothing.shader = VOID
	_dark.material_override = nothing
	_dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pieces.let_know(nothing)
	_maze.add_child(_dark)


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(corner)


## What shines in the looks besides the hotel's lamps, a sheet of light each.
func _light_looks() -> void:
	var shines: Dictionary = _pieces.looks.get_meta("shines") if _pieces.looks != null else {}
	var material := ShaderMaterial.new()
	material.shader = SHINES
	_pieces.let_know(material)
	for look_name: String in shines:
		var look := Looks.NAMES.find(StringName(look_name))
		var rows: Array = (shines[look_name] as Array).filter(func(row: Array) -> bool:
			return not NO_LIGHTS.any(func(out: Rect2) -> bool: return out.has_point(Vector2(row[1][0], row[1][1]))))
		var sheets := MultiMesh.new()
		sheets.transform_format = MultiMesh.TRANSFORM_3D
		sheets.use_custom_data = true
		sheets.mesh = QuadMesh.new()
		sheets.instance_count = rows.size()
		for index in rows.size():
			var n: PackedFloat32Array = rows[index][1]
			var facing_to := Vector3(n[3], n[4], n[5])
			var up := Vector3(n[6], n[7], n[8])
			var soft: float = SOFT.get(rows[index][0], 0.0)
			var lip := LIP * 2.0 if soft < 0.0 else 0.0
			sheets.set_instance_transform(index, Transform3D(Basis(up.cross(facing_to) * (n[12] + lip), up * (n[13] + lip), facing_to), Vector3(n[0], n[1], n[2])))
			sheets.set_instance_custom_data(index, Color(n[9], n[10], n[11], soft))
		var shown := MultiMeshInstance3D.new()
		shown.name = "Lights" + look_name.capitalize()
		shown.multimesh = sheets
		shown.material_override = material
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.set_instance_shader_parameter("cut", float(1 << look))
		_maze.add_child(shown)
		_shines[look] = shown


## One of the game's yellow lifts, its number lit and its colours put through the white box's own curve.
func _add_car(car_name: String) -> Car:
	var car := Car.new()
	car.name = car_name
	_hall.add_child(car)
	car.build(true)
	car.light_floor(2)
	car.transform = ARRIVAL_CAR if car_name == "ArrivalLift" else TOWER_CAR
	var filmed := not _pieces.own_curve and _pieces.for_film != Vector3.ONE
	var curve := PackedFloat32Array()
	for knot in Car.GRADE_KNOTS:
		var share := float(knot) / (Car.GRADE_KNOTS - 1)
		var seen := CAR_LIGHT * Car.GRADE_REACH * share
		if filmed:
			curve.append(seen * lerpf(1.0, CAR_LAMP, smoothstep(0.75, 1.0, share)))
		else:
			curve.append(Color(pow(seen * (1.0 + seen * 0.12) / (1.0 + seen), 1.0 / 2.2), 0.0, 0.0).srgb_to_linear().r)
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		for index in part.get_surface_override_material_count():
			var material := part.get_active_material(index) as ShaderMaterial
			if material != null:
				material.set_shader_parameter("doorway", CAR_DOORWAY)
				material.set_shader_parameter("graded", _pieces.own_curve or filmed)
				material.set_shader_parameter("grade", curve)
				material.set_shader_parameter("grade_reach", Car.GRADE_REACH)
				material.set_shader_parameter("grade_in", Basis.IDENTITY)
				material.set_shader_parameter("grade_out", Basis.from_scale(_pieces.for_film))
	return car
