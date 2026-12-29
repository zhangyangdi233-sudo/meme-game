class_name FloorTwoSpeakers
extends Node3D
## Sounds that come from somewhere: many at once, each from its own place. All of them are reckoned, not recorded
## (`source_assets/floor_two_models/sound/way_sounds.py`, `tools/build_way_sounds.gd`); one that is not there is left out.

const HOME := "res://assets/floor_two_way/sound/"
const FULL_HZ := 16000.0

## For every kind of sound how loud it is (dB) and how far it carries (metres until it is half as loud).
var levels := {}

var _streams := {}
var _players: Array[AudioStreamPlayer3D] = []
var _loops := {}
var _ear: AudioStreamPlayer
var _next := 0
var _bus: StringName


## A kind that has several takes is named without its number.
func have(kinds: Dictionary, at_once: int, bus: StringName = &"Master") -> void:
	levels = kinds
	_bus = bus
	for kind: String in kinds:
		var takes: Array[AudioStream] = []
		if ResourceLoader.exists(HOME + kind + ".res"):
			takes.append(load(HOME + kind + ".res"))
		while ResourceLoader.exists(HOME + "%s_%d.res" % [kind, takes.size()]):
			takes.append(load(HOME + "%s_%d.res" % [kind, takes.size()]))
		if not takes.is_empty():
			_streams[kind] = takes
	for index in at_once:
		_players.append(_new_player())


func has_kind(kind: String) -> bool:
	return _streams.has(kind)


## Once, from there (this node's own axes). `louder` in dB.
func sound(kind: String, place: Vector3, pitch := 1.0, louder := 0.0) -> void:
	if not _streams.has(kind):
		return
	_next = (_next + 1) % _players.size()
	var takes: Array = _streams[kind]
	var player := _players[_next]
	player.stream = takes[randi() % takes.size()]
	player.position = place
	player.volume_db = float(levels[kind][0]) + louder
	player.unit_size = levels[kind][1]
	player.pitch_scale = pitch
	player.play()


## Once, and from nowhere: what the player hears of themselves.
func sound_at_ear(kind: String, louder := 0.0) -> void:
	if not _streams.has(kind):
		return
	var takes: Array = _streams[kind]
	if _ear == null:
		_ear = AudioStreamPlayer.new()
		_ear.max_polyphony = 3
		_ear.bus = _bus
		add_child(_ear)
	_ear.stream = takes[randi() % takes.size()]
	_ear.volume_db = float(levels[kind][0]) + louder
	_ear.play()


## On and on, from there: `loud` 0 is silent, 1 as loud as its kind is.
func keep(kind: String, name_of: String, place: Vector3, loud: float, pitch := 1.0) -> void:
	if not _streams.has(kind):
		return
	if not _loops.has(name_of):
		if loud <= 0.001:
			return
		var made := _new_player()
		made.stream = _streams[kind][0]
		made.unit_size = levels[kind][1]
		_loops[name_of] = made
	var player: AudioStreamPlayer3D = _loops[name_of]
	player.position = place
	player.pitch_scale = pitch
	player.volume_db = float(levels[kind][0]) + linear_to_db(maxf(loud, 0.0001))
	if loud > 0.001 and not player.playing:
		player.play()
	elif loud <= 0.001 and player.playing:
		player.stop()


## Something stands between a loop and the ears: only what lies below `cutoff` (Hz) comes through.
func muffle(name_of: String, cutoff: float) -> void:
	if _loops.has(name_of):
		(_loops[name_of] as AudioStreamPlayer3D).attenuation_filter_cutoff_hz = cutoff


func set_paused(paused: bool) -> void:
	for player: AudioStreamPlayer3D in _players + _loops.values():
		player.stream_paused = paused
	if _ear != null:
		_ear.stream_paused = paused


func _new_player() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.attenuation_filter_cutoff_hz = FULL_HZ
	player.panning_strength = 0.8
	player.bus = _bus
	add_child(player)
	return player
