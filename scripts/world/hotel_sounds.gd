class_name HotelSounds
extends Node3D
## What floor two sounds like to somebody who walks through it: the hotel's own ventilation (from the planner's clips of it), the lamps' ballasts, a
## well that breathes, the rain on one window, and their own feet: a soft brush in the thick pile, hardly louder than the air, a quiet knock on the wood
## of the room.
## Whoever moves the player says where the ears are (`hear`; `hear_in` on a floor with other rooms, the maze), how far the elevator lets the hotel in
## (`let_in`) and when a foot comes down (`step`).

const HOME := "res://assets/floor_two_hotel/sound/"
## The planner's own soles on the carpet of the real hotel, from their clips of it (tools/hotel/body_sounds.py); walking, and running.
const CARPET_PATH := HOME + "carpet_%s_%d.wav"
const CARPETS := 8
## A soft sole on something hard: the wood of the room, and the body against a wall.
const KNOCK_PATH := "res://assets/audio/foley/carpet_step_%02d.wav"
const KNOCKS := 4
const PLAYERS := 4
const BUS := &"FloorTwo"

## The loops all have the same loudness (-26 dB); this is how loud each place is (dB). The elevator hums at -10, the basement's carpet steps at -20.
const BEDS := {"air_corridor": -6.5, "air_hall": -4.5, "air_well": -3.5, "air_room": -4.5}
const RAIN_DB := -4.5
## Walking and running. The carpet's files have -20 dB to the ear, the air of the corridor -47 (tools/hotel/loudness.py).
const CARPET_DB := Vector2(-21.0, -17.5)
const WOOD_DB := Vector2(-6.0, -1.0)
const STEP_PITCH := Vector2(0.94, 1.06)
const BLOW_DB := -2.0
## A bed is never quite silent, so that it goes on where it is.
const SILENT_DB := -60.0

## The rooms, along x and along the way ahead (metres): the hall, the well in it, the room with the window. The rest is corridor.
const HALL := Rect2(-8.1, 0.0, 16.2, 10.2)
const WELL := Rect2(-3.35, 3.6, 6.7, 4.9)
const GUEST_ROOM := Rect2(10.0, -3.05, 4.4, 4.55)
const WINDOW := Vector3(12.55, 1.45, 3.02)
## The kinds of place there are, for a floor whose rooms lie elsewhere: shares of corridor, hall, well and room in what is heard there.
const PLACES := {
	&"corridor": Vector4(1.0, 0.0, 0.0, 0.0), &"crossing": Vector4(0.8, 0.2, 0.0, 0.0), &"hall": Vector4(0.0, 1.0, 0.0, 0.0),
	&"well": Vector4(0.0, 0.55, 1.0, 0.0), &"room": Vector4(0.0, 0.0, 0.0, 1.0),
}
## So near (metres) somebody stands who looks out of a window: there `hear_in` has all of the rain.
const AT_THE_PANE := 1.0
## Seconds until the ears have got used to another room.
const SETTLES := 0.35
## How much a room answers: the share of the echo and its size, for the corridor, the hall and at the edge of the well.
const ECHO := [Vector2(0.025, 0.12), Vector2(0.09, 0.55), Vector2(0.14, 0.86)]

var _beds := {}
var _rain: AudioStreamPlayer3D
## A player each for the blows and steps that may still sound when the next one comes.
var _hits: Array[AudioStreamPlayer] = []
var _hit := 0
var _echo: AudioEffectReverb
var _bus := -1
var _soles := {}
var _last := {}
var _on_wood := false
var _random := RandomNumberGenerator.new()
var _let_in := 0.0
## Shares of corridor, hall, well and room in what is heard.
var _shares := Vector4(0.0, 1.0, 0.0, 0.0)
## How much of the rain gets to the ears besides what the way to it takes away, and how little stands between.
var _rain_db := SILENT_DB
var _rain_clear := 0.0
var _rain_share := 0.0


func _ready() -> void:
	name = "HotelSounds"
	_bus = AudioServer.bus_count
	AudioServer.add_bus(_bus)
	AudioServer.set_bus_name(_bus, BUS)
	_echo = AudioEffectReverb.new()
	_echo.dry = 1.0
	_echo.damping = 0.72
	_echo.hipass = 0.12
	_echo.predelay_msec = 18.0
	AudioServer.add_bus_effect(_bus, _echo)
	for key: String in BEDS:
		var player := AudioStreamPlayer.new()
		player.stream = _endless(HOME + key + ".wav")
		player.volume_db = SILENT_DB
		add_child(player)
		_beds[key] = player
	_rain = AudioStreamPlayer3D.new()
	_rain.stream = _endless(HOME + "rain_pane.wav")
	_rain.position = WINDOW
	_rain.unit_size = 1.6
	_rain.max_distance = 16.0
	_rain.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_rain.panning_strength = 0.7
	add_child(_rain)
	for index in PLAYERS:
		var hit := AudioStreamPlayer.new()
		hit.bus = BUS
		add_child(hit)
		_hits.append(hit)
	_random.seed = 1009
	for way: String in ["walk", "run"]:
		_soles[way] = range(CARPETS).map(func(take: int) -> AudioStream: return load(CARPET_PATH % [way, take + 1]) as AudioStream)
	_soles["knock"] = range(KNOCKS).map(func(take: int) -> AudioStream: return load(KNOCK_PATH % (take + 1)) as AudioStream)
	var offset := 0.0
	for player: AudioStreamPlayer in _beds.values():
		player.play(offset)
		offset += 3.7
	_rain.play(offset)
	_mix()


func _exit_tree() -> void:
	var index := AudioServer.get_bus_index(BUS)
	if index > 0:
		AudioServer.remove_bus(index)


## The ears are at `place` for `delta` seconds more.
func hear(place: Vector3, delta: float) -> void:
	var at := Vector2(place.x, -place.z)
	_on_wood = GUEST_ROOM.has_point(at)
	var hall := 1.0 - smoothstep(0.0, 1.6, _outside(HALL, at))
	var room := 1.0 - smoothstep(0.0, 0.9, _outside(GUEST_ROOM, at))
	var well := hall * (1.0 - smoothstep(0.2, 2.6, _outside(WELL, at)))
	_settle(Vector4(maxf(0.0, 1.0 - hall - room), hall * (1.0 - 0.45 * well), well, room), delta)
	# The window is shut: the rain is softer than the air of the room, and dull. It reaches the corridor through the open door only.
	_rain_clear = _shares.w
	_rain_db = lerpf(-11.0, 0.0, _shares.w)
	_mix()


## The same on a floor whose rooms lie elsewhere: the kind of place the ears are in, by the names of `PLACES`, whether its floor is bare wood, the
## nearest pane that nothing hides, and how much of its rain is heard here: 1 right in front of the glass, 0 none.
func hear_in(kind: StringName, on_wood: bool, pane: Vector3, rain: float, delta: float) -> void:
	_on_wood = on_wood
	_settle(PLACES[kind], delta)
	_rain_share = lerpf(_rain_share, clampf(rain, 0.0, 1.0), 1.0 - exp(-delta / SETTLES))
	if rain > 0.0:
		_rain.position = pane
	# The way to the pane is in `rain` already; its place only says from which side it comes.
	_rain.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_rain.max_distance = 0.0
	_rain_clear = 1.0
	_rain_db = linear_to_db(maxf(_rain_share * _rain.unit_size / AT_THE_PANE, 0.0001))
	_mix()


## 0 as long as the player is in the elevator, 1 once they are out of it.
func let_in(ratio: float) -> void:
	_let_in = clampf(ratio, 0.0, 1.0)


func set_paused(paused: bool) -> void:
	for player: AudioStreamPlayer in _beds.values() + _hits:
		player.stream_paused = paused
	_rain.stream_paused = paused


## A foot comes down: how hard (1 on average) and how much of a run it is (0 to 1).
func step(weight: float, running: float) -> void:
	var levels := WOOD_DB if _on_wood else CARPET_DB
	var kind := "knock" if _on_wood else ("run" if running > 0.5 else "walk")
	_play(kind, lerpf(levels.x, levels.y, running) + linear_to_db(clampf(weight, 0.5, 1.5)), _random.randf_range(STEP_PITCH.x, STEP_PITCH.y))


## The body runs into something: 1 is a wall at full speed.
func strike(strength: float) -> void:
	_play("knock", BLOW_DB + linear_to_db(clampf(strength, 0.1, 1.0)), 0.62)


## No take comes twice in a row.
func _play(kind: String, volume_db: float, pitch: float) -> void:
	var takes: Array = _soles[kind]
	var take := _random.randi_range(0, takes.size() - 1)
	if take == _last.get(kind, -1):
		take = (take + 1) % takes.size()
	_last[kind] = take
	_hit = (_hit + 1) % _hits.size()
	var player := _hits[_hit]
	player.stream = takes[take]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _mix() -> void:
	var heard := _let_in * _let_in
	var shares := {"air_corridor": _shares.x, "air_hall": _shares.y, "air_well": _shares.z, "air_room": _shares.w}
	for key: String in _beds:
		(_beds[key] as AudioStreamPlayer).volume_db = maxf(SILENT_DB, BEDS[key] + linear_to_db(maxf(sqrt(shares[key]) * heard, 0.0001)))
	_rain.volume_db = maxf(SILENT_DB, RAIN_DB + _rain_db + linear_to_db(heard))
	_rain.attenuation_filter_cutoff_hz = lerpf(1800.0, 9000.0, _rain_clear)
	var echo: Vector2 = ECHO[0] * (_shares.x + _shares.w) + ECHO[1] * _shares.y + ECHO[2] * _shares.z
	_echo.wet = echo.x
	_echo.room_size = clampf(echo.y, 0.05, 0.95)


func _settle(wanted: Vector4, delta: float) -> void:
	_shares = _shares.lerp(wanted, 1.0 - exp(-delta / SETTLES))


## How far `at` lies outside of `room`; 0 within.
func _outside(room: Rect2, at: Vector2) -> float:
	return (at - at.clamp(room.position, room.end)).length()


func _endless(path: String) -> AudioStream:
	var stream := load(path) as AudioStreamWAV
	if stream != null:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
