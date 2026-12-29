class_name FloorTwoFilms
extends Node3D
## What the X-ray opens on in the maze: films. `FloorTwoPassage` says what happens, this draws it and lets it be heard.
##
## Every time it is raised it shows another film. Elsewhere that is another look of the maze itself (`FloorTwoLooks`), and the camera takes the maze as it
## would take that film; before the three walls that give way it is what goes on behind them, and that can be
## walked through. A film is a small world on a layer of its own (`film_floors`, five of them) that stands in the maze's
## own place: the player's camera sees the world it is in, a second one the world behind the opening, and
## `FilmMix` lays the two into one picture before the lens. Each comes with the way it was taken: its colours, the shape
## of its picture, how the hands hold the camera, its lamps.
##
## It lies in the maze's node and has its axes. Whoever owns both lets it walk the player (`lead`) instead of the maze.

const Looks = preload("res://scripts/world/film_floors/film_looks.gd")
const Worlds = preload("res://scripts/world/film_floors/film_plan.gd")
const Mix = preload("res://scripts/world/film_floors/film_mix.gd")
const Stock = preload("res://scripts/world/film_floors/film_stock.gd")
const Sounds = preload("res://scripts/world/film_floors/film_sounds.gd")
const Passage = preload("res://scripts/world/floor_two/floor_two_passage.gd")
const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Film = preload("res://scripts/world/floor_two/floor_two_film.gd")
const LooksOfMaze = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Bars = preload("res://scripts/ui/film_bars.gd")
const Water = preload("res://scripts/world/film_floors/film_water.gd")
const Lens = preload("res://scripts/world/body_lens.gd")
const Blur = preload("res://scripts/world/motion_blur.gd")
const Pace = preload("res://scripts/world/steady_pace.gd")

## The maze comes to stand where the film ends: what this turns is where the player and all they hold are from now on, in
## the maze's own axes, and by so much their look has turned (radians).
signal house_moved(by: Transform3D, turn: float)

const SIGHT := Vector2(0.04, 90.0)
## All the layers but the films'.
const MAZE_LAYERS := 0xFFFFF & ~((1 << 10) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 14) | Water.LAYER)
## An opening in a wall comes square by square, and its edge is never quite still (metres).
const RAGGED := 0.016
## The doorway at a film's end is dark until the maze has come to it, and again before its door shuts (stops).
const DARK := -9.0
## How fast the camera's own ways go over from one film into the next (1/s).
const GOES_OVER := 3.2
## The camera's exposure in the hotel (`BodyLens.ev_base`); each look of the maze says how much more or less it wants.
const EV := 3.95
## The camera that finds the middle by itself: how eagerly (1/s), only this near to straight ahead (degrees), and not for so
## long after the player has turned it (seconds).
const LEVELS := 1.5
const LEVELS_WITHIN := 32.0
const LEVELS_AFTER := 0.5
const QUARTER := 90.0
## The tired lamp: how often it thinks of going out; and how the lamps run ahead (waves a second).
const FLICKER_HZ := 7.0
const CHASE_HZ := 0.55
## Every film is drawn so many times before anybody sees it.
const WARM := 2
const BARS_LAYER := -2
## An opening's own axes (x across, y up, z through it) in those of a place whose y looks through it.
const UPRIGHT := Transform3D(Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0)), Vector3.ZERO)

var passage: Passage
var wall_sounds: Sounds
## The water on the tiles of the film `sub`.
var water: Water

var _floor: Floor
var _film: Film
var _mix: Mix
var _stock: Stock
var _house := Node3D.new()
var _holders := {}
var _pieces := {}
var _window := SubViewport.new()
var _second := Camera3D.new()
var _bars := Bars.new()
var _now: Looks.Look = Looks.of(Looks.HOTEL)
var _clock := 0.0
var _tear := 0.0
var _still := 0.0
var _flicker := 1.0
var _flicker_next := 0.0
var _warming: Array[StringName] = []
var _warm_left := WARM


## The films this copy of the game has: they are large, and it may have none.
static func there() -> Array[StringName]:
	var found: Array[StringName] = []
	if ResourceLoader.exists(Worlds.FILE):
		for film in Looks.FILMS:
			if ResourceLoader.exists(Stock.HOME + film + "/models/%s_ap.scn" % film):
				found.append(film)
	return found


static func is_here() -> bool:
	return not there().is_empty()


## What has to be read for it, on whatever thread asks (`OneFile`): all of it is handed over to `build`.
static func stock() -> Stock:
	var made := Stock.new()
	made.wanted = there()
	return made


## `mix` stands before the lens of `film` already.
func build(floor_two: Floor, film: Film, mix: Mix, read: Stock) -> void:
	name = "FloorTwoFilms"
	_floor = floor_two
	_film = film
	_mix = mix
	_stock = read
	passage = Passage.new(floor_two.rules, Worlds.new(), there())
	passage.showed.connect(_on_showed)
	passage.moved_up.connect(_on_moved_up)
	passage.shut_behind.connect(_on_shut_behind)
	floor_two.rules.wall_opened.connect(_on_wall_opened)
	film.body.stepped.connect(_on_stepped)
	_house.name = "Films"
	_house.transform = Transform3D(Pieces.PLAN)
	add_child(_house)
	for name_of in there():
		_put_up(name_of)
	_window.name = "OtherWorld"
	_window.use_hdr_2d = true
	_window.handle_input_locally = false
	_window.gui_disable_input = true
	_window.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_window)
	_second.keep_aspect = Camera3D.KEEP_HEIGHT
	_second.far = SIGHT.y
	_second.environment = floor_two.camera.environment
	_second.compositor = Blur.compositor() if RenderingServer.get_rendering_device() != null else null
	_window.add_child(_second)
	_second.current = true
	wall_sounds = Sounds.new()
	add_child(wall_sounds)
	var layer := CanvasLayer.new()
	layer.name = "FilmBars"
	layer.layer = BARS_LAYER
	add_child(layer)
	layer.add_child(_bars)
	_warming = there()
	floor_two.camera.cull_mask = MAZE_LAYERS


## A film with its pieces, each on the film's layer from the very first: a layer changed later on makes the engine stumble.
func _put_up(film: StringName) -> void:
	var holder := Node3D.new()
	holder.name = String(film)
	holder.visible = false
	var look := Looks.of(film)
	var made: Array[RealPiece] = []
	for piece: String in _stock.pieces:
		if not piece.begins_with(String(film) + "_"):
			continue
		var part := _stock.piece(piece, film, Looks.LAYERS[film])
		holder.add_child(part)
		made.append(part)
		for material in part.materials():
			material.set_shader_parameter("air", look.air)
			material.set_shader_parameter("air_glow", look.air_glow)
			material.set_shader_parameter("chase", look.chases)
	if film == Water.FILM and Water.is_here():
		water = Water.new()
		holder.add_child(water)
		water.lie(made, Transform3D(Pieces.PLAN.inverse()))
	_house.add_child(holder)
	_holders[film] = holder
	_pieces[film] = made


## The floor begins anew at one of its places.
func begin(from: String) -> void:
	passage.begin(from)
	_floor.give_camera_back()
	_now = Looks.of(Looks.HOTEL)
	_bars.shape = 0.0


## The player is in a film, and the maze's rules stand still.
func is_inside() -> bool:
	return passage.inside


func rules() -> Rules:
	return _floor.rules


func hold_xray(held: bool, frame: Rect2) -> void:
	passage.hold_xray(held, frame)
	_floor.hold_xray(passage.holding and not passage.inside)


## Where the player's feet are and how they look, in the maze's own axes.
func place() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, passage.yaw), Pieces.PLAN * passage.feet)


## The player turns in a film (radians).
func look_by(yaw: float, pitch: float) -> void:
	passage.yaw += yaw
	passage.pitch = clampf(passage.pitch + pitch, Floor.LOOK_DOWN, Floor.LOOK_UP)
	if yaw != 0.0 or pitch != 0.0:
		_still = 0.0


## What the player walks on: the hotel's carpet, or a film's own floor.
func ground() -> StringName:
	return Looks.of(passage.behind).ground if passage.inside else &"carpet"


## One tick of the player's walk, wherever they are.
func lead(delta: float, wish: Vector2, runs: bool) -> void:
	if passage.inside:
		_level_out(delta)
		passage.advance(delta, wish, runs)
		_film.film_at(passage.feet, passage.yaw, passage.pitch, passage.holding, true, delta)
	else:
		_floor.advance(delta, wish, runs)
		passage.attend(delta)
	show_now(delta)


## Shows the films as they are now, `delta` seconds after the last time.
func show_now(delta: float) -> void:
	_clock += delta
	_go_over(delta)
	if passage.inside:
		_floor.carry_camera(Transform3D(Pieces.PLAN) * Transform3D(_looking(), passage.eye()) * _floor.sway * _floor.by_words)
	else:
		_floor.give_camera_back()
	_floor.show_now()
	wall_sounds.held = _floor.rules.held if not passage.inside else 0.0
	_draw_worlds()
	_flicker_on(delta)


## The look of the eye in a film, as a camera has it: x to its right, y up, z back.
func _looking() -> Basis:
	var ahead := passage.ahead()
	var right := Vector3(cos(passage.yaw), sin(passage.yaw), 0.0)
	return Basis(right, right.cross(ahead), -ahead)


func set_paused(paused: bool) -> void:
	wall_sounds.set_paused(paused)
	if water != null:
		water.set_paused(paused)


## A foot has come down: in the tiled film it stands in water.
func _on_stepped(weight: float, running: float) -> void:
	if water != null and passage.inside and passage.behind == Water.FILM:
		var own: Transform3D = passage.films.world(Water.FILM).place
		water.step(own.affine_inverse() * passage.feet, passage.yaw - _turn_of(own), weight, running)


## The player has left the maze, and these with it.
func finish() -> void:
	for holder: Node3D in _holders.values():
		holder.visible = false
	_window.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _mix != null:
		_mix.enabled = false
	# What comes after the maze is taken by the camera as it came: none of the films' ways stays with it.
	_film.body.lens.ev_base = EV
	_film.body.lens.ev_least = Lens.EV_LEAST
	_bars.shape = 0.0
	wall_sounds.held = 0.0
	wall_sounds.set_paused(true)


## After `finish`: none of the films will be drawn again. The steps in which what they are made of is given back.
func let_go() -> Array[Callable]:
	_pieces.clear()
	return Pieces.bare(_house) + _stock.let_go()


# ---- the picture -------------------------------------------------------------------------------------------------------

## Which worlds there are to be seen, by whom, and where the one lies in the other's picture.
func _draw_worlds() -> void:
	var camera := _floor.camera
	var from := Pieces.PLAN.inverse() * camera.position
	var ahead := Pieces.PLAN.inverse() * -camera.basis.z
	var in_film := passage.is_in_film(from)
	_floor.outside.leave_out_doorway(from, in_film, "" if passage.up else passage.place)
	var openings: Array[Mix.Opening] = []
	var other := &""
	var way := Transform3D.IDENTITY
	if passage.gap > 0.0 and _opening_is_seen(from, ahead):
		way = passage.opening()
		openings.append(_opening(in_film))
		other = Looks.HOTEL if in_film else passage.behind
	elif passage.open > 0.0 and passage.shows_film():
		way = Plan.passage(_floor.rules.before_wall())
		openings.append(_held_up(way))
		other = passage.film
	var draws := other != &""
	var warms := &""
	if not draws and not _warming.is_empty():
		warms = _warm()
		draws = warms != &""
	for film: StringName in _holders:
		var holder: Node3D = _holders[film]
		var seen: bool = in_film and film == passage.behind or film == other or film == warms
		if holder.visible != seen:
			holder.visible = seen
		if seen:
			holder.transform = passage.films.world(film).place
	camera.cull_mask = Looks.LAYERS[passage.behind] | Water.LAYER if in_film else MAZE_LAYERS
	if draws and warms == &"":
		_match_window()
		_second.cull_mask = MAZE_LAYERS if other == Looks.HOTEL else Looks.LAYERS[other] | Water.LAYER
		_second.global_transform = camera.global_transform
		_second.fov = camera.fov
		_second.near = maxf(_depth_of(way, openings[0].corners, from, ahead), camera.near)
	_window.render_target_update_mode = SubViewport.UPDATE_ALWAYS if draws else SubViewport.UPDATE_DISABLED
	_tell(camera, in_film, openings)


func _tell(camera: Camera3D, in_film: bool, openings: Array[Mix.Opening]) -> void:
	if _mix == null:
		return
	var here := Looks.of(passage.behind if in_film else Looks.HOTEL)
	_mix.other = _window.get_texture()
	_mix.tell(camera, _floor.rules.aspect, _clock, here, openings, Rect2(), here, false, passage.torn if not openings.is_empty() else 0.0, _tear)


## The film behind a wall as the X-ray holds it up: an opening in that wall, which comes as a slit and then widens.
func _held_up(way: Transform3D) -> Mix.Opening:
	var opening := Mix.Opening.new()
	opening.place = _house.global_transform * way * UPRIGHT
	opening.corners = _floor.rules.gap_held_up(_floor.rules.before_wall())
	opening.look = Looks.of(passage.film)
	opening.share = smoothstep(0.0, 1.0, passage.open)
	opening.ragged = RAGGED
	return opening


func _opening(in_film: bool) -> Mix.Opening:
	var opening := Mix.Opening.new()
	opening.place = _house.global_transform * passage.opening() * UPRIGHT
	var in_wall := not passage.up or not in_film and _floor.outside.comes_out_of_wall(passage.place)
	opening.corners = Plan.gap(Plan.DOOR_SEEN) if passage.up and not in_film and not in_wall else passage.shape()
	opening.look = Looks.of(Looks.HOTEL if in_film else passage.behind)
	if in_wall:
		opening.share = passage.gap
		opening.ragged = RAGGED
	else:
		opening.look.stops += lerpf(DARK, 0.0, passage.gap)
	return opening


## An opening is laid in wherever it might be in the picture, however little of it.
func _opening_is_seen(from: Vector3, ahead: Vector3) -> bool:
	var camera := _floor.camera
	if absf((passage.opening().affine_inverse() * from).y) <= 1.0:
		return true
	var half := tan(deg_to_rad(camera.fov * 0.5))
	var corner := Vector2(half * _floor.rules.aspect, half).length()
	return passage.sees_opening(from, ahead, minf(cos(atan(corner) * 1.1), 0.35))


## How far ahead of the eye an opening's nearest corner is: what the other world has nearer than that is on this side of
## it, and not to be seen.
func _depth_of(way: Transform3D, corners: PackedVector2Array, from: Vector3, ahead: Vector3) -> float:
	const SHORT_OF := 0.02
	var nearest := INF
	for corner in corners:
		nearest = minf(nearest, (way * Vector3(corner.x, 0.0, corner.y) - from).dot(ahead))
	return nearest - SHORT_OF


## Every film is drawn a few times before anybody sees it: the first look at it then finds everything ready.
func _warm() -> StringName:
	var film := _warming[0]
	_match_window()
	passage.films.world(film).place = Transform3D.IDENTITY
	_second.cull_mask = Looks.LAYERS[film] | Water.LAYER
	_second.global_transform = _house.global_transform * Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0.0, -1.0, Plan.EYE))
	_second.fov = 100.0
	_second.near = SIGHT.x
	_warm_left -= 1
	if _warm_left <= 0:
		_warming.pop_front()
		_warm_left = WARM
	return film


## The second picture is drawn just as the first is.
func _match_window() -> void:
	if not is_inside_tree():
		return
	var shown := get_viewport()
	var wanted := Vector2i(Pace.picture_of(shown))
	if _window.size != wanted:
		_window.size = wanted
	_window.msaa_3d = shown.msaa_3d
	_window.screen_space_aa = shown.screen_space_aa
	_window.use_taa = shown.use_taa
	_window.use_debanding = shown.use_debanding
	_window.scaling_3d_mode = shown.scaling_3d_mode
	_window.scaling_3d_scale = shown.scaling_3d_scale


# ---- how it is taken ---------------------------------------------------------------------------------------------------

## The camera's own ways, the shape of its picture, its hands and its glass, go over into those of the film it is in now, or of the look the maze has.
func _go_over(delta: float) -> void:
	var wanted := Looks.of(passage.behind if passage.inside else LooksOfMaze.NAMES[_floor.rules.look])
	var share := 1.0 - exp(-GOES_OVER * delta)
	var aspect := _floor.rules.aspect
	_now.shape = lerpf(_now.shape if _now.shape > 0.0 else aspect, wanted.shape if wanted.shape > 0.0 else aspect, share)
	_now.wide = lerpf(_now.wide, wanted.wide, share)
	_now.shakes = lerpf(_now.shakes, wanted.shakes, share)
	_now.levels = lerpf(_now.levels, wanted.levels, share)
	_now.grain = lerpf(_now.grain, wanted.grain, share)
	_now.vignette = lerpf(_now.vignette, wanted.vignette, share)
	_now.bow = lerpf(_now.bow, wanted.bow, share)
	_now.glow = lerpf(_now.glow, wanted.glow, share)
	_bars.shape = _now.shape if absf(_now.shape - aspect) > 0.01 else 0.0
	_film.shakes = _now.shakes
	_film.widened = _now.wide
	var lens := _film.body.lens
	lens.grain = _now.grain
	lens.vignette = _now.vignette
	lens.bow = _now.bow
	lens.glow = _now.glow
	var stops: float = 0.0 if passage.inside else LooksOfMaze.STOPS[_floor.rules.look]
	lens.ev_base = lerpf(lens.ev_base, EV + stops, share)
	var closes: float = 0.0 if passage.inside else LooksOfMaze.CLOSES[_floor.rules.look]
	lens.ev_least = lerpf(lens.ev_least, Lens.EV_LEAST + minf(stops, 0.0) + closes, share)


## In a film that stands dead straight the camera finds the middle by itself, as soon as the player leaves it alone.
func _level_out(delta: float) -> void:
	_still += delta
	var much := _now.levels * smoothstep(LEVELS_AFTER, LEVELS_AFTER * 2.0, _still) * clampf(passage.velocity.length() / Rules.WALK_SPEED, 0.0, 1.0)
	if much <= 0.001 or passage.holding:
		return
	var straight := rad_to_deg(passage.yaw - _turn_of(passage.films.world(passage.behind).place))
	var off := wrapf(straight, -QUARTER * 0.5, QUARTER * 0.5)
	if absf(off) < LEVELS_WITHIN:
		var share := 1.0 - exp(-LEVELS * much * delta)
		passage.yaw -= deg_to_rad(off) * share
		passage.pitch -= passage.pitch * share


func _flicker_on(delta: float) -> void:
	_flicker_next -= delta
	if _flicker_next <= 0.0:
		_flicker = 1.0 if randf() > 0.16 else randf_range(0.12, 0.7)
		_flicker_next = randf_range(0.4, 1.8) / FLICKER_HZ * (1.0 if _flicker < 1.0 else 3.0)
	for film: StringName in _holders:
		if not (_holders[film] as Node3D).visible:
			continue
		var look := Looks.of(film)
		for piece: RealPiece in _pieces[film]:
			if look.flickers > 0.0:
				piece.set_light(lerpf(1.0, _flicker, look.flickers))
			if look.chases.w > 0.0:
				for material in piece.materials():
					material.set_shader_parameter("chase_time", _clock * CHASE_HZ)


static func _turn_of(place_of: Transform3D) -> float:
	return atan2(place_of.basis.x.y, place_of.basis.x.x)


# ---- what happens ------------------------------------------------------------------------------------------------------

func _on_showed(_name: StringName) -> void:
	_tear = randf() * 100.0
	wall_sounds.jump()


func _on_wall_opened(wall: String) -> void:
	_tear = randf() * 100.0
	wall_sounds.fall(_in_world(Plan.passage(wall) * Vector3(0.0, 0.0, 1.2)))


func _on_shut_behind(at: Vector3) -> void:
	wall_sounds.shut(_in_world(at))


func _on_moved_up(by: Transform3D) -> void:
	house_moved.emit(Transform3D(Pieces.PLAN) * by * Transform3D(Pieces.PLAN.inverse()), _turn_of(by))


func _in_world(at: Vector3) -> Vector3:
	return _house.global_transform * at
