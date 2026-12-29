class_name ElevatorRideEyes
extends RefCounted
## The crimson eyes on the car's surfaces while the hand lies on the lens: where they are laid, and how each of them
## looks at a moment. They are drawn by `shaders/elevator_ride_eye.gdshader`.
## An eye is placed by where it stands in the camera's picture, thrown from the lens onto its wall, and laid down along
## that wall. The camera hangs then as the slap left it.

## The surfaces: the plane (`axis` at `at`), the way its horizontal runs, and how far an eye lies down on it: 0 faces the
## lens, 1 lies flat on the wall.
const WALLS := {
	&"left": {"axis": Vector3.AXIS_X, "at": 0.742, "along": Vector3(0.0, 0.0, 1.0), "flat": 0.55},
	&"right": {"axis": Vector3.AXIS_X, "at": -0.495, "along": Vector3(0.0, 0.45, -0.9), "flat": 0.12},
	&"door": {"axis": Vector3.AXIS_Z, "at": -0.180, "along": Vector3(-1.0, 0.0, 0.0), "flat": 0.6},
	&"front": {"axis": Vector3.AXIS_Z, "at": -0.290, "along": Vector3(-1.0, 0.0, 0.0), "flat": 0.6},
}
## One row is a pair of eyes: its wall, where it stands in the picture (the middle is 0, 0 and the upper right corner 1, 1),
## its size, how many degrees it is off its wall's horizontal, when it opens (seconds after ElevatorRide.OPEN), and
## whether only its left (-1) or right (1) eye is there. The largest pair is split over two walls, the hand between them.
enum { WALL, ACROSS, UP, SIZE, TILT, OPENS, WHICH }
const EYES := [
	[&"right", 0.765, 0.80, 0.040, -10.0, 0.0, 0],
	[&"front", 0.33, 0.895, 0.034, 0.0, 0.24, 0],
	[&"left", -0.755, -0.19, 0.072, -4.0, 0.40, 0],
	[&"door", 0.028, 0.55, 0.041, -14.0, 0.52, -1],
	[&"door", 0.245, 0.42, 0.041, -14.0, 0.52, 1],
	[&"right", 0.81, -0.30, 0.062, -32.0, 0.58, 0],
	[&"left", -0.62, -0.62, 0.046, 0.0, 0.62, 0],
	[&"left", -0.80, 0.83, 0.044, 0.0, 0.66, 0],
	[&"left", -0.735, 0.34, 0.160, 4.0, 0.72, -1],
	[&"right", 0.785, 0.35, 0.142, -24.0, 0.72, 1],
]
## An eye larger than this is one of the largest pair.
const BIG := 0.1
## How far the characters round an eye reach in the end; 1 is no farther than its lids.
const WIDE := 2.3
## When a row blinks (four pictures) and when its eyes dart aside (three pictures, to this side), in seconds after he
## reached. The largest pair never blinks.
const BLINKS := {0: [2.80], 1: [3.04], 2: [3.20, 4.72], 5: [4.16], 7: [4.40]}
const BLINK := [0.3, 0.0, 0.5, 0.9]
const DARTS := {0: [2.40, 1.0], 1: [2.72, -1.0], 2: [2.80, 1.0], 5: [3.12, -1.0], 6: [3.04, 1.0], 7: [3.20, -1.0]}
## Before they turn to the camera the eyes look here in the picture: at him.
const HE_STANDS := Vector2(0.12, -0.62)
## How the slap left the camera (ElevatorRide.askew), and the shape of its picture.
const CAMERA := Vector3(1.0, -1.6, 4.0)
const SHAPE := 4.0 / 3.0


## Every eye with its place: `centre` on the wall, `right` and `down` as long as half the eye's unit there, and for the
## part of it that faces the lens its `spot` and `axes` in the picture and its `wall` as a plane. The largest come first.
static func laid() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for row in EYES.size():
		var sides: Array = [EYES[row][WHICH]] if EYES[row][WHICH] != 0 else [-1, 1]
		for side: int in sides:
			all.append(_lay(row, side))
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["size"] > b["size"] if a["size"] != b["size"] else a["seed"] < b["seed"])
	return all


## The camera's frame as the eyes were laid for it: right and up as long as half its picture at 1 m, ahead, and the lens.
static func frame() -> Projection:
	var camera := ElevatorRide.place_of_camera(CAMERA)
	var half := tan(deg_to_rad(ElevatorRide.LOOK_FOV * 0.5))
	var right := camera.basis.x * half * SHAPE
	var up := camera.basis.y * half
	var ahead := -camera.basis.z
	return Projection(
		Vector4(right.x, right.y, right.z, 0.0), Vector4(up.x, up.y, up.z, 0.0),
		Vector4(ahead.x, ahead.y, ahead.z, 0.0), Vector4(camera.origin.x, camera.origin.y, camera.origin.z, 1.0))


## How `eye` is at `at` seconds after he reached, in the camera's picture number `picture`; empty while it is shut.
static func seen(eye: Dictionary, at: float, picture: int) -> Dictionary:
	var size: float = eye["size"]
	var large := size > BIG
	var opened := clampf((at - ElevatorRide.OPEN - float(eye["opens"]) + 0.08) / (0.40 if large else 0.24), 0.0, 1.0)
	if opened <= 0.0:
		return {}
	var turned := ElevatorRide.ease_between(at - ElevatorRide.LOCK + 0.08, 0.10)
	var grown := ElevatorRide.ease_between(at - ElevatorRide.LOCK - 0.10, 0.75)
	var way: Vector2 = eye["to_him"]
	var follows := (1.0 - turned) * (0.34 if large else 0.30) / maxf(way.length(), 0.4)
	var seed_number: int = eye["seed"]
	var tremble := sin(picture * 1.7 + seed_number * 2.1) * 0.012
	var lid := 1.0
	for moment: float in BLINKS.get(seed_number >> 1, []):
		var since := roundi((at - moment) * ElevatorRide.PICTURES_PER_SECOND)
		if since >= 0 and since < BLINK.size():
			lid = BLINK[since]
	var dart: Array = DARTS.get(seed_number >> 1, [99.0, 0.0])
	var darted := roundi((at - float(dart[0])) * ElevatorRide.PICTURES_PER_SECOND)
	var aside := 0.20 * float(dart[1]) if darted >= 0 and darted <= 2 and at <= ElevatorRide.LOCK - 0.1 else 0.0
	return {
		"look": Vector2((way.x * follows + tremble + aside) * float(eye["mirrored"]), -way.y * follows + tremble * 0.6),
		"lid": (0.68 + 0.10 * turned if large else 0.60 + 0.04 * turned) * ElevatorRide.ease_between(opened * 1.25 - 0.25) * lid,
		"pupil": 1.0 + grown * (0.24 if large else 0.08),
		"wide": WIDE * (0.52 + 0.26 * ElevatorRide.ease_between(opened) + 0.22 * ElevatorRide.ease_between(at - ElevatorRide.LOCK, ElevatorRide.STARE)),
		"strength": ElevatorRide.ease_between(opened * 2.0),
	}


static func _lay(row: int, side: int) -> Dictionary:
	var eye: Array = EYES[row]
	var wall: Dictionary = WALLS[eye[WALL]]
	var size: float = eye[SIZE]
	var normal := Vector3.ZERO
	normal[wall["axis"]] = 1.0
	var middle := Vector2(eye[ACROSS], eye[UP])
	var centre := _on_wall(wall, middle)
	var along := (wall["along"] as Vector3).normalized()
	var up := along.cross(normal)
	if _seen_at(centre + up * 0.01).y < _seen_at(centre).y:
		up = -up
	var tilt := deg_to_rad(eye[TILT])
	var right := along * cos(tilt) + up * sin(tilt)
	var down := along * sin(tilt) - up * cos(tilt)
	var shown := _seen_at(centre + right * 0.01) - _seen_at(centre)
	var angle := tilt if float(wall["flat"]) < 0.2 else atan2(shown.y, shown.x)
	var way := Vector2(cos(angle), sin(angle))
	var apart := 0.0 if eye[WHICH] != 0 else side * size * 1.84
	var spot := middle + Vector2(apart * way.x, apart * way.y * SHAPE)
	var place := _on_wall(wall, spot)
	var axes := Vector4(way.x * size, way.y * size * SHAPE, way.y * size, -way.x * size * SHAPE)
	return {
		"centre": place,
		"right": _fitted(place, right * _length_there(wall, spot, way, size), spot, Vector2(axes.x, axes.y), 1.46),
		"down": _fitted(place, down * _length_there(wall, spot, Vector2(way.y, -way.x), size), spot, Vector2(axes.z, axes.w), 0.6),
		"spot": spot,
		"axes": axes,
		"wall": Vector4(normal.x, normal.y, normal.z, wall["at"]),
		"flat": wall["flat"],
		"mirrored": -side,
		"opens": eye[OPENS],
		"size": size,
		"seed": row * 2 + (1 if side > 0 else 0),
		"to_him": Vector2(HE_STANDS.x - spot.x, (HE_STANDS.y - spot.y) * 0.75),
		"columns": roundf(clampf(size * 200.0 + 24.0, 30.0, 56.0)),
		"large": clampf((size - 0.05) / 0.06, 0.0, 1.0),
	}


## The camera's lens bends its picture: how much farther out a place in the picture lies before the lens.
static func _bend(at: Vector2) -> float:
	return (1.0 + 0.30 * (at.x * at.x + at.y * at.y * 0.5625) * 0.64) / 1.24


static func _before_lens(at: Vector2) -> Vector2:
	var half := tan(deg_to_rad(ElevatorRide.LOOK_FOV * 0.5))
	return Vector2(at.x * half * SHAPE, at.y * half) * _bend(at)


static func _on_wall(wall: Dictionary, at: Vector2) -> Vector3:
	var camera := ElevatorRide.place_of_camera(CAMERA)
	var before := _before_lens(at)
	var way := -camera.basis.z + camera.basis.x * before.x + camera.basis.y * before.y
	var axis: int = wall["axis"]
	return camera.origin + way * ((float(wall["at"]) - camera.origin[axis]) / way[axis])


static func _seen_at(place: Vector3) -> Vector2:
	var before := ElevatorRide.place_of_camera(CAMERA).affine_inverse() * place
	return Vector2(before.x, before.y) / -before.z


## How long one unit of the eye is on the wall there, along `way` in the picture.
static func _length_there(wall: Dictionary, spot: Vector2, way: Vector2, size: float) -> float:
	var little := Vector2(way.x, way.y * SHAPE) * 0.004
	return (_on_wall(wall, spot + little) - _on_wall(wall, spot - little)).length() / 0.008 * size


## Stretches a side of the eye until its two ends, `reach` units out, are as far apart in the picture as they should be.
static func _fitted(place: Vector3, side: Vector3, spot: Vector2, axis: Vector2, reach: float) -> Vector3:
	var should := (_before_lens(spot + axis * reach) - _before_lens(spot - axis * reach)).length()
	for round_number in 4:
		side *= should / (_seen_at(place + side * reach) - _seen_at(place - side * reach)).length()
	return side
