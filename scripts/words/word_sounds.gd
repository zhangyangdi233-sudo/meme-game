extends Node
## The ear of the word play: hand, paper, book and what comes true, from one small file. A sound with several takes
## ("land0", "land1"...) never comes twice the same.

const KIT := "res://assets/words/sounds.res"
const BUS := &"SFX"
const LOUD := {"stretch": -9.0, "reach": -13.0, "land": -15.0, "pick": -12.0, "drop": -12.0, "place": -7.0, "burn": -11.0, "stored": -10.0,
		"open": -11.0, "close": -12.0, "paper": -9.0, "true": -3.0, "tear": -5.0, "grip": -7.0, "slip": -8.0, "press": -11.0, "rip": -5.0,
		"rip_bit": -8.0, "pry": -7.0, "snap": -4.0, "fish": -9.0, "tug": -8.0, "burst": -3.0}
const VOICES := 8

static var _kit: Resource

var _players: Array[AudioStreamPlayer] = []
var _playing := {}
var _next := 0
var _random := RandomNumberGenerator.new()


static func stream(name_of_it: String) -> AudioStream:
	if _kit == null and ResourceLoader.exists(KIT):
		_kit = load(KIT)
	return (_kit.get(&"sounds") as Dictionary).get(name_of_it) if _kit != null else null


func _init() -> void:
	name = "WordSounds"


func _ready() -> void:
	for index in VOICES:
		var player := AudioStreamPlayer.new()
		if AudioServer.get_bus_index(BUS) >= 0:
			player.bus = BUS
		add_child(player)
		_players.append(player)


func play(what: String, louder := 0.0, pitch := 1.0) -> void:
	var sound := stream(what)
	if sound == null:
		sound = stream("%s%d" % [what, _random.randi_range(0, 2)])
	if sound == null or _players.is_empty():
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = sound
	player.volume_db = float(LOUD.get(what, -8.0)) + louder
	player.pitch_scale = pitch * _random.randf_range(0.95, 1.05)
	player.play()
	_playing[what] = player


func is_playing(what: String) -> bool:
	var player: AudioStreamPlayer = _playing.get(what)
	return player != null and player.playing and player.stream in [stream(what), stream(what + "0"), stream(what + "1"), stream(what + "2")]

