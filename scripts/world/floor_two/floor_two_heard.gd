extends RefCounted
## What kind of place the maze is where somebody stands, for the ears (`HotelSounds.hear_in`): corridor, crossing, hall, well or
## room, whether its floor is wood, and the nearest pane with the rain on it. All of it by the plan. (No class_name: preload it.)

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")

const HALL := Rect2(-8.1, 0.0, 16.2, 10.2)
const WELL := Rect2(-3.35, 3.6, 6.7, 4.9)
const AT_THE_WELL := 1.3
const HALF_CROSSING := 0.8
## The panes there are: where (x, y, height), and the part of the plan they are heard in.
const PANES := [
	[Vector3(-5.0 * Plan.CELL - 0.8, 2.55 + 8.0 * Plan.CELL, 1.45), Rect2(-26.4, 40.5, 8.0, 5.0)],
	[Vector3(-4.0 * Plan.CELL, 2.55 + 3.0 * Plan.CELL - 0.8, 1.45), Rect2(-24.0, 16.9, 8.0, 5.0)],
	[Vector3(-1.0 * Plan.CELL, 2.55 + 6.0 * Plan.CELL - 0.8, 1.45), Rect2(-8.5, 32.2, 7.0, 4.0)],
	[Vector3(4.0 * Plan.CELL - 0.8, 2.55 + 2.0 * Plan.CELL, 1.45), Rect2(19.0, 10.4, 8.0, 5.0)],
	[Vector3(5.0 * Plan.CELL, 2.55 + 6.0 * Plan.CELL - 0.8, 1.45), Rect2(21.9, 32.2, 8.0, 5.0)],
	[Vector3(-5.0 * Plan.CELL, 2.55 - 0.8, 1.45), Rect2(-29.1, 1.6, 8.0, 5.0)],
]
## So far from a pane nothing of its rain is left (metres).
const REACH := 7.5

var kind := &"corridor"
var on_wood := false
var pane := Vector3.ZERO
var rain := 0.0


static func at(place: Vector2, room: String) -> RefCounted:
	var heard := new()
	if not room.is_empty():
		heard.kind = &"room"
		heard.on_wood = true
	elif HALL.has_point(place):
		var far := (place - place.clamp(WELL.position, WELL.end)).length()
		heard.kind = &"well" if far < AT_THE_WELL else &"hall"
	else:
		var from_middle := Vector2(
			absf(wrapf(place.x + Plan.CELL * 0.5, 0.0, Plan.CELL) - Plan.CELL * 0.5),
			absf(wrapf(place.y - 2.55 + Plan.CELL * 0.5, 0.0, Plan.CELL) - Plan.CELL * 0.5)
		)
		heard.kind = &"crossing" if maxf(from_middle.x, from_middle.y) < HALF_CROSSING else &"corridor"
	for row: Array in PANES:
		if (row[1] as Rect2).has_point(place):
			heard.pane = row[0]
			heard.rain = clampf(1.0 - (place - Vector2(heard.pane.x, heard.pane.y)).length() / REACH, 0.0, 1.0)
			heard.rain *= heard.rain
	return heard
