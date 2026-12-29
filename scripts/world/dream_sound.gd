class_name DreamSound
extends Node3D
## Everything heard in the dream passage: the music from the first moment to the elevator, the hum of the air and of the
## tubes, the wind in the conifers, the water, the player's feet and the one-shot sounds of both shows.
## The recordings are CC0; where each comes from is listed in assets/audio/dream/SOURCE.md.

const FOLDER := "res://assets/audio/dream/"
const DING := preload("res://assets/audio/sfx/elevator_ding.wav")

## The music's second round, with the end of the first still ringing under it, is what goes round and round; counted in
## samples of the file (tools/make_dream_music.py).
const MUSIC_BACK_TO := 846720
const MUSIC := 0.62

const STEPS := {"void": ["step_film_", 6, 0.27], "water": ["step_water_", 6, 0.37], "grass": ["step_grass_", 8, 0.42], "tile": ["step_tile_", 8, 0.23]}
## Bricks set down one by one; the last four are heavier stones, heard now and then.
const BRICKS := 8
const STONES := 4
const LAMPS := 4
const BALLS := 5
## How many pieces are heard while the first room puts itself together, and over how long.
const KNOCKS := 26
const GATHERING := 4.4

## From the last step until nothing is heard any more, and until every player stops: one still playing when the buses go
## would be heard for a moment on the main one. The doors shut behind the player meanwhile.
const FADE := 1.7
const STILL_AFTER := 2.6
const DOORS_SHUT_AT := 0.25

## What the microphone in the elevator lets through (Hz), and how much of the dream it hears through the open doors.
const MICROPHONE := Vector2(360.0, 2900.0)
const THROUGH_DOORS := 0.42
## What is left of the dream's sound where its hall has gone dark.
const IN_THE_DARK := 0.16

const ALL_BUS := &"Dream"
const HALL_BUS := &"DreamHall"
const TILE_BUS := &"DreamTile"

var _passage: DreamPassage
var _random := RandomNumberGenerator.new()
var _loops := {}
var _music: AudioStreamPlayer
var _stream: AudioStreamPlayer3D
var _files := {}
var _last := {}
var _clock := 0.0
var _at := {}
var _knocks: Array[float] = []
var _lamp := 0
var _player := Vector3.ZERO
var _ended := 0.0
## How much of the dream is heard at all: less than 1 only behind the elevator's doors.
var _through := 1.0
## How dark the hall has gone round the player (`DreamPassage.darkness`): it goes quiet with its lamps.
var darkness := 0.0


func build(passage: DreamPassage) -> void:
	_passage = passage
	_random.randomize()
	_bus(ALL_BUS, &"Master", 0.0, 0.0, 0.0)
	var ceiling := AudioEffectHardLimiter.new()
	ceiling.ceiling_db = -1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(ALL_BUS), ceiling)
	_bus(HALL_BUS, ALL_BUS, 0.88, 0.55, 0.22)
	_bus(TILE_BUS, ALL_BUS, 0.40, 0.45, 0.09)
	for loop_name: String in ["drone", "air", "tube", "trees", "pools"]:
		_loops[loop_name] = _loop(loop_name)
	_music = _loop("music", MUSIC_BACK_TO)
	_stream = AudioStreamPlayer3D.new()
	_stream.stream = _endless("stream", 0)
	_stream.unit_size = 5.0
	_stream.max_db = 0.0
	_stream.bus = HALL_BUS
	_stream.volume_linear = 0.0
	add_child(_stream)
	passage.cue.connect(_on_cue)
	passage.ball.struck.connect(_on_ball_struck)


func _exit_tree() -> void:
	for bus: StringName in [HALL_BUS, TILE_BUS, ALL_BUS]:
		var index := AudioServer.get_bus_index(bus)
		if index > 0:
			AudioServer.remove_bus(index)


## One footfall of the player on "void", "water", "grass" or "tile".
func step(footing: String, at: Vector3) -> void:
	if _ended > 0.0:
		return
	var kind: Array = STEPS.get(footing, STEPS["tile"])
	var player := AudioStreamPlayer.new()
	player.stream = _pick(kind[0], kind[1])
	player.volume_linear = float(kind[2]) * _random.randf_range(0.82, 1.0)
	player.pitch_scale = _random.randf_range(0.94, 1.05)
	player.bus = HALL_BUS if at.z < DreamPassage.PASSAGE_TO else (TILE_BUS if at.z < DreamPassage.PASSAGE_FROM else ALL_BUS)
	_start(player)


func advance(delta: float, player_position: Vector3, ended: float) -> void:
	if _clock <= 0.0:
		for player: AudioStreamPlayer in _loops.values() + [_music]:
			player.stream_paused = false
	_clock += delta
	_player = player_position
	if ended > 0.0 and ended >= DOORS_SHUT_AT and not _at.has("shut"):
		_at["shut"] = _clock
		var doors := AudioStreamPlayer.new()
		doors.stream = _file("lift_doors")
		doors.volume_linear = 0.5
		doors.pitch_scale = 0.92
		_start(doors)
	_ended = ended
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(ALL_BUS), _through * lerpf(1.0, IN_THE_DARK, darkness) * (1.0 - smoothstep(0.0, FADE, ended)))
	if ended > STILL_AFTER or _through <= 0.0:
		for player in get_children():
			player.stop()
		return
	_knock()
	_mix()


## The player is in the elevator that goes on, and what is left of the dream comes through its doors, `open` of them, into
## the microphone of its security camera.
func hear_through_doors(open: float) -> void:
	if _through >= 1.0:
		var low := AudioEffectHighPassFilter.new()
		low.cutoff_hz = MICROPHONE.x
		var high := AudioEffectLowPassFilter.new()
		high.cutoff_hz = MICROPHONE.y
		var bus := AudioServer.get_bus_index(ALL_BUS)
		AudioServer.add_bus_effect(bus, low, 0)
		AudioServer.add_bus_effect(bus, high, 1)
	_through = THROUGH_DOORS * clampf(open, 0.0, 1.0)


func _mix() -> void:
	var gather := _since("gather")
	var whole := _since("room_whole")
	var burst := _since("burst")
	var lit := _since("lamp")
	var in_passage := smoothstep(DreamPassage.PASSAGE_FROM + 1.5, DreamPassage.PASSAGE_FROM - 1.5, _player.z)
	var in_hall := smoothstep(DreamPassage.PASSAGE_TO + 2.0, DreamPassage.PASSAGE_TO - 1.5, _player.z)

	var drone := lerpf(0.10, 0.13, smoothstep(0.0, 2.0, gather)) - 0.08 * smoothstep(-0.5, 1.0, whole if whole >= 0.0 else -1.0)
	drone = lerpf(lerpf(drone, 0.06, in_passage), 0.16, in_hall)
	if burst >= 0.0:
		drone = lerpf(0.22, 0.16, smoothstep(0.1, 3.0, burst))
	var air := lerpf(0.22, 0.14, smoothstep(0.0, 1.0, whole))
	air = lerpf(lerpf(air, 0.28, in_passage), 0.34, in_hall)
	var tube := 0.054 * in_passage * (1.0 - in_hall)
	if lit >= 0.0:
		tube += 0.028 * smoothstep(0.4, 2.0, lit)
	_level("drone", drone)
	_level("air", air)
	_level("tube", tube)

	var gust := 0.62 + 0.38 * sin(_clock * 0.71 + 1.0) * sin(_clock * 0.31 + 2.0)
	_level("trees", 0.55 * gust * in_hall * smoothstep(0.0, 3.0, lit))
	var wet := smoothstep(1.0, 5.0, burst)
	if wet > 0.0:
		wet *= 1.0 if _passage.footing(_player) == "water" else 0.45
	_level("pools", 0.46 * wet, 0.02)
	_stream.global_position = _passage.lift_position() + Vector3(0.0, 0.6, 0.0)
	# The first rush runs out; what is left is a thin flow at the sill.
	_stream.volume_linear = 0.0 if burst < 0.15 else lerpf(0.42, 0.13, smoothstep(0.6, 4.0, burst))
	_music.volume_linear = MUSIC * smoothstep(0.0, 2.5, _clock)


## These cues were given long ago: what they have left behind goes on, and they are not heard.
func pretend(cues: Array[String]) -> void:
	for cue in cues:
		_at[cue] = -20.0


func _on_cue(sound: String, at: Vector3) -> void:
	if not _at.has(sound):
		_at[sound] = _clock
	match sound:
		"gather":
			_shot(_file("gather"), at, 0.17, 1.0, ALL_BUS, 30.0)
			for i in KNOCKS:
				_knocks.append(_clock + 0.35 + (GATHERING - 0.5) * pow((i + _random.randf()) / KNOCKS, 0.85))
		"room_whole":
			_shot(_file("room_whole"), _player + Vector3(0.0, 0.5, -3.0), 0.36, 1.0, ALL_BUS, 12.0)
		"away":
			_shot(_file("away"), _player + Vector3(0.0, 1.0, -5.0), 0.34, 0.9, ALL_BUS, 14.0)
		"lamp":
			_lamp += 1
			_shot(_file("lamp_%d" % ((_lamp - 1) % LAMPS + 1)), at, 1.0, _random.randf_range(0.92, 1.02), HALL_BUS, 9.0)
		"fails":
			_shot(_file("lamp_2"), at, 0.55, 0.72, HALL_BUS, 12.0)
		"rush":
			_shot(_file("rush"), at, 0.90, 1.0, HALL_BUS, 24.0)
		"stand":
			_shot(_file("sway"), at, 0.85, 0.92, HALL_BUS, 20.0)
		"ding":
			_shot(DING, at + Vector3(0.0, 2.1, 0.0), 0.85, 1.0, HALL_BUS, 12.0)
		"doors":
			_shot(_file("lift_doors"), at + Vector3(0.0, 1.0, 0.0), 0.95, 1.0, HALL_BUS, 9.0)
		"burst":
			_shot(_file("burst"), at + Vector3(0.0, 1.0, 1.0), 0.60, 1.0, HALL_BUS, 16.0)


## The green ball was kicked, or hit something: the harder, the louder.
func _on_ball_struck(speed: float) -> void:
	var at := _passage.ball.global_position
	var bus := HALL_BUS if at.z < DreamPassage.PASSAGE_TO else (TILE_BUS if at.z < DreamPassage.PASSAGE_FROM else ALL_BUS)
	_shot(_pick("ball_", BALLS), at, clampf(speed / 9.0, 0.05, 0.42), _random.randf_range(0.94, 1.06), bus, 4.0)


## The pieces of the first room, one after another: near the player first, then farther down the room.
func _knock() -> void:
	while not _knocks.is_empty() and _knocks[0] <= _clock:
		_knocks.pop_front()
		var along := 1.0 - float(_knocks.size()) / KNOCKS
		var place := _player + Vector3(_random.randf_range(1.2, 2.5) * (1.0 if _random.randf() < 0.5 else -1.0),
				_random.randf_range(0.0, 2.8), -1.5 - 11.0 * along * _random.randf_range(0.6, 1.0))
		if _random.randf() < 0.16:
			_shot(_file("shard_%d" % _random.randi_range(BRICKS + 1, BRICKS + STONES)), place, _random.randf_range(0.08, 0.16), _random.randf_range(0.8, 1.0), ALL_BUS, 4.0)
		else:
			_shot(_pick("shard_", BRICKS), place, _random.randf_range(0.20, 0.44), _random.randf_range(0.85, 1.25), ALL_BUS, 6.0)


## Seconds since a cue was first given, or -1 when it has not been.
func _since(sound: String) -> float:
	return _clock - float(_at[sound]) if _at.has(sound) else -1.0


func _level(loop_name: String, level: float, pull: float = 0.06) -> void:
	var player: AudioStreamPlayer = _loops[loop_name]
	player.volume_linear = lerpf(player.volume_linear, maxf(level, 0.0), pull)


func _shot(stream: AudioStream, at: Vector3, level: float, pace: float, bus: StringName, reach: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_linear = level
	# Near by, the distance would lift a sound far over its level (a long `reach` up to full volume whatever it was set to).
	player.max_db = linear_to_db(clampf(level, 0.001, 1.0))
	player.pitch_scale = pace
	player.unit_size = reach
	player.attenuation_filter_cutoff_hz = 20500.0
	player.bus = bus
	player.position = at
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _start(player: AudioStreamPlayer) -> void:
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## One of `count` takes, never the same twice running.
func _pick(base: String, count: int) -> AudioStream:
	var take := _random.randi_range(1, count)
	if take == int(_last.get(base, 0)):
		take = take % count + 1
	_last[base] = take
	return _file("%s%d" % [base, take])


func _file(sound: String) -> AudioStream:
	if not _files.has(sound):
		_files[sound] = load(FOLDER + sound + ".wav")
	return _files[sound]


func _endless(loop_name: String, back_to: int) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(FOLDER + loop_name + "_loop.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = back_to
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream


func _loop(loop_name: String, back_to: int = 0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = _endless(loop_name, back_to)
	player.volume_linear = 0.0
	player.bus = ALL_BUS
	add_child(player)
	player.play()
	# Held at its first note until the dream is heard.
	player.stream_paused = true
	return player


func _bus(bus: StringName, into: StringName, room: float, damping: float, wet: float) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, into)
	if wet <= 0.0:
		return
	var echo := AudioEffectReverb.new()
	echo.room_size = room
	echo.damping = damping
	echo.wet = wet
	echo.dry = 1.0
	echo.hipass = 0.12
	AudioServer.add_bus_effect(index, echo)
