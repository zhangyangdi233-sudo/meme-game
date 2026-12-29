class_name FloorTwoPlan
extends RefCounted
## Floor two's plan: one maze round the hotel hall. One comes in by a small lobby at its right and the way out stands in
## the hall's well, where the last corridor ends. Metres, x to the right and y ahead, from the middle of the hall's near
## wall; the look at yaw 0 goes along +y. A maze cell is as wide as the hotel map's door spacing, a corridor 1.6 m.
## The map on the phone, the ground that can be walked and the drawn floor are all read from here.
## Every lesson lies on the only way through: take one of the places in LESSONS out and the exit cannot be reached.
## Junctions, loops and dead ends all lie between two lessons.
## The design and its web version: `research_notes/第二層迷宮設計`; the model: `source_assets/floor_two_whitebox`.

const CELL := 5.1
const WIDTH := 1.6
const HALF := WIDTH * 0.5
## How high a corridor and the hall are, and how far apart the storeys.
const CEILING := 2.18
const HALL_CEILING := 2.45
const STOREY := 3.0
## The body's radius: what the walls keep off by.
const BODY := 0.34
const EYE := 1.56

## The hall, from x -8.1 to 8.1 and y 0 to 10.2: the well in its middle and the parapet round it, which one can walk all
## the way round, and the lift tower in the well that is the exit. The parapet's gate is on the far side.
const HALL_X := 8.1
const HALL_Y := 10.2
const WELL_X := 3.2
const WELL_NEAR := 3.75
const WELL_FAR := 8.35
const PARAPET := 0.15
const TOWER_Y := 6.05
const TOWER_HALF := 0.98
## The hall's two mouths at its sides: the right one is shut by fire doors, the left one by a grille. Their middles, and
## how far off the maze's own corridors begin.
const RIGHT_WAY_Y := 2.55
const LEFT_WAY_Y := 7.65
const SIDE_WAY_X := 9.4
## The small lobby one comes in by, wall to wall, and the steel cabinet in it. Its door into the maze is the near side of
## the first junction: hung on the maze's face of the wall, so far wide, and it opens into the junction. The lobby lies
## partly where the hall is; nobody ever sees both.
const LOBBY := Rect2(7.05, 1.60, 2.20, 1.90)
const LOBBY_BOX := Rect2(8.10, 3.25, 0.50, 0.25)
const LOBBY_HINGE := Vector2(SIDE_WAY_X, 2.10)
const LOBBY_LEAF := 0.90
## The room that is on no map, wall to wall, with the walls and the pillar that stand in it. The junction beside it is open
## to it on its whole side, from one of these places to the other.
const EMPTY_ROOM := Rect2(-4.0, 24.0, 8.1, 8.1)
const EMPTY_WALLS: Array[Rect2] = [
	Rect2(1.6, 29.3, 0.2, 2.8), Rect2(-0.9, 24.0, 0.2, 2.6), Rect2(-2.2, 28.9, 2.4, 0.2), Rect2(-4.0, 26.9, 1.4, 0.2),
	Rect2(1.9, 25.6, 0.5, 0.5),
]
const EMPTY_OPENS := Rect2(4.1, 27.25, 0.2, 1.6)
## Another one, full of pillars, and an armchair in its middle with its back to whoever comes in.
const PILLAR_ROOM := Rect2(-19.4, -3.9, 8.6, 10.4)
const PILLARS: Array[Rect2] = [
	Rect2(-17.5, -1.55, 0.5, 0.5), Rect2(-17.5, 1.05, 0.5, 0.5), Rect2(-17.5, 3.65, 0.5, 0.5), Rect2(-15.35, -1.55, 0.5, 0.5),
	Rect2(-15.35, 3.65, 0.5, 0.5), Rect2(-13.2, -1.55, 0.5, 0.5), Rect2(-13.2, 1.05, 0.5, 0.5), Rect2(-13.2, 3.65, 0.5, 0.5),
]
const PILLAR_OPENS := Rect2(-19.6, 1.75, 0.2, 1.6)
const PILLAR_CHAIR := Vector2(-15.1, 1.3)
## Both: the room, its opening, and what stands in it.
const OFF_THE_MAP := [[EMPTY_ROOM, EMPTY_OPENS, EMPTY_WALLS], [PILLAR_ROOM, PILLAR_OPENS, PILLARS]]
## Where the turning corridor's last ring ends, before the hall's concrete.
const TURNING_END := 10.64
## The one real door among all the doors, in the doors corridor's left wall.
const DOOR_X := -9.4
const DOOR_Y := 28.05
## What stands open there once that door is right: through the wall, and as far as its leaf swings.
const DOORWAY := AABB(Vector3(DOOR_X - 0.05, DOOR_Y - 0.5, 0.0), Vector3(0.95, 1.0, 2.1))
## The three ways up to the next storey, by the place each belongs to (`FloorTwoPassage`): the wall that gives way to the
## X-ray, and the door one comes back out by, whose leaf is set back in its wall. The middle of each on the floor, and the
## turn of whoever goes through. Before each wall the corridor runs straight for as long as `BEFORE_WALL`, as wide.
## "sunk" is the wall with the door that has sunk into the carpet: its handle stands out from it, and the wall gives way
## just before that. One comes out by no door there but out of a wall (`OUT_OF_WALL`), before the first drinks machine.
const PASSAGES := {
	"road": [Vector3(14.5, 17.85, 0.0), PI / 2.0, Vector3(5.1, 16.935, 0.0), 0.0],
	"sunk": [Vector3(5.1, 38.98, 0.0), 0.0, Vector3(-5.1, 33.95, 0.0), 0.0],
	"doors": [Vector3(-10.2, 22.15, 0.0), PI, Vector3(DOOR_X + 0.04, DOOR_Y, 0.0), -PI / 2.0],
}
const OUT_OF_WALL: Array[String] = ["sunk"]
## The walls that part the storey with the sunken door from the next one, once there is a way up by it: the crossing each
## stands before, on which side of that (an index of HEADINGS), and how far past its edge. So both storeys have an end, and
## nobody has to look for the door behind them. And the corridor one comes out into: whoever has come up by it has a wall
## behind them for good.
const BESIDE_SUNK := {
	"beside_sunk_0": [Vector2i(1, 7), 3, 0.0], "beside_sunk_1": [Vector2i(1, 7), 1, 0.0], "beside_sunk_2": [Vector2i(1, 8), 3, 0.0],
}
const AFTER_SUNK := "after_sunk"
## The corners of the shortest way that those who go by the sunken door never pass.
const LEFT_OUT := [9, 10]
## The walls that stand where a corridor goes on, with the storey's number on them, and are not there in the X-ray: as
## above, and the ground each has to itself. One X-ray goes through one wall: what stands behind another (`BEHIND_WALL`) is
## only met by the next, which is laid over the first.
const WALLED := {
	"first_wall": [Vector2i(1, 6), 0, 0.0, Ground.FIRST_WALL],
	"second_wall": [Vector2i(-4, 5), 1, 0.0, Ground.SECOND_WALL],
	"third_wall": [Vector2i(-4, 5), 1, 3.2, Ground.THIRD_WALL],
}
const BEHIND_WALL := {"third_wall": "second_wall"}
const WALL_GAP := Vector2(1.12, 2.06)
const DOOR_GAP := Vector2(0.82, 2.06)
## From the maze's side the door's own frame shows how far the doorway goes: this is a little more.
const DOOR_SEEN := Vector2(1.0, 2.12)
const BEFORE_WALL := Rect2(-0.95, -8.7, 1.9, 8.7)

## [kind, from cell, to cell, zone, id]. Kinds: plain; twisted (its rings are turned); stretched and giant (hotel rooms
## that grow); road (vanishes); upside (upside down); doors (nothing but doors); narrow (shrinks as one walks).
const CORRIDORS := [
	# Zone 1, out of the lobby: one junction, and the wrong way comes back to it.
	["twisted", 2, 0, 4, 0, 1, "crooked"],
	["plain", 4, 0, 4, 1, 1, ""],
	["plain", 4, 1, 3, 1, 1, ""],
	["plain", 3, 1, 2, 1, 1, ""],
	["narrow", 2, 1, 2, 2, 1, "narrow"],
	["plain", 4, 0, 5, 0, 1, ""],
	["plain", 5, 0, 6, 0, 1, ""],
	["plain", 5, 0, 5, -1, 1, ""],
	["plain", 5, -1, 4, -1, 1, ""],
	["plain", 4, -1, 4, 0, 1, ""],
	["plain", 4, 1, 5, 1, 1, ""],
	["plain", 5, 1, 6, 1, 1, ""],
	["plain", 6, 0, 6, 1, 1, ""],
	["plain", 6, 1, 6, 2, 1, ""],
	["plain", 5, 2, 6, 2, 1, ""],
	["plain", 5, 1, 5, 2, 1, ""],
	["plain", 4, 2, 5, 2, 1, ""],
	["stretched", 3, 1, 3, 3, 1, "stretched"],
	# Zone 2: every way round comes back to the same junction, for a wall stands across the right one.
	["road", 3, 3, 1, 3, 2, "road"],
	["plain", 3, 3, 4, 3, 2, ""],
	["plain", 4, 3, 5, 3, 2, ""],
	["plain", 5, 3, 5, 4, 2, ""],
	["plain", 5, 4, 5, 5, 2, ""],
	["plain", 5, 5, 4, 5, 2, ""],
	["plain", 4, 5, 3, 5, 2, ""],
	["plain", 3, 5, 3, 4, 2, ""],
	["plain", 3, 4, 3, 3, 2, ""],
	["plain", 3, 4, 4, 4, 2, ""],
	["plain", 4, 4, 5, 4, 2, ""],
	["plain", 3, 5, 2, 5, 2, ""],
	["plain", 2, 5, 2, 4, 2, ""],
	["plain", 5, 4, 6, 4, 2, ""],
	["plain", 6, 4, 6, 3, 2, ""],
	["upside", 1, 3, 1, 5, 2, "upside"],
	# Zone 3, the north and the west: the maze proper.
	["plain", 1, 5, 1, 6, 3, ""],
	["plain", 1, 6, 1, 7, 3, ""],
	["plain", 1, 6, 2, 6, 3, ""],
	["plain", 2, 6, 2, 7, 3, ""],
	["plain", 2, 7, 1, 7, 3, ""],
	["plain", 2, 7, 3, 7, 3, ""],
	["plain", 3, 7, 3, 8, 3, ""],
	["plain", 3, 8, 2, 8, 3, ""],
	["plain", 2, 8, 1, 8, 3, ""],
	["plain", 1, 8, 0, 8, 3, ""],
	["plain", 3, 7, 4, 7, 3, ""],
	["plain", 4, 7, 5, 7, 3, ""],
	["plain", 5, 6, 5, 7, 3, ""],
	["plain", 4, 6, 5, 6, 3, ""],
	["plain", 4, 6, 4, 7, 3, ""],
	["plain", 4, 7, 4, 8, 3, ""],
	["plain", 4, 8, 5, 8, 3, ""],
	["plain", 5, 8, 6, 8, 3, ""],
	["plain", 6, 7, 6, 8, 3, ""],
	["plain", 5, 7, 6, 7, 3, ""],
	["plain", 1, 7, 0, 7, 3, ""],
	["plain", 0, 7, 0, 8, 3, ""],
	["plain", 0, 7, 0, 6, 3, ""],
	["plain", 0, 6, -1, 6, 3, ""],
	["plain", -1, 6, -1, 7, 3, AFTER_SUNK],
	["plain", -1, 7, -1, 8, 3, ""],
	["plain", 0, 8, -1, 8, 3, ""],
	["plain", -1, 8, -2, 8, 3, ""],
	["plain", -2, 8, -2, 7, 3, ""],
	["plain", -2, 7, -3, 7, 3, ""],
	["plain", -3, 7, -4, 7, 3, ""],
	["plain", -2, 8, -3, 8, 3, ""],
	["plain", -3, 8, -4, 8, 3, ""],
	["plain", -4, 8, -5, 8, 3, ""],
	["plain", -5, 8, -5, 7, 3, ""],
	["plain", -5, 7, -4, 7, 3, ""],
	["giant", -4, 5, -4, 7, 3, "giant"],
	["plain", -4, 5, -3, 5, 3, ""],
	["plain", -3, 5, -3, 6, 3, ""],
	["plain", -3, 6, -2, 6, 3, ""],
	["plain", -4, 5, -5, 5, 3, ""],
	["plain", -5, 5, -5, 4, 3, ""],
	["plain", -5, 4, -4, 4, 3, ""],
	["plain", -4, 4, -4, 5, 3, ""],
	["plain", -5, 5, -5, 6, 3, ""],
	["plain", -4, 4, -4, 3, 3, ""],
	["plain", -5, 4, -5, 3, 3, ""],
	["plain", -5, 3, -4, 3, 3, ""],
	["plain", -4, 3, -3, 3, 3, ""],
	["plain", -3, 3, -3, 2, 3, ""],
	["plain", -3, 2, -3, 1, 3, ""],
	["plain", -3, 1, -2, 1, 3, ""],
	["plain", -5, 2, -5, 3, 3, ""],
	["plain", -5, 2, -4, 2, 3, ""],
	["plain", -4, 2, -3, 2, 3, ""],
	["plain", -5, 1, -5, 2, 3, ""],
	["plain", -5, 1, -4, 1, 3, ""],
	["plain", -4, 1, -3, 1, 3, ""],
	["plain", -5, 0, -5, 1, 3, ""],
	["plain", -5, 0, -4, 0, 3, ""],
	["plain", -4, 0, -4, 1, 3, ""],
	["doors", -2, 6, -2, 4, 3, "doors"],
	# Zone 4: no junctions left, only the two big places.
	["plain", -2, 5, -1, 5, 4, "beside_door"],
	["plain", -1, 5, -1, 4, 4, ""],
	["plain", -1, 4, 0, 4, 4, ""],
	["twisted", 0, 4, 0, 2, 4, "turning"],
]
## Lamps with 出口 and an arrow are low on the wall, a little above the skirting, on the far side of their crossing: in the middle where a wall is ahead of
## whoever comes, else so far aside, beside the corridor they mean (metres).
const SIGN_HEIGHT := 0.30
const SIGN_ASIDE := 1.20
## Where a door is in that place the lamp is on the wall before it: where, on which side of whoever stands there (0 north ... 3 west), its arrow.
const SIGN_BY_A_DOOR := {7: [Vector2(-19.05, 37.45), 2, "right"]}
## The signs: at which junction, for whom (0 walking north, 1 east, 2 south, 3 west), the way it should point and the way
## it does point.
const SIGNS := [
	[4, 0, 1, "left", "right"],
	[3, 3, 0, "left", "left"],
	[1, 6, 0, "ahead", "right"],
	[1, 7, 0, "left", "left"],
	[0, 7, 3, "right", "left"],
	[0, 8, 0, "left", "right"],
	[-2, 8, 3, "left", "ahead"],
	[-4, 7, 3, "left", "left"],
	[-4, 5, 2, "left", "ahead"],
	[-1, 8, 0, "left", "left"],
	[4, 1, 0, "left", "right"],
	[4, 7, 3, "ahead", "right"],
	[2, 7, 3, "left", "ahead"],
	[1, 6, 3, "right", "left"],
	[-3, 2, 0, "ahead", "left"],
]
## Things to know a junction by, on a wall without a door: which junction, which side (as above), and how many metres it
## stands out from that wall. What stands out is walked round; 0 is flat on the wall or let into it and in nobody's way.
## Nobody gets to the exit without passing both machines and the cart between them.
const LANDMARKS := [
	["vending", 2, 2, 0, 0.62],
	["window", -5, 8, 3, 0.0],
	["chair", 5, 3, 1, 0.62],
	["wall_window", -1, 6, 2, 0.0],
	["photo", 3, 8, 1, 0.0],
	["window", -4, 3, 2, 0.0],
	["low_door", 6, 0, 1, 0.0],
	["cart", -4, 7, 0, 0.50],
	["vending", -5, 6, 0, 0.62],
	["stairs", -3, 6, 0, 0.0],
	["thin_door", -3, 5, 1, 0.0],
	["mirror", -1, 4, 2, 0.0],
	["ceiling_wall", 2, 4, 2, 0.0],
	["switches", -1, 8, 0, 0.0],
	["window", 4, 2, 3, 0.0],
	["switches", 6, 2, 0, 0.0],
	["stairs", 4, 6, 3, 0.0],
	["window", 5, 6, 2, 0.0],
	["ceiling_wall", 6, 8, 1, 0.0],
	["window", -5, 0, 2, 0.0],
]
## The three monkeys who see, hear and say nothing: which junction, and in which of its corners (0 between far and right, then on
## clockwise). Each stands on a pedestal that keeps the walls so far off, measured from its middle.
const STATUES := [["monkey_see", 4, 1, 0], ["monkey_hear", 6, 3, 1], ["monkey_speak", 0, 4, 0]]
const STATUE_FROM_WALL := 0.17
## The paper slips with a character each, at the side of the way: id, x, y, how it lies (degrees, 0 with its head to the north), and the one
## look of the maze it is in (`FloorTwoLooks`): one for each look. The first has been pushed out from under a door.
const SLIPS := [
	["slip_1", 19.84, 4.52, -27.0, 1],
	["slip_2", 5.66, 26.30, 17.0, 2],
	["slip_3", 5.60, 36.40, 31.0, 4],
	["slip_4", -9.62, 40.90, 151.0, 3],
	["slip_5", -15.86, 30.60, 19.0, 0],
	["slip_6", -4.50, 25.60, 197.0, 5],
]
## The places that have to be put right, in the order they come.
const LESSONS := ["crooked", "stretched", "road", "upside", "first_wall", "giant", "second_wall", "third_wall", "doors", "turning"]
## The shortest way, corner by corner.
const WAY: Array[Vector2i] = [
	Vector2i(2, 0), Vector2i(4, 0), Vector2i(4, 1), Vector2i(3, 1), Vector2i(3, 3),
	Vector2i(1, 3), Vector2i(1, 5), Vector2i(1, 6), Vector2i(1, 7), Vector2i(0, 7),
	Vector2i(0, 8), Vector2i(-1, 8), Vector2i(-2, 8), Vector2i(-2, 7), Vector2i(-3, 7),
	Vector2i(-4, 7), Vector2i(-4, 5), Vector2i(-3, 5), Vector2i(-3, 6), Vector2i(-2, 6),
	Vector2i(-2, 5), Vector2i(-1, 5), Vector2i(-1, 4), Vector2i(0, 4), Vector2i(0, 2),
]
## The ways a corridor or a sign can face, as (x, y).
const HEADINGS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0)]

## What the floor is, square by square of GRID metres: what the light reaches, what can be seen and what the phone draws
## all ask here. UNMAPPED is the floor of the rooms that are on no map: one sees it, the map does not. The last ones are
## where walls stand for a while (`BESIDE_SUNK`, `WALLED`), and the one behind whoever has come up by the sunken door.
enum Ground {
	WALL, ROAD, VANISHING, CROOKED, STRETCHED, WELL, NARROWING, UPSIDE, DOORS, TURNING, GRILLE, THE_DOOR, GIANT, LOBBY_DOOR, UNMAPPED,
	BESIDE_SUNK, BEHIND_SUNK, FIRST_WALL, SECOND_WALL, THIRD_WALL,
}
## So deep are those (metres).
const SHUTTER := 0.3
## From here on the lobby has ground of its own: past the hall, and a wall between the two.
const LOBBY_GROUND := HALL_X + 0.2
const GRID := 0.1
const GRID_ORIGIN := Vector2(-28.0, -5.0)
const GRID_SIZE := Vector2i(610, 510)


class Corridor:
	var kind := ""
	var id := ""
	var zone := 0
	var from_cell := Vector2i.ZERO
	var to_cell := Vector2i.ZERO
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## Cells long, and whether it runs along y.
	var cells := 0
	var along_y := false
	## Where its floor begins, past the junction it starts at, and which way it goes (an index of HEADINGS).
	var mouth := Vector2.ZERO
	var heading := 0
	## The walls that can stand in it (`BESIDE_SUNK`, `WALLED`).
	var walls: Array[String] = []

	func length() -> float:
		return cells * CELL - WIDTH


## A twisted corridor: rings one behind the other, each turned further than the one before.
class Twist:
	var id := ""
	var mouth := Vector2.ZERO
	var heading := 0
	var length := 0.0
	var rings := 0
	var ring_length := 0.0
	## Degrees: the first ring's turn, and how much more each next one has.
	var first := 0.0
	var each := 0.0
	## How long all of them take to turn straight, in seconds.
	var seconds := 0.0


## A hotel room between two junctions: `x` its middle, `half_width` and `front` to `back` its inside, `near` and `far`
## the corridors' ends of its two doorways.
class Room:
	var id := ""
	var x := 0.0
	var half_width := 1.7
	var near := 0.0
	var front := 0.0
	var back := 0.0
	var far := 0.0


## How the rings turn straight: one starts this long after the other, and each takes this long.
const RING_GAP := 0.25
const RING_TURN := 1.2

var corridors: Array[Corridor] = []
var rooms: Array[Room] = []
var twists := {}
## Junctions by cell: the corridors that meet there.
var junctions := {}
var _by_id := {}
var _ground := PackedByteArray()


func _init() -> void:
	for row: Array in CORRIDORS:
		_add_corridor(row)
	for id: String in ["stretched", "giant"]:
		_add_room(corridor(id))
	_add_twist(corridor("crooked"), corridor("crooked").length(), 6, 20.0, 13.0)
	_add_twist(corridor("turning"), cell_y(4) - HALF - TURNING_END, 13, 34.0, 12.0)
	# The doors corridor is met half way along, by its one real door.
	(junctions[Vector2i(-2, 5)] as Array).append(corridor("doors"))
	for rows: Dictionary in [BESIDE_SUNK, WALLED]:
		for id: String in rows:
			leaving(rows[id][0], rows[id][1]).walls.append(id)
	_lay_ground()


## Whether a place lies in one of the rooms that are on no map.
static func is_off_the_map(place: Vector2) -> bool:
	return OFF_THE_MAP.any(func(off_map: Array) -> bool: return (off_map[0] as Rect2).has_point(place))


## A passage's wall, or its door: x to the right of whoever goes through, y ahead of them.
static func passage(id: String, door: bool = false) -> Transform3D:
	var row: Array = PASSAGES[id]
	return Transform3D(Basis(Vector3.BACK, row[3 if door else 1]), row[2 if door else 0])


## Where one of the places that change lies as it should be: up to its walls, its floor and its ceiling.
func extents(place: String) -> AABB:
	var here := room(place)
	if here != null:
		return AABB(Vector3(here.x - here.half_width, here.front, 0.0), Vector3(2.0 * here.half_width, here.back - here.front, CEILING))
	if place == "exit":
		return AABB(Vector3(-TOWER_HALF, TOWER_Y - TOWER_HALF, 0.0), Vector3(2.0 * TOWER_HALF, 2.0 * TOWER_HALF, HALL_CEILING))
	if _is_wall(place):
		return side_way(place) * AABB(Vector3(-HALF, 0.0, 0.0), Vector3(WIDTH, SHUTTER, CEILING))
	var reaches := ends(place)
	var wrung := twist(place)
	if wrung != null:
		reaches = [wrung.mouth, wrung.mouth + HEADINGS[wrung.heading] * wrung.length]
	var middle := Rect2(reaches[0], Vector2.ZERO).expand(reaches[1])
	var side := Vector2(HALF, 0.0) if corridor(place).along_y else Vector2(0.0, HALF)
	return AABB(Vector3(middle.position.x - side.x, middle.position.y - side.y, 0.0), Vector3(middle.size.x + 2.0 * side.x, middle.size.y + 2.0 * side.y, CEILING))


## An opening so wide and so high that stands on the floor, corner by corner: upper left, upper right, lower right, lower
## left, each across it from its middle and up.
static func gap(size: Vector2) -> PackedVector2Array:
	var half := size.x * 0.5
	return PackedVector2Array([Vector2(-half, size.y), Vector2(half, size.y), Vector2(half, 0.0), Vector2(-half, 0.0)])


## A quad on an upright wall (across, up) as far as it lies in a corridor's end so wide to each side and so high; none if
## it does not reach into it.
static func clipped(quad: PackedVector2Array, half: float, high: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	for corner in quad:
		found.append(Vector2(clampf(corner.x, -half, half), clampf(corner.y, 0.0, high)))
	if found.size() < 4 or found[1].x - found[0].x < 0.05 or found[0].y - found[3].y < 0.05:
		return PackedVector2Array()
	return found


## Whether a sign (its row in SIGNS) hangs right before the sunken door.
static func is_before_sunk(index: int) -> bool:
	var row: Array = SIGNS[index]
	var wall := passage("sunk").origin
	return row[2] == 0 and at(Vector2i(row[0], row[1])).distance_to(Vector2(wall.x, wall.y)) < HALF + 0.1


## Where the lamp of a sign is that says `way` ("left", "right", "ahead"): the middle of its back, x to the right of whoever stands before it, y into the
## wall, z up.
static func sign_at(index: int, way: String) -> Transform3D:
	var row: Array = SIGNS[index]
	var side: int = SIGN_BY_A_DOOR[index][1] if SIGN_BY_A_DOOR.has(index) else row[2]
	var ahead: Vector2 = HEADINGS[side]
	var right := Vector2(ahead.y, -ahead.x)
	var place: Vector2 = at(Vector2i(row[0], row[1])) + ahead * HALF
	if SIGN_BY_A_DOOR.has(index):
		place = SIGN_BY_A_DOOR[index][0]
	elif goes_on(Vector2i(row[0], row[1]), side) or is_before_sunk(index):
		var other: String = row[4] if row[3] == "ahead" else row[3]
		place += right * (-SIGN_ASIDE if (other if way == "ahead" else way) == "left" else SIGN_ASIDE)
	return Transform3D(Basis(Vector3(right.x, right.y, 0.0), Vector3(ahead.x, ahead.y, 0.0), Vector3.BACK), Vector3(place.x, place.y, SIGN_HEIGHT))


## The arrow on that lamp.
static func sign_arrow(index: int, way: String) -> String:
	return SIGN_BY_A_DOOR[index][2] if SIGN_BY_A_DOOR.has(index) else way


## Whether a corridor leaves a crossing on that side (an index of HEADINGS).
static func goes_on(cell: Vector2i, heading: int) -> bool:
	for row: Array in CORRIDORS:
		var one := Vector2i(row[1], row[2])
		var other := Vector2i(row[3], row[4])
		var to := (other - one).sign() if cell == one else (one - other).sign() if cell == other else Vector2i.ZERO
		if Vector2(to) == HEADINGS[heading]:
			return true
	return false


static func _is_wall(id: String) -> bool:
	return BESIDE_SUNK.has(id) or WALLED.has(id)


## Where one of the walls stands (`BESIDE_SUNK`, `WALLED`): x to the right of whoever comes to it from its crossing, y ahead
## of them.
static func side_way(id: String) -> Transform3D:
	var row: Array = BESIDE_SUNK[id] if BESIDE_SUNK.has(id) else WALLED[id]
	var way: Vector2 = HEADINGS[row[1]]
	var middle := at(row[0]) + way * (HALF + float(row[2]))
	return Transform3D(Basis(Vector3(way.y, -way.x, 0.0), Vector3(way.x, way.y, 0.0), Vector3.BACK), Vector3(middle.x, middle.y, 0.0))


static func at(cell: Vector2i) -> Vector2:
	return Vector2(cell_x(cell.x), cell_y(cell.y))


## The middle of a statue's pedestal, by its row in STATUES.
static func statue(row: Array) -> Vector2:
	return at(Vector2i(row[1], row[2])) + Vector2.ONE.rotated(statue_turn(row)) * (HALF - STATUE_FROM_WALL)


## How far it is turned from looking back and to the left, about the plan's up.
static func statue_turn(row: Array) -> float:
	return -float(row[3]) * PI * 0.5


static func cell_x(column: int) -> float:
	return column * CELL


static func cell_y(row: int) -> float:
	return 2.55 + row * CELL


func corridor(id: String) -> Corridor:
	return _by_id.get(id)


func room(id: String) -> Room:
	for each_room in rooms:
		if each_room.id == id:
			return each_room
	return null


func twist(id: String) -> Twist:
	return twists.get(id)


## The corridor that leaves a crossing on one side (an index of HEADINGS), or null.
func leaving(cell: Vector2i, heading: int) -> Corridor:
	var beside := cell + Vector2i(HEADINGS[heading])
	for lane: Corridor in junctions[cell]:
		if beside in [lane.from_cell, lane.to_cell]:
			return lane
	return null


## What lies under a place.
func ground(x: float, y: float) -> Ground:
	var i := floori((x - GRID_ORIGIN.x) / GRID)
	var j := floori((y - GRID_ORIGIN.y) / GRID)
	if i < 0 or j < 0 or i >= GRID_SIZE.x or j >= GRID_SIZE.y:
		return Ground.WALL
	return _ground[j * GRID_SIZE.x + i] as Ground


## Whether nothing stands between two places. `clear` has a bit set for each kind of ground that lets a look through.
func in_sight(from: Vector2, to: Vector2, clear: int) -> bool:
	var way := to - from
	var steps := ceili(way.length() / 0.12)
	for step in range(1, steps):
		if not clear >> ground(from.x + way.x * step / steps, from.y + way.y * step / steps) & 1:
			return false
	return true


## The two ends of a corridor's own floor: where it meets the junctions. Or the two faces of a wall.
func ends(id: String) -> Array[Vector2]:
	if _is_wall(id):
		var stands := side_way(id)
		var behind := stands * Vector3(0.0, SHUTTER, 0.0)
		return [Vector2(stands.origin.x, stands.origin.y), Vector2(behind.x, behind.y)]
	var lane := corridor(id)
	var way := (lane.to - lane.from).sign()
	return [lane.from + way * HALF, lane.to - way * HALF]


func _add_corridor(row: Array) -> void:
	var lane := Corridor.new()
	lane.kind = row[0]
	lane.from_cell = Vector2i(row[1], row[2])
	lane.to_cell = Vector2i(row[3], row[4])
	lane.zone = row[5]
	lane.id = row[6]
	lane.from = at(lane.from_cell)
	lane.to = at(lane.to_cell)
	var way := lane.to_cell - lane.from_cell
	lane.cells = absi(way.x) + absi(way.y)
	lane.along_y = way.x == 0
	lane.heading = HEADINGS.find(Vector2(way.sign()))
	lane.mouth = lane.from + HEADINGS[lane.heading] * HALF
	corridors.append(lane)
	if not lane.id.is_empty():
		_by_id[lane.id] = lane
	for cell: Vector2i in [lane.from_cell, lane.to_cell]:
		if not junctions.has(cell):
			junctions[cell] = []
		(junctions[cell] as Array).append(lane)


func _add_room(lane: Corridor) -> void:
	var room_here := Room.new()
	room_here.id = lane.id
	room_here.x = cell_x(lane.from_cell.x)
	room_here.near = cell_y(mini(lane.from_cell.y, lane.to_cell.y)) + HALF
	room_here.front = room_here.near + 0.15
	room_here.far = cell_y(maxi(lane.from_cell.y, lane.to_cell.y)) - HALF
	room_here.back = room_here.far - 0.15
	rooms.append(room_here)


func _add_twist(lane: Corridor, length: float, rings: int, first: float, each: float) -> void:
	var twisted := Twist.new()
	twisted.id = lane.id
	twisted.mouth = lane.mouth
	twisted.heading = lane.heading
	twisted.length = length
	twisted.rings = rings
	twisted.ring_length = length / rings
	twisted.first = first
	twisted.each = each
	twisted.seconds = RING_GAP * (rings - 1) + RING_TURN
	twists[lane.id] = twisted


func _lay_ground() -> void:
	_ground.resize(GRID_SIZE.x * GRID_SIZE.y)
	_lay(-HALL_X, 0.0, HALL_X, HALL_Y, Ground.ROAD)
	_lay(-WELL_X - PARAPET, WELL_NEAR - PARAPET, WELL_X + PARAPET, WELL_FAR + PARAPET, Ground.WELL)
	_lay(-1.05, TOWER_Y - TOWER_HALF, 1.05, TOWER_Y + TOWER_HALF, Ground.WALL)
	_lay(LOBBY_GROUND, LOBBY.position.y, LOBBY.end.x, LOBBY.end.y, Ground.ROAD)
	_lay(LOBBY.end.x, LOBBY_HINGE.y, LOBBY_HINGE.x, LOBBY_HINGE.y + LOBBY_LEAF, Ground.LOBBY_DOOR)
	_lay(-SIDE_WAY_X, 6.85, -HALL_X, 8.45, Ground.GRILLE)
	for off_map: Array in OFF_THE_MAP:
		_lay_over(off_map[0], Ground.UNMAPPED)
		_lay_over(off_map[1], Ground.UNMAPPED)
		for wall: Rect2 in off_map[2]:
			_lay_over(wall, Ground.WALL)
	_lay(-HALF, HALL_Y, HALF, cell_y(corridor("turning").from_cell.y) - HALF, Ground.TURNING)
	var under := {"plain": Ground.ROAD, "road": Ground.VANISHING, "upside": Ground.UPSIDE, "doors": Ground.DOORS}
	for lane in corridors:
		var x0 := cell_x(mini(lane.from_cell.x, lane.to_cell.x))
		var x1 := cell_x(maxi(lane.from_cell.x, lane.to_cell.x))
		var y0 := cell_y(mini(lane.from_cell.y, lane.to_cell.y))
		var y1 := cell_y(maxi(lane.from_cell.y, lane.to_cell.y))
		var what: int = Ground.CROOKED if lane.id == "crooked" else int(under.get(lane.kind, Ground.WALL))
		if what != Ground.WALL:
			if lane.along_y:
				_lay(x0 - HALF, y0 + HALF, x0 + HALF, y1 - HALF, what)
			else:
				_lay(x0 + HALF, y0 - HALF, x1 - HALF, y0 + HALF, what)
		if lane.kind == "narrow":
			_lay(x0 - HALF, y0 + HALF, x0 + HALF, y1 + HALF, Ground.NARROWING)
	for cell: Vector2i in junctions:
		if cell in [Vector2i(0, 2), Vector2i(2, 2), Vector2i(-2, 5)]:
			continue
		_lay(cell_x(cell.x) - HALF, cell_y(cell.y) - HALF, cell_x(cell.x) + HALF, cell_y(cell.y) + HALF, Ground.ROAD)
	_lay(DOOR_X, DOOR_Y - 0.8, DOOR_X + 0.3, DOOR_Y + 0.8, Ground.WALL)
	_lay(DOOR_X, DOOR_Y - 0.5, DOOR_X + 0.3, DOOR_Y + 0.5, Ground.THE_DOOR)
	for each_room in rooms:
		var what := Ground.GIANT if each_room.id == "giant" else Ground.STRETCHED
		_lay(each_room.x - each_room.half_width, each_room.front, each_room.x + each_room.half_width, each_room.back, what)
		_lay(each_room.x - 0.5, each_room.near, each_room.x + 0.5, each_room.front, what)
		_lay(each_room.x - 0.5, each_room.back, each_room.x + 0.5, each_room.far, what)
	for id: String in BESIDE_SUNK.keys() + WALLED.keys():
		var wall := extents(id)
		_lay(wall.position.x, wall.position.y, wall.end.x, wall.end.y, WALLED[id][3] if WALLED.has(id) else Ground.BESIDE_SUNK)
	var behind := passage("sunk", true).origin
	_lay(behind.x - HALF, behind.y - SHUTTER, behind.x + HALF, behind.y, Ground.BEHIND_SUNK)


func _lay_over(place: Rect2, what: int) -> void:
	_lay(place.position.x, place.position.y, place.end.x, place.end.y, what)


func _lay(x0: float, y0: float, x1: float, y1: float, what: int) -> void:
	var left := maxi(0, roundi((x0 - GRID_ORIGIN.x) / GRID))
	var right := mini(GRID_SIZE.x, roundi((x1 - GRID_ORIGIN.x) / GRID))
	for j in range(maxi(0, roundi((y0 - GRID_ORIGIN.y) / GRID)), mini(GRID_SIZE.y, roundi((y1 - GRID_ORIGIN.y) / GRID))):
		for i in range(left, right):
			_ground[j * GRID_SIZE.x + i] = what
