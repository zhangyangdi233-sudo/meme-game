class_name FloorTwoWay
extends "res://scripts/world/elevator_ride_level.gd"
## Floor two of the full version, as one way without a cut. The elevator opens into the hotel (`HotelVisit`), whose well is
## empty; at the end of its long corridor stands a fire door, behind it a small lobby (`FloorTwoLobby`) and a second door,
## and behind that the same hotel as a maze (`FloorTwoVisit`), which leads back into the same hall: now a lift stands in it.
## That lift shuts, goes, and opens on the church, an island in the dark (`scripts/church/church_ride.gd`).
##
## All of it stands in one world: the maze is put down so that its first crossing lies behind the lobby. Nobody is carried
## off. In the lobby, with the first door shut, only this changes: until then the player's own body walks (`walked`), from
## then on the maze's rules say where it is (`lead`), and the camera goes over from one pair of hands into the same hands.
## The hotel's rooms go then; its sounds stay, they are the player's ears.

const WORDS := "res://scripts/world/floor_two/floor_two_things.gd"
const CHURCH_WORDS := "res://scripts/church/church_words.gd"
const Hotel = preload("res://scripts/world/hotel_visit.gd")
const HotelRooms = preload("res://scripts/world/hotel_floor.gd")
const Stock = preload("res://scripts/world/hotel_stock.gd")
const Maze = preload("res://scripts/world/floor_two/floor_two_visit.gd")
const Lobby = preload("res://scripts/world/floor_two/floor_two_lobby.gd")
const Well = preload("res://scripts/world/floor_two/floor_two_well.gd")
const Opening = preload("res://scripts/world/floor_two/floor_two_opening.gd")
const Light = preload("res://scripts/world/floor_two/floor_two_light.gd")
const OneFile = preload("res://scripts/world/one_file.gd")
const Sounds = preload("res://scripts/world/floor_two/floor_two_way_sounds.gd")
const Record = preload("res://scripts/world/floor_two/floor_two_record.gd")
const Church = preload("res://scripts/church/church_ride.gd")
const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const WallLamp = preload("res://scripts/words/word_lamp.gd")

## Where the hotel's long corridor ends, metres ahead of the elevator's doorway.
const CORRIDOR_ENDS := 39.34
## The corridor without its end wall, and the ground to match (`tools/cut_hotel_end.gd`).
const OPENED := "res://assets/floor_two_way/opened.res"
## Where the player can be put (`start_at`), in the order they come by: the lobby, then the maze's own places, and in the lift that goes to the church.
const LOBBY := "lobby"
const CHURCH := "church"
const PLACES: PackedStringArray = [LOBBY, "crooked", "narrow", "stretched", "road", "upside", "maze", "first_wall", "sunk", "giant", "second_wall", "doors", "turning", "exit", CHURCH]
## What the exit signs are made of that hang from the ceilings in the models of hotel and lobby. Here they are low on the walls (`floor_two_things.gd`).
const HUNG_SIGNS: Array[String] = ["exit_housing", "exit_seam", "sign_exit_face", "lb_exit_face", "lb_exit_rim"]
## So long after the first door has shut the hotel's rooms go (seconds): by then its sound has died away.
const ROOMS_GO := 2.0
## Of what the well leaves on a storey, so little means that its lamps are out.
const LAMPS_OUT := 0.06

var hotel: Hotel
var maze: Maze
var lobby: Lobby
var well: Well
## The player's first steps out of the elevator, which are not theirs.
var opening := Opening.new()
var sounds: Sounds
## The record that is on everywhere here, if this copy of the game has it.
var record: Record
## The church and the ride there, if this copy of the game has it; without it the floor is over when the lift goes.
var church: Church

## The player's camera is still behind the shut doors or on its way into their eyes (from `take_camera` to `camera_has_come`): nothing of this floor's
## own happens before it is there.
var _words: WordsOfLevel
var _church_words: WordsOfLevel
var _comes := false
var _lobby_light: Light
var _lobby_reading: OneFile
var _in_maze := false
## The last lift has gone, and the maze and the lobby give their memory back.
var _maze_is_gone := false
var _paused := false
var _feet := Vector3.ZERO
var _velocity := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _since_shut := 0.0
## In the last lift and in the church: how the player looks there, before the lift turns them (radians).
var _gaze := Vector2.ZERO


## Whether both halves are there: they are too large for every copy of the project.
static func is_here() -> bool:
	return Hotel.is_here() and Maze.is_here() and Lobby.is_here() and ResourceLoader.exists(OPENED)


func build() -> void:
	name = "FloorTwo"
	hotel = Hotel.new()
	hotel.build()


## After the hotel the lobby is read behind the game too: the black in which both are put before the doors is short.
func is_built() -> bool:
	if hotel == null or not hotel.is_built():
		return false
	if _lobby_light == null:
		_lobby_light = Light.new()
		_lobby_reading = OneFile.new(_lobby_light.read.bind(Lobby.HOME + "real/", Lobby.HOME + "models/"))
	if _lobby_reading != null and _lobby_reading.is_over():
		_lobby_reading = null
	return _lobby_reading == null


## The hotel stands before the elevator's doors, and they are still shut. Now there is time to read the rest.
func _ready() -> void:
	open_corridor(hotel.hotel, load(OPENED))
	add_child(hotel)
	WallLamp.take_down(hotel.hotel, HUNG_SIGNS)
	sounds = Sounds.new()
	add_child(sounds)
	if Record.is_here():
		record = Record.new()
		add_child(record)
	lobby = Lobby.new()
	lobby.position = Vector3(0.0, 0.0, -CORRIDOR_ENDS)
	add_child(lobby)
	lobby.build(sounds)
	WallLamp.take_down(lobby, HUNG_SIGNS)
	well = Well.new()
	add_child(well)
	well.hold(storeys_of(hotel.hotel), move_storey.bind(hotel.hotel))
	well.sounded.connect(sounds.in_the_well)
	well.trembled.connect(_on_trembled)
	well.own_light.connect(_on_own_light)
	well.over.connect(opening.well_is_done)
	opening.looks_up.connect(well.fall)
	opening.speaks.connect(_on_speaks)
	maze = Maze.new()
	maze.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -CORRIDOR_ENDS)) * Lobby.in_maze().affine_inverse()
	maze.left.connect(left.emit)
	if Church.is_here():
		church = Church.new()
		add_child(church)
		maze.goes_further = true
		maze.gone.connect(_go_to_church, CONNECT_DEFERRED)
	maze.build()


## The hotel films the player from behind the shut doors on.
func take_camera(camera: Camera3D, car: ElevatorCar) -> void:
	_comes = true
	hotel.take_camera(camera, car)


## To hang the maze up holds the picture for a moment, so that is done while there is nothing but black.
func nobody_sees() -> void:
	_hang_maze_up()


func receive(body: CharacterBody3D, camera: Camera3D, car: ElevatorCar) -> void:
	_feet = to_local(body.position)
	hotel.receive(body, camera, car)
	if record != null:
		record.begin()


func keep_step(gone: float) -> void:
	hotel.keep_step(gone)


func camera_has_come() -> void:
	_comes = false


func walked(feet: Vector3, on_floor: bool, delta: float) -> void:
	var here := to_local(feet)
	_velocity = (here - _feet) / maxf(delta, 0.0001)
	_feet = here
	hotel.walked(feet, on_floor, delta)
	if _comes:
		return
	var level := Vector2(here.x, -here.z)
	opening.come(level, Vector2(_yaw, _pitch), Vector2(_velocity.x, -_velocity.z))
	opening.advance(level, delta)
	sounds.hear(here)
	lobby.advance(delta, lobby.transform.affine_inverse() * here, lobby.basis.inverse() * _velocity)
	if lobby.is_sealed() and is_maze_ready():
		_go_into_maze()


func look(yaw: float, pitch: float) -> void:
	var turned := Vector2(deg_to_rad(wrapf(yaw - _yaw, -180.0, 180.0)), deg_to_rad(pitch - _pitch))
	_yaw = yaw
	_pitch = pitch
	if is_gone():
		_gaze = Vector2(_gaze.x + turned.x, clampf(_gaze.y + turned.y, Floor.LOOK_DOWN, Floor.LOOK_UP))
		church.look(_gaze.x, _gaze.y)
	elif _in_maze:
		maze.look(yaw, pitch)
	elif hotel != null:
		hotel.look(yaw, pitch)


func shows() -> bool:
	return not _in_maze and opening.is_running()


func steer(wanted: Vector3) -> Vector3:
	return global_basis * Vector3(opening.steps.x, 0.0, -opening.steps.y) if shows() else wanted


func own_look(look: Vector2) -> Vector2:
	return opening.gaze if shows() else look


func leads() -> bool:
	return _in_maze


## The player has left the hotel: they are in the last lift, or in the church.
func is_gone() -> bool:
	return church != null and church.since >= 0.0


func lead(delta: float, wish: Vector2, runs: bool) -> Transform3D:
	if is_gone():
		return church.lead(delta, wish, runs)
	var place := maze.lead(delta, wish, runs)
	_feet = to_local(place.origin)
	if not _paused:
		var rules := maze.floor_two.rules
		lobby.open_into_maze(rules.lobby_door)
		# The lobby stands where the hall at the maze's other end is: only one of the two is there at a time.
		lobby.visible = rules.in_lobby or rules.lobby_door > 0.0
	return place


func hold_xray(held: bool, frame: Rect2) -> void:
	if _in_maze and not is_gone():
		maze.hold_xray(held, frame)


func use() -> bool:
	return _in_maze and not is_gone() and maze.use()


func start_at(place: String) -> bool:
	if not place in PLACES or not is_filmed() or not is_maze_ready() or is_gone() or place == CHURCH and church == null:
		return false
	if not _in_maze:
		lobby.shut()
		_go_into_maze()
	if record != null:
		record.be_heard()
	if place == CHURCH:
		maze.board()
		return true
	var stands := maze.start_at("" if place == LOBBY else place)
	maze.floor_two.rules.recall(["walk"])
	return stands


func is_filmed() -> bool:
	return _in_maze or (hotel != null and hotel.is_filmed())


## Something here wants the player's hands or eyes for itself: whoever has words to offer waits until it is over.
func is_busy() -> bool:
	if not _in_maze:
		return _comes or lobby.is_sealed() or well.is_moving() or opening.is_running()
	if is_gone():
		return church.is_in_lift()
	var floor_two := maze.floor_two
	return maze.is_falling() or floor_two.rules.holding or floor_two.rules.lesson.shown or floor_two.rules.phone_in_reach() or floor_two.slips.is_busy()


## Which part of this floor the player is in: "hotel", "lobby", "maze" or "church".
func part_of_floor() -> String:
	if is_gone():
		return CHURCH
	if _in_maze:
		return "lobby" if maze.floor_two.rules.in_lobby else "maze"
	return "lobby" if _feet.z < -CORRIDOR_ENDS else "hotel"


func is_maze_ready() -> bool:
	return maze != null and maze.is_node_ready()


func set_paused(paused: bool) -> void:
	_paused = paused
	if not is_node_ready():
		return
	hotel.set_paused(paused)
	maze.set_paused(paused)
	lobby.set_paused(paused)
	well.set_paused(paused)
	sounds.set_paused(paused)
	if record != null:
		record.set_paused(paused)
	if church != null:
		church.set_paused(paused)


func dismiss(tree: SceneTree) -> void:
	if _lobby_reading != null:
		Light.see_off(_lobby_light, _lobby_reading, tree)
		_lobby_reading = null
	if hotel != null and hotel.get_parent() == null:
		hotel.dismiss(tree)
		hotel = null
	if maze != null and maze.get_parent() == null:
		maze.dismiss(tree)
		maze = null
	queue_free()


func _process(delta: float) -> void:
	# What was read too late for the ride's last black is hung up once the camera is there, but not on its way.
	if not _comes:
		_hang_maze_up()
	if is_gone() and not _paused:
		_let_hear(delta)
	if is_gone() and not _maze_is_gone and not maze.is_reading():
		# Behind the shut doors the one floor goes and the other comes: the church is read in a small part of the time the lift takes anyway.
		_maze_is_gone = true
		church.read()
		lobby.process_mode = Node.PROCESS_MODE_DISABLED
		_lobby_light = null
		maze.let_go(Lobby.Pieces.bare(lobby) + Light.let_go(Lobby.HOME + "real/"))
	if record != null and not _paused:
		record.advance(delta, not _in_maze and well.is_moving(), _in_maze and maze.floor_two.rules.done, maze.films if _in_maze else null)
	if _in_maze and hotel.hotel != null and not _paused:
		_since_shut += delta
		if _since_shut > ROOMS_GO:
			hotel.clear_rooms()
			# The rooms take the black behind every gap with them; the maze needs it too.
			Stock.darken_the_void.call_deferred()


func _hang_maze_up() -> void:
	if maze != null and maze.get_parent() == null and maze.is_built():
		add_child(maze)


## The first door has fallen shut behind the player.
func _go_into_maze() -> void:
	_in_maze = true
	maze.ears = hotel.sounds
	maze.breath = hotel.body_sound
	maze.take_over(global_transform * _feet, global_basis * _velocity, _yaw, _pitch, hotel.filming)
	hotel.hand_over(maze.film.body)
	hotel.hotel.visible = false
	# The well goes with the rooms: a storey that was just turning is not there to be turned any more.
	well.process_mode = Node.PROCESS_MODE_DISABLED
	lobby.light_comes_on(maze.floor_two)
	maze.floor_two.rules.recall(["walk"])												# whoever comes here has walked through the hotel


## The exit has shut behind the player and goes: when it opens, it stands before the church.
func _go_to_church() -> void:
	var from := maze.place()
	_gaze = Vector2(from.basis.get_euler().y, maze.floor_two.rules.pitch)
	var car := maze.finish()
	var hands := maze.film.body
	lobby.visible = false
	hands.stepped.disconnect(hotel.sounds.step)
	church.stepped.connect(hotel.sounds.step)
	church.pace = maze.pace
	church.earned = maze.floor_two.rules.has_all_monkeys()
	church.begin(car, from.origin, _gaze.x, _gaze.y, hands, maze.floor_two.camera)


## In the last lift and in the church the player hears what they brought along: their breath, and the air of a large room.
func _let_hear(delta: float) -> void:
	hotel.sounds.hear_in(&"well", not church.is_in_lift(), Vector3.ZERO, 0.0, delta)
	var shake := maze.film.body.shake
	hotel.body_sound.hold(false)
	hotel.body_sound.breathe(shake.breath_phase(), shake.exertion())


## The narrator's first words. Without him the player stands there as long as he would have needed.
func _on_speaks(_lines: PackedStringArray) -> void:
	var told := words()
	if told == null:
		get_tree().create_timer(12.0).timeout.connect(opening.has_spoken)
		return
	told.recited.connect(func(_what: Variant) -> void: opening.has_spoken(), CONNECT_ONE_SHOT)
	told.recite("opening")


func _on_trembled(strength: float) -> void:
	if hotel != null and hotel.filming != null:
		hotel.filming.shake.strike(strength)


## The player's own storey: all of its rooms at once, but for what the exit's lamps shed.
func _on_own_light(level: float) -> void:
	move_storey(0, 0.0, level, hotel.hotel)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if _lobby_reading != null:
		Light.finish(_lobby_reading)
		_lobby_reading = null
	for part: Node in [hotel, maze]:
		if is_instance_valid(part) and part.get_parent() == null:
			part.free()


# ---- the hotel's rooms, as they were built -----------------------------------------------------------------------------

## The long corridor loses its end wall. Before the rooms are put up.
static func open_corridor(rooms: HotelRooms, opened: Resource) -> void:
	var meshes: Dictionary = opened.get_meta("meshes")
	for part: MeshInstance3D in rooms.level.get_children():
		if not meshes.has(String(part.name)):
			continue
		var cut: ArrayMesh = meshes[String(part.name)]
		var from: PackedInt32Array = cut.get_meta("from")
		for surface in cut.get_surface_count():
			cut.surface_set_material(surface, part.mesh.surface_get_material(from[surface]))
		part.mesh = cut
	rooms.shape = opened.get_meta("shape")


static func storeys_of(rooms: HotelRooms) -> PackedInt32Array:
	var found := {}
	for part: MeshInstance3D in rooms.level.get_children():
		found[int(part.get_meta("storey"))] = true
	return PackedInt32Array(found.keys())


## Turns a storey about the well (radians) and gives its lamps so much of their light. What the well leaves on a dark storey is
## less than any lamp gives: the hotel knows by itself what still falls there.
static func move_storey(storey: int, turn: float, light: float, rooms: HotelRooms) -> void:
	if is_instance_valid(rooms):
		rooms.set_storey(storey, turn, light if light > LAMPS_OUT else 0.0)


## What stands here and what words may change of it. Read when it is first asked for: the scripts know this one. The church is a level
## of its own for the words, from the moment it stands before the lift's shut doors.
func words() -> WordsOfLevel:
	if is_gone() and church.church != null and church.church.is_inside_tree():
		if _church_words == null:
			if _words != null:
				_words.process_mode = Node.PROCESS_MODE_DISABLED
			_church_words = (load(CHURCH_WORDS) as GDScript).new(church, maze.film.body, _look_in_church) as WordsOfLevel
			church.add_child(_church_words)
		return _church_words
	if _words == null and is_inside_tree() and is_filmed():
		_words = (load(WORDS) as GDScript).new() as WordsOfLevel
		add_child(_words)
	return _words


## Words have put the player somewhere else in the church: they look this way now (radians, in the world), and level.
func _look_in_church(yaw: float) -> void:
	_gaze = Vector2(_gaze.x + wrapf(yaw - church.yaw(), -PI, PI), 0.0)
	church.look(_gaze.x, _gaze.y)
