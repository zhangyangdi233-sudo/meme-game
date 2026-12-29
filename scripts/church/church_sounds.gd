extends Node3D
## What one hears in the church (floor three): the building's low air, feet wading, drops, the contact that lets the light in, and the red spring.
## No breath here. Every sound already has the hall's long echo in it, so none of them needs a reverb.
## `ChurchFloor` calls it; whoever plays wading sounds of their own sets `feet_heard` to false.

const HOME := "res://assets/floor_three_church/sound/"
const AIR_DB := -9.0
const FEET_DB := -7.0
const DRIP_DB := -5.0
const LIGHT_DB := 0.0
const RED_DB := -2.0
## The electric hum of the dream's tiled passage, half as loud as there: it comes with the light and stays (user, 2026-12-27: only a little of it).
const HUM_DB := -31.0
const SPRING_DB := 0.0
const GUSH_DB := -7.0
## So long after the first swelling the running water takes over from the outbreak, and so long that takes.
const GUSH_FROM := 2.2
const GUSH_FADE := 1.5
const WADES := 6
const DRIPS := 5
const VOICES := 4
## The green ball: recordings of a rubber ball and of feet in a puddle, with this hall around them; and slow water for its wake.
const BALL_HITS := 5
const BALL_SPLASHES := 4
const BALL_DB := -7.0
const WAKE_DB := -14.0

var feet_heard := true

var _air := AudioStreamPlayer.new()
var _once := AudioStreamPlayer.new()
var _hum := AudioStreamPlayer.new()
var _red := AudioStreamPlayer.new()
var _outbreak := AudioStreamPlayer.new()
var _gush := AudioStreamPlayer3D.new()
var _fade: Tween
var _feet: Array[AudioStreamPlayer] = []
var _drips: Array[AudioStreamPlayer3D] = []
var _ball: Array[AudioStreamPlayer3D] = []
var _wake: AudioStreamPlayer3D
var _wake_level := 0.0
var _ball_turn := 0
var _last_hit := 0
var _sounds := {}
var _turn := 0
var _last_wade := 0
var _chance := RandomNumberGenerator.new()


## Reads the sounds; may run on a thread.
func read() -> void:
	var names: Array[String] = ["air", "light_on", "red", "spring", "gush", "ball_wake", "hum"]
	for index in BALL_HITS:
		names.append("ball_hit_%d" % (index + 1))
	for index in BALL_SPLASHES:
		names.append("ball_splash_%d" % (index + 1))
	for index in WADES:
		names.append("wade_%d" % (index + 1))
	for index in DRIPS:
		names.append("drip_%d" % (index + 1))
	for sound in names:
		if ResourceLoader.exists(HOME + sound + ".res"):
			_sounds[sound] = load(HOME + sound + ".res")


func _ready() -> void:
	_chance.seed = 9
	for player: AudioStreamPlayer in [_air, _once, _hum, _red, _outbreak]:
		add_child(player)
	for index in VOICES:
		var foot := AudioStreamPlayer.new()
		add_child(foot)
		_feet.append(foot)
		var drip := AudioStreamPlayer3D.new()
		drip.unit_size = 4.0
		drip.max_db = 0.0
		drip.attenuation_filter_cutoff_hz = 20500.0
		add_child(drip)
		_drips.append(drip)
	_gush.unit_size = 5.0
	_gush.max_db = 0.0
	_gush.attenuation_filter_cutoff_hz = 20500.0
	_gush.position = Vector3(0.08, 0.4, -16.75)
	add_child(_gush)
	for index in VOICES:
		_ball.append(_near(3.5))
	_wake = _near(3.0)
	_play(_air, "air", AIR_DB)


func _near(size: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.unit_size = size
	player.max_db = 0.0
	player.attenuation_filter_cutoff_hz = 20500.0
	add_child(player)
	return player


## The ball hits the carpet, the altar, a foot; this fast.
func ball_hit(at: Vector3, speed: float) -> void:
	_last_hit = (_last_hit + _chance.randi_range(1, BALL_HITS - 1)) % BALL_HITS
	_sound_ball("ball_hit_%d" % (_last_hit + 1), at, clampf(speed / 5.0, 0.06, 1.0))


func ball_plunge(at: Vector3, speed: float) -> void:
	_sound_ball("ball_splash_%d" % _chance.randi_range(1, BALL_SPLASHES), at, clampf(speed / 4.0, 0.12, 1.0))


## The water it pushes along, at `speed` metres a second; 0 when it swims nowhere.
func ball_rolls(at: Vector3, speed: float, delta: float) -> void:
	_wake_level = lerpf(_wake_level, clampf((speed - 0.08) / 1.2, 0.0, 1.0), 1.0 - exp(-delta * 5.0))
	if _wake_level < 0.02:
		_wake.stop()
		return
	_wake.position = at
	_wake.volume_db = WAKE_DB + linear_to_db(_wake_level)
	if not _wake.playing and _sounds.has("ball_wake"):
		_wake.stream = _sounds["ball_wake"]
		_wake.play()


func _sound_ball(sound: String, at: Vector3, loud: float) -> void:
	if not _sounds.has(sound):
		return
	_ball_turn = (_ball_turn + 1) % VOICES
	var player := _ball[_ball_turn]
	player.position = at
	player.stream = _sounds[sound]
	player.pitch_scale = _chance.randf_range(0.94, 1.05)
	player.volume_db = BALL_DB + linear_to_db(loud)
	player.play()


func light_on() -> void:
	_play(_once, "light_on", LIGHT_DB)
	_play(_hum, "hum", HUM_DB)


## The water heaves, breaks open, and then runs on in its beats for as long as one stays.
func break_out() -> void:
	_play(_red, "red", RED_DB)
	_play(_outbreak, "spring", SPRING_DB)
	if not _sounds.has("gush"):
		return
	_gush.stream = _sounds["gush"]
	_gush.volume_db = -60.0
	_fade = create_tween()
	_fade.tween_interval(GUSH_FROM)
	_fade.tween_callback(_gush.play)
	_fade.tween_property(_gush, "volume_db", GUSH_DB, GUSH_FADE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func still() -> void:
	if _fade != null:
		_fade.kill()
	for player: AudioStreamPlayer in [_red, _outbreak, _hum]:
		player.stop()
	_gush.stop()
	_wake_level = 0.0
	for player in _ball + ([_wake] if _wake != null else []):
		player.stop()


## `strength` 1 is a full stride, `side` -1 the left foot.
func wade(strength: float) -> void:
	if not feet_heard:
		return
	_last_wade = (_last_wade + _chance.randi_range(1, WADES - 1)) % WADES
	_turn = (_turn + 1) % VOICES
	_feet[_turn].pitch_scale = _chance.randf_range(0.93, 1.04)
	_play(_feet[_turn], "wade_%d" % (_last_wade + 1), FEET_DB + linear_to_db(clampf(strength, 0.1, 1.2)))


func drip(at: Vector3) -> void:
	var player := _drips[_chance.randi_range(0, VOICES - 1)]
	player.position = at
	player.pitch_scale = _chance.randf_range(0.92, 1.08)
	if _sounds.has("drip_1"):
		player.stream = _sounds["drip_%d" % _chance.randi_range(1, DRIPS)]
		player.volume_db = DRIP_DB
		player.play()


func set_paused(paused: bool) -> void:
	for player: Node in get_children():
		player.set("stream_paused", paused)
	if _fade != null and _fade.is_valid():
		if paused:
			_fade.pause()
		else:
			_fade.play()


func _play(player: AudioStreamPlayer, sound: String, level: float) -> void:
	if not _sounds.has(sound):
		return
	player.stream = _sounds[sound]
	player.volume_db = level
	player.play()
