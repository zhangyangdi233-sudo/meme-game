extends "res://scripts/words/word_level.gd"
## What stands on floor two and what words may change of it: the hotel, the small lobby and the maze (`FloorTwoWay`). Most of it is
## found as the level stands -- doors, lamps, hose boxes, painted numbers (`floor_two_bodies.gd`), the shells of whatever hangs or
## stands in the maze (`FloorTwoSide.part`) -- and changed by the general changer. What is done here is what only this floor has:
## light that is baked, a well that turns, places that are wrong and can be put right by saying so.
##
## What words change is changed in every look of the maze. The films between the maze's storeys
## (`FloorTwoFilms`) are rooms of their own here: what is said in one is said of that one. The maze that comes to stand at a
## film's end is the same as before, and so is all that words made of it.

const Way = preload("res://scripts/world/floor_two/floor_two_way.gd")
const Bodies = preload("res://scripts/world/floor_two/floor_two_bodies.gd")
const Coat = preload("res://scripts/world/floor_two/floor_two_coat.gd")
const Lobby = preload("res://scripts/world/floor_two/floor_two_lobby.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")
const WellScript = preload("res://scripts/world/floor_two/floor_two_well.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const FilmLooks = preload("res://scripts/world/film_floors/film_looks.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Lens = preload("res://scripts/world/body_lens.gd")
const Pane = preload("res://scripts/words/word_pane.gd")
const Voice = preload("res://scripts/words/word_voice.gd")
const Holding = preload("res://scripts/words/word_holding.gd")
const Lying = preload("res://scripts/words/word_lying.gd")
const WallLamp = preload("res://scripts/words/word_lamp.gd")
const WayLamp = preload("res://scripts/world/floor_two/floor_two_way_lamp.gd")
const Gap = preload("res://scripts/words/word_gap.gd")
const EXIT_FACE := "res://assets/floor_two_hotel/textures/exit_face.png"
const LINES := "res://content/words/floor_two.json"

const HOTEL := "hotel"
const LOBBY := "lobby"
const MAZE := "maze"
## The last lift and the church behind it: nothing there answers to words yet.
const CHURCH := "church"
## A film is a part of its own, called by this and its name.
const FILM := "film_"
## What the films' walls, floors and ceilings are made of, by how the names of the materials begin (one may be on all of them), and how
## high a room is that says nothing else. And what is a lamp there, among all that shines.
const FILM_MADE_OF := [["paper", "cream", "hall_tile", "tower_sides"], ["carpet", "wood", "tower_front", "hall_tile", "cream", "rose"], ["soffit", "roof", "cream"]]
const FILM_CEILING := 2.4
const GLASSES: Array[String] = ["dn_lamp_glow", "floorlamp_bulb"]
const FILM_LAMPS: Array[String] = ["amber", "bar", "bulb", "cyan", "lamp", "ringlight", "small"]
## What the hotel's and the maze's shaders want to know of every single mesh.
const NUMBERS: Array[StringName] = [&"lm_shift", &"lm_rest", &"lm_lack", &"share", &"well_share", &"lamps", &"mirror_at", &"mirror_size", &"goes", &"light", &"layers"]
const EYE := 1.56
## How high things may reach in either half.
const CEILINGS := {HOTEL: 2.39, LOBBY: 2.35, MAZE: Plan.CEILING}

## A wrong place: what it is called, how it is wrong, and what is as good as saying that it is not.
const PLACES := {
	"crooked": {"kinds": [&"corridor"], "nature": {&"right": -1}},
	"narrow": {"kinds": [&"corridor", &"road"], "nature": {&"size": -1}, "also": {&"tall": 1}},
	"stretched": {"kinds": [&"room", &"corridor"], "nature": {&"tall": 1}, "also": {&"size": -1, &"near": 1}},
	"road": {"kinds": [&"road", &"corridor"], "nature": {&"there": -1}, "also": {&"light": 1}},
	"upside": {"kinds": [&"corridor", &"room", &"ceiling"], "nature": {&"turned": 1}, "also": {&"right": 1}},
	"first_wall": {"kinds": [&"road", &"corridor"], "line": "road", "nature": {&"there": -1}, "also": {&"light": 1}},
	"second_wall": {"kinds": [&"road", &"corridor"], "line": "road", "nature": {&"there": -1}, "also": {&"light": 1}},
	"third_wall": {"kinds": [&"road", &"corridor"], "line": "road", "nature": {&"there": -1}, "also": {&"light": 1}},
	"giant": {"kinds": [&"room"], "nature": {&"size": 1}, "also": {&"tall": -1}},
	"sunk": {"kinds": [&"door"], "line": "sunk_door", "nature": {&"tall": -1}, "also": {&"open": 1, &"there": 1}},
	"doors": {"kinds": [&"door"], "nature": {&"many": 9}, "also": {&"there": -1}},
	"turning": {"kinds": [&"corridor"], "nature": {&"right": -1}, "also": {&"moves": -1}},
	"exit": {"kinds": [&"elevator"], "nature": {&"turned": 1}, "also": {&"right": 1, &"near": 1, &"open": 1}},
}
const GROUNDS := {
	Plan.Ground.CROOKED: "crooked", Plan.Ground.NARROWING: "narrow", Plan.Ground.STRETCHED: "stretched", Plan.Ground.VANISHING: "road",
	Plan.Ground.UPSIDE: "upside", Plan.Ground.GIANT: "giant", Plan.Ground.DOORS: "doors", Plan.Ground.TURNING: "turning",
	Plan.Ground.FIRST_WALL: "first_wall", Plan.Ground.SECOND_WALL: "second_wall", Plan.Ground.THIRD_WALL: "third_wall",
}
## What hangs and stands in the maze in a shell of its own.
const HANGS := {
	"vending_0": {"kinds": [&"vending"], "line": "vending", "up": 1.15, "wide": 0.55, "spreads": "wall", "nature": {&"light": 1, &"sound": 1}},
	"vending_1": {"kinds": [&"vending"], "line": "vending", "up": 1.15, "wide": 0.55, "spreads": "wall", "nature": {&"light": 1, &"sound": 1}},
	"cart": {"kinds": [&"cart", &"linen_cart"], "up": 0.8, "wide": 0.6},
	"chair": {"kinds": [&"chair"], "up": 0.75, "wide": 0.45},
	"chair_2": {"kinds": [&"chair"], "line": "chair", "up": 0.75, "wide": 0.45},
	"photo": {"kinds": [&"photo", &"picture"], "fixed": "wall", "wide": 0.3},
	"mirror": {"kinds": [&"mirror"], "fixed": "wall", "wide": 0.45, "can": [&"there", &"light", &"colour", &"sound", &"roles"]},
	"window_0": {"kinds": [&"window"], "line": "window", "fixed": "wall", "wide": 0.55, "can": [&"there", &"light", &"colour", &"sound", &"roles"]},
	"window_1": {"kinds": [&"window"], "line": "window", "fixed": "wall", "wide": 0.55, "can": [&"there", &"light", &"colour", &"sound", &"roles"]},
	"window_2": {"kinds": [&"window"], "line": "window", "fixed": "wall", "wide": 0.55, "can": [&"there", &"light", &"colour", &"sound", &"roles"]},
	"window_3": {"kinds": [&"window"], "line": "window", "fixed": "wall", "wide": 0.55, "can": [&"there", &"light", &"colour", &"sound", &"roles"]},
	"window_4": {"kinds": [&"window"], "line": "window", "fixed": "wall", "wide": 0.55, "can": [&"there", &"light", &"colour", &"sound", &"roles"]},
	"statue_0": {"kinds": [&"statue"], "line": "monkey_see", "up": 0.76, "wide": 0.25, "takes": {"id": "monkey_see", "model": "res://assets/special/monkey_see.scn", "front": FROM_THE_CORNER}},
	"statue_1": {"kinds": [&"statue"], "line": "monkey_hear", "up": 0.76, "wide": 0.25, "takes": {"id": "monkey_hear", "model": "res://assets/special/monkey_hear.scn", "front": FROM_THE_CORNER}},
	"statue_2": {"kinds": [&"statue"], "line": "monkey_speak", "up": 0.76, "wide": 0.25, "takes": {"id": "monkey_speak", "model": "res://assets/special/monkey_speak.scn", "front": FROM_THE_CORNER}},
}
## The frame of what hangs there may be one with the wall: what it is made of, and how far it goes round (metres).
const FRAMED := {"mirror": ["door_film"]}
const FRAME_ROUND := 0.06
## Each of the three monkeys looks out of its corner.
const FROM_THE_CORNER := Vector3(-1.0, 0.0, 1.0)
## What was built into the maze's walls and is only spoken of: the plan's name for it, and how high it is.
const BUILT_IN := {
	"low_door": [[&"door"], 0.55], "thin_door": [[&"door"], 1.1], "wall_window": [[&"window"], 1.45], "stairs": [[&"stairs"], 0.9],
	"ceiling_wall": [[&"ceiling", &"wall"], 1.1], "switches": [[&"switch"], 1.2],
}
const BUILT_IN_LINES := {"ceiling_wall": "wall_ceiling"}
## Doors somebody talks behind: the middle of the door on the plan, the way it looks, and who (`content/words/floor_two.json`).
const VOICES := {
	"quarrel": [Vector2(19.60, 4.50), Vector2(1.0, 0.0)], "child": [Vector2(4.30, 35.10), Vector2(1.0, 0.0)], "doctor": [Vector2(-17.25, 37.45), Vector2(0.0, 1.0)],
}
## The exit lamps, low on the walls: the middle of each on its wall (on the maze's plan; elsewhere in the axes of the hotel and of the lobby),
## the way it looks, and which way the man on it runs, -1 to the left. Each hangs where one walks up to it, and he runs the way that goes on.
const EXIT_LAMPS := {
	"hotel": {
		"hotel_exit_0": [Vector3(-0.80, 0.29, -12.0), Vector3(1.0, 0.0, 0.0), 1],
		"hotel_exit_1": [Vector3(-9.60, 0.29, -6.86), Vector3(0.0, 0.0, -1.0), 1],
		"hotel_exit_2": [Vector3(8.98, 0.29, -1.74), Vector3(0.0, 0.0, -1.0), -1],
		"hotel_exit_3": [Vector3(-0.80, 0.29, -38.05), Vector3(1.0, 0.0, 0.0), 1],
	},
	"lobby": {"lobby_exit": [Vector3(0.95, 0.29, -1.55), Vector3(-1.0, 0.0, 0.0), -1]},
	"maze": {
		"exit_lamp_0": [Vector3(0.80, 22.80, 0.29), Vector3(-1.0, 0.0, 0.0), 1],
		"exit_lamp_1": [Vector3(-10.20, 37.45, 0.29), Vector3(0.0, 0.0, -1.0), 1],
	},
}
## How bright their panes are, so that the man on them can still be made out by the camera of that part.
const EXIT_GLOWS := {HOTEL: 0.30, LOBBY: 0.50, MAZE: 0.80}
## How bright the panels are of the maze's own lamps that show the way (linear), and which look leaves them hardly any light.
const PANEL := Color(0.31, 0.34, 0.33)
const DIM_LOOK := {Looks.PT: 0.12}
## How bright white paper is on the floor of the maze (1 as under one of its lamps), and how high it lies on the carpet's pile (metres).
const ON_THE_CARPET: Array[Color] = [Color(0.93, 0.93, 0.93), Color(1.30, 1.75, 1.68), Color(1.22, 1.19, 1.09), Color(1.64, 1.78, 2.13), Color(0.28, 0.28, 0.28),
		Color(3.50, 3.64, 3.36)]
const OVER_THE_PILE := 0.004
## The notes along the way as they come into the hand.
const NOTE := "res://assets/special/%s.scn"
## What can be taken along on this floor.
const TO_TAKE: Array[StringName] = [&"monkey_see", &"monkey_hear", &"monkey_speak", &"slip_1", &"slip_2", &"slip_3", &"slip_4", &"slip_5", &"slip_6"]
## What the signs are made of that hung from the ceilings of the hotel and of the lobby before: they are still in those models.
const HUNG_SIGNS: Array[String] = ["exit_housing", "exit_seam", "sign_exit_face", "lb_exit_face", "lb_exit_rim"]
## The window of the maze the rain writes on: the middle of its glass on the plan, the way it looks, and its size.
const WET_WINDOW := ["window_0", Vector3(-26.405, 43.35, 1.474), Vector2(1.0, 0.0), Vector2(1.038, 0.799)]
## What stands in the hotel's open room: the box it lies in (from, size), what it is made of there, how broad it is to the eye, and what else
## belongs to it in a box of its own (the table beside the bed is of the same wood).
const ROOM_THINGS := {
	"bed": [[&"bed"], AABB(Vector3(9.98, 0.02, 0.40), Vector3(1.72, 0.70, 2.44)), ["room_mattress", "room_duvet", "room_cotton"], 0.7,
			{"box": AABB(Vector3(9.98, -0.02, 0.40), Vector3(1.40, 1.0, 2.44)), "called": ["room_oak", "room_dark"]}],
	"curtain": [[&"curtain"], AABB(Vector3(10.55, -0.05, 2.45), Vector3(1.60, 2.15, 0.35)), ["room_curtain", "room_runner"], 0.6],
	"lamp_small": [[&"lamp"], AABB(Vector3(11.38, 0.44, 2.22), Vector3(0.40, 0.55, 0.45)), ["room_lampfoot", "room_shade", "room_white"], 0.22],
	"chair": [[&"chair"], AABB(Vector3(10.10, -0.02, -0.42), Vector3(0.55, 0.60, 0.60)), ["room_canvas", "room_steel", "room_dark"], 0.3],
}
## Of these the ground is free when they are gone: from wall to wall (x and z), and the box one runs into as long as they are there.
const ROOM_GROUND := {
	"bed": [Rect2(10.16, 0.50, 1.30, 2.20), AABB(Vector3(10.10, 0.0, 0.58), Vector3(1.32, 0.64, 2.14))],
	"chair": [Rect2(10.16, -1.06, 0.48, 1.62), AABB(Vector3(10.12, 0.0, -0.36), Vector3(0.48, 0.50, 0.48))],
}
## So far round it lies the shadow of what stands on the table there.
const ROOM_SHADOWS := {"lamp_small": 0.06}
## How light these surfaces are by themselves, for the paint that is laid over them.
const LIGHT_OF := {"wallpaper": 0.46, "carpet": 0.075, "ceiling": 0.46}
## The lamp of the small lobby, in its own axes.
const LOBBY_LAMP := Vector3(0.0, 2.33, -1.3)
## She never bends nearer to anything than this.
const KEEPS_OFF := 0.30
## The hotel's window looks at the city from here, out of the wall into the room: as much of its glass as the curtain leaves open.
const HOTEL_WINDOW := [Vector3(11.52, 1.50, 2.852), Vector2(0.60, 0.80)]
## So near (metres) she stands at such a door.
const BESIDE_A_VOICE := 1.7
## The number on a door, measured from where an ear lies against it: to the right and up. No word hangs before it.
const DOOR_PLATE := Rect2(-0.078, 0.028, 0.156, 0.124)
## Behind this door of the hotel somebody is on the telephone; a lamp burns over it.
const HOTEL_VOICE := ["night", Vector3(-1.015, 1.5, -29.45), Vector3(1.0, 0.0, 0.0)]
## White paper under a red lamp: what the lens's white balance is multiplied by.
const LAMP_COLOURS := {
	"red": Vector3(1.55, 0.13, 0.07), "green": Vector3(0.26, 1.25, 0.30), "blue": Vector3(0.22, 0.42, 1.75), "yellow": Vector3(1.25, 0.88, 0.22), "white": Vector3(1.06, 1.04, 0.98), "black": Vector3(0.62, 0.58, 0.70),
}
## What is heard: which of the way's sounds, how high and how loud (dB).
const HEARD := {
	&"door_opens": ["handle", 0.92, 1.0], &"door_shuts": ["slam", 1.22, -9.0], &"leaves": ["handle", 0.84, 2.0], &"cuts": ["cuts", 1.0, 0.0], &"strikes": ["strikes", 1.0, 0.0],
}
const DARK := 0.045
const BRIGHT := 1.7
## A lamp that goes: seconds, and how bright.
const GOES_OUT := [[0.0, 0.30], [0.06, 0.95], [0.21, 0.15], [0.26, 0.7], [0.40, 0.0]]
const STRIKES := [[0.0, 0.45], [0.05, 0.05], [0.33, 0.6], [0.38, 0.1], [0.52, 1.0]]
## Going out by a way that words made: it gets dark, she is elsewhere, it gets light (seconds).
const LEAVES := 0.55
const COMES := 1.15
const WAITS_AT_MOST := 45.0

var way: Way
var bodies := Bodies.new()

var _part := ""
var _lists := {}
var _known := {}
var _surrounding := {}
var _sources := {}
var _coats := {}
var _lamps := {}
## What hangs in the hotel and is out of sight with its rooms: the church stands in the very same place.
var _in_the_hotel: Node3D
## And in the maze: they are gone with it when the last lift goes.
var _in_the_maze: Node3D
## The words on the maze's own lamps by the ids of those signs, and what is seen where one is gone, by the side on which the panel is whole.
var _way_lamps := {}
var _gap_skins := {}
## How bright the storey is by itself: it goes dark while the others turn.
var _own_light := 1.0
## [what lies there, the look it can be seen in]: the notes along the way.
var _slips: Dictionary[StringName, Array] = {}
var _exit: Thing
var _text := {}
var _in_the_look := {}
var _looked_at := -1
var _ended_on := ""
## Where the ground of a part stood when its things' places were written down.
var _stood := {}
var _reached := 0
var _been := {}
var _lamp_level := 1.0
var _lamp_goal := 1.0
var _lamp_steps: Array = []
var _lamp_time := 0.0
var _lamp_shown := -1.0
var _lamp_colour := Vector3.ONE
var _balance := Vector3.ONE
var _going := {}
## How much higher the eye is than it is by itself, how far the picture leans, how near it has come.
var _lifted := 0.0
var _leans := 0.0
var _nearer := 1.0
var _towards := Vector3.INF
var _leaned := Transform3D.IDENTITY
var _spoken := {}
var _language := "zh"


## It hangs under the way it is about (`FloorTwoWay.words`).
func _enter_tree() -> void:
	if way != null:
		return
	name = "Words"
	way = get_parent() as Way
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES))
	_text = read if read is Dictionary else {}
	add_child(bodies)
	bodies.cutter.numbers = NUMBERS
	bodies.found.connect(_on_found)
	bodies.sounded.connect(_hear)
	_enter(way.part_of_floor())


# --- which part, and what is in it --------------------------------------------------------------------------------------


func level_id() -> StringName:
	return &"floor_two"


## By himself he only says what the show at the beginning has him say (`recite("opening")`).
func he_is_quiet() -> bool:
	return true


func things() -> Array[Thing]:
	var out: Array[Thing] = []
	out.assign(_lists.get(_part, []))
	return out


func sources() -> Array[Source]:
	var out: Array[Source] = []
	for source: Variant in _sources.get(_part, []):
		if is_instance_valid(source) and (source as Source).is_inside_tree() and not _is_gone(source):
			out.append(source)
	return out


func camera() -> Camera3D:
	return way.get_viewport().get_camera_3d() if way.is_inside_tree() else null


func _process(delta: float) -> void:
	if not way.is_filmed():
		return
	if way.is_gone():
		_leave_be(delta)
		return
	_carry_along()
	_look_for_walls()
	var now := _part_here()
	if now != _part:
		_enter(now)
	_go_on(delta)
	if _in_the_hotel != null:
		_in_the_hotel.visible = way.hotel.hotel != null and way.hotel.hotel.visible
	if _in_the_maze != null:
		_in_the_maze.visible = true
	_advance_lamps(delta)
	for coat: Coat in _coats.values():
		coat.keep_up()
	if way.leads():
		_follow_the_maze()
	_follow_the_well()
	_lean()
	if general != null:
		general.ceiling = _floor_here() + _ceiling()


## In the church the lens is as it was made: what words did to the light stays behind.
func _leave_be(delta: float) -> void:
	if _part != CHURCH:
		_enter(CHURCH)
		_going = {}
		for ours: Node3D in [_in_the_hotel, _in_the_maze]:
			if ours != null:
				ours.visible = false
		# What the floor is made of is given back now: nobody looks through it or changes it any more.
		bodies.process_mode = Node.PROCESS_MODE_DISABLED
		if general != null:
			general.process_mode = Node.PROCESS_MODE_DISABLED
	var lens := _lens()
	if lens != null:
		lens.darkness = maxf(0.0, lens.darkness - delta / COMES)
		lens.white_balance = lens.white_balance.lerp(Lens.WHITE_BALANCE, 1.0 - exp(-delta * 5.0))


## The hotel, the lobby, the maze, or the film the player is in.
func _part_here() -> String:
	return FILM + String(way.maze.films.passage.behind) if way.leads() and way.maze.is_in_film() else way.part_of_floor()


func _in_film() -> bool:
	return _part.begins_with(FILM)


## The film the player is in, or was until this frame.
func _film() -> StringName:
	return StringName(_part.trim_prefix(FILM))


func _enter(now: String) -> void:
	var was_in_film := _in_film()
	_part = now
	if not _lists.has(now):
		_lists[now] = [] as Array[Thing]
		match now:
			HOTEL:
				_list_hotel()
			LOBBY:
				_list_lobby()
			MAZE:
				_list_maze()
			CHURCH:
				pass
			_:
				_list_film()
		# Those still being looked for come by themselves (`_on_found`).
		if bodies.has_found(now):
			_lists[now].append_array(bodies.things_of(now))
	_lamp_shown = -1.0
	things_changed.emit.call_deferred()
	if was_in_film or _in_film():
		# Its lamps are not the hotel's.
		_light_lamps(true)
		_lamp_level = _lamp_goal
		_balance = _lamp_colour
		if general != null:
			general.measure = _white()


func _say(occasion: String) -> void:
	if not _spoken.has(occasion):
		_spoken[occasion] = true
		moment.emit.call_deferred(occasion)


## Either half is looked through once, as soon as it stands.
func _look_for_walls() -> void:
	if not bodies.doors.has(HOTEL) and not way.leads() and way.hotel != null and way.hotel.hotel != null:
		var walls: Array[MeshInstance3D] = []
		for wall: MeshInstance3D in way.hotel.hotel.level.get_children():
			if int(wall.get_meta("storey")) == 0:
				walls.append(wall)
		bodies.look_through(walls, HOTEL)
	if not bodies.doors.has(MAZE) and way.is_maze_ready() and way.maze.floor_two != null and way.maze.floor_two.outside.is_inside_tree():
		var walls: Array[MeshInstance3D] = []
		for wall: Node in way.maze.floor_two.outside.find_child("maze", true, false).get_children():
			if wall is MeshInstance3D and (wall as MeshInstance3D).mesh is ArrayMesh:
				walls.append(wall)
		_stood[MAZE] = _ground_of(MAZE).global_transform
		bodies.look_through(walls, MAZE)


	# A film's as soon as there is a way into it.
	if way.leads() and way.maze.films != null and way.maze.films.passage.behind != &"":
		var film := FILM + String(way.maze.films.passage.behind)
		var ground := _ground_of(film)
		if ground != null and not bodies.doors.has(film):
			var walls: Array[MeshInstance3D] = []
			walls.assign(ground.find_children("*", "MeshInstance3D", true, false).filter(func(wall: Node) -> bool: return (wall as MeshInstance3D).mesh is ArrayMesh))
			_stood[film] = ground.global_transform
			if not walls.is_empty():
				bodies.grounds[film] = walls[0]
			bodies.look_through(walls, film)


## What a part stands on, if that is ever moved.
func _ground_of(part: String) -> Node3D:
	if part == MAZE:
		return way.maze.floor_two
	return way.maze.films.get_node_or_null("Films/" + part.trim_prefix(FILM)) as Node3D if part.begins_with(FILM) and way.maze.films != null else null


## The maze comes to stand at a film's end, and a film wherever there is a way into it: the places of what is in them go along.
func _carry_along() -> void:
	for part: String in _stood:
		var ground := _ground_of(part)
		if ground == null or not ground.is_inside_tree() or ground.global_transform.is_equal_approx(_stood[part]):
			continue
		var by := ground.global_transform * (_stood[part] as Transform3D).affine_inverse()
		_stood[part] = ground.global_transform
		bodies.carry(part, by)
		for thing: Thing in _lists.get(part, []):
			if not thing.place_now.is_valid():
				thing.place = by * thing.place


func _on_found(part: String) -> void:
	if _lists.has(part):
		_lists[part].append_array(bodies.things_of(part))
	if part == _part:
		things_changed.emit.call_deferred()


func _thing(id: String, kinds: Array, place: Variant, more := {}) -> Thing:
	var thing := Thing.new()
	thing.id = StringName(id)
	thing.kinds.assign(kinds)
	if place is Callable:
		thing.place_now = place
	else:
		thing.place = place
	thing.line = more.get("line", "")
	thing.near = more.get("near", 2.6)
	thing.wide = more.get("wide", 0.5)
	thing.fixed = more.get("fixed", "floor")
	thing.spreads = more.get("spreads", "")
	thing.fills_a_hole = &"window" in thing.kinds
	thing.can.assign(more.get("can", []))
	thing.by_nature = (more.get("nature", {}) as Dictionary).duplicate()
	thing.nodes.assign(more.get("nodes", []))
	thing.by_turns = more.get("by_turns", false)
	thing.yields = more.get("yields", false)
	thing.surrounds = more.get("surrounds", false)
	thing.unmarked = more.get("unmarked", false)
	thing.takes = more.get("takes", {})
	thing.reads = more.get("reads", "")
	_known[thing.id] = thing
	return thing


## What every part has: the room all round, its lamps, its walls, its floor and its ceiling.
func _list_common(part: String, walls: Array, papers: Array, carpets: Array, ceilings: Array) -> void:
	var list: Array[Thing] = _lists[part]
	var room := _thing(part, [&"corridor", &"room", &"storey", &"road"] if part != LOBBY else [&"room", &"storey"], func() -> Vector3: return _eye() + Vector3.DOWN * 3.0, {
			"line": "around", "surrounds": true, "near": INF, "can": [&"size", &"tall", &"up", &"turned", &"right", &"alive", &"light", &"colour", &"sound", &"roles"]})
	_surrounding[part] = room
	list.append(room)
	list.append(_thing(part + "_lamp", [&"lamp"], _nearest_lamp, {"line": "lamp", "near": 3.4, "wide": 0.22, "fixed": "ceiling", "unmarked": true, "nature": {&"light": 1}, "can": [&"light", &"colour", &"sound", &"roles", &"there"]}))
	# Not every wall of a film is papered.
	var plain := part.begins_with(FILM)
	for row: Array in [["wallpaper", [&"wallpaper", &"wall"], papers], ["carpet", [&"carpet", &"floor"], carpets], ["ceiling", [&"ceiling"], ceilings]]:
		var id := "%s_%s" % [part, row[0]]
		var what: String = row[0]
		if plain:
			(row[1] as Array).reverse()
		list.append(_thing(id, row[1], func() -> Vector3: return _look_ends_on(what), {"line": what if what != "ceiling" else "ceiling", "near": 3.2, "wide": 0.4, "yields": true, "can": [&"colour", &"sound", &"roles"]}))
		var coat := Coat.new(walls, row[2], LIGHT_OF[what], LIGHT_OF.keys().find(what) + 1 if plain else 0)
		coat.ends = _let_end
		_coats[StringName(id)] = coat


# --- the hotel ----------------------------------------------------------------------------------------------------------


func _list_hotel() -> void:
	var rooms := way.hotel.hotel
	# The other storeys hang below and above: what is said is said of this one.
	var walls := rooms.level.get_children().filter(func(wall: Node) -> bool: return int(wall.get_meta("storey", 0)) == 0)
	_list_common(HOTEL, walls, ["paper", "room_wall", "hall_tile"], ["carpet"], ["soffit", "room_ceiling"])
	var list: Array[Thing] = _lists[HOTEL]
	var well := _thing("well", [&"well", &"stairs"], func() -> Vector3: return _on_the_parapet(), {"near": 3.4, "wide": 1.6, "yields": true,
			"can": [&"right", &"light", &"moves", &"turned", &"sound", &"roles"]})
	list.append(well)
	list.append(_thing("hotel_lift", [&"elevator"], way.to_global(Vector3(0.0, 1.2, 0.25)), {"line": "elevator", "near": 3.4, "wide": 0.8, "can": [&"sound", &"roles"]}))
	list.append(_thing("hotel_end", [&"fire_door", &"door"], way.to_global(Vector3(0.0, 1.15, -39.45)), {"line": "fire_door", "near": 3.0, "wide": 0.5, "can": [&"sound", &"roles", &"colour"], "nodes": _leaf_of_the_lobby(0)}))
	var skin := rooms.level.get_node_or_null("skin_0") as MeshInstance3D
	if skin != null:
		var rail := _thing("rail", [&"rail"], func() -> Vector3: return _on_the_parapet() + Vector3.UP * 0.35, {"near": 2.6, "wide": 0.5, "yields": true, "can": [&"there", &"colour", &"sound", &"roles"]})
		list.append(rail)
		bodies.add(rail, skin, [{"wall": skin, "box": AABB(Vector3(-3.6, -0.5, -8.8), Vector3(7.2, 2.2, 5.4)), "called": ["hall_rail", "hall_cap"]}])
	var room := rooms.level.get_node_or_null("room_0") as MeshInstance3D
	if room != null:
		for id: String in ROOM_THINGS:
			var row: Array = ROOM_THINGS[id]
			var box: AABB = row[1]
			var thing := _thing("room_" + id, row[0], way.to_global(box.get_center()), {"line": id if id != "lamp_small" else "lamp", "wide": row[3]})
			thing.fixed = "ceiling" if id == "curtain" else "floor"
			if id == "lamp_small":
				thing.by_nature = {&"light": 1}
			list.append(thing)
			var pieces := [{"wall": room, "box": box, "called": row[2]}]
			for more: Dictionary in row.slice(4):
				pieces.append(more.merged({"wall": room}))
			bodies.add(thing, room, pieces)
			thing.shadows = ROOM_SHADOWS.get(id, thing.shadows)
			if ROOM_GROUND.has(id):
				thing.bodies.append(_body_of(rooms, ROOM_GROUND[id][1]))
		_free_the_ground(rooms)
		var pane := Pane.new()
		pane.lay("hotel_window", _text.get("panes", {}).get("window", []), "rain", HOTEL_WINDOW[1], 0.095, _white())
		pane.transform = Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3.UP, Vector3(0.0, 0.0, -1.0)), HOTEL_WINDOW[0])
		rooms.add_child(pane)
		_place(HOTEL, pane)
		list.append(_thing("hotel_window", [&"window"], way.to_global(HOTEL_WINDOW[0]), {"line": "window", "fixed": "wall", "wide": 0.55, "can": [&"sound", &"roles"]}))
	for ground: Node in [rooms, way.lobby]:
		WallLamp.take_down(ground, HUNG_SIGNS)
	_in_the_hotel = Node3D.new()
	way.add_child(_in_the_hotel)
	_hang_lamps(HOTEL, _in_the_hotel)
	way.well.own_light.connect(func(level: float) -> void: _own_light = level)
	_let_talk(HOTEL, HOTEL_VOICE[0], _in_the_hotel, HOTEL_VOICE[1], HOTEL_VOICE[2], 0.0)


## Whoever walks the hotel runs into one outline, furniture and all: what can be talked away is taken out of it.
func _free_the_ground(rooms: Node3D) -> void:
	var walls := rooms.get_node_or_null("Walls") as StaticBody3D
	if walls == null:
		return
	var solid := walls.get_child(0) as CollisionShape3D
	var rects: Array[Rect2] = []
	for id: String in ROOM_GROUND:
		rects.append(ROOM_GROUND[id][0])
	solid.shape = Bodies.with_free_ground(solid.shape as ConcavePolygonShape3D, rects)


static func _body_of(rooms: Node3D, box: AABB) -> StaticBody3D:
	var body := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	solid.shape = shape
	solid.position = box.get_center()
	body.add_child(solid)
	rooms.add_child(body)
	return body


## The exit lamps of a part: whoever walks up to one can break the word off it.
func _hang_lamps(part: String, on: Node3D) -> void:
	var picture := load(EXIT_FACE) as Texture2D if ResourceLoader.exists(EXIT_FACE) else null
	var said: Dictionary = (_text.get("signs", {}).get("exit_lamp", [{}, {}]) as Array)[1]
	for id: String in EXIT_LAMPS[part]:
		var row: Array = EXIT_LAMPS[part][id]
		var middle: Vector3 = row[0] if part != MAZE else Vector3(row[0].x, row[0].z, -row[0].y)
		var out: Vector3 = row[1]
		var lamp := WallLamp.new(id, said, _white(), picture, row[2], EXIT_GLOWS[part])
		lamp.shed(middle.y, _white(), 0.0 if part == LOBBY else 1.0)
		_hang(on, lamp, Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), middle))
		_lamps[StringName(id)] = lamp
		var thing := _thing(id, [&"lamp", &"sign"], func() -> Vector3:
			return lamp.body.global_position if lamp.is_visible_in_tree() else Vector3.INF, {"line": "exit_lamp", "near": 2.4, "wide": 0.25, "fixed": "wall", "nature": {&"light": 1}, "nodes": [lamp.body]})
		thing.lit_by_level = true
		(_lists[part] as Array).append(thing)
		_place(part, lamp.sign)


static func _hang(on: Node3D, what: Node3D, stands: Transform3D) -> void:
	what.transform = stands
	on.add_child(what)


func _on_the_parapet() -> Vector3:
	var here := way.to_local(_eye())
	var at := Vector2(here.x, here.z).clamp(Vector2(-3.35, -8.5), Vector2(3.35, -3.6))
	return way.to_global(Vector3(at.x, 0.75, at.y))


# --- the lobby ----------------------------------------------------------------------------------------------------------


func _list_lobby() -> void:
	var meshes: Array = way.lobby.find_children("*", "MeshInstance3D", true, false)
	_list_common(LOBBY, meshes, ["paper"], ["carpet"], ["soffit"])
	var list: Array[Thing] = _lists[LOBBY]
	var stands := way.lobby.global_transform
	for index in 2:
		list.append(_thing("lobby_door_%d" % index, [&"fire_door", &"door"], stands * Vector3(0.0, 1.15, [-0.15, -2.45][index]), {"line": "fire_door", "wide": 0.5, "can": [&"sound", &"roles", &"colour"], "nodes": _leaf_of_the_lobby(index)}))
	list.append(_thing("lobby_box", [&"hose_box"], stands * Vector3(-0.82, 0.75, -1.45), {"line": "hose_box", "fixed": "floor", "wide": 0.35, "can": [&"sound", &"roles"]}))
	list.append(_thing("lobby_alarm", [&"alarm"], stands * Vector3(-0.92, 1.64, -1.47), {"line": "alarm", "fixed": "wall", "wide": 0.14, "near": 1.8, "can": [&"sound", &"roles"]}))
	_hang_lamps(LOBBY, way.lobby)
	list.append(_thing("lobby_phone", [&"phone"], func() -> Vector3:
		return stands * Lobby.PHONE if not (way.leads() and way.maze.floor_two.rules.has_phone) else Vector3.INF, {"line": "phone", "wide": 0.14, "near": 1.8, "nature": {&"sound": 1}, "can": [&"roles"]}))


## The leaf of one of the lobby's two doors, without the hinge that swings it.
func _leaf_of_the_lobby(index: int) -> Array:
	var hinge: Vector3 = [Lobby.HINGE_A, Lobby.HINGE_B][index]
	for part: Node in way.lobby.get_children():
		if part is Node3D and (part as Node3D).position.is_equal_approx(hinge):
			return part.get_children()
	return []


# --- the maze -----------------------------------------------------------------------------------------------------------


func _list_maze() -> void:
	var floor_two := way.maze.floor_two
	_put_on_the_switch(floor_two.outside)
	_list_common(MAZE, floor_two.outside.find_children("*", "MeshInstance3D", true, false), ["paper"], ["carpet"], ["soffit"])
	var list: Array[Thing] = _lists[MAZE]
	for id: String in PLACES:
		var row: Dictionary = PLACES[id]
		var can: Array = (row["nature"] as Dictionary).keys() + (row.get("also", {}) as Dictionary).keys() + [&"roles", &"light", &"colour", &"sound"]
		var thing := _thing(id, row["kinds"], func() -> Vector3: return _before_the_wrong(id), {"line": row.get("line", id), "near": 3.4, "wide": 0.6, "yields": true, "can": can})
		if id == "exit":
			_exit = thing
		list.append(thing)
	for id: String in HANGS:
		var row: Dictionary = HANGS[id]
		var shell := floor_two.outside.part(id)
		if shell == null:
			continue
		var up: float = row.get("up", 0.0)
		var more := row.duplicate()
		more["line"] = row.get("line", id)
		more["nodes"] = [shell]
		list.append(_thing(id, row["kinds"], func() -> Vector3:
			return shell.global_position + Vector3.UP * up if is_instance_valid(shell) and shell.is_visible_in_tree() else Vector3.INF, more))
		if FRAMED.has(id):
			_with_its_frame(list[-1], shell, FRAMED[id])
	for rest: float in [-1.0, 1.0]:
		_gap_skins[rest] = Gap.skin(WayLamp.BROKEN_OUT, rest, PANEL)
		floor_two.let_end(_gap_skins[rest])
	var exit_word: Dictionary = (_text.get("signs", {}).get("exit_lamp", [{}, {}]) as Array)[1]
	for index in Plan.SIGNS.size():
		var shell := floor_two.outside.part("sign_%d" % index)
		if shell != null:
			var word := _break_off_from(shell, index, exit_word)
			list.append(_thing("sign_%d" % index, [&"sign"], func() -> Vector3:
				return _in_world(floor_two.rules.sign_place(index)) if is_instance_valid(shell) and shell.is_visible_in_tree() else Vector3.INF, {"line": "sign", "fixed": "wall", "wide": 0.25, "near": 2.4, "nodes": word.lamps() if word != null else [shell], "by_turns": word != null}))
	var of_a_kind := {}
	for row: Array in Plan.LANDMARKS:
		if BUILT_IN.has(row[0]):
			var about: Array = BUILT_IN[row[0]]
			of_a_kind[row[0]] = int(of_a_kind.get(row[0], -1)) + 1
			var called: String = row[0] if of_a_kind[row[0]] == 0 else "%s_%d" % [row[0], of_a_kind[row[0]]]
			var at: Vector2 = Plan.at(Vector2i(row[1], row[2])) + Plan.HEADINGS[row[3]] * (Plan.HALF - 0.05)
			list.append(_thing(called, about[0], _in_world(Vector3(at.x, at.y, about[1])), {"line": BUILT_IN_LINES.get(row[0], row[0]), "fixed": "wall", "can": [&"sound", &"roles"]}))
	list.append(_thing("empty_room", [&"room"], func() -> Vector3:
		return _eye() + _ahead() * 2.0 if Plan.is_off_the_map(_on_plan(_eye())) else Vector3.INF, {"line": "empty_room", "near": 3.2, "yields": true, "can": [&"sound", &"roles", &"light", &"colour"]}))
	list.append(_thing("the_door", [&"door"], _in_world(Vector3(Plan.DOOR_X, Plan.DOOR_Y, 1.15)), {"line": "door", "near": 2.0, "wide": 0.45, "can": [&"sound", &"roles"]}))
	list.append(_thing("maze_door", [&"fire_door", &"door"], _in_world(Vector3(Plan.SIDE_WAY_X - 0.1, Plan.RIGHT_WAY_Y, 1.15)), {"line": "fire_door", "near": 2.2, "wide": 0.45, "can": [&"sound", &"roles"]}))
	var phone := floor_two.outside.part("phone")
	list.append(_thing("phone", [&"phone"], func() -> Vector3:
		return _in_world(Rules.CALLS[floor_two.rules.call_place]) if not floor_two.rules.has_phone and floor_two.rules.call_place > 0 else Vector3.INF, {"line": "phone", "wide": 0.14, "near": 1.8, "nature": {&"sound": 1}, "nodes": [phone] if phone != null else [], "can": [&"there", &"size", &"up", &"colour", &"roles", &"many", &"turned"]}))
	_in_the_maze = Node3D.new()
	floor_two.add_child(_in_the_maze)
	_wet_a_window(_in_the_maze)
	_hang_lamps(MAZE, _in_the_maze)
	_lay_slips(_in_the_maze)
	var pillars := _pillars()
	if not pillars.is_empty():
		list.append(_thing("pillar", [&"pillar"], func() -> Vector3: return _nearest_pillar(pillars), {"line": "pillar", "near": 2.8, "wide": 0.35, "can": [&"sound", &"roles"]}))
	for who: String in VOICES:
		var row: Array = VOICES[who]
		var at: Vector2 = row[0]
		var out: Vector2 = row[1]
		var wood := at - out * 0.115
		_let_talk(MAZE, who, _in_the_maze, Vector3(wood.x, 1.5, -wood.y), Vector3(out.x, 0.0, -out.y), 0.0)


## What hangs on a wall goes with its frame, though that is one with the wall.
func _with_its_frame(thing: Thing, shell: Node3D, called: Array) -> void:
	var pieces := []
	for part: MeshInstance3D in shell.find_children("*", "MeshInstance3D", true, false):
		var round_it := (part.global_transform * part.get_aabb()).grow(FRAME_ROUND)
		for wall: Node in way.maze.floor_two.outside.find_child("maze", true, false).get_children():
			if wall is MeshInstance3D and (wall as MeshInstance3D).mesh is ArrayMesh:
				var box := (wall as MeshInstance3D).global_transform.affine_inverse() * round_it
				if (wall as MeshInstance3D).mesh.get_aabb().intersects(box):
					pieces.append({"wall": wall, "box": box, "called": called})
	if not pieces.is_empty():
		bodies.add(thing, pieces[0]["wall"], pieces, shell.global_position)
		var parts: Array[Node3D] = [shell]
		thing.nodes = parts + thing.nodes


## The word on one of the maze's own lamps, if it is there.
func _break_off_from(shell: Node3D, index: int, said: Dictionary) -> WayLamp:
	var word := WayLamp.new("way_lamp_%d" % index, shell, said, _gap_skins)
	if not word.has_word():
		word.free()
		return null
	shell.add_child(word)
	_way_lamps[StringName("sign_%d" % index)] = word
	_place(MAZE, word.sign)
	return word


## What the maze's plan calls so, or `else_so` where this one has none of it.
static func _planned(what: StringName, else_so: Variant) -> Variant:
	return (Plan as Script).get_script_constant_map().get(what, else_so)


## What stands in the rooms that are on no map and is as broad as it is deep, by its middle on the plan.
static func _pillars() -> PackedVector2Array:
	var found := PackedVector2Array()
	for rows: StringName in [&"EMPTY_WALLS", &"PILLARS"]:
		for row: Rect2 in _planned(rows, []):
			if absf(row.size.x - row.size.y) < 0.15:
				found.append(row.get_center())
	return found


## The one before her that she looks at most.
func _nearest_pillar(pillars: PackedVector2Array) -> Vector3:
	var here := _on_plan(_eye())
	var ahead := _on_plan(_eye() + _ahead()) - here
	var best := Vector3.INF
	var least := 0.6
	for pillar in pillars:
		var to := pillar - here
		if to.length() > 4.5 or ahead.length() < 0.05:
			continue
		var off := absf(ahead.angle_to(to))
		if off < least:
			least = off
			best = _in_world(Vector3(pillar.x, pillar.y, 1.35))
	return best


## Which of the rooms that are on no map she is in: `empty`, or `pillars`.
func _off_the_map() -> String:
	var here := _on_plan(_eye())
	if (_planned(&"PILLAR_ROOM", Rect2()) as Rect2).has_point(here):
		return "pillars"
	return "empty" if Plan.EMPTY_ROOM.has_point(here) else ""


## Rain on one window of the maze: it writes there.
func _wet_a_window(floor_two: Node3D) -> void:
	var shell := way.maze.floor_two.outside.part(WET_WINDOW[0])
	if shell == null:
		return
	var pane := Pane.new()
	pane.lay("pane_" + str(WET_WINDOW[0]), (_text.get("panes", {}) as Dictionary).get("window", []), "rain", WET_WINDOW[3], 0.085, _white())
	_hang_in_world(shell, pane, _facing(floor_two, WET_WINDOW[1], WET_WINDOW[2]))
	_place(MAZE, pane)


## Whether words have taken away what these words are on: a machine, a window.
func _is_gone(source: Source) -> bool:
	var thing: Thing = _known.get(StringName(str(source.id).trim_prefix("pane_")))
	return thing != null and int(thing.state.get(&"there", 1)) < 0


## Six old notes along the way, one for each look of the maze and seen in that one only, each with a single character that nobody can read. Where
## they lie the plan says, `SLIPS`: the name, the place on the plan, how far it is turned (degrees) and the look. The floor lays them itself and
## takes them away (`part`); one that has none gets the note that comes into the hand, with a lamp of its own.
func _lay_slips(floor_two: Node3D) -> void:
	var rules := way.maze.floor_two.rules
	for row: Array in _planned(&"SLIPS", []):
		var id := StringName(str(row[0]))
		var model := NOTE % id
		var lies := way.maze.floor_two.outside.part(str(id))
		var is_mine := lies == null
		if is_mine:
			if not ResourceLoader.exists(model):
				continue
			lies = Lying.new()
			(lies as Lying).lay(_on_its_back(model), _white() * ON_THE_CARPET[int(row[4]) % ON_THE_CARPET.size()], Vector3.DOWN)
			floor_two.add_child(lies)
			lies.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(row[1], OVER_THE_PILE, -float(row[2])))
		_slips[id] = [lies, int(row[4]), is_mine]
		(_lists[MAZE] as Array).append(_thing(id, [&"note", &"paper"], func() -> Vector3:
			return lies.global_position if is_instance_valid(lies) and rules.look == int(row[4]) and not has_taken(id) else Vector3.INF, {
			"line": "slip", "near": 2.4, "wide": 0.16, "takes": {"id": id, "model": model}, "nodes": [lies], "can": [&"sound", &"roles"]}))


## A note as it lies: its face up, and its lowest corner on the ground.
static func _on_its_back(model: String) -> Node3D:
	var note := (load(model) as PackedScene).instantiate() as Node3D
	var lying := Node3D.new()
	lying.add_child(note)
	note.rotation.x = -PI * 0.5
	note.position.y = -Holding.box_of(lying).position.y
	return lying


## A note of mine is there in its own look, until she has it. Whatever of this floor she has, in this run or since before, the floor is told: its
## own pieces go with it, and it counts the monkeys.
func _follow_slips() -> void:
	var rules := way.maze.floor_two.rules
	for id: StringName in _slips:
		var lies := _slips[id][0] as Node3D
		if _slips[id][2] and is_instance_valid(lies):
			lies.visible = int(_slips[id][1]) == rules.look and not has_taken(id)
	for id: StringName in has:
		if TO_TAKE.has(id) and not rules.taken.has(id):
			rules.take(id)


func _let_talk(part: String, who: String, on: Node3D, ear: Vector3, out: Vector3, floor_height: float) -> void:
	var said: Dictionary = (_text.get("walls", {}) as Dictionary).get(who, {})
	if said.is_empty():
		return
	var voice := Voice.new()
	voice.keeps_free = DOOR_PLATE
	voice.lay("voice_" + who, said, ear, out, floor_height, _white())
	on.add_child(voice)
	_place(part, voice)


func _place(part: String, source: Source) -> void:
	source.set_locale(_language)
	(_sources.get_or_add(part, []) as Array).append(source)


func _hang_in_world(on: Node3D, what: Node3D, stands: Transform3D) -> void:
	on.add_child(what)
	what.global_transform = stands


## A place on the plan (height last) that looks this way, for whoever reads it: x right, y up, z out of it. In the world.
static func _facing(floor_two: Node3D, place: Vector3, out: Vector2) -> Transform3D:
	var looks := Vector3(out.x, 0.0, -out.y)
	return floor_two.global_transform * Transform3D(Basis(Vector3.UP.cross(looks), Vector3.UP, looks), Vector3(place.x, place.z, -place.y))


# --- the films ----------------------------------------------------------------------------------------------------------


func _list_film() -> void:
	var ground := _ground_of(_part)
	var walls := ground.find_children("*", "MeshInstance3D", true, false) if ground != null else []
	_list_common(_part, walls, FILM_MADE_OF[0], FILM_MADE_OF[1], FILM_MADE_OF[2])


## Where a straight way through a film ends (`_ends`), and on what.
func _ends_in_film(from: Vector3, to: Vector3) -> Vector3:
	var passage := way.maze.films.passage
	var room := passage.films.world(_film())
	var into := room.place.affine_inverse()
	var a := into * _on_plan3(from)
	var b := into * _on_plan3(to)
	var here := into * passage.feet
	var share := 1.0
	var far := Vector2(b.x - a.x, b.y - a.y).length()
	_ended_on = "wallpaper"
	for index in room.walls.size():
		var wall := room.walls[index]
		var low := minf(wall[0].z, wall[1].z)
		var high := maxf(wall[0].z, wall[1].z) + room.heights[index]
		var met: Variant = Geometry2D.segment_intersects_segment(Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(wall[0].x, wall[0].y), Vector2(wall[1].x, wall[1].y))
		if met != null:
			var at := Vector2(a.x, a.y).distance_to(met) / maxf(far, 0.0001)
			var up := lerpf(a.z, b.z, at)
			if up > low - 0.1 and up < high:
				share = minf(share, at)
	var end := a.lerp(b, share)
	var ground := passage.films.ground(room.place * Vector3(end.x, end.y, here.z), [_film()])
	var under := (into * Vector3(0.0, 0.0, ground)).z if ground != INF else here.z
	if end.z < under and a.z > under:
		share *= (a.z - under) / (a.z - end.z)
		_ended_on = "carpet"
	elif end.z > here.z + _ceiling() and a.z < here.z + _ceiling():
		share *= (here.z + _ceiling() - a.z) / (end.z - a.z)
		_ended_on = "ceiling"
	return from.lerp(to, share) if share < 1.0 else Vector3.INF


## How high the room is that the player stands in.
func _ceiling() -> float:
	if not _in_film():
		return CEILINGS[_part]
	const BESIDE := 2.2
	const A_WALL := 2.0
	var passage := way.maze.films.passage
	var room := passage.films.world(_film())
	var here := room.place.affine_inverse() * passage.feet
	var least := INF
	for index in room.walls.size():
		var wall := room.walls[index]
		if room.heights[index] < A_WALL or absf(wall[0].z - here.z) > A_WALL:
			continue
		var beside := Geometry2D.get_closest_point_to_segment(Vector2(here.x, here.y), Vector2(wall[0].x, wall[0].y), Vector2(wall[1].x, wall[1].y))
		if beside.distance_to(Vector2(here.x, here.y)) < BESIDE:
			least = minf(least, room.heights[index])
	return least if least != INF else FILM_CEILING


## How high the floor under the player lies, in the world.
func _floor_here() -> float:
	if _in_film():
		return _in_world(way.maze.films.passage.feet).y
	return way.maze.floor_two.global_position.y if way.leads() else way.global_position.y


# --- where things are, and what is before the eyes ----------------------------------------------------------------------


func _eye() -> Vector3:
	var eye := camera()
	return eye.global_position if eye != null else way.global_position


func _ahead() -> Vector3:
	var eye := camera()
	return -eye.global_basis.z if eye != null else Vector3.FORWARD


func _in_world(place: Vector3) -> Vector3:
	return way.maze.floor_two.global_transform * Vector3(place.x, place.z, -place.y)


func _on_plan3(point: Vector3) -> Vector3:
	var at := way.maze.floor_two.global_transform.affine_inverse() * point
	return Vector3(at.x, -at.z, at.y)


func _on_plan(point: Vector3) -> Vector2:
	var at := _on_plan3(point)
	return Vector2(at.x, at.y)


func _nearest_lamp() -> Vector3:
	var eye := _eye()
	var ahead := _ahead()
	var best := Vector3.INF
	var least := INF
	for lamp in _lamps_here():
		var to := lamp - eye
		var far := to.length()
		if far > 9.0:
			continue
		var off := ahead.angle_to(to) + far * 0.05
		if off < least:
			least = off
			best = lamp
	return best


func _lamps_here() -> Array[Vector3]:
	if _part == LOBBY:
		return [way.lobby.global_transform * LOBBY_LAMP] as Array[Vector3]
	if _part == HOTEL and way.hotel != null and way.hotel.hotel != null:
		if not bodies.lamps.has("hotel_meta"):
			var places: Array[Vector3] = []
			for lamp: Dictionary in way.hotel.hotel.level.get_meta("lamps", []):
				if int(lamp["storey"]) == 0 and lamp["seen"] and str(lamp["piece"]).begins_with("lamp_"):
					places.append(way.to_global(lamp["at"]))
			bodies.lamps["hotel_meta"] = places
		return bodies.lamps["hotel_meta"]
	return bodies.lamps.get(_part, [] as Array[Vector3])


## What the look ends on when nothing in particular is in it: the wall, the floor or the ceiling.
func _look_ends_on(what: String) -> Vector3:
	var now := Engine.get_process_frames()
	if now != _looked_at:
		_looked_at = now
		_in_the_look = {}
		var eye := _eye()
		var ahead := _ahead()
		var end := _ends(eye, eye + ahead * 3.0)
		if end != Vector3.INF:
			var up := end.y - _floor_here()
			_in_the_look = {_ended_on if _in_film() else ("carpet" if up < 0.12 else ("ceiling" if up > _ceiling() - 0.12 else "wallpaper")): end}
	return _in_the_look.get(what, Vector3.INF)


## Where a straight way ends at a wall, the floor or the ceiling; INF if nothing is in it.
func _ends(from: Vector3, to: Vector3) -> Vector3:
	if not way.leads():
		var hit := way.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
		return hit["position"] if not hit.is_empty() else Vector3.INF
	if _in_film():
		return _ends_in_film(from, to)
	var a := _on_plan3(from)
	var b := _on_plan3(to)
	var share := 1.0
	var clear := _clear_ground()
	var steps := maxi(1, ceili(Vector2(b.x - a.x, b.y - a.y).length() / 0.05))
	# A room that has grown is measured by itself: the plan knows nothing of its walls.
	for step in range(0, steps + 1 if way.maze.floor_two.rules.room.is_empty() else 0):
		var at := a.lerp(b, float(step) / steps)
		if not clear >> way.maze.floor_two.rules.plan.ground(at.x, at.y) & 1:
			share = float(step) / steps
			# Where exactly, between the last step and this one.
			var free := maxf(0.0, float(step - 1) / steps)
			for nearer in 6 if step > 0 else 0:
				at = a.lerp(b, (free + share) * 0.5)
				if clear >> way.maze.floor_two.rules.plan.ground(at.x, at.y) & 1:
					free = (free + share) * 0.5
				else:
					share = (free + share) * 0.5
			break
	if b.z < 0.0 and a.z > 0.0:
		share = minf(share, a.z / (a.z - b.z))
	if b.z > Plan.CEILING and a.z < Plan.CEILING:
		share = minf(share, (Plan.CEILING - a.z) / (b.z - a.z))
	return from.lerp(to, share) if share < 1.0 else Vector3.INF


## The ground one can look across as the maze is now (`FloorTwoRules._clear_ground`).
func _clear_ground() -> int:
	var rules := way.maze.floor_two.rules
	var clear := 0
	for ground: int in [Plan.Ground.ROAD, Plan.Ground.WELL, Plan.Ground.GRILLE, Plan.Ground.NARROWING, Plan.Ground.UPSIDE, Plan.Ground.DOORS, Plan.Ground.UNMAPPED]:
		clear |= 1 << ground
	if not rules.room.is_empty():
		clear |= 1 << (Plan.Ground.STRETCHED if rules.room == "stretched" else Plan.Ground.GIANT)
	for ground: int in GROUNDS:
		if rules.is_right(GROUNDS[ground]):
			clear |= 1 << ground
	if rules.places.sunk == Rules.Places.Side.UNTOUCHED:
		clear |= 1 << Plan.Ground.BESIDE_SUNK
	if rules.places.sunk != Rules.Places.Side.PASSED:
		clear |= 1 << Plan.Ground.BEHIND_SUNK
	if rules.lobby_door > 0.55 or rules.in_lobby:
		clear |= 1 << Plan.Ground.LOBBY_DOOR
	return clear


func sees(point: Vector3) -> bool:
	var eye := _eye()
	var to := point - eye
	var far := to.length()
	# Things hang on walls and stand in them; the hotel's window is deep in one, and from beside the bed one looks into it aslant.
	var in_wall := 0.95 if not way.leads() and way.to_local(point).distance_to(HOTEL_WINDOW[0]) < 0.9 else 0.34
	return far < in_wall + 0.16 or _ends(eye, eye + to * maxf(0.1, 1.0 - in_wall / far)) == Vector3.INF


## A wrong place is before the player as long as it is what they look at or stand in.
func _before_the_wrong(id: String) -> Vector3:
	if not way.leads() or _in_film():
		return Vector3.INF
	var rules := way.maze.floor_two.rules
	if _is_right(id) and id != "exit":
		return Vector3.INF
	if id == "exit":
		return _in_world(Vector3(0.0, Plan.TOWER_Y + (Plan.TOWER_HALF if rules.y > Plan.TOWER_Y else -Plan.TOWER_HALF), 1.2)) if rules.aim() == id or rules.is_right(id) else Vector3.INF
	if rules.aim() != id and _place_underfoot() != id:
		return Vector3.INF
	# In the air before her, or where her look ends if that is nearer.
	var eye := _eye()
	var end := _ends(eye, eye + _ahead() * 2.3)
	return eye + _ahead() * (1.9 if end == Vector3.INF else maxf(0.5, eye.distance_to(end) - 0.4))


## A wall that has given way is as good as put right: behind it, it goes on. What is right in the look the maze has now can still be said right in all
## of them.
func _is_right(id: String) -> bool:
	var rules := way.maze.floor_two.rules
	return rules.opened == id or rules.is_right(id) and not rules.can_be_put_right_by_words(id)


func _place_underfoot() -> String:
	var rules := way.maze.floor_two.rules
	if not rules.room.is_empty():
		return rules.room
	return GROUNDS.get(rules.plan.ground(rules.x, rules.y), "")


# --- as the player goes on ----------------------------------------------------------------------------------------------


func _follow_the_maze() -> void:
	var rules := way.maze.floor_two.rules
	var slips := way.maze.floor_two.slips
	_follow_slips()
	for id: StringName in _way_lamps:
		(_way_lamps[id] as WayLamp).go_along(rules.look, _known[id])
	var paper := _white() * ON_THE_CARPET[rules.look] * (_lamp_level * rules.lit)
	var panel := PANEL * float(DIM_LOOK.get(rules.look, 1.0))
	for skin: ShaderMaterial in _gap_skins.values():
		skin.set_shader_parameter(&"gap_room", Vector3(paper.r, paper.g, paper.b))
		skin.set_shader_parameter(&"gap_panel", Vector3(panel.r, panel.g, panel.b))
	for id: String in PLACES:
		var place: Thing = _known.get(StringName(id))
		if place != null:
			var is_right := _is_right(id)
			place.by_nature = {} if is_right else (PLACES[id]["nature"] as Dictionary)
			if not is_right and _cures(id, place.state):
				if rules.passages.has(id):
					# The wall that words opened has shut again: it is as wrong as it was, whatever was said.
					place.state = {}
				elif rules.can_be_put_right_by_words(id):
					# What was said holds, also when the maze has begun anew since (a game that was saved).
					rules.put_right_by_words(id)
	for index in Plan.SIGNS.size():
		var sign: Thing = _known.get(StringName("sign_%d" % index))
		if sign != null:
			sign.by_nature = {&"right": -1} if Plan.SIGNS[index][3] != Plan.SIGNS[index][4] else {}
			if rules.signs_right.has(index) and not sign.state.has(&"right"):
				sign.by_nature = {}
	if _exit != null:
		_exit.leads_out = rules.is_right("exit")
	var room: Thing = _surrounding.get(MAZE)
	if room != null and not _in_film():
		var underfoot := _place_underfoot()
		room.line = underfoot if not underfoot.is_empty() else ("empty_room" if Plan.is_off_the_map(Vector2(rules.x, rules.y)) else "around")
	# How far she has come, by the corners of the shortest way.
	var cell := Vector2i(roundi(rules.x / Plan.CELL), roundi((rules.y - Plan.RIGHT_WAY_Y) / Plan.CELL))
	var corner := Plan.WAY.find(cell)
	if rules.room.is_empty() and not rules.in_lobby and not _in_film():
		_reached = maxi(_reached, corner)
		if not _been.has(cell):
			_been[cell] = true
			got_on.emit()
	if not _spoken.has("connected"):
		_spoken["connected"] = true
		rules.put_right.connect(func(_place: String) -> void: got_on.emit())
		rules.learned.connect(func(_what: String) -> void: got_on.emit())


func _follow_the_well() -> void:
	var well: Thing = _known.get(&"well")
	if well != null and _part == HOTEL:
		well.by_nature = {} if way.well.does == WellScript.Does.WAITS or _straight() else {&"right": -1, &"light": -1}


func _straight() -> bool:
	return way.well.does == WellScript.Does.STRAIGHTENS or bool(_spoken.get("straightened", false))


func setting() -> Dictionary:
	var now := {"place": _part}
	if _in_film():
		now = {"place": "film", "film": _part.trim_prefix(FILM)}
	for source in sources():
		if source is Voice and source.global_position.distance_to(_eye()) < BESIDE_A_VOICE:
			now["beside"] = "voice"
	if way.leads():
		var floor_two := way.maze.floor_two
		for id: String in PLACES:
			now[id] = "right" if _is_right(id) else "wrong"
		var here := Vector2(floor_two.rules.x, floor_two.rules.y)
		var nearest: Slips.Machine = null
		for machine in floor_two.slips.machines:
			if nearest == null or machine.at.distance_to(here) < nearest.at.distance_to(here):
				nearest = machine
		now["machine"] = "water" if nearest.water >= 0.0 else ("pills" if nearest.medicine else "cans")
		now["cart"] = "medical" if floor_two.slips.trolley else "linen"
		now["room"] = _off_the_map()
	return now


func is_busy() -> bool:
	if not _going.is_empty() or way.is_gone():
		return true
	if not way.leads():
		return way.is_busy()
	# What a machine or the cart has become stays so while she is about; only while it happens she keeps her hands to herself.
	if _in_film():
		return way.maze.films.passage.holding
	var rules := way.maze.floor_two.rules
	return rules.holding or rules.lesson.shown or rules.phone_in_reach() or _something_happens()


## The phone goes down while her hand is out or something lies open.
func hands_full(yes: bool) -> void:
	if way.maze != null and way.maze.hud != null:
		way.maze.hud.aside = yes


func _something_happens() -> bool:
	var slips := way.maze.floor_two.slips
	for machine in slips.machines:
		if machine.light < 1.0 or _is_its_own(machine):
			return true
	return slips.cart_light < 1.0


## While a machine chokes on its medicine and while the water runs, its glass is its own.
func _is_its_own(machine: Slips.Machine) -> bool:
	return machine.water >= 0.0 or machine.medicine and machine.fall < way.maze.floor_two.slips.fall_lasts() + 1.5


func set_locale(code: String) -> void:
	_language = code


## A film may be lower or narrower than the screen; the rest is black.
func frame() -> Rect2:
	var shape := FilmLooks.of(_film()).shape if _in_film() else 0.0
	if shape <= 0.0:
		return super()
	var picture := Vector2(minf(1600.0, 900.0 * shape), minf(900.0, 1600.0 / shape))
	return Rect2((Vector2(1600.0, 900.0) - picture) * 0.5, picture)


func he_speaks(yes: bool) -> void:
	if way.is_maze_ready():
		way.maze.hud.lesson.waits = yes


func daylight() -> float:
	return 0.80 * lerpf(0.16, 1.0, clampf(_lamp_level, 0.0, 1.0))


# --- what words do ------------------------------------------------------------------------------------------------------


func prepare(changer: Changer) -> void:
	var white := _white()
	changer.measure = white
	changer.blocked = _ends
	changer.light_number = &"lm_shift"
	changer.stands_at = _can_stand
	changer.heals = true
	changer.ends = _let_end
	bodies.general = changer


## Paint on what is not there in every look ends where that does. The hotel and the films have one look only.
func _let_end(paint: ShaderMaterial) -> void:
	if _part == LOBBY or _part == MAZE:
		way.maze.floor_two.let_end(paint)


## White paper under the hotel's lamps, in the lens's own measure. A film's light is brought to that measure only in the picture.
func _white() -> Color:
	var graded := Vector3.ONE
	if _in_film():
		var look := FilmLooks.of(_film())
		graded = look.balance * pow(2.0, look.stops)
	return Color(1.0 / Pieces.FOR_EYE.x / graded.x, 1.0 / Pieces.FOR_EYE.y / graded.y, 1.0 / Pieces.FOR_EYE.z / graded.z)


func _can_stand(point: Vector3) -> bool:
	if bodies.is_door_at(_part, point, 0.62):
		return false
	if _in_film():
		var passage := way.maze.films.passage
		var stands := _on_plan3(point)
		return passage.films.ground(Vector3(stands.x, stands.y, passage.feet.z), [_film()]) != INF
	if way.leads():
		var at := _on_plan(point)
		return _clear_ground() >> way.maze.floor_two.rules.plan.ground(at.x, at.y) & 1 or _part_of_a_wall(at)
	var under := way.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(point.x, way.global_position.y + 1.3, point.z), Vector3(point.x, way.global_position.y - 0.4, point.z)))
	return not under.is_empty() or not way.leads()


## Something that hangs on a wall or is let into it stands in the wall's ground.
func _part_of_a_wall(at: Vector2) -> bool:
	var plan := way.maze.floor_two.rules.plan
	return plan.ground(at.x, at.y) == Plan.Ground.WALL


func will_change(about: Array[Thing]) -> void:
	bodies.will_change(about)


func refuses(thing: Thing, axis: StringName, value: Variant) -> String:
	var id := str(thing.id)
	if not PLACES.has(id) or axis in [&"roles", &"no_exit", &"light", &"colour", &"sound"]:
		return ""
	if not way.leads() or not _cures(id, {axis: value}):
		return "" if axis != &"there" else "not_so"
	var rules := way.maze.floor_two.rules
	if _is_right(id):
		return "already"
	return "" if rules.can_be_put_right_by_words(id) else "not_yet"


func change(thing: Thing, state: Dictionary, sudden: bool) -> bool:
	var id := str(thing.id)
	if _coats.has(thing.id):
		(_coats[thing.id] as Coat).wear(str(state.get(&"colour", "")))
		return true
	if PLACES.has(id):
		if way.leads() and not state.is_empty() and _cures(id, state):
			way.maze.floor_two.rules.put_right_by_words(id)
		_light_lamps(sudden)
		return true
	if _lamps.has(thing.id):
		# It has a light of its own, and the rest is done to it as to anything.
		var lamp := _lamps[thing.id] as WallLamp
		lamp.burns = 0.0 if thing.shown(&"light") < 0 or int(state.get(&"there", 1)) < 0 else (1.7 if thing.shown(&"light") > 0 else 1.0)
		var paint: Color = Changer.COLOURS.get(state.get(&"colour", ""), Color.BLACK)
		lamp.throws(Vector3(paint.r, paint.g, paint.b) if paint != Color.BLACK else WallLamp.GREEN)
		return false
	if id.ends_with("_lamp") or thing.surrounds:
		_light_lamps(sudden)
		return true
	if id == "well":
		_turn_the_well(thing, sudden)
		return true
	if id.begins_with("vending_") and way.is_maze_ready():
		# One that is silent, or not there at all, does not hum on.
		var hushed := way.maze.sounds.hushed
		hushed.erase(int(id.trim_prefix("vending_")))
		if int(state.get(&"there", 1)) < 0 or int(state.get(&"sound", 1)) < 0:
			hushed.append(int(id.trim_prefix("vending_")))
	if id.begins_with("sign_") and way.leads():
		var index := int(id.trim_prefix("sign_"))
		if state.has(&"right"):
			if int(state[&"right"]) >= 0:
				way.maze.floor_two.rules.signs_right[index] = true
			else:
				way.maze.floor_two.rules.signs_right.erase(index)
	return bodies.change(thing, sudden)


## Whether a state says that a wrong place is not wrong, or something as good.
static func _cures(id: String, state: Dictionary) -> bool:
	var nature: Dictionary = PLACES[id]["nature"]
	for axis: StringName in nature:
		if not state.has(axis):
			continue
		var value := int(state[axis])
		if axis == &"many":
			if value <= 1:
				return true
		elif value == 0 or signi(value) != signi(nature[axis]):
			return true
	var also: Dictionary = PLACES[id].get("also", {})
	for axis: StringName in also:
		if state.has(axis) and signi(int(state[axis])) == signi(also[axis]):
			return true
	return false


func _turn_the_well(thing: Thing, sudden: bool) -> void:
	if way.leads() or way.hotel.hotel == null:
		return
	var well := way.well
	var wrung := well.does != WellScript.Does.WAITS and not _straight()
	var askew := thing.stands(&"right") < 0 and thing.state.has(&"right") or thing.stands(&"light") < 0 and thing.state.has(&"light") or thing.shown(&"turned") > 0 or thing.shown(&"moves") > 0
	var straight := thing.state.has(&"right") and thing.stands(&"right") >= 0 or thing.state.has(&"light") and thing.stands(&"light") > 0
	if askew and not wrung and well.does in [WellScript.Does.WAITS, WellScript.Does.RESTS]:
		_spoken["straightened"] = false
		if sudden or well.does == WellScript.Does.RESTS:
			well.be_wrung()
		else:
			well.fall()
	elif straight and wrung and well.does == WellScript.Does.RESTS:
		_spoken["straightened"] = true
		well.straighten()


# --- lamps --------------------------------------------------------------------------------------------------------------


## All the lamps of this floor hang on one line: what is said about one, or about the place, holds for all. A film's hang on its own.
func _light_lamps(sudden: bool) -> void:
	var light := 0
	var paint := ""
	for part: String in [_part] if _in_film() else [HOTEL, LOBBY, MAZE]:
		for thing: Thing in [_known.get(StringName(part)), _known.get(StringName(part + "_lamp"))]:
			if thing == null:
				continue
			if thing.shown(&"light") != 0:
				light = thing.shown(&"light")
			if int(thing.state.get(&"there", 1)) < 0:
				light = -1
			if thing.state.has(&"colour"):
				paint = thing.state[&"colour"]
	for id: String in PLACES:
		var place: Thing = _known.get(StringName(id))
		if place != null and place.at() != Vector3.INF:
			if place.state.has(&"colour"):
				paint = place.state[&"colour"]
			if place.state.has(&"light") and int(place.state[&"light"]) < 0:
				light = -1
	var goal := DARK if light < 0 else (BRIGHT if light > 0 else 1.0)
	_lamp_colour = LAMP_COLOURS.get(paint, Vector3.ONE)
	if is_equal_approx(goal, _lamp_goal):
		return
	_lamp_goal = goal
	_lamp_time = 0.0
	_lamp_steps = [] if sudden else (GOES_OUT if goal < 0.5 else STRIKES)
	if not sudden:
		_hear(&"cuts" if goal < 0.5 else &"strikes", _nearest_lamp())


func _advance_lamps(delta: float) -> void:
	_lamp_time += delta
	var share := 1.0
	for step: Array in _lamp_steps:
		if _lamp_time >= float(step[0]):
			share = step[1]
	if _lamp_steps.is_empty() or _lamp_time > float(_lamp_steps[-1][0]):
		_lamp_level = _lamp_goal
	else:
		_lamp_level = lerpf(DARK, maxf(_lamp_goal, 1.0), share)
	for lamp: WallLamp in _lamps.values():
		lamp.stands_in(_lamp_level * (way.maze.floor_two.rules.lit if way.leads() else _own_light))
	_balance = _balance.lerp(_lamp_colour, 1.0 - exp(-delta * 5.0))
	if _balance.distance_to(_lamp_colour) < 0.002:
		_balance = _lamp_colour
	var lens := _lens()
	if lens != null:
		lens.white_balance = Lens.WHITE_BALANCE * _balance
		if _going.is_empty() and lens.darkness > 0.0 and not (way.leads() and way.maze.floor_two.rules.done and not way.maze.goes_further):
			lens.darkness = maxf(0.0, lens.darkness - delta / COMES)
	if _in_film():
		if not is_equal_approx(_lamp_level, _lamp_shown):
			_lamp_shown = _lamp_level
			_light_film(_lamp_level)
	elif way.leads():
		way.maze.floor_two.lamps = _lamp_level
	elif way.hotel.hotel != null and not way.well.is_moving() and not is_equal_approx(_lamp_level, _lamp_shown):
		_lamp_shown = _lamp_level
		way.hotel.hotel.set_storey(0, 0.0, _lamp_level)


## The glasses in the wrong places that shine by themselves are lamps too: where the light goes out they do (`hotel_surface.gdshaderinc`).
func _put_on_the_switch(ground: Node3D) -> void:
	for mesh: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		var made := mesh.mesh as ArrayMesh
		for index in made.get_surface_count() if made != null else 0:
			var called := made.surface_get_name(index)
			if GLASSES.any(func(glass: String) -> bool: return called.begins_with(glass)):
				# What it wears where it may be cut off (`FloorTwoPieces`) is another material than its own.
				for material: ShaderMaterial in [made.surface_get_material(index), mesh.get_active_material(index)]:
					material.set_shader_parameter(&"glow_follows", 2.0)


## A film's own switch: its tired lamps go on flickering on top of this. Where the light is out the lamps themselves have to be
## dark altogether, or they would be all one saw; the light behind the last doorway is no lamp.
func _light_film(level_now: float) -> void:
	for piece: Node in _ground_of(_part).get_children():
		if not piece is RealPiece:
			continue
		for part in (piece as RealPiece).parts():
			for index in part.mesh.get_surface_count():
				var material := part.mesh.surface_get_material(index) as ShaderMaterial
				if material == null:
					continue
				material.set_shader_parameter(&"lit", level_now)
				var called := (part.mesh as ArrayMesh).surface_get_name(index)
				if not FILM_LAMPS.any(func(lamp: String) -> bool: return called.begins_with(lamp)):
					continue
				var shows: Variant = material.get_meta(&"shows") if material.has_meta(&"shows") else material.get_shader_parameter(&"shows")
				if shows is Vector3:
					material.set_meta(&"shows", shows)
					material.set_shader_parameter(&"shows", (shows as Vector3) * lerpf(0.02, 1.0, smoothstep(DARK, 0.4, level_now)))


func _lens() -> Lens:
	return way.maze.film.body.lens if way.leads() else (way.hotel.filming.lens if way.hotel != null and way.hotel.filming != null else null)


func _hear(what: StringName, at: Vector3) -> void:
	if way.sounds != null and HEARD.has(what) and at != Vector3.INF:
		var how: Array = HEARD[what]
		way.sounds.sound(how[0], way.to_local(at), float(how[1]) * randf_range(0.97, 1.03), how[2])


# --- seeing -------------------------------------------------------------------------------------------------------------


func on_glass(point: Vector3) -> Vector2:
	var eye := camera()
	if eye == null or eye.is_position_behind(point):
		return Vector2.INF
	var size := eye.get_viewport().get_visible_rect().size
	if way.leads():
		return way.maze.film.on_glass(eye.unproject_position(point) / size) * size
	return way.hotel.filming.on_screen(point) * size


## The camera is in the player's own hands here: her height, a picture that leans or stands on its head, and a nearer look all
## go through what holds it.
func sees_as(view: Dictionary, nearer: float, towards: Vector3) -> void:
	if way.is_gone():
		return
	_lifted = clampf(EYE * float(view.get("height", 1.0)) + float(view.get("lift", 0.0)), 0.16, _ceiling() - 0.10) - EYE
	_leans = float(view.get("roll", 0.0)) + sin(Time.get_ticks_msec() * 0.0011) * float(view.get("sway", 0.0))
	_nearer = nearer
	_towards = towards
	if way.leads():
		var pitch: float = way.maze.films.passage.pitch if _in_film() else way.maze.floor_two.rules.pitch
		way.maze.floor_two.by_words = Transform3D(Basis(Vector3.BACK, _leans), Vector3(0.0, cos(pitch), -sin(pitch)) * _lifted)
	elif way.hotel != null and way.hotel.filming != null:
		way.hotel.filming.eye_height = EYE + _lifted


## The hands have put the camera where it is by now, in the hotel (`HotelVisit._process`) as in the maze (`FloorTwo.show_now`). This is what
## words add: she bends nearer, all of the way, for this lens has no other; and in the hotel the picture leans.
func _lean() -> void:
	var eye := camera()
	if eye == null or eye.global_transform.is_equal_approx(_leaned):
		return
	var leans := _leans if not way.leads() else 0.0
	if _nearer <= 1.001 and is_zero_approx(leans):
		_leaned = Transform3D.IDENTITY
		return
	if _nearer > 1.001 and _towards != Vector3.INF:
		var far := eye.global_position.distance_to(_towards)
		eye.global_position = eye.global_position.lerp(_towards, clampf(1.0 - maxf(1.0 / _nearer, KEEPS_OFF / maxf(far, 0.01)), 0.0, 1.0))
	if not is_zero_approx(leans):
		eye.global_basis = eye.global_basis * Basis(Vector3.BACK, leans)
	_leaned = eye.global_transform


func facing() -> Vector2:
	if not way.leads():
		return Vector2.INF
	var rules := way.maze.floor_two.rules
	var yaw: float = way.maze.films.passage.yaw if _in_film() else rules.yaw
	return Vector2(rad_to_deg(yaw + way.maze.floor_two.global_rotation.y), rad_to_deg(way.maze.films.passage.pitch if _in_film() else rules.pitch))


# --- out ----------------------------------------------------------------------------------------------------------------


func leads_on() -> bool:
	return true


func is_walked_through(thing: Thing) -> bool:
	return thing == _exit


func leave_by(thing: Thing) -> void:
	if not _going.is_empty():
		return
	var to := _next_place()
	_going = {"to": to, "time": 0.0, "there": false}
	_hear(&"leaves", thing.at() if thing != null and thing.at() != Vector3.INF else _eye())


## A way out that words made leads on, not all the way: behind it is what comes next on this floor.
func _next_place() -> String:
	if not way.leads():
		return Way.PLACES[0]
	var rules := way.maze.floor_two.rules
	if rules.in_lobby:
		return Way.PLACES[1]
	var stage := 0
	for index in range(1, Way.PLACES.size()):
		if Rules.STARTS.has(Way.PLACES[index]) and _reached >= int(Rules.STARTS[Way.PLACES[index]][3]):
			stage = index
	var next: String = Way.PLACES[mini(stage + 1, Way.PLACES.size() - 1)]
	return next if Rules.STARTS.has(next) or way.church != null else Way.PLACES[stage]


func _go_on(delta: float) -> void:
	if _going.is_empty():
		return
	_going["time"] = float(_going["time"]) + delta
	var time: float = _going["time"]
	var lens := _lens()
	if lens != null:
		lens.darkness = smoothstep(0.0, LEAVES, time)
	if time < LEAVES:
		return
	var to: String = _going["to"]
	if to == "exit" and way.leads() and way.maze.floor_two.rules.across and way.maze.floor_two.rules.at_gate() and way.maze.floor_two.rules.put_right_by_words("exit"):
		_going = {}
		return
	var look := way.maze.floor_two.rules.look if way.leads() else Looks.NOW
	if way.start_at(to):
		_reached = maxi(_reached, int(Rules.STARTS[to][3]) if Rules.STARTS.has(to) else 0)
		if Rules.STARTS.has(to):
			way.maze.floor_two.rules.stay_in(look, to)
		_going = {}
		var after := _lens()
		if after != null:
			after.darkness = 1.0
		_say("behind")
	elif time > WAITS_AT_MOST:
		_going = {}
