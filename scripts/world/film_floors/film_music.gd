extends Node
## The one record that is on everywhere on the film floors: an old dance tune that never ends (`source_assets/film_floors/music`). Every storey and every
## film has a version of its own, all in step; what the player hears goes over from one into the next, and while the X-ray shows another film, that one's is
## heard through it. (No class_name: whoever wants it preloads it.)

const Looks = preload("res://scripts/world/film_floors/film_looks.gd")
const HOME := "res://assets/film_floors/music/"
## The version of each place, and how loud it is (dB).
const VERSIONS := {
	&"s1": ["base1", 0.0], &"s2": ["base2", 0.0], &"s3": ["base3", 0.0], &"s4": ["base3", -4.0], &"wes": ["wes", 0.0], &"ret": ["ret", -1.0], &"sub": ["sub", 1.0],
	&"ds": ["ds", 0.0], &"pt": ["pt", 1.0],
}
const LOUD_DB := -4.0
const SILENT_DB := -60.0
## Seconds until one version has gone over into the next, on foot and through the frame.
const GOES_OVER := 1.5
const LEAKS := 0.28
## How much of the other film's version the frame lets in, and what is left of the player's own meanwhile.
const LET_IN := 0.55
const LEFT := 0.62

## 0 to 1: the record as a whole, for whoever fades it; and how fast it turns (1: as it should).
var level := 0.0
var turns := 1.0
var place := &"s1"
var through := &""
var open := 0.0

var _player := AudioStreamPlayer.new()
var _together := AudioStreamSynchronized.new()
var _shares := {}
var _index := {}


func _init() -> void:
	name = "FilmMusic"


func _ready() -> void:
	var names: Array[String] = []
	for row: Array in VERSIONS.values():
		if not names.has(row[0]) and ResourceLoader.exists(HOME + row[0] + ".res"):
			names.append(row[0])
	_together.stream_count = names.size()
	for index in names.size():
		var stream := load(HOME + names[index] + ".res") as AudioStreamOggVorbis
		stream.loop = true
		_together.set_sync_stream(index, stream)
		_together.set_sync_stream_volume(index, SILENT_DB)
		_index[names[index]] = index
		_shares[names[index]] = 0.0
	_player.stream = _together
	_player.volume_db = LOUD_DB
	add_child(_player)


## The needle is put down.
func begin() -> void:
	if not _index.is_empty() and not _player.playing:
		_player.play()


func set_paused(paused: bool) -> void:
	_player.stream_paused = paused


func _process(delta: float) -> void:
	_player.pitch_scale = maxf(turns, 0.05)
	var own: Array = VERSIONS.get(place, VERSIONS[&"s1"])
	var other: Array = VERSIONS.get(through, own)
	var leaks := open if through != &"" and other[0] != own[0] else 0.0
	for name_of: String in _index:
		var wanted := 0.0
		if name_of == own[0]:
			wanted = lerpf(1.0, LEFT, leaks) * db_to_linear(own[1])
		elif name_of == other[0]:
			wanted = LET_IN * leaks * db_to_linear(other[1])
		var quick := LEAKS if leaks > 0.0 or wanted == 0.0 and _shares[name_of] < LET_IN else GOES_OVER
		_shares[name_of] = lerpf(_shares[name_of], wanted, 1.0 - exp(-3.0 * delta / quick))
		_together.set_sync_stream_volume(_index[name_of], maxf(SILENT_DB, linear_to_db(maxf(_shares[name_of] * level, 0.0001))))
