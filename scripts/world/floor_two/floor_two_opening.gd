class_name FloorTwoOpening
extends RefCounted
## What happens once the player has come out of the elevator, and they have no say in it: they go slowly to the parapet and
## look about them while the narrator says his first words. Then they look up, and the storeys above turn and go dark one
## after another (`FloorTwoWell`). After that they are free, and he hardly speaks of his own accord any more.
##
## All in the hotel's own frame: x to the right, y ahead (metres), looks in degrees (yaw to the left, pitch up).

enum Part {WAITS, LISTENS, LOOKS_UP, WATCHES, COMES_BACK, OVER}

## The narrator says these now, one after the other; whoever lets him speak says when he is done (`has_spoken`).
signal speaks(lines: PackedStringArray)
## Their eyes are up in the well: now it may begin.
signal looks_up()
signal over()

const LINES: PackedStringArray = ["这里......好像很熟悉......", "记忆总是改头换面......", "也有可能是它搞的鬼......到处找找吧......"]
## So far before the doorway it begins, and where it ends: at the parapet, near enough to lean over it.
const BEGINS := 0.45
const STANDS := Vector2(0.05, 3.14)
## How fast they walk here, how soon they get going and stop (m/s, 1/s), and when they stand still for a moment on the way (seconds).
const WALKS := 0.74
const LEGS := 3.2
const HALTS := Vector2(2.3, 6.1)
## Where they look while they listen: from when on (seconds), yaw, pitch. The last holds until he is done.
const GAZES := [
	[0.0, 0.0, -4.0],
	[1.3, 27.0, 3.0],
	[5.0, -34.0, 1.0],
	[8.6, -5.0, -9.0],
	[10.2, 3.0, -31.0],
]
## Up into the well; it comes after the dark a little, storey by storey, and gives way when that has arrived.
const UP := Vector2(2.0, 57.0)
const UP_AT_LAST := Vector2(-3.0, 43.0)
const FOLLOWS := 5.6
## Of the way up so much is done when the first storey may go (degrees left).
const NEARLY_UP := 12.0
## Out in front of them again, and how long it stays quiet before they are free.
const AHEAD := Vector2(0.0, -3.0)
const COMES_TO := 2.0
## How stiff the neck is (1/s): it starts late and arrives softly.
const NECK := 2.3
const NECK_UP := 1.9
## Nobody waits longer than this for the narrator, nor for the well (seconds).
const WAITS_FOR_WORDS := 24.0
const WAITS_FOR_WELL := 16.0

var part := Part.WAITS
## Where they look (yaw, pitch), and how fast that changes.
var gaze := Vector2.ZERO
## How they walk (x to the right, y ahead, m/s).
var steps := Vector2.ZERO

var _time := 0.0
var _turning := Vector2.ZERO
var _spoken := false
var _well_is_done := false


func is_running() -> bool:
	return part != Part.WAITS and part != Part.OVER


## The player stands at `here`, looks to `look` and goes at `speed`: from the threshold on it takes them along.
func come(here: Vector2, look: Vector2, speed: Vector2) -> void:
	if part != Part.WAITS or here.y < BEGINS:
		return
	part = Part.LISTENS
	_time = 0.0
	gaze = Vector2(wrapf(look.x, -180.0, 180.0), look.y)
	steps = speed
	speaks.emit(LINES)


## The narrator has said his last word.
func has_spoken() -> void:
	_spoken = true


## Every storey is dark, and the player's own is lit again.
func well_is_done() -> void:
	_well_is_done = true


## For somebody who does not come out of the elevator, or who has seen it.
func skip() -> void:
	part = Part.OVER


func advance(here: Vector2, delta: float) -> void:
	if not is_running():
		return
	_time += delta
	match part:
		Part.LISTENS:
			if (_spoken and _time > float(GAZES[-1][0]) + 0.8) or _time > WAITS_FOR_WORDS:
				_go_on(Part.LOOKS_UP)
		Part.LOOKS_UP:
			if UP.y - gaze.y < NEARLY_UP:
				_go_on(Part.WATCHES)
				looks_up.emit()
		Part.WATCHES:
			if _well_is_done or _time > WAITS_FOR_WELL:
				_go_on(Part.COMES_BACK)
		Part.COMES_BACK:
			if _time > COMES_TO:
				_go_on(Part.OVER)
				steps = Vector2.ZERO
				over.emit()
				return
	_turn(_looks_to(), NECK if part == Part.LISTENS else NECK_UP, delta)
	_walk(here, delta)


func _go_on(to: Part) -> void:
	part = to
	_time = 0.0


func _looks_to() -> Vector2:
	match part:
		Part.LOOKS_UP:
			return UP
		Part.WATCHES:
			return UP.lerp(UP_AT_LAST, smoothstep(0.0, FOLLOWS, _time))
		Part.COMES_BACK:
			return AHEAD
	var to := AHEAD
	for row: Array in GAZES:
		if _time >= float(row[0]):
			to = Vector2(row[1], row[2])
	return to


## A neck: pulled to where it wants to look, and never past it.
func _turn(to: Vector2, stiff: float, delta: float) -> void:
	var gone := exp(-stiff * delta)
	var away := gaze - to
	var pull := (_turning + away * stiff) * delta
	_turning = (_turning - pull * stiff) * gone
	gaze = to + (away + pull) * gone


func _walk(here: Vector2, delta: float) -> void:
	var way := STANDS - here
	var stands_still := part == Part.LISTENS and _time > HALTS.x and _time < HALTS.y
	var fast := 0.0 if stands_still else minf(WALKS, way.length() * 1.6)
	steps = steps.lerp(way.normalized() * fast, 1.0 - exp(-LEGS * delta))
