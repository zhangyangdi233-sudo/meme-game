class_name ElevatorRide
extends RefCounted
## The ride from the dream's elevator to floor two, as the car's security camera takes it: what stands where at each
## moment. It draws nothing and sounds nothing (`elevator_ride_view.gd` shows it, `elevator_ride_sound.gd` sounds it).
## Places are the car's own (`elevator_car.gd`): x across the doorway, y up, z out of it, the car at z < 0, in metres.
## The ride is a list of PARTS: pictures the player may walk in, with a black between them. Each black brings him nearer
## the camera; the last time he puts his palm on its lens. Then the doors open on floor two, and he comes back for the camera and takes it off the wall
## (planner, 2026-12-26): the ride is over with it in his hand (`elevator_ride_taking.gd` goes on from there).
## A ride that is told (`tell`) has more blacks, and in five of them somebody writes (`ElevatorRidePage`): each goes on once the player has turned its page.
## Two days of a diary are told over its pictures (`ElevatorRideDiary`): under the eyes, and while the camera is taken (planner, 2026-12-27).
## The camera takes PICTURES_PER_SECOND. The hand, the eyes and their sounds go by its pictures, so that what is seen and
## what is heard come together.

## A sound to be made now, by its name in `ElevatorRideSound`, and how strong. `hum` keeps on at its strength; `cut` ends
## everything that still sounds but the hum.
signal sounded(sound: StringName, strength: float)

const Page := preload("res://scripts/world/elevator_ride_page.gd")
const Diary := preload("res://scripts/world/elevator_ride_diary.gd")
const PICTURES_PER_SECOND := 12.5
## The camera: its lens in the rear corner under the ceiling, where it looks (degrees, yaw from the doors), how wide.
const LENS := Vector3(-0.352, 2.255, -1.372)
const LOOK_YAW := 25.0
const LOOK_PITCH := -39.0
const LOOK_FOV := 88.0

## Where he may walk (x, z), clear of the walls.
const ROOM_LOW := Vector2(-0.22, -1.21)
const ROOM_HIGH := Vector2(0.47, -0.47)
const FLOOR_Y := 0.022
## One of his steps, as long as in the model's own walk.
const STEP := 0.451
const WALK_SPEED := 0.85

## The hand (seconds from when he reaches). HIT: it slaps the lens. SLIPS: [when, how long, how far] it slides. DUSK: the
## lamp is covered and the camera goes over to night vision. OPEN: the first eyes open. LOCK: all of them turn to the
## camera, and stare for STARE. The hand's own movement is the clip `slap` of its model, made from the same HIT and SLIPS
## (`source_assets/elevator_ride_v1`): whoever changes them here has to make it anew.
const HIT := 0.24
## So long after it has hit the glass the palm is heard lying on it.
const RUBS_AFTER := 0.10
const SLIPS := [[0.96, 0.08, 0.0046], [1.44, 0.08, 0.0036], [2.00, 0.40, 0.0053]]
const SLIDE := 0.0135
const DUSK := 1.60
const OPEN := 2.08
const LOCK := 3.52
const STARE := 1.72
## The lens's glass is this far before it. REST is where the hand lies on the glass in the end, and so its print: the
## wrist's place, its roll in degrees, and its size.
const GLASS := 0.095
const REST_PLACE := Vector2(0.003, -0.0790)
const REST_ROLL := -8.0
const REST_SIZE := 0.83

## He takes the camera off the wall (seconds from when he reaches for it): where he stands for it and how high on his toes, how fast he comes there, WRENCHES:
## he pulls at it [when, how far that turns it (yaw, pitch, roll in degrees)], and OFF: it comes away from the wall. His palm lies on the glass from HIT on, as it
## did before, and does not slip: his hand's clip is held at HOLDS.
const TAKES_FROM := Vector2(-0.19, -1.09)
const TAKES_RISE := 0.14
const COMES_SPEED := 1.05
const WRENCHES := [[0.48, Vector3(-6.0, 3.0, -8.0)], [0.80, Vector3(9.0, -5.0, 13.0)]]
const HOLDS := 0.88
const OFF := 1.04

const DOORS_SECONDS := 2.05
## How strongly the car hums on its way.
const HUMS := 0.55
## Near the lens, in the blacks between and before the open doors the car hums this much: it is hardly heard, but the hand's recordings have a room round
## them, and between two of them there must not be nothing at all. Under the palm it is lower still.
const HUMS_NEAR := 0.16
const HUMS_UNDER_PALM := 0.10
## How far each of the small steps turns him that he makes on the spot (degrees).
const TURN_STEP := 62.0
## He takes on the speed he wants at this rate (1/s).
const QUICKENS := 9.0
## The picture tears this long before the signal is lost, and after.
const TEARS_BEFORE := 0.11
const TEARS_AFTER := 0.16
## From when the keys move him until this moment, a player who has not moved him yet is shown them.
const KEYS_UNTIL := 3.0
const PARTS: Array[Dictionary] = [
	{"name": &"stroll", "seconds": 3.4, "black": false},
	{"name": &"first_black", "seconds": 1.0, "black": true},
	{"name": &"nearer", "seconds": 2.3, "black": false},
	{"name": &"second_black", "seconds": 1.2, "black": true},
	{"name": &"under_the_lens", "seconds": 2.62, "black": false},
	{"name": &"hand", "seconds": LOCK + STARE, "black": false},
	{"name": &"last_black", "seconds": 0.7, "black": true},
	{"name": &"arrival", "seconds": 3.05, "black": false},
	{"name": &"comes_back", "seconds": 1.9, "black": false},
	{"name": &"takes", "seconds": OFF, "black": false},
]
const TOLD: Array[Dictionary] = [
	{"name": &"stroll", "seconds": 3.4, "black": false},
	{"name": &"first_black", "seconds": 1.0, "black": true, "page": &"institution"},
	{"name": &"turned_away", "seconds": 1.6, "black": false},
	{"name": &"next_black", "seconds": 0.8, "black": true, "page": &"others"},
	{"name": &"nearer", "seconds": 2.3, "black": false},
	{"name": &"third_black", "seconds": 0.8, "black": true, "page": &"medicine"},
	{"name": &"in_the_corner", "seconds": 1.5, "black": false},
	{"name": &"fourth_black", "seconds": 0.8, "black": true, "page": &"dangerous"},
	{"name": &"waits", "seconds": 1.8, "black": false},
	{"name": &"second_black", "seconds": 1.2, "black": true, "page": &"needed"},
	{"name": &"under_the_lens", "seconds": 2.62, "black": false},
	{"name": &"hand", "seconds": LOCK + STARE, "black": false},
	{"name": &"last_black", "seconds": 0.9, "black": true},
	{"name": &"wakes", "seconds": WAKES, "black": false},
	{"name": &"arrival", "seconds": 3.05, "black": false},
	{"name": &"comes_back", "seconds": 1.9, "black": false},
	{"name": &"takes", "seconds": OFF, "black": false},
]
## While the diary's first day is told the eyes open and look about this much more slowly, from a moment after the first until just before they lock.
const TOLD_PACE := 0.21
const TOLD_FROM := OPEN + 0.08
const TOLD_UNTIL := LOCK - 0.16
## The swell under them ends with their stare: so long before they lock it begins.
const SWELLS_BEFORE := LOCK - OPEN
## In a ride that is told they stare this long, so that the page that falls apart (`ElevatorRideBroken`) can be seen: from a moment after they have locked
## what is left of the stare goes so much more slowly. `sound_swell_told.res` is as long as that.
const STARES_TOLD := 3.4
const STARES_FROM := LOCK + 0.10
const STARE_PACE := (LOCK + STARE - STARES_FROM) / (STARES_TOLD - (STARES_FROM - LOCK))
## In a ride that is told he stands behind the shut doors this long before they open.
const WAKES := 1.9
const STROLL_PART := 0
## The ways he goes by himself when no key is pressed (x, z).
const STROLL_PATH: Array[Vector2] = [Vector2(0.36, -0.60), Vector2(0.33, -1.10), Vector2(0.13, -0.52)]
const STROLL_WAIT := 0.5
const NO_PATH: Array[Vector2] = []

var time := 0.0
## The number of the camera's picture, and whether it is one that has not been shown yet.
var picture := 0
var fresh := false
var finished := false
## Floor two is there to be put before the doors. Until it is the car goes on travelling, with him walking about in it.
var floor_ready := true

## What is being written in this black, or null; and the day of the diary that is told, and for how long.
var page: Page
var day := &""
var told_for := 0.0

var doors := 0.0
## The number that is lit, or 0 to leave it as it was.
var floor_number := 0
var black := false
var glitch := 0.0
var gain := 1.0
## Seconds since he reached for the lens, or 0.
var palm := 0.0
## The print on the glass: how strong it is, how much of its slide shows, and how far above its last place it still is.
var smudge := 0.0
var trail := 0.0
var raised := 0.0
## The lamp's light in the car and on the hand, the camera's own infrared, night vision, and the eyes: seconds since he
## reached once they are open, and how torn their characters are.
var lamp := 1.0
var lit := 1.0
var infrared := 0.0
var night := 0.0
var eyes := 0.0
var tear := 0.0
## The camera knocked askew: yaw, pitch and roll in degrees.
var askew := Vector3.ZERO

## Him: where he stands, his heading in degrees (0 looks out of the doors), his speed, and his pose.
var x := 0.12
var z := -0.80
var heading := 0.0
var speed_x := 0.0
var speed_z := 0.0
## His walk in half turns (one step is PI), how much of it shows, how far he leans (forward, aside; degrees), how far he
## stands on his toes, how much his head is thrown back, and the moment his breath stopped at, or -1.
var walked := 0.0
var gait := 0.0
var lean := Vector2.ZERO
var rise := 0.0
var lifted := 0.0
var still_at := -1.0

var _parts := PARTS
var _part := -1
var _part_time := 0.0
var _count := 0
var _shock := 0.0
var _leg := 0
var _idle := 0.0
var _touched := false
var _doors_sounded := false
var _silent := false
var _hum := 0.0
## This ride was broken off once and goes on: its scares are behind him.
var _resumed := false
## The picture has just come up out of the player's own sight, and is torn still.
var _cut_in := false
## How the camera hung when he reached for it the last time.
var _hung := Vector3.ZERO


## Makes it a ride with everything that is to be read. Before it begins.
func tell() -> void:
	_parts = TOLD


func is_told() -> bool:
	return _parts == TOLD


## The player wants to go on from what is written there.
func turn_page() -> void:
	if page != null:
		page.turn()


## The doors have shut before the player's own eyes, and the camera's picture comes up: he stands at `at` (x, z) and faces `towards` (degrees), and the car
## is on its way.
func stands(at: Vector2, towards: float) -> void:
	x = clampf(at.x, ROOM_LOW.x, ROOM_HIGH.x)
	z = clampf(at.y, ROOM_LOW.y, ROOM_HIGH.y)
	heading = towards
	_cut_in = true
	_enter(STROLL_PART)
	_set_hum(HUMS)


## He has been in it for a while: the doors are shut, it is on its way, and what his hand did to the camera and its glass is
## done.
func be_on_the_way() -> void:
	var done := ElevatorRide.new()
	done.skip()
	askew = done.askew
	smudge = 1.0
	_resumed = true
	_enter(STROLL_PART)
	_set_hum(HUMS)


## Moves the ride on. `wish` is where the player wants him to go, each from -1 to 1: x to the car's left, y to its doors.
func advance(delta: float, wish: Vector2) -> void:
	if _part < 0:
		_enter(0)
	time += delta
	told_for += delta
	if page != null and not _silent:
		_write(delta)
	else:
		_part_time += delta * _pace()
	if awaits_floor():
		# This part does not come to its end, where the picture tears, before the floor is there.
		_part_time = minf(_part_time, float(_parts[_part]["seconds"]) - TEARS_BEFORE - 0.001)
	_run(delta, wish)
	if _part_time >= float(_parts[_part]["seconds"]) and not finished:
		if _part + 1 < _parts.size():
			_enter(_part + 1)
		else:
			finished = true
	glitch = _torn()
	var now := floori(time * PICTURES_PER_SECOND)
	fresh = now != picture
	picture = now


func part() -> StringName:
	return _parts[maxi(_part, 0)]["name"]


## The doors are shut and floor two is not there yet.
func awaits_floor() -> bool:
	return not floor_ready and part() == (&"waits" if is_told() else &"stroll")


## It is time to show the player the keys that move him: they do by now, and the player has not moved him yet.
func asks_for_keys() -> bool:
	return not _touched and part() == &"stroll" and time < KEYS_UNTIL


## How strongly the car hums now.
func hums() -> float:
	return _hum


## How long there has been nothing but black, and what is written in it (seconds), 0 in a picture.
func black_for() -> float:
	return _part_time + (page.time if page != null else 0.0) if black else 0.0


## The doors are shut: nobody sees what stands outside.
func sealed() -> bool:
	return doors <= 0.0


## Goes to just before the doors open on floor two, without a sound. Floor two has to be there. In a ride that goes on there
## is nothing to leave out: it arrives, and the picture does not jump.
func skip() -> void:
	var arrives := _parts.find_custom(func(one: Dictionary) -> bool: return one["name"] == &"arrival")
	if _part >= arrives or not floor_ready:
		return
	if _resumed:
		_enter(arrives)
		return
	_silent = true
	while _part < arrives:
		advance(1.0 / 30.0, Vector2.ZERO)
	_silent = false
	fresh = true
	sounded.emit(&"cut", 0.0)
	sounded.emit(&"hum", _hum)


## The camera's place in the car, with what the hand did to it.
func camera_place() -> Transform3D:
	return place_of_camera(askew)


static func place_of_camera(turned: Vector3) -> Transform3D:
	var yaw := deg_to_rad(LOOK_YAW + turned.x)
	var pitch := deg_to_rad(LOOK_PITCH + turned.y)
	var roll := deg_to_rad(turned.z)
	var ahead := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var level_up := Vector3(-sin(yaw) * sin(pitch), cos(pitch), -cos(yaw) * sin(pitch))
	var level_right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var right := level_right * cos(roll) - level_up * sin(roll)
	var up := level_up * cos(roll) + level_right * sin(roll)
	return Transform3D(Basis(right, up, -ahead), LENS)


## The hand at `at` seconds after he reached: `near` (0 beside his shoulder, 1 on the glass), `pressed` (how flat it
## lies), `tug` (how taut before a slip), `slid` (0 to 1), `jolt` (the knock dying down, picture by picture), `flex`
## (the glass giving way), `blur` (how far out of focus) and `held` (how much of it holds to the glass).
static func reach(at: float) -> Dictionary:
	var near := clampf(at / HIT, 0.0, 1.0)
	var hit := at >= HIT - 0.000001
	var pressed := 0.40 + 0.60 * ease_between(at - HIT, 0.24) if hit else 0.0
	var slid := 0.0
	var tug := 0.0
	for slip: Array in SLIPS:
		var pictures := (at - float(slip[0])) * PICTURES_PER_SECOND + 1.0
		var goes := pictures >= 0.99
		var gone := 1.0 - pow(1.0 - clampf(pictures / (float(slip[1]) * PICTURES_PER_SECOND + 1.0), 0.0, 1.0), 1.7) if goes else 0.0
		slid += float(slip[2]) * gone
		if not goes:
			tug += pow(clampf(1.0 + pictures / 5.0, 0.0, 1.0), 2.0)
		elif float(slip[1]) > 0.2:
			tug += 0.8 * clampf(1.2 - gone, 0.0, 1.0)
		else:
			tug += -0.45 * pow(-0.5, roundf(pictures) - 1.0)
	var holds := pressed * (1.0 - 0.25 * clampf(tug, 0.0, 1.0))
	return {
		"near": near,
		"pressed": pressed,
		"tug": tug,
		"slid": slid / SLIDE,
		"jolt": pow(-0.5, roundf((at - HIT) * PICTURES_PER_SECOND)) if hit else 0.0,
		"flex": exp((HIT - at) * 11.0) if hit else 0.0,
		"blur": 0.30 - 0.13 * pressed if hit else 0.35 + 0.30 * near,
		"held": 0.35 + 0.65 * holds if near >= 1.0 else 0.95 * near,
	}


## 0 to 1 over `span`, with soft ends.
static func ease_between(value: float, span: float = 1.0) -> float:
	var at := clampf(value / span, 0.0, 1.0)
	return at * at * (3.0 - 2.0 * at)


## One step of writing. The black goes on as any other once the page is turned.
func _write(delta: float) -> void:
	page.advance(delta)
	for key in page.struck:
		_sound(key)
	if page.over():
		page = null


## How fast the hand's part goes on: while the first day is told, slowly.
func _pace() -> float:
	if not is_told() or part() != &"hand":
		return 1.0
	if _part_time >= STARES_FROM:
		return STARE_PACE
	return TOLD_PACE if _part_time >= TOLD_FROM and _part_time < TOLD_UNTIL else 1.0


func _tell(which: StringName) -> void:
	day = which
	told_for = 0.0


func _enter(index: int) -> void:
	_part = index
	_part_time = 0.0
	_count = 0
	black = _parts[index]["black"]
	page = Page.new(_parts[index]["page"]) if _parts[index].has("page") and not _silent else null
	match part():
		&"stroll":
			_leg = 0
			_idle = 0.0
			doors = 0.0
		&"first_black", &"second_black", &"next_black", &"third_black", &"fourth_black":
			_set_hum(HUMS_NEAR)
		&"turned_away":
			_place(-0.12, -0.49, -4.0)
			_set_hum(HUMS)
		&"in_the_corner":
			_place(0.43, -0.52, 47.0)
			_set_hum(HUMS)
		&"waits":
			_place(0.14, -0.86, 0.0)
			heading = _off_lens()
			_set_hum(HUMS)
		&"nearer":
			var on_toes := 0.08 * clampf((-0.98 - z) / 0.23, 0.0, 1.0)
			_place(clampf(lerpf(x, -0.10, 0.7), -0.16, 0.04), maxf(ROOM_LOW.y, minf(z - 0.22, -1.02)), 0.0)
			rise = on_toes
			_set_hum(HUMS)
		&"under_the_lens":
			_place(-0.215, -1.165, 3.0)
			rise = 0.16
			still_at = 0.0
			_sound(&"cloth")
		&"last_black":
			_sound(&"cut")
			_set_hum(0.0)
			palm = 0.0
			lamp = 1.0
			lit = 1.0
			infrared = 0.0
			night = 0.0
			trail = 0.0
			eyes = 0.0
			tear = 0.0
			_shock = 0.0
			_tell(&"")
		&"wakes":
			gain = 1.20
			smudge = 1.95
			_place(0.12, -0.50, 0.0)
			floor_number = 2
			_set_hum(HUMS_NEAR)
			_tell(Diary.SECOND)
		&"arrival":
			if not _resumed and not is_told():
				gain = 1.20
				smudge = 1.95
				_place(0.12, -0.50, 0.0)
			floor_number = 2
			_doors_sounded = false
			_leg = 0
			_idle = 0.0
			_set_hum(HUMS_NEAR)
		&"comes_back":
			doors = 1.0
			_hung = askew
		&"takes":
			_sound(&"sleeve")


func _run(delta: float, wish: Vector2) -> void:
	match part():
		&"stroll":
			_go(delta, wish, STROLL_PATH, STROLL_WAIT, WALK_SPEED)
		&"first_black", &"next_black", &"third_black", &"fourth_black":
			if _part_time > 0.45 and _count == 0:
				_count = 1
				_sound(&"step", 1.1)
		&"turned_away", &"in_the_corner":
			_walk(delta, Vector2.ZERO, WALK_SPEED)
		&"nearer", &"waits":
			# Just after the black he heeds nobody.
			_go(delta, wish if _part_time > 0.6 else Vector2.ZERO, NO_PATH, 0.0, WALK_SPEED)
		&"second_black":
			if _part_time > 0.3 and _count == 0:
				_count = 1
				_sound(&"step", 1.2)
			# This one the camera does not hear: it is at the player's ear.
			if _part_time > 0.75 and _count == 1:
				_count = 2
				_sound(&"step_ear", 1.1)
		&"under_the_lens":
			if _part_time > 1.75 and _count == 0 and _takes_picture():
				_count = 1
				lifted = 0.7
				_sound(&"sleeve")
				_sound(&"stretch")
		&"hand":
			if day == Diary.FIRST and told_for - delta < _until_lock() - SWELLS_BEFORE and told_for >= _until_lock() - SWELLS_BEFORE:
				_sound(&"swell_told")
			if _takes_picture() and (_pace() == 1.0 or _part_time * PICTURES_PER_SECOND >= _count):
				_take_hand(_count)
				_count += 1
		&"last_black":
			if _part_time > 0.22 and _count == 0:
				_count = 1
				_sound(&"ding")
		&"wakes":
			_clear_up(_part_time)
			_walk(delta, Vector2.ZERO, WALK_SPEED)
		&"arrival":
			if not _resumed:
				_clear_up(_part_time + (WAKES if is_told() else 0.0))
			doors = ease_between(_part_time - 1.1, DOORS_SECONDS)
			if _part_time >= 1.1 and not _doors_sounded:
				_doors_sounded = true
				_sound(&"doors")
			# After the black he heeds nobody for a moment.
			if _part_time > 0.9 or _resumed:
				_go(delta, wish, NO_PATH, 0.0, WALK_SPEED)
		&"comes_back":
			_come_back(delta)
		&"takes":
			_face_lens(delta)
			if _takes_picture():
				_take_camera(_count)
				_count += 1


## The picture `since` seconds after the last black: the camera gets used to the light, and the print dries.
func _clear_up(since: float) -> void:
	gain = 1.0 + 0.20 * exp(-since * 6.0)
	smudge = 1.0 + 0.95 * exp(-since * 2.1)


## How long the first day is told before the eyes lock (seconds).
static func _until_lock() -> float:
	return TOLD_FROM - OPEN + (TOLD_UNTIL - TOLD_FROM) / TOLD_PACE + LOCK - TOLD_UNTIL


## The camera is about to take a picture in this step of time.
func _takes_picture() -> bool:
	return floori(time * PICTURES_PER_SECOND) != picture


## Picture `number` of the hand: from beside his shoulder onto the lens, down it slip by slip, into the dark and the eyes.
func _take_hand(number: int) -> void:
	var at := number / PICTURES_PER_SECOND
	var hand := reach(at)
	palm = at + 0.001
	# He stretches the arm out behind him, so he bends the other way; then all of him hangs on the hand.
	rise = 0.16 + 0.11 * float(hand["near"]) - 0.10 * float(hand["slid"]) - 0.012 * float(hand["tug"])
	lean = Vector2(1.5, -7.0) * float(hand["near"])
	if at >= HIT:
		# The slap knocks the camera askew, and it never comes quite straight again.
		askew = Vector3(1.0 - 4.0 * hand["jolt"], -1.6 + 7.0 * hand["jolt"] - 2.6 * hand["tug"], 4.0 - 7.0 * hand["jolt"])
	_shock = 0.6 if _is(number, HIT) else (0.3 if _is(number, HIT + 0.08) else 0.0)
	var uncovered := 1.0 - float(hand["slid"])
	night = ease_between(at - DUSK + 0.08, 0.24)
	lamp = maxf(0.11 * night, (1.0 - 0.18 * ease_between(at - HIT, 0.24)) * pow(uncovered, 2.2))
	lit = lerpf(lamp, 0.10 + 0.90 * pow(uncovered, 0.9), 0.55) * (1.0 - night)
	trail = clampf(float(hand["slid"]) * 3.0, 0.0, 1.0)
	raised = SLIDE * uncovered
	infrared = night * (0.87 + 0.30 * exp(-6.0 * maxf(0.0, at - DUSK)))
	eyes = at if at >= OPEN - 0.01 else 0.0
	tear = 0.35 if _is(number, LOCK - 0.08) else (0.9 if at > LOCK + STARE - 0.17 else 0.0)
	if _is(number, HIT):
		smudge = 1.0
		_sound(&"slap")
		_set_hum(HUMS_UNDER_PALM)
	if _is(number, HIT + RUBS_AFTER):
		_sound(&"rub", 0.5)
	if _is(number, HIT + 0.16):
		_sound(&"breath")
	if _is(number, DUSK):
		_sound(&"tick")
	if _is(number, OPEN):
		if is_told():
			_tell(Diary.FIRST)
		else:
			_sound(&"swell")
	for row: Array in ElevatorRideEyes.EYES:
		if row[ElevatorRideEyes.WHICH] != 1 and _is(number, OPEN + float(row[ElevatorRideEyes.OPENS])):
			_sound(&"typed_long" if row[ElevatorRideEyes.SIZE] > ElevatorRideEyes.BIG else &"typed")
	if _is(number, LOCK):
		if is_told():
			_tell(Diary.BROKEN)
		_sound(&"gaze")
		_sound(&"turned")
	for index in SLIPS.size():
		if _is(number, float(SLIPS[index][0])):
			_sound([&"squeak_1", &"squeak_2", &"slide"][index])


func _is(number: int, moment: float) -> bool:
	return roundi(moment * PICTURES_PER_SECOND) == number


## He follows the player's keys; left alone for `wait` seconds he goes along `path` by himself, or stands.
func _go(delta: float, wish: Vector2, path: Array[Vector2], wait: float, speed: float) -> void:
	if wish != Vector2.ZERO:
		_idle = 0.0
		_touched = true
		_walk(delta, wish, speed)
		return
	_idle += delta
	if path.is_empty() or _touched or _idle < wait:
		_walk(delta, Vector2.ZERO, speed)
		return
	var goal := path[mini(_leg, path.size() - 1)]
	var way_x := goal.x - x
	var way_z := goal.y - z
	var far := sqrt(way_x * way_x + way_z * way_z)
	if far >= 0.05:
		var ease_in := minf(1.0, far / 0.12) / far
		_walk(delta, Vector2(way_x * ease_in, way_z * ease_in), speed)
		return
	if _leg < path.size() - 1:
		_leg += 1
	_walk(delta, Vector2.ZERO, speed)


## The doors stand open, but he turns round, by himself, and comes under the camera.
func _come_back(delta: float) -> void:
	var way := TAKES_FROM - Vector2(x, z)
	var far := way.length()
	_walk(delta, way / maxf(far, 0.0001) * minf(1.0, far / 0.16 + 0.15) if far > 0.02 else Vector2.ZERO, COMES_SPEED)
	var near := 1.0 - smoothstep(0.05, 0.35, far)
	if near > 0.0:
		_face_lens(delta * near)
	rise = TAKES_RISE * near * smoothstep(0.0, 0.25, _part_time)
	lifted = 0.55 * near
	if far < 0.07 and absf(_off_lens()) < 25.0:
		_part_time = float(_parts[_part]["seconds"])


## How far he would have to turn to face the camera (degrees).
func _off_lens() -> float:
	return wrapf(rad_to_deg(atan2(LENS.x - x, LENS.z - z)) - heading, -180.0, 180.0)


func _face_lens(delta: float) -> void:
	var turned := _off_lens() * (1.0 - exp(-9.0 * delta))
	heading += turned
	walked += absf(turned) * PI / TURN_STEP


## Picture `number` of the camera being taken: the palm comes onto the glass, pulls at it, and has it.
func _take_camera(number: int) -> void:
	var at := number / PICTURES_PER_SECOND
	var hand := reach(minf(at, HOLDS))
	palm = minf(at, HOLDS) + 0.001
	rise = TAKES_RISE + 0.05 * float(hand["near"])
	lean = Vector2(-5.0, 3.0) * float(hand["near"])
	lamp = 1.0 - 0.18 * ease_between(at - HIT, 0.24)
	lit = lerpf(lamp, 1.0, 0.55)
	trail = 0.0
	raised = 0.0
	askew = _hung + (Vector3(-2.0, 3.0, -4.0) * float(hand["jolt"]) if at >= HIT else Vector3.ZERO)
	for wrench: Array in WRENCHES:
		var since := roundi((at - float(wrench[0])) * PICTURES_PER_SECOND)
		if since >= 0:
			askew += (wrench[1] as Vector3) * (0.35 + 0.65 * pow(-0.45, since))
	_shock = 0.45 if _is(number, float(WRENCHES[1][0])) else 0.0
	if _is(number, HIT):
		smudge = 1.0
		_sound(&"slap", 0.4)
	for index in WRENCHES.size():
		if _is(number, float(WRENCHES[index][0])):
			_sound(&"wrench")


func _walk(delta: float, way: Vector2, speed: float) -> void:
	var length := way.length()
	var share := speed * minf(1.0, length) / (length if length > 0.0 else 1.0)
	var quick := 1.0 - exp(-delta * QUICKENS)
	speed_x += (way.x * share - speed_x) * quick
	speed_z += (way.y * share - speed_z) * quick
	var to_x := clampf(x + speed_x * delta, ROOM_LOW.x, ROOM_HIGH.x)
	var to_z := clampf(z + speed_z * delta, ROOM_LOW.y, ROOM_HIGH.y)
	var moved := sqrt((to_x - x) * (to_x - x) + (to_z - z) * (to_z - z))
	var pace := moved / maxf(delta, 0.0001)
	x = to_x
	z = to_z
	var steps := floori(walked / PI + 0.5)
	walked += moved * PI / STEP
	gait += (clampf(pace / 0.6, 0.0, 1.0) - gait) * minf(1.0, delta * 8.0)
	if pace > 0.12 and floori(walked / PI + 0.5) != steps and not black:
		_sound(&"step", 0.42)
	if length > 0.2:
		var off := fposmod(rad_to_deg(atan2(speed_x, speed_z)) - heading + 540.0, 360.0) - 180.0
		heading += off * (1.0 - exp(-delta * 7.0))


## Stands him somewhere else at once, as after a black.
func _place(at_x: float, at_z: float, towards: float) -> void:
	x = at_x
	z = at_z
	heading = towards
	speed_x = 0.0
	speed_z = 0.0
	gait = 0.0
	rise = 0.0
	lifted = 0.0
	still_at = -1.0
	lean = Vector2.ZERO


## The picture tears where it has just come up, where the signal is lost (round the first two blacks) and when the lens is hit. The hand's own black
## is no loss of signal, so it does not tear.
func _torn() -> float:
	if black:
		return 0.0
	if _shock > 0.0:
		return _shock
	if _cut_in and part() == &"stroll" and _part_time < TEARS_AFTER:
		return 0.8
	if palm > 0.0 or smudge > 0.0:
		return 0.0
	if _part > 0 and _parts[_part - 1]["black"] and _part_time < TEARS_AFTER:
		return 0.8
	if _part + 1 < _parts.size() and _parts[_part + 1]["black"] and float(_parts[_part]["seconds"]) - _part_time < TEARS_BEFORE:
		return 0.65
	return 0.0


func _set_hum(strength: float) -> void:
	_hum = strength
	_sound(&"hum", strength)


func _sound(sound: StringName, strength: float = 1.0) -> void:
	if not _silent:
		sounded.emit(sound, strength)
