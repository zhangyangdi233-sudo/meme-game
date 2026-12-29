extends Node
## The record that is on everywhere on floor two (`FilmMusic`), from the elevator's doorway to the exit: an old dance tune
## that never ends. While the storeys of the well go dark it runs down, and after a silence somebody seems to wind it up
## again. On every storey of the maze it is more worn, every film has a version of its own, and so has every look of the maze; one is
## heard through a portal and through an open wall.
## (No class_name: whoever wants it preloads it.)

const Music = preload("res://scripts/world/film_floors/film_music.gd")
const Films = preload("res://scripts/world/floor_two/floor_two_films.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")

const STOREYS: Array[StringName] = [&"s1", &"s2", &"s3"]
## Seconds until it has come up beside the elevator, and until it has gone at the end.
const COMES := 9.0
const GOES := 5.0
## How long it takes to run down, how slowly it turns by then; the silence after that, and how long it takes to be wound up.
const RUNS_DOWN := 7.0
const SLOWEST := 0.38
const SILENCE := 6.0
const WINDS_UP := 3.2
## An open wall, or a portal, lets in so much of the record behind it, from so near.
const FROM_THE_WALL := 0.8
const WALL_HEARD := 5.0

var _music := Music.new()
var _came := 0.0
var _wound := 1.0
var _silent := 0.0
var _begun := false


static func is_here() -> bool:
	return ResourceLoader.exists(Music.HOME + "base1.res")


func _init() -> void:
	name = "Record"
	add_child(_music)


func set_paused(paused: bool) -> void:
	_music.set_paused(paused)


## The player has come out of the elevator.
func begin() -> void:
	_begun = true
	_music.begin()


## Wound up at once, for whoever is put down further on.
func be_heard() -> void:
	begin()
	_came = 1.0
	_wound = 1.0


## `delta` seconds more. `runs_down`: the well is going dark; `is_over`: the player is leaving by the exit; `films` are the
## maze's, once the player is there.
func advance(delta: float, runs_down: bool, is_over: bool, films: Films) -> void:
	if not _begun:
		return
	_came = move_toward(_came, 0.0 if is_over else 1.0, delta / (GOES if is_over else COMES))
	if runs_down:
		_wound = maxf(0.0, _wound - delta / RUNS_DOWN)
		_silent = SILENCE
	elif _silent > 0.0:
		_silent -= delta
		_wound = maxf(0.0, _wound - delta / RUNS_DOWN)
	else:
		_wound = minf(1.0, _wound + delta / WINDS_UP)
	_music.turns = lerpf(SLOWEST, 1.0, smoothstep(0.0, 1.0, _wound))
	_music.level = _came * _came * smoothstep(0.0, 0.35, _wound)
	_music.place = STOREYS[0]
	_music.through = &""
	_music.open = 0.0
	if films != null:
		_listen(films, films.rules())


func _listen(films: Films, rules: Rules) -> void:
	var passage := films.passage
	var storey := STOREYS[mini(passage.storey, STOREYS.size() - 1)]
	var own := storey if rules.look == Looks.NOW else Looks.NAMES[rules.look]
	_music.place = passage.behind if passage.inside else own
	if passage.open > 0.0 and passage.shows_film():
		_music.through = passage.film
		_music.open = passage.open
	elif passage.gap > 0.0:
		var near := clampf(1.0 - passage.feet.distance_to(passage.opening().origin) / WALL_HEARD, 0.0, 1.0)
		_music.through = own if passage.inside else passage.behind
		_music.open = passage.gap * near * FROM_THE_WALL
	elif not passage.inside:
		_listen_through_portals(rules, storey)


## The nearest portal, and the one that is held up before all others.
func _listen_through_portals(rules: Rules, storey: StringName) -> void:
	var nearest := WALL_HEARD
	for portal in rules.portals_shown():
		var other := portal.other(rules.look)
		var far := 0.0 if portal == rules.held_up else Vector2(portal.middle.x - rules.x, portal.middle.y - rules.y).length()
		if other == rules.look or far >= nearest:
			continue
		nearest = far
		_music.through = storey if other == Looks.NOW else Looks.NAMES[other]
		_music.open = (1.0 - far / WALL_HEARD) * (FROM_THE_WALL if portal.hung >= 0.0 else 1.0)
