class_name FloorTwoVisit
extends "res://scripts/world/elevator_ride_level.gd"
## The hotel that has become a maze (`FloorTwo`), filmed by the one who walks through it (`FloorTwoFilm`), as `FloorTwoWay`
## finds it behind the last door of its lobby. It is read on a thread of its own while the player is still somewhere else.
##
## It waits unseen until the player comes in with the picture still running (`take_over`); from then on the maze's own rules
## move the player (`leads`): the game says what the keys, the look, X and F want, and is told where that leads.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Film = preload("res://scripts/world/floor_two/floor_two_film.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Light = preload("res://scripts/world/floor_two/floor_two_light.gd")
const OneFile = preload("res://scripts/world/one_file.gd")
const Hud = preload("res://scripts/ui/floor_two_hud.gd")
const SteadyPace = preload("res://scripts/world/steady_pace.gd")
const Heard = preload("res://scripts/world/floor_two/floor_two_heard.gd")
const Sounds = preload("res://scripts/world/floor_two/floor_two_maze_sounds.gd")
const Films = preload("res://scripts/world/floor_two/floor_two_films.gd")
const Fall = preload("res://scripts/world/floor_two/floor_two_fall.gd")
const Blur = preload("res://scripts/world/motion_blur.gd")
const Car = preload("res://scripts/world/elevator_car.gd")

## The exit has shut behind the player and goes.
signal gone

## What is said and shown to the player lies over the picture and under the game's own menus.
const HUD_LAYER := 0
## The longest step the rules take at once.
const LONGEST_STEP := 0.05
## Seconds after the player has stepped into the exit: its doors are shut and it goes, with a jolt; its light sinks from here to
## there; and with that this floor is over.
const GOES_AT := 5.6
const JOLT := 0.5
const SINKS := Vector2(8.5, 13.0)
const OVER_AFTER := 14.0
## So far from the middle of the exit one stands before its doors (metres).
const BEFORE_DOORS := 2.2
## The picture of a camera that falls smears so many times more than that of one that is carried.
const THROWN := 3.0

var floor_two: Floor
var film: Film
## The films the X-ray opens on, once they have been read; without them it puts all the wrong places right.
var films: Films
var hud: Hud
## Somebody takes the player further once the exit goes (`gone`, `finish`); without them its light sinks, and this floor is over.
var goes_further := false
## Draws smaller while the computer cannot keep up. Off for a recorder, which takes its time.
var keeps_pace := true
var pace := SteadyPace.new()
## The player's ears and breath, if somebody brought them along.
var ears: HotelSounds
var breath: BodySound
## What the maze itself is heard doing.
var sounds: Sounds

var _reading: OneFile
var _light: Light
var _films_reading: OneFile
var _stock: Films.Stock
## What is still to be given back, step by step (`let_go`).
var _to_give_back: Array[Callable] = []
var _mix: Films.Mix
## Where the maze stands before any film has moved it, and the place the player began at.
var _home := Transform3D.IDENTITY
var _began_at := ""
var _players: Camera3D
var _received := false
var _paused := false
var _look := Vector2.INF
## The player has been put somewhere and looks where that place wants them to: the next look only says where the mouse is.
var _looks_anew := false
var _finished := false
var _goes := false
var _has_left := false
## The player falls through the corridor that has a piece missing: until it is over nothing they do counts.
var _fall: Fall


## Whether the maze is there at all: its surfaces and its light are too large for every copy of the project.
static func is_here() -> bool:
	return ResourceLoader.exists(Pieces.MODELS + "maze.scn")


func build() -> void:
	name = "FloorTwoMaze"
	_light = Light.new()
	_reading = OneFile.new(_light.read)


func is_built() -> bool:
	if _reading != null and _reading.is_over():
		_reading = null
	return _reading == null and _light != null


func _ready() -> void:
	_home = transform
	_players = get_viewport().get_camera_3d()
	floor_two = Floor.new()
	# The elevator the player comes by is the game's own.
	floor_two.outside.has_arrival_car = false
	add_child(floor_two)
	film = Film.new()
	add_child(film)
	var before_lens: Array[CompositorEffect] = []
	if Films.is_here():
		if RenderingServer.get_rendering_device() != null:
			_mix = Films.Mix.new()
			before_lens.append(_mix)
		# After the maze, not beside it: who hands pages to the graphics card counts what goes wrong for everybody.
		_stock = Films.stock()
		_films_reading = OneFile.new(_stock.read)
	film.build(floor_two, before_lens)
	sounds = Sounds.new()
	add_child(sounds)
	sounds.listen(floor_two, HotelSounds.BUS)
	sounds.startled.connect(_on_startled)
	var layer := CanvasLayer.new()
	layer.name = "FloorTwoHud"
	layer.layer = HUD_LAYER
	add_child(layer)
	hud = Hud.new()
	hud.bend = film.on_glass
	hud.visible = false
	layer.add_child(hud)
	floor_two.rules.fell.connect(_on_fell)
	floor_two.begin()
	visible = false


## The player comes in from the level this one has waited behind: from now on this floor moves and films them. `feet` and
## `velocity` are the world's, `filming` are the hands that held the camera until now; they go on in this floor's own.
func take_over(feet: Vector3, velocity: Vector3, yaw: float, pitch: float, filming: BodyCamera) -> void:
	visible = true
	var here := to_local(feet)
	var moves := global_basis.inverse() * velocity
	var rules := floor_two.rules
	rules.x = here.x
	rules.y = -here.z
	rules.velocity_x = moves.x
	rules.velocity_y = -moves.z
	_look = Vector2.INF
	look(yaw, pitch)
	film.take_over(filming, global_transform.affine_inverse())
	floor_two.show_now()
	_players = get_viewport().get_camera_3d()
	floor_two.camera.make_current()
	hud.visible = true
	_received = true


func leads() -> bool:
	return _received


## One tick of the player's own walk: `wish` is where they want to go (x to the right, y ahead, each -1 to 1).
func lead(delta: float, wish: Vector2, runs: bool) -> Transform3D:
	if not _paused:
		var step := minf(delta, LONGEST_STEP)
		if _fall != null:
			_go_on_falling(step)
		elif films != null:
			films.lead(step, wish, runs)
		else:
			floor_two.advance(step, wish, runs)
		hud.show_rules(floor_two.rules, delta, is_in_film() or is_falling() or goes_further and floor_two.rules.done)
		if floor_two.rules.done:
			_ride_off(floor_two.rules.end_time)
	return place()


## The player is in one of the films behind the X-ray, between two storeys of the maze.
func is_in_film() -> bool:
	return films != null and films.is_inside()


## The floor has ended under the player, and they are not where they were yet.
func is_falling() -> bool:
	return _fall != null


func _on_fell() -> void:
	_fall = Fall.new()
	_fall.sounded.connect(_on_fall_sounded)
	Blur.thrown = THROWN
	_fall.begin(floor_two.own_eye())


## The camera goes where the fall takes it. When it has hit the floor the player is back where they went in, and it is picked up there.
func _go_on_falling(delta: float) -> void:
	if _fall.advance(delta):
		floor_two.rules.land()
		film.body.put(Vector3(floor_two.rules.x, 0.0, -floor_two.rules.y))
		Blur.thrown = 1.0
	floor_two.advance(delta)
	if _fall.part > Fall.Part.FALLS:
		_fall.stand(floor_two.own_eye())
	film.body.lens.darkness = _fall.darkness
	floor_two.outside.falls = _fall.is_in_well()
	if _fall.is_over():
		_stop_falling()
	else:
		floor_two.carry_camera(_fall.camera)
	floor_two.show_now()


func _stop_falling() -> void:
	if _fall == null:
		return
	_fall = null
	Blur.thrown = 1.0
	film.body.lens.darkness = 0.0
	floor_two.outside.falls = false
	floor_two.give_camera_back()


func _on_fall_sounded(what: StringName) -> void:
	sounds.fall(what)
	if breath != null and what == &"falls":
		breath.strike(1.0)


## The films have been read: from now on the X-ray opens on them.
func _put_films_up() -> void:
	films = Films.new()
	add_child(films)
	films.build(floor_two, film, _mix, _stock)
	films.house_moved.connect(_on_house_moved)
	films.begin(_began_at)


## The maze comes to stand at a film's upper end. `by` turns what is in its own axes, the player and their hands, `turn` is
## how far that turns whoever looks: in the world nobody moves but the maze.
func _on_house_moved(by: Transform3D, turn: float) -> void:
	transform *= by.affine_inverse()
	film.body.carry(by)
	if _look != Vector2.INF:
		_look.x += rad_to_deg(turn)


## The player stands in the exit and is taken away.
func _ride_off(since: float) -> void:
	if not _goes and since > GOES_AT:
		_goes = true
		film.body.shake.strike(JOLT)
		sounds.goes()
		gone.emit()
	if goes_further:
		return
	film.body.lens.darkness = smoothstep(SINKS.x, SINKS.y, since)
	if not _has_left and since > OVER_AFTER:
		_has_left = true
		left.emit()


## The player stands at one of the maze's places (`Rules.STARTS`), everything before it done; without a name in the lobby.
func start_at(place: String) -> bool:
	if not place.is_empty() and not Rules.STARTS.has(place):
		return false
	transform = _home
	_looks_anew = true
	_began_at = place
	_stop_falling()
	floor_two.begin(place)
	if films != null:
		films.begin(place)
	film.body.put(Vector3(floor_two.rules.x, 0.0, -floor_two.rules.y))
	floor_two.show_now()
	return true


## Where the player's feet are, looking along its -z.
func place() -> Transform3D:
	if is_in_film():
		return global_transform * films.place()
	var rules := floor_two.rules
	return global_transform * Transform3D(Basis(Vector3.UP, rules.yaw), Vector3(rules.x, 0.0, -rules.y))


## Where the player looks, in degrees: the mouse's own numbers, which this floor turns into turns of its own.
func look(yaw: float, pitch: float) -> void:
	var own := Vector2(yaw - rad_to_deg(global_rotation.y), pitch)
	if _looks_anew:
		_looks_anew = false
	elif is_falling():
		pass
	elif _look == Vector2.INF:
		floor_two.rules.yaw = deg_to_rad(own.x)
		floor_two.rules.pitch = deg_to_rad(own.y)
	else:
		var turned := Vector2(deg_to_rad(wrapf(own.x - _look.x, -180.0, 180.0)), deg_to_rad(own.y - _look.y))
		if is_in_film():
			films.look_by(turned.x, turned.y)
		else:
			floor_two.look_by(turned.x, turned.y)
	_look = own


func hold_xray(asked: bool, frame: Rect2) -> void:
	var held := asked and not is_falling()
	if held:
		film.frame = frame if frame.has_area() else Rules.KEY_FRAME
		floor_two.rules.by_hand = frame.has_area()
	if films != null:
		films.hold_xray(held and not _paused, frame)
	else:
		floor_two.hold_xray(held and not _paused)


func use() -> bool:
	return not _paused and not is_falling() and floor_two.use()


func is_filmed() -> bool:
	return _received


func set_paused(paused: bool) -> void:
	_paused = paused
	if sounds != null:
		sounds.set_paused(paused)
	if films != null:
		films.set_paused(paused)
	if paused and floor_two != null:
		hold_xray(false, Rect2())


## The player stands in the open exit, everything before it done.
func board() -> void:
	start_at("exit")
	var rules := floor_two.rules
	rules.places.exit_time = Rules.EXIT_TURN
	rules.x = 0.0
	rules.yaw = 0.0
	rules.pitch = 0.0
	# An elevator knows who is in it by their coming in through its doors: it turns to the player, they stand before it, and in it.
	for ahead: float in [BEFORE_DOORS, BEFORE_DOORS, 0.0]:
		rules.y = Floor.Plan.TOWER_Y + ahead
		floor_two.show_now()
	film.body.put(Vector3(rules.x, 0.0, -rules.y))


## The player has left the maze in its exit's elevator, which this hands over: nothing of the maze is drawn or heard from now on. The camera stays in their
## hands (`film.body`), and those are in the world now, not in the maze's own axes.
func finish() -> Car:
	hold_xray(false, Rect2())
	_finished = true
	hud.visible = false
	if films != null:
		films.finish()
	sounds.set_paused(true)
	var car := floor_two.finish()
	var hands := film.body
	hands.carry(global_transform)
	hands.shake.steady = 0.0
	hands.carries = true
	hands.every_frame = false
	return car


## After `finish`, when nothing is being read here any more and the lift stands somewhere else behind shut doors: nobody comes back here. What this floor
## has on the graphics card is given back, and that is most of what the game holds at this moment. A little of it every frame: all at once would hold the
## picture up. `also` are steps of the same kind, of whoever else is not needed again.
func let_go(also: Array[Callable] = []) -> void:
	# Nothing in there works on: its lamps and slips would look for what they are made of.
	floor_two.process_mode = Node.PROCESS_MODE_DISABLED
	if films != null:
		films.process_mode = Node.PROCESS_MODE_DISABLED
	_light = null
	_stock = null
	_to_give_back = floor_two.let_go()
	if films != null:
		_to_give_back.append_array(films.let_go())
	_to_give_back.append_array(Light.let_go())
	_to_give_back.append_array(also)


## Something of this floor is still being read.
func is_reading() -> bool:
	return _reading != null or _films_reading != null


func _process(delta: float) -> void:
	if not _to_give_back.is_empty():
		(_to_give_back.pop_front() as Callable).call()
	if _films_reading != null and _films_reading.is_over():
		_films_reading = null
		_put_films_up()
	if _received and not _paused and not _finished:
		_let_hear(delta)
	if keeps_pace and _received and not _finished and film.is_filmed():
		var view := get_viewport()
		var lines := SteadyPace.picture_of(view).y
		pace.keep(view, clampf(Film.Body.LINES / maxf(lines, 1.0), 0.5, 1.0), delta)


## What the player hears where they are: the hotel's air as in the room of that kind, the rain at the panes, what the maze
## does, and their own breath, which is held while both hands hold the X-ray still.
func _let_hear(delta: float) -> void:
	sounds.is_away = is_in_film()
	sounds.hear(delta)
	if ears != null and is_in_film():
		ears.hear_in(&"corridor", films.ground() != &"carpet", Vector3.ZERO, 0.0, delta)
	elif ears != null:
		var heard := Heard.at(Vector2(floor_two.rules.x, floor_two.rules.y), floor_two.rules.room)
		ears.hear_in(heard.kind, heard.on_wood, global_transform * Vector3(heard.pane.x, heard.pane.z, -heard.pane.y), heard.rain, delta)
	if breath != null:
		breath.unease = sounds.unease
		breath.hold(floor_two.rules.holding or films != null and films.passage.holding)
		breath.breathe(film.body.shake.breath_phase(), film.body.shake.exertion())


func _on_startled(strength: float) -> void:
	if breath != null and _received and strength > 0.0:
		breath.fright(strength)


func dismiss(tree: SceneTree) -> void:
	if _reading != null:
		Light.see_off(_light, _reading, tree)
		_reading = null
		_light = null
	queue_free()


func _exit_tree() -> void:
	Blur.thrown = 1.0
	if is_instance_valid(_players):
		_players.make_current()


func _notification(what: int) -> void:
	# It may go while it is still being read.
	if what != NOTIFICATION_PREDELETE:
		return
	if _reading != null:
		Light.finish(_reading)
		_reading = null
	if _films_reading != null:
		Light.finish(_films_reading)
		_films_reading = null
