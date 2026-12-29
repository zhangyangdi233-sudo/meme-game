class_name BodySound
extends Node
## What the one who films hears of themselves: a girl's breath, hardly there and only now and then, a little more of it after a run, in step with the rise
## and fall that BodyShake gives the camera; the cloth of sleeve and trouser leg; the hand that shifts on the camera; the breath that catches at a blow.
## It is close to the microphone, so no room answers it. Where the breath comes from: assets/audio/body/SOURCE.md.
##
##     sound.listen_to(body_camera)            # once
##     sound.breathe(shake.breath_phase(), shake.exertion())     # every frame
##
## The maze tells it more: how uneasy the place makes them (`unease`), when both hands `hold` the camera still, and what startles them (`fright`).

const HOME := "res://assets/audio/body/"
## How many takes there are of each. No take comes twice in a row.
const TAKES := {"breath_in_calm": 3, "breath_out_calm": 4, "breath_in_hard": 3, "breath_out_hard": 4, "breath_caught": 3, "cloth": 6, "grip": 3}
## Every breath has -20 dB to the ear, the air of the corridor -47 (tools/hotel/loudness.py). A breath out, at rest and quite out of breath; one in is softer.
const BREATH_DB := Vector2(-23.0, -16.5)
const IN_IS_SOFTER := -3.5
## One breath in so many can be heard, at rest and quite out of breath, and now and then one later.
const HEARD_ONE_IN := Vector2(5.0, 3.0)
const HARD_FROM := 0.42
## In for the first part of each turn of the breath, as in BodyShake.
const IN_UNTIL := 0.42
const CLOTH_DB := Vector2(-24.0, -19.0)					## walking, running: under the air, and not at every step
const CLOTH_SHARE := Vector2(0.5, 0.8)
const GRIP_DB := -20.0
const CAUGHT_DB := -16.0
const CAUGHT_FROM := 0.45								## blows weaker than this do not take the breath away
## A breath that was held so long (seconds) is heard when they let go of it; longer than that nobody holds it.
const HOLDS := Vector2(1.2, 9.0)
## Whatever startles them takes their breath away, but not again within so many seconds.
const STARTLED_AGAIN := 8.0
const VOICES := 5

## How uneasy the place makes them, 0 to 1. Their breath can be heard more often then; it does not get louder.
var unease := 0.0

var _takes := {}
var _last := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _breath: AudioStreamPlayer
var _phase := -1.0
var _effort := 0.0
var _held := 0.0
## Breaths since the last one that was heard, how much later the next one comes, and whether the present one is heard.
var _unheard := 0
var _later := 0
var _heard := false
var _holding := false
var _holds_since := 0.0
var _startled := -STARTLED_AGAIN
var _random := RandomNumberGenerator.new()


func _init() -> void:
	name = "BodySound"
	_random.seed = 1010


func _ready() -> void:
	for key: String in TAKES:
		var takes: Array[AudioStream] = []
		for take in TAKES[key]:
			takes.append(load("%s%s_%d.wav" % [HOME, key, take + 1]) as AudioStream)
		_takes[key] = takes
	_breath = AudioStreamPlayer.new()
	add_child(_breath)
	for voice in VOICES:
		_players.append(AudioStreamPlayer.new())
		add_child(_players[voice])


func listen_to(camera: BodyCamera) -> void:
	camera.stepped.connect(step)
	camera.struck.connect(strike)
	camera.handled.connect(handle)


## Where the breath is (0 to 1, in first) and how hard it goes (0 rested, 1 out of breath).
func breathe(phase: float, effort: float) -> void:
	var before := _phase
	_phase = phase
	if before < 0.0:
		return
	var begins := phase < before
	if begins:
		_unheard += 1
		_heard = _unheard >= roundi(lerpf(HEARD_ONE_IN.x, HEARD_ONE_IN.y, maxf(effort, unease))) + _later and not holds_breath()
		if _heard:
			_unheard = 0
			_later = _random.randi_range(0, 1)
	elif before >= IN_UNTIL or phase < IN_UNTIL:
		return
	_effort = effort
	if _heard and _now() >= _held and not holds_breath():
		_draw_breath(begins)


## Both hands lift the camera and hold it still (true), or let it sink again (false). Meanwhile they hold their breath.
func hold(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	_play("cloth", CLOTH_DB.x, 1.0)
	if on:
		_holds_since = _now()
		handle(0.5)
	elif _now() - _holds_since > HOLDS.x and _unheard > 1:
		_draw_breath(false)
		_unheard = 0


func holds_breath() -> bool:
	return _holding and _now() - _holds_since < HOLDS.y


## Something startles them, as much as `strength` (0 to 1).
func fright(strength: float) -> void:
	if strength < CAUGHT_FROM or _now() - _startled < STARTLED_AGAIN:
		return
	_startled = _now()
	strike(strength)


func step(weight: float, running: float) -> void:
	if _random.randf() > lerpf(CLOTH_SHARE.x, CLOTH_SHARE.y, running):
		return
	_play("cloth", lerpf(CLOTH_DB.x, CLOTH_DB.y, running) + linear_to_db(clampf(weight, 0.5, 1.6)), _random.randf_range(0.9, 1.1))


func handle(strength: float) -> void:
	_play("grip", GRIP_DB + linear_to_db(clampf(strength, 0.3, 1.0)), _random.randf_range(0.92, 1.08))


func strike(strength: float) -> void:
	if strength < CAUGHT_FROM:
		return
	_held = _now() + 0.9
	_start(_breath, "breath_caught", CAUGHT_DB + linear_to_db(clampf(strength, 0.1, 1.0)), 1.0)


func set_paused(paused: bool) -> void:
	for player in _players:
		player.stream_paused = paused
	_breath.stream_paused = paused


func _draw_breath(draws_in: bool) -> void:
	var kind := "breath_%s_%s" % ["in" if draws_in else "out", "hard" if _effort > HARD_FROM else "calm"]
	_start(_breath, kind, lerpf(BREATH_DB.x, BREATH_DB.y, _effort) + (IN_IS_SOFTER if draws_in else 0.0), _random.randf_range(0.98, 1.04))


func _now() -> float:
	return Time.get_ticks_msec() * 0.001


func _play(key: String, volume_db: float, pitch: float) -> void:
	_next = (_next + 1) % _players.size()
	_start(_players[_next], key, volume_db, pitch)


func _start(player: AudioStreamPlayer, key: String, volume_db: float, pitch: float) -> void:
	var takes: Array[AudioStream] = _takes[key]
	var take := _random.randi_range(0, takes.size() - 1)
	if take == _last.get(key, -1):
		take = (take + 1) % takes.size()
	_last[key] = take
	player.stream = takes[take]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()
