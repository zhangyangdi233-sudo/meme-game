class_name FloorTwoPlaces
extends RefCounted
## How the changing places of floor two stand: which are still wrong, and how far the ones that move have got. The door
## an X-ray leaves behind shows the floor in two states at once, so a state can be copied.

## The road that vanishes: its lamps go out one length after another, then it is a wall, on the phone's map too. Passed, it
## stays a wall: the player has gone up through it (`FloorTwoPassage`).
enum Road { WHOLE, GOING_DARK, GONE, BACK, PASSED }
## The corridors that are wrong from the start. The one with the doors stays as it is once it is passed. So does the sunken door, which is only wrong where there is a way up
## behind it: from then on walls part its storey from the next (`FloorTwoPlan.BESIDE_SUNK`), and whoever has passed it has
## one behind them.
enum Side { UNTOUCHED, WRONG, RIGHT, PASSED }
## A hotel room: its doors open to whoever comes near; walked into, they shut and it grows.
enum Stage { OPEN, SHUT, GROWN, RIGHT }


class RoomState:
	var stage := Stage.OPEN
	var time := 0.0
	## How much it has grown, and where the plan's own origin lies in it then: a room grows round the player's feet, so
	## nobody is ever moved.
	var size := 1.0
	var shift_x := 0.0
	var shift_y := 0.0
	## How far its two doors stand open, 0 to 1.
	var near_door := 0.0
	var far_door := 0.0
	var entered_far := false
	## The stretched room has reached its full length; so many times as high everything in the giant's is.
	var full := false
	var tall := 1.0

	func plain() -> bool:
		return absf(size - 1.0) < 0.0001 and absf(shift_y) < 0.0001

	func ajar() -> bool:
		return near_door > 0.5 or far_door > 0.5

	func copy() -> RoomState:
		var other := RoomState.new()
		other.stage = stage
		other.time = time
		other.size = size
		other.shift_x = shift_x
		other.shift_y = shift_y
		other.near_door = near_door
		other.far_door = far_door
		other.entered_far = entered_far
		other.full = full
		other.tall = tall
		return other


var road := Road.WHOLE
var road_time := 0.0
var upside := Side.WRONG
var doors := Side.WRONG
var sunk := Side.UNTOUCHED
var narrow := Side.WRONG
## The walls that stand where a corridor goes on (`FloorTwoPlan.WALLED`).
var walls := {"first_wall": Side.WRONG, "second_wall": Side.WRONG, "third_wall": Side.WRONG}
## Since each twisted corridor was put right, in seconds; below zero it is still twisted.
var twist_times := {"crooked": -1.0, "turning": -1.0}
## Since the exit began to turn round to this side; below zero it is still turned away.
var exit_time := -1.0
var rooms := {"stretched": RoomState.new(), "giant": RoomState.new()}


func room(id: String) -> RoomState:
	return rooms.get(id)


## There is a wall where the road ran.
func road_is_gone() -> bool:
	return road in [Road.GONE, Road.PASSED]


## All the doors of the corridor that is nothing but doors are shut.
func doors_are_shut() -> bool:
	return doors in [Side.WRONG, Side.PASSED]


func copy() -> FloorTwoPlaces:
	var other := (get_script() as GDScript).new() as FloorTwoPlaces
	other.road = road
	other.road_time = road_time
	other.upside = upside
	other.doors = doors
	other.sunk = sunk
	other.narrow = narrow
	other.walls = walls.duplicate()
	other.twist_times = twist_times.duplicate()
	other.exit_time = exit_time
	for id: String in rooms:
		other.rooms[id] = room(id).copy()
	return other
