extends Node3D
## What the X-ray does to the record, and to the wall: the needle jumps when the hands open on another film, it catches in one groove while the wall is
## held, the wall gives way with a soft heavy fall and grows shut again (`source_assets/film_floors/sound`). The record is everywhere, so the needle is too;
## the wall sounds from where it stands. (No class_name: whoever wants it preloads it.)

const HOME := "res://assets/film_floors/sound/"
const NEEDLES := 5
const FALLS := 2
const NEEDLE_DB := -15.0
const GROOVE_DB := -17.0
const WALL_DB := -9.0
const SILENT_DB := -60.0
## How fast the caught groove comes and goes (1/s).
const CATCHES := 9.0

## 0 to 1: how long the wall has been held already, for its share of the time it takes.
var held := 0.0

var _needle := AudioStreamPlayer.new()
var _groove := AudioStreamPlayer.new()
var _wall := AudioStreamPlayer3D.new()
var _needles := AudioStreamRandomizer.new()
var _falls: Array[AudioStream] = []
var _shuts: AudioStream
var _share := 0.0


func _init() -> void:
	name = "FilmSounds"


func _ready() -> void:
	_needles.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	_needles.random_pitch = 1.06
	for index in NEEDLES:
		_needles.add_stream(-1, load(HOME + "needle_%d.res" % index) as AudioStream)
	for index in FALLS:
		_falls.append(load(HOME + "gives_%d.res" % index) as AudioStream)
	_shuts = load(HOME + "shuts.res") as AudioStream
	_needle.stream = _needles
	_needle.volume_db = NEEDLE_DB
	_groove.stream = load(HOME + "holds.res") as AudioStream
	_groove.volume_db = SILENT_DB
	_groove.finished.connect(_groove.play)
	_wall.volume_db = WALL_DB
	_wall.unit_size = 3.0
	_wall.max_distance = 30.0
	for player: Node in [_needle, _groove, _wall]:
		add_child(player)


func jump() -> void:
	_needle.play()


## The wall gives way at `at` (in the world).
func fall(at: Vector3) -> void:
	_wall.global_position = at
	_wall.stream = _falls.pick_random()
	_wall.play()


func shut(at: Vector3) -> void:
	_wall.global_position = at
	_wall.stream = _shuts
	_wall.play()


func set_paused(paused: bool) -> void:
	for player: Node in [_needle, _groove, _wall]:
		player.set("stream_paused", paused)


func _process(delta: float) -> void:
	_share += (held - _share) * (1.0 - exp(-CATCHES * delta))
	_groove.volume_db = maxf(SILENT_DB, GROOVE_DB + linear_to_db(maxf(_share, 0.001)))
	if _share > 0.01 and not _groove.playing:
		_groove.play()
	elif _share <= 0.005 and _groove.playing:
		_groove.stop()
