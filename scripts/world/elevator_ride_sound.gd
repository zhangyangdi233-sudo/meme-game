class_name ElevatorRideSound
extends Node
## What is heard of an `ElevatorRide`, by the names it gives its sounds: the car as its security camera's thin microphone
## has it, and the hand on that camera, right at the ear. All that she and her hand do, and the eyes' lids, are real recordings
## (`RECORDED`, saved without the editor's import; whose they are is in source_assets/elevator_ride_v1/SOURCE.md); the hum, the doors
## and the tone of the eyes' stare are reckoned (`swell_told`, the longer one, is only saved like the recordings). All are already as loud as they are heard; only how strong the ride wants each one is
## laid on them.

const PATH := "res://assets/elevator_ride/sound_%s.wav"
const RECORDED_PATH := "res://assets/elevator_ride/sound_%s.res"
const RECORDED: Array[StringName] = [
	&"step", &"step_ear", &"cloth", &"sleeve", &"stretch", &"slap", &"rub", &"squeak_1", &"squeak_2", &"slide", &"typed", &"typed_long", &"gaze",
	&"torn", &"wrench", &"comes_off", &"grip", &"key", &"key_long", &"swell_told",
]
const HUM_PATH := "res://assets/elevator_ride/sound_hum_loop.wav"
const DING_PATH := "res://assets/audio/sfx/elevator_ding.wav"
const DING_LEVEL := 0.26
## Every sound, how many takes of it there are (0: one, without a number), and the strength they were recorded at.
const SOUNDS := {
	&"doors": [0, 1.0], &"step": [4, 1.1], &"step_ear": [2, 1.1], &"cloth": [0, 1.0], &"sleeve": [0, 1.0], &"slap": [0, 1.0],
	&"breath": [0, 1.0], &"tick": [0, 1.0], &"swell": [0, 1.0], &"swell_told": [0, 1.0], &"typed": [4, 1.0], &"typed_long": [2, 1.0], &"turned": [0, 1.0],
	&"squeak_1": [0, 1.0], &"squeak_2": [0, 1.0], &"slide": [0, 1.0], &"torn": [0, 1.0], &"wrench": [2, 1.0], &"comes_off": [0, 1.0],
	&"stretch": [0, 1.0], &"rub": [0, 1.0], &"gaze": [0, 1.0], &"grip": [0, 1.0],
	&"key": [8, 1.0], &"key_long": [2, 1.0],
}
const HUM_AT := 0.55
## How soon the hum comes and goes (seconds until two thirds of the way).
const HUM_COMES := 0.12
const HUM_GOES := 0.012
## Several eyes open at once: this many of one take may sound over each other.
const AT_ONCE := 3

var _takes: Dictionary = {}
var _next: Dictionary = {}
var _hum: AudioStreamPlayer
var _hum_wanted := 0.0
var _paused := false


## What `build` loads.
static func files() -> PackedStringArray:
	var paths := PackedStringArray([HUM_PATH, DING_PATH])
	for sound: StringName in SOUNDS:
		paths.append_array(_takes_of(sound))
	return paths


func build() -> void:
	for sound: StringName in SOUNDS:
		var takes: Array[AudioStreamPlayer] = []
		for path in _takes_of(sound):
			takes.append(_player(path))
		_takes[sound] = takes
	_takes[&"ding"] = [_player(DING_PATH)] as Array[AudioStreamPlayer]
	_hum = _player(HUM_PATH)
	_hum.max_polyphony = 1
	_hum.volume_linear = 0.0
	var loop := _hum.stream as AudioStreamWAV
	if loop != null:
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)


## `ElevatorRide.sounded` is made for this. (`key` and `key_long`: the keyboard its pages are written on.)
func play(sound: StringName, strength: float) -> void:
	match sound:
		&"hum":
			_hum_wanted = strength / HUM_AT
			if strength > 0.0 and not _hum.playing:
				_hum.play()
				_hum.stream_paused = _paused
		&"cut":
			for takes: Array[AudioStreamPlayer] in _takes.values():
				for player in takes:
					player.stop()
		&"ding":
			_start(_takes[sound][0], DING_LEVEL * strength)
		_:
			if not SOUNDS.has(sound):
				push_error("The elevator ride has no sound named %s" % sound)
				return
			# One take after another, so that none comes twice running.
			var takes: Array[AudioStreamPlayer] = _takes[sound]
			var take := int(_next.get(sound, 0))
			_next[sound] = (take + 1) % takes.size()
			_start(takes[take], strength / float(SOUNDS[sound][1]))


func set_paused(paused: bool) -> void:
	_paused = paused
	for node: Node in get_children():
		(node as AudioStreamPlayer).stream_paused = paused


func _process(delta: float) -> void:
	if _paused or not _hum.playing:
		return
	var now := _hum.volume_linear
	_hum.volume_linear = lerpf(now, _hum_wanted, 1.0 - exp(-delta / (HUM_COMES if _hum_wanted > now else HUM_GOES)))
	if _hum_wanted <= 0.0 and _hum.volume_linear < 0.001:
		_hum.stop()


static func _takes_of(sound: StringName) -> PackedStringArray:
	var count := int(SOUNDS[sound][0])
	var paths := PackedStringArray()
	for take in maxi(count, 1):
		paths.append((RECORDED_PATH if sound in RECORDED else PATH) % (String(sound) + ("_%d" % (take + 1) if count > 0 else "")))
	return paths


func _start(player: AudioStreamPlayer, level: float) -> void:
	player.volume_linear = level
	player.play()
	player.stream_paused = _paused


func _player(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path) as AudioStream
	player.max_polyphony = AT_ONCE
	add_child(player)
	return player
