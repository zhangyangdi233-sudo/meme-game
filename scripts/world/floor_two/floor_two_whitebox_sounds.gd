class_name FloorTwoWhiteboxSounds
extends Node
## Plain sounds for floor two's white box, so that it can be walked by ear too: what the rules tell (`sounded`), the
## exit's own bell and doors, steps on carpet, still air. The real ones take this node's place and listen to the same
## signals; nothing else knows of it.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Car = preload("res://scripts/world/elevator_car.gd")
const Steps = preload("res://scripts/world/carpet_footsteps.gd")
const SOUNDS := "res://assets/floor_two/whitebox_sounds/"
const PLAYED := ["chime", "stick", "lock", "clack", "slam", "buzz", "stretch", "grow", "haul"]
## What has no sound of its own here.
const SOUNDS_LIKE := {&"lobby_opens": &"clack", &"lobby_shuts": &"slam"}

const LOUDNESS_DB := -9.0
const AIR_DB := -28.0
## What is heard less the further off it is, and at how many metres it is half as loud: the ringing phone, the lobby's door
## as it falls shut, and the exit as it turns.
const HALF_AT := {&"buzz": 4.5, &"lobby_shuts": 6.0, &"haul": 3.0, &"lock": 3.0}
## The exit's bell carries across the whole floor, only fainter: loudness at once, and less by each metre.
const BELL_DB := -3.0
const BELL_FADES := 0.07

## Off, somebody else brings the steps and the air (`FloorTwoSounds`). To be set before `listen`, like the next one.
var brings_body := true
## Where it is heard.
var bus: StringName = &"Master"

var _floor: Floor
var _players := {}
var _bell := AudioStreamPlayer3D.new()
var _steps := Steps.new()


func listen(floor_two: Floor) -> void:
	name = "FloorTwoWhiteboxSounds"
	_floor = floor_two
	for sound: String in PLAYED:
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS + sound + ".res") as AudioStream
		player.volume_db = LOUDNESS_DB
		player.bus = bus
		add_child(player)
		_players[StringName(sound)] = player
	_bell.stream = load(Car.DING_PATH) as AudioStream
	_bell.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_bell.bus = bus
	add_child(_bell)
	_floor.rules.sounded.connect(_on_sounded)
	if not brings_body:
		return
	var air := AudioStreamPlayer.new()
	air.stream = load(SOUNDS + "air.res") as AudioStream
	air.volume_db = AIR_DB
	air.autoplay = true
	add_child(air)
	_steps.walk_speed = Rules.WALK_SPEED
	_steps.sprint_speed = Rules.WALK_SPEED * Rules.RUN
	add_child(_steps)


func _process(delta: float) -> void:
	if _floor != null and brings_body:
		_steps.advance(_floor.camera.global_position, true, true, delta)


func _on_sounded(what: StringName, how: float) -> void:
	match what:
		&"ding":
			_bell.global_position = _floor.outside.exit_car.global_position + Vector3.UP * 1.9
			_bell.volume_db = BELL_DB + linear_to_db(1.0 / (1.0 + how * BELL_FADES))
			_bell.play()
		&"doors":
			_floor.outside.exit_car.sound_doors()
		_:
			var player: AudioStreamPlayer = _players.get(SOUNDS_LIKE.get(what, what))
			if player == null:
				return
			player.volume_db = LOUDNESS_DB + (linear_to_db(1.0 / (1.0 + how / HALF_AT[what])) if HALF_AT.has(what) else 0.0)
			player.play()
