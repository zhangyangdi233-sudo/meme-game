class_name FloorTwoWaySounds
extends "res://scripts/world/floor_two/floor_two_speakers.gd"
## What is heard on the way from the hotel into the maze: the storeys of the well as they turn and go dark, the two fire
## doors of the small lobby, its lamp, and the phone that buzzes on the steel cabinet there.

const KINDS := {
	"lets_go": [-3.0, 26.0], "turns_near": [-5.0, 9.0], "turns_far": [-6.0, 22.0], "goes_out": [-9.0, 9.0], "stands": [-8.0, 12.0],
	"below": [-7.0, 14.0], "cuts": [-13.0, 5.0], "strikes": [-14.0, 5.0], "handle": [-15.0, 2.2], "slam": [-5.0, 5.0], "lamp": [-19.0, 2.2],
	"phone_on_steel": [-13.0, 2.6], "lobby_hum": [-25.0, 2.0], "locked": [-13.0, 2.2],
}
## The storeys go one into the other, each three seconds long: so many sounds at once.
const AT_ONCE := 24
const STOREY := 3.0
## A storey this near is heard as something next to one, not as something in a shaft.
const IS_NEAR := 3
## The middle of a well, from the middle of its hall's near wall: the hotel's, whose hall lies at this node's origin.
const WELL := Vector3(0.0, 0.0, -6.05)
## Where the doors' locks are, and the lobby's lamp: in this node's own axes.
const DOORS := [Vector3(0.35, 1.0, -39.45), Vector3(-0.35, 1.0, -41.75)]
const LOBBY := Vector3(0.0, 2.2, -40.6)
## Behind a shut steel door this much is left, and nothing above this (Hz).
const SHUT_OUT := 0.14
const SHUT_CUTOFF := 420.0
## So far before the door the lobby's lamp begins to be heard (metres).
const HEARD_FROM := 14.0
## The phone buzzes this long, and this long it does not.
const BUZZES := Vector2(0.9, 0.7)

var _phone := Vector3.ZERO
var _rings := false
var _ring_time := 0.0
var _open := 0.0
var _clear := 0.0
## The player's ears have been here: until then nothing of the way is heard.
var _heard := false


func _init() -> void:
	name = "WaySounds"
	have(KINDS, AT_ONCE)


## What the well does (`FloorTwoWell.sounded`). `hall` is where its hall lies: the hotel's own, or the one the maze leads back into.
func in_the_well(what: StringName, storey: int, hall := Transform3D.IDENTITY) -> void:
	var kind := String(what)
	if kind == "turns":
		kind = "turns_near" if absi(storey) <= IS_NEAR else "turns_far"
	# Lower storeys are heavier: they turn with more of the house on them.
	var pitch := 1.0 + 0.018 * clampf(storey, -8.0, 12.0) if storey != 0 else randf_range(0.97, 1.03)
	sound(kind, hall * (WELL + Vector3(0.0, STOREY * storey + (1.6 if storey <= 0 else 0.2), 0.0)), pitch)


## `door` 0 is the one to the hotel, 1 the one to the maze.
func at_the_door(what: StringName, door: int) -> void:
	sound(String(what), LOBBY if what == &"lamp" else DOORS[door], randf_range(0.98, 1.02))


## The phone buzzes at that place, until it is told not to.
func ring_from(place: Vector3, rings: bool) -> void:
	_rings = rings
	_phone = place


## How far the lobby's first door stands open: what is behind it is heard through it.
func through_the_door(open: float) -> void:
	_open = open


## The ears are at `here`.
func hear(here: Vector3) -> void:
	_heard = true
	_clear = 1.0 if here.z < DOORS[0].z else smoothstep(0.0, 0.7, _open)
	if here.z < DOORS[0].z + HEARD_FROM:
		keep("lobby_hum", "hum", LOBBY, lerpf(SHUT_OUT, 1.0, _clear))
		muffle("hum", lerpf(SHUT_CUTOFF, FULL_HZ, _clear))


func _process(delta: float) -> void:
	if not _rings or not _heard:
		return
	var before := _ring_time
	_ring_time += delta
	if before == 0.0:
		sound("phone_on_steel", _phone, 1.0, linear_to_db(lerpf(SHUT_OUT, 1.0, _clear)))
	if _ring_time > BUZZES.x + BUZZES.y:
		_ring_time = 0.0
