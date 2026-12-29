class_name FloorTwoPortal
extends RefCounted
## A portal on floor two: an upright rectangle that stands free in the way, between two looks of one and the same place (`FloorTwoLooks`). Seen through it
## the floor is in the other look, and whoever goes through it is in that from then on, from either side and as often as they like. For whoever is in neither
## of the two it is not there. More of them may stand behind, before and across each other.
##
## Places are in the plan's axes: x to the right, y ahead, z up.

## The one the key opens is as large as a door.
const SIZE := Vector2(1.36, 2.04)
## A look or a step goes through so many of them (as `shaders/floor_two_looks.gdshaderinc` has it).
const DEEP := 5
## So long it takes to open.
const OPENS := 0.24

var middle := Vector3.ZERO
## From its middle to its right edge, and to its upper one.
var right := Vector3.ZERO
var up := Vector3.ZERO
## The look on the side it was opened from, and the one that was seen in it.
var before := 0
var behind := 0
## The place it was opened for, if that is wrong on this side of it and right on the other.
var place := ""
## So many seconds ago it was opened, and hung.
var age := 0.0
var hung := -1.0
## The hands had made one that nobody gets through: it is as large as the key's instead.
var was_too_small := false


## One whose middle is at `at`, square to the way `through` it, which goes through it.
static func across(at: Vector3, through: Vector2, large: Vector2) -> FloorTwoPortal:
	var made: FloorTwoPortal = new()
	made.middle = at
	made.right = Vector3(through.y, -through.x, 0.0).normalized() * large.x * 0.5
	made.up = Vector3(0.0, 0.0, large.y * 0.5)
	return made


func size() -> Vector2:
	return Vector2(right.length(), up.length()) * 2.0


## The way through it from the side it was opened from, on the floor.
func way() -> Vector2:
	return Vector2(-right.y, right.x).normalized()


## The look on its other side for whoever comes to it in this one, or this one if it is none of its two.
func other(look: int) -> int:
	return behind if look == before else (before if look == behind else look)


## How far on the way from one place to another it is gone through, above 0 and up to 1, or INF.
func met_at(from: Vector3, to: Vector3) -> float:
	var through := right.cross(up)
	var along := (to - from).dot(through)
	if absf(along) < 1e-9:
		return INF
	var share := (middle - from).dot(through) / along
	if share <= 0.0 or share > 1.0:
		return INF
	var off := from.lerp(to, share) - middle
	return share if absf(off.dot(right)) <= right.length_squared() and absf(off.dot(up)) <= up.length_squared() else INF


## How far to the right of its middle, before it (y, below zero) and above it a place is.
func seen_from(at: Vector3) -> Vector3:
	var off := at - middle
	var ahead := way()
	return Vector3(off.dot(right.normalized()), off.x * ahead.x + off.y * ahead.y, off.z)


## Whether another one hangs where this one does.
func is_on(another: FloorTwoPortal) -> bool:
	var off := another.middle - middle
	return Vector2(off.x, off.y).length() < 0.8 and absf(way().dot(another.way())) > 0.9


## Its corners, upper left, upper right, lower right, lower left.
func corners() -> PackedVector3Array:
	return PackedVector3Array([middle - right + up, middle + right + up, middle + right - up, middle - right - up])


## The look one is in after a straight way from one place to another that began in `look`.
static func look_after(look: int, portals: Array[FloorTwoPortal], from: Vector3, to: Vector3) -> int:
	var at := 0.0
	for step in DEEP:
		var next := INF
		var goes_to := look
		for portal in portals:
			if portal.other(look) == look:
				continue
			var met := portal.met_at(from, to)
			if met > at and met < next:
				next = met
				goes_to = portal.other(look)
		if goes_to == look:
			return look
		look = goes_to
		at = next
	return look
