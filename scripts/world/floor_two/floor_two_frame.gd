class_name FloorTwoFrame
extends RefCounted
## What is seen through a frame made with one's hands on floor two: a pyramid that begins at the eye and gets as wide as the look
## does. Where it meets a wall that gives way (`FloorTwoPassage`), it is the opening.
##
## Places are in the plan's axes: x to the right, y ahead, z up.

## The eye it is held with, as a camera has it: x to its right, y up, z back.
var eye := Transform3D.IDENTITY
## How far it reaches a metre ahead of that eye: to the left and down, to the right and up.
var low := Vector2.ZERO
var high := Vector2.ZERO


## What is seen from `at` through `frame` (0 to 1 from the picture's upper left corner) of a picture `fov` degrees high.
static func seen_from(at: Transform3D, frame: Rect2, fov: float, aspect: float) -> FloorTwoFrame:
	var made: FloorTwoFrame = new()
	made.eye = at
	var reach := tan(deg_to_rad(fov * 0.5))
	made.low = Vector2((2.0 * frame.position.x - 1.0) * aspect, 1.0 - 2.0 * frame.end.y) * reach
	made.high = Vector2((2.0 * frame.end.x - 1.0) * aspect, 1.0 - 2.0 * frame.position.y) * reach
	return made


## Where its edges meet an upright wall, in the wall's own axes (x across it, y up), corner by corner as above. `wall`
## looks through it along y. `narrower`: by so much of its height each edge is drawn in. A corner that looks past the wall
## lies far out on it. None if it was held behind the wall.
func on_wall(wall: Transform3D, narrower: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	var to_wall := wall.affine_inverse() * eye
	if to_wall.origin.y > -0.02:
		return found
	var sees := reach(narrower)
	for corner: Vector2 in [Vector2(sees.position.x, sees.end.y), sees.end, Vector2(sees.end.x, sees.position.y), sees.position]:
		var way := to_wall.basis * Vector3(corner.x, corner.y, -1.0)
		var met := to_wall.origin - way * (to_wall.origin.y / maxf(way.y, 0.02))
		found.append(Vector2(met.x, met.z))
	return found


## How far it reaches a metre ahead of its eye, `narrower` by so much of its height at every edge.
func reach(narrower: float) -> Rect2:
	var by := Vector2.ONE * narrower * (high.y - low.y)
	return Rect2(low + by, high - low - by * 2.0)
