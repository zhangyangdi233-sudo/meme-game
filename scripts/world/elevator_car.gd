class_name ElevatorCar
extends Node3D
## The elevator behind the white door (the game's way between floors), built from its Blender model
## (`source_assets/blender_elevator_v1`) and dressed in the filmed car's surfaces: gold panels, a worn terracotta carpet,
## brushed steel, camera notices gone dirty, under one cool ceiling panel whose light the gold turns yellow. The node's origin is the middle of the doorway on the floor: x runs across the
## opening, z out of it toward the player, and the car lies at z < 0. The metal frame's face is the plane z = 0 and the
## doors stand right behind it, within a wall's thickness, so the doors fill whatever doorway the car is put in.
## Seen from outside, the car exists only through the doorway (`shaders/elevator_surface.gdshader`): walking round the
## door shows an open door and nothing behind it, and nothing there is solid either. Going in through the doorway puts
## the player inside; only then do the car's walls stand and show from every side.
## It has three floor buttons and a cover plate where a fourth would be. `start_ride` shuts the doors and travels; a ride
## that may reach the hidden floor first turns the look to that plate until the button has come up in its place
## (`ride`, read for the look pose). Whoever owns the car drives it with `advance` and holds it with `set_paused`.
## The ride needs no cut: behind the shut doors the car waits (`awaits_floor`) until its owner has built the next floor
## and moved it there with the player still inside (`move_to`), then it chimes and opens.

const MODEL_PATH := "res://assets/chapter1/Elevator_Whitebox_v1.glb"
const LIGHT_MAP_PATH := "res://assets/chapter1/Elevator_Whitebox_v1_light.png"
const STICKERS_PATH := "res://assets/chapter1/Elevator_Stickers_v1.png"
const GOLD_PATH := "res://assets/chapter1/Elevator_GoldPanel_v1.png"
const CARPET_PATH := "res://assets/chapter1/Elevator_Carpet_v1.png"
const STEEL_PATH := "res://assets/chapter1/Elevator_BrushedSteel_v1.png"
const GRIME_PATH := "res://assets/chapter1/Elevator_Grime_v1.png"
const SURFACE_SHADER := preload("res://shaders/elevator_surface.gdshader")
## Every part of the car lies on this render layer beside the usual one, for a camera that must see the car and nothing
## round it. It does so from the start: changing the layers of what is already drawn crashed Godot 4.6
## (godotengine/godot#121989).
const OWN_LAYER := 1 << 23
const DING_PATH := "res://assets/audio/sfx/elevator_ding.wav"
const DOORS_PATH := "res://assets/audio/sfx/elevator_doors.wav"
const RIDE_PATH := "res://assets/audio/sfx/elevator_ride_loop.wav"
const BUTTON_PATH := "res://assets/audio/sfx/elevator_button.wav"

## What each part is made of, by the model's material names: values for the surface shader. Colours are linear and the
## same as those the light was baked with.
const SURFACES := {
	"WB_Wall": {
		"tint": Vector3(0.58, 0.455, 0.175), "surface_map": GOLD_PATH, "surface_tiles": 1.0, "gaps": true,
		"grime": Vector3(0.22, 0.10, 0.22), "mirror": 0.03, "mirror_edge": 0.42, "mirror_blur": 0.30,
	},
	"WB_Floor": {
		"tint": Vector3(0.30, 0.145, 0.055), "surface_map": CARPET_PATH, "surface_tiles": 1.3, "grime": Vector3(0.45, 0.0, 0.35),
	},
	"WB_Ceiling": {"tint": Vector3(0.70, 0.66, 0.55), "grime": Vector3(0.12, 0.0, 0.14)},
	"WB_Metal": {
		"tint": Vector3(0.36, 0.41, 0.48), "brushed": 0.30, "grime": Vector3(0.18, 0.12, 0.25),
		"mirror": 0.45, "mirror_edge": 0.35, "mirror_blur": 0.16,
	},
	"WB_Panel": {
		"tint": Vector3(0.34, 0.33, 0.315), "brushed": 0.22, "grime": Vector3(0.15, 0.10, 0.20),
		"mirror": 0.31, "mirror_edge": 0.35, "mirror_blur": 0.28,
	},
	"WB_Print": {
		"tint": Vector3(0.34, 0.33, 0.315), "brushed": 0.22, "grime": Vector3(0.15, 0.10, 0.20),
		"mirror": 0.31, "mirror_edge": 0.35, "mirror_blur": 0.28, "has_sticker": true, "printed": true, "sticker_map": STICKERS_PATH,
	},
	"WB_Yellow": {"tint": Vector3(0.75, 0.50, 0.03), "grime": Vector3(0.30, 0.0, 0.30)},
	"WB_Mirror": {
		"tint": Vector3(0.16, 0.155, 0.15), "brushed": 0.10, "grime": Vector3(0.20, 0.15, 0.25),
		"mirror": 0.65, "mirror_edge": 0.30, "mirror_blur": 0.03,
	},
	"WB_Etch": {"tint": Vector3(0.45, 0.43, 0.40)},
	"WB_Kick": {"tint": Vector3(0.17, 0.135, 0.105), "brushed": 0.15, "grime": Vector3(0.40, 0.20, 0.40), "mirror_edge": 0.25},
	"WB_Dark": {"tint": Vector3(0.022, 0.021, 0.020), "mirror": 0.02, "mirror_edge": 0.30, "mirror_blur": 0.06},
	"WB_Sign": {"tint": Vector3(0.66, 0.63, 0.54), "grime": Vector3(0.20, 0.0, 0.20)},
	"WB_Stone": {"tint": Vector3(0.42, 0.41, 0.38), "grime": Vector3(0.15, 0.0, 0.15), "mirror_edge": 0.25},
	"WB_Digit": {"tint": Vector3(0.40, 0.40, 0.36)},
	"WB_Sticker": {"tint": Vector3.ONE, "has_sticker": true, "sticker_map": STICKERS_PATH, "mirror_edge": 0.22, "mirror_blur": 0.25},
	"WB_Light": {"tint": Vector3.ZERO, "lamp": true},
}
## The white door's opening, which the car is seen through; in a building the frame may reach over the doorway's edge.
const DOORWAY := Vector2(0.56, 2.25)
const BUILDING_DOORWAY := Vector2(0.62, 2.3)
## Each sliding panel's way: the leading one clears the opening, the trailing one goes half of it.
const DOOR_TRAVEL := {
	"CarDoor_Leading": 0.98, "LandingDoor_Leading": 0.98, "CarDoor_Trailing": 0.49, "LandingDoor_Trailing": 0.49,
}
const HIDDEN_FLOOR := 4
const FLOORS := [1, 2, 3, HIDDEN_FLOOR]
const LIT_DIGIT := Color(0.82, 0.95, 0.2)
## The panel's arrow down stands lit, as it does in the filmed car.
const LIT_ARROW := Color(1.0, 0.16, 0.05)
const SIGN_ENERGY := 1.1
## The lit ceiling panel: cool white, as a camera set for its light's yellow reflection sees it.
const LAMP_COLOR := Color(0.90, 1.0, 0.98)
const LIGHT_ENERGY := 1.0
## What the car's colours have to be under the basement's grading to look as they do under the opening's: a turn of the
## colours, what each step of their strength (0 to GRADE_REACH, evenly) becomes, and a turn back. Measured by
## `tools/measure_elevator_grade.gd` and fitted by `tools/fit_elevator_grade.py`. The turns are written as columns.
const GRADE_KNOTS := 17
const GRADE_REACH := 1.2
const GRADED: Array[float] = [
	0.004, 0.143, 0.287, 0.462, 0.67, 0.92, 1.224, 1.597, 2.066,
	2.675, 3.477, 4.57, 6.0, 6.0, 6.0, 6.0, 6.0,
]
const GRADE_IN := Basis(Vector3(0.8192, 0.1377, 0.1565), Vector3(0.0357, 0.6844, 0.0153), Vector3(0.1451, 0.1778, 0.8282))
const GRADE_OUT := Basis(Vector3(1.3229, -0.2074, -0.2133), Vector3(-0.1335, 1.5078, -0.1864), Vector3(-0.1894, -0.3004, 1.3997))
## How deep the player stands once they are clear of the doors.
const BOARDED_DEPTH := 0.65
## The fourth button's place on the panel, and where the look goes to see it.
const SLOT := Vector3(0.6255, 1.4959, -0.2806)
const SLOT_VIEW := Vector3(0.522, 1.559, -0.807)
const SLOT_FOV := 32.0
## The panel's rows are this far apart: the fourth button is the third one's twin, a row up.
const BUTTON_ROW := 0.04246
const BUTTON_DEPTH := 0.0048

## What stops the player, a little outside what they see so that their body fits a real car: [min, max] corners.
const WALLS := [
	[Vector3(-0.84, 0.0, -1.82), Vector3(-0.64, 2.6, 0.0)],
	[Vector3(0.88, 0.0, -1.82), Vector3(1.08, 2.6, -0.11)],
	[Vector3(0.62, 0.0, -0.11), Vector3(1.08, 2.6, 0.0)],
	[Vector3(-0.84, 0.0, -1.82), Vector3(1.08, 2.6, -1.62)],
]
const SHUT_DOORS := [Vector3(-0.64, 0.0, -0.05), Vector3(0.64, 2.6, 0.04)]
## In a building the car brings its own floor, level with the floor outside, and lights the floor before its doors.
const OWN_FLOOR := [Vector3(-0.84, -0.2, -1.82), Vector3(1.08, 0.0, 0.0)]
## Over the doors the lit ceiling shows through a joint in the header to whoever looks up from before them, as a line of
## bright dots. A dark strip in the header stops it.
const JOINT := [Vector3(-0.494, 2.1636, -0.245), Vector3(0.49, 2.1720, -0.178)]
const SPILL_FROM := Vector3(0.0, 2.1, -0.5)
const SPILL_TO := Vector3(0.0, 0.1, 0.65)
const SPILL_ENERGY := 2.9
const SPILL_FALLOFF := 0.35
const SPILL_COLOR := Color(1.0, 0.87, 0.58)

## The ride, in seconds.
const DOORS_WAIT := 0.3
const DOORS_SECONDS := 2.2
const TRAVEL_SECONDS := 3.6
## How long the car has travelled before the floor outside may change, and how long it still travels after that, so
## that the new floor's first frames are drawn behind shut doors.
const FLOOR_MAY_CHANGE := 0.5
const FLOOR_SETTLES := 1.2
## Between the chime and the doors.
const ARRIVAL_BEAT := 0.5
const HUM_DB := -10.0
const HUM_FADE_SECONDS := 0.7
const FLOOR_LIT_AT := 0.6
## The hidden floor's button: when the look starts to turn, how long it turns, rests on the empty plate, waits for the
## button to come up, rests on it lit, and turns back.
const REVEAL_START := 0.5
const REVEAL_TURN := 0.9
const REVEAL_EMPTY := 1.3
const REVEAL_RISE := 0.9
const REVEAL_LIT := 1.4
const REVEAL_RETURN := 0.8
const REVEAL_LIGHT := 0.35

var doors_open := 0.0

var _model: Node3D
var _door_nodes: Dictionary = {}
var _materials: Array[ShaderMaterial] = []
var _digits: Dictionary = {}
var _light_panels: Array[ShaderMaterial] = []
var _fourth_button: MeshInstance3D
var _fourth_digit: Node3D
var _cover_plate: Node3D
var _walls: StaticBody3D
var _shut: StaticBody3D
var _through_doorway_only := true
var _player_inside := false
var _eye_inside := false
var _watched := false
var _camera_gone := false
var _stays_shut := false
var _player := Vector3.ZERO
var _player_known := false
var _ride_time := -1.0
var _ride_floor := 1
var _ride_reveals := false
var _opens_on_floor := false
var _on_floor := false
var _spill: SpotLight3D
var _paused := false
var _ding: AudioStreamPlayer3D
var _door_sound: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _click: AudioStreamPlayer3D
var _cues: Array[String] = []


## Builds the car with its doors shut. `through_doorway_only` is the game's way of showing it; without it the whole
## model shows from anywhere, with the landing's wall too (the white box viewer).
func build(through_doorway_only: bool = true) -> bool:
	_through_doorway_only = through_doorway_only
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		push_error("The elevator model did not load: %s" % MODEL_PATH)
		return false
	_model = scene.instantiate() as Node3D
	_model.name = "Elevator"
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers |= OWN_LAYER
	add_child(_model)
	if through_doorway_only:
		var landing_wall := _model.find_child("LandingWall", true, false)
		if landing_wall != null:
			landing_wall.get_parent().remove_child(landing_wall)
			landing_wall.free()
	_dress()
	_bind_fourth_button()
	for node_name: String in DOOR_TRAVEL:
		_door_nodes[node_name] = _model.find_child(node_name, true, false) as Node3D
	_walls = _body("ElevatorWalls", WALLS)
	_shut = _body("ElevatorShutDoors", [SHUT_DOORS])
	_ding = _sound("ElevatorDing", DING_PATH, Vector3(0.0, 2.15, -0.2), 14.0, -4.0)
	_door_sound = _sound("ElevatorDoorSound", DOORS_PATH, Vector3(0.0, 1.0, -0.1), 4.0, -8.0)
	_hum = _sound("ElevatorHum", RIDE_PATH, Vector3(0.1, 2.3, -1.0), 3.0, HUM_DB)
	_click = _sound("ElevatorButtonSound", BUTTON_PATH, SLOT, 3.0, -4.0)
	var loop := _hum.stream as AudioStreamWAV
	if loop != null:
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	set_doors_open(0.0)
	_lift_fourth_button(0.0)
	_place_in_world()
	return true


## Slides both pairs of doors: 0 is shut, 1 open. Shut doors are solid.
func set_doors_open(ratio: float) -> void:
	doors_open = clampf(ratio, 0.0, 1.0)
	for node_name: String in _door_nodes:
		var panel: Node3D = _door_nodes[node_name]
		if panel != null:
			panel.position.x = float(DOOR_TRAVEL[node_name]) * doors_open
	if _spill != null:
		_spill.light_energy = SPILL_ENERGY * doors_open
	_sync_solids()


## Lights one floor's number on the panel and over the doors; 0 puts them all out.
func light_floor(floor_number: int) -> void:
	for number: int in _digits:
		for material: ShaderMaterial in _digits[number]:
			_light_sign(material, LIT_DIGIT, number == floor_number)
			material.set_shader_parameter("is_number", true)


## The whole car's light, 1 as built. The numbers keep their own.
func set_light_level(level: float) -> void:
	for material in _materials:
		material.set_shader_parameter("light_level", level)
	for material in _light_panels:
		material.set_shader_parameter("glow_energy", LIGHT_ENERGY * level)


## The car is seen from where its security camera hangs: from everywhere, whoever is in it, and without the camera's housing.
func watch_from_inside(watched: bool) -> void:
	if watched == _watched:
		return
	_watched = watched
	for material in _all_materials():
		material.set_shader_parameter("unclipped", watched or _eye_inside or not _through_doorway_only)
		material.set_shader_parameter("without_camera", watched or _camera_gone)
	if not watched:
		shade(Vector4.ZERO)


## Somebody has taken its security camera off the wall: there is none in its corner from now on.
func lose_camera() -> void:
	_camera_gone = true
	for material in _all_materials():
		material.set_shader_parameter("without_camera", true)


## Somebody stands in the car's light: x, z, how far their shadow reaches, how dark it is.
func shade(stander: Vector4) -> void:
	for material in _materials:
		material.set_shader_parameter("stander", stander)


func ding() -> void:
	_play(_ding)


func sound_doors() -> void:
	_play(_door_sound)


## It runs somewhere, with the player in it: its hum, without the rest of a ride (`start_ride`).
func sound_running() -> void:
	_hum.volume_db = HUM_DB
	_play(_hum)


## How loud that is, 1 as it runs; at 0 it stands.
func hum(level: float) -> void:
	_hum.volume_db = HUM_DB + linear_to_db(maxf(level, 0.0001))
	if level <= 0.0 and _hum.playing:
		_hum.stop()


## Follows the player: crossing the doorway from the front puts them inside, coming back out of it outside.
func track_player(world_position: Vector3) -> void:
	var now := _to_car(world_position)
	if now.z > 0.0:
		_player_inside = false
	elif _player_known and _player.z > 0.0:
		var crossing := _player.lerp(now, _player.z / (_player.z - now.z))
		_player_inside = absf(crossing.x) <= DOORWAY.x and visible
	_player = now
	_player_known = true
	_sync_solids()


func holds_player() -> bool:
	return _player_inside


## The player is inside and clear of the doors.
func boarded() -> bool:
	return _player_inside and _player.z <= -BOARDED_DEPTH


## Puts the car, with whoever is in it, at `place` under `parent`: the floor it has travelled to. A ride that plays goes on.
func move_to(parent: Node3D, place: Transform3D) -> void:
	var hum_at := _hum.get_playback_position() if _hum.playing else -1.0
	if get_parent() != null:
		get_parent().remove_child(self)
	transform = place
	parent.add_child(self)
	_place_in_world()
	_sync_solids()
	if hum_at >= 0.0:
		_hum.play(hum_at)
	_on_floor = true


## Stands the car in a building, not in the opening's nothing: on a floor of its own, its light falling out of the open
## doors, and looking as it did before under the building's own grading.
func stand_in_building() -> void:
	lay_floor()
	_spill = SpotLight3D.new()
	_spill.name = "ElevatorSpill"
	_spill.light_color = SPILL_COLOR
	_spill.spot_range = 4.5
	_spill.spot_angle = 48.0
	_spill.spot_attenuation = SPILL_FALLOFF
	_spill.shadow_enabled = true
	_spill.transform = Transform3D(Basis.looking_at(SPILL_TO - SPILL_FROM), SPILL_FROM)
	add_child(_spill)
	set_doors_open(doors_open)
	for material in _all_materials():
		material.set_shader_parameter("doorway", BUILDING_DOORWAY)
		material.set_shader_parameter("graded", true)
		material.set_shader_parameter("grade", PackedFloat32Array(GRADED))
		material.set_shader_parameter("grade_reach", GRADE_REACH)
		material.set_shader_parameter("grade_in", GRADE_IN)
		material.set_shader_parameter("grade_out", GRADE_OUT)


## Shuts the joint over the doors (JOINT), where people look back at the car from near by.
func close_joint() -> void:
	var low: Vector3 = JOINT[0]
	var high: Vector3 = JOINT[1]
	var box := BoxMesh.new()
	box.size = high - low
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color.BLACK
	dark.disable_fog = true
	var strip := MeshInstance3D.new()
	strip.name = "ElevatorJoint"
	strip.layers |= OWN_LAYER
	strip.mesh = box
	strip.material_override = dark
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.position = (low + high) * 0.5
	add_child(strip)


## What the car's surfaces have for one of the building's grading: `grade`, `grade_reach`, `grade_in` or `grade_out`. For somebody who stands in it.
func graded(key: String) -> Variant:
	return _materials[0].get_shader_parameter(key)


## Undoes `stand_in_building`'s light and grading: the car stands by itself again, as in the opening, in a level whose
## picture is made the opening's way. Its floor stays.
func leave_building() -> void:
	if _spill != null:
		remove_child(_spill)
		_spill.queue_free()
		_spill = null
	for material in _all_materials():
		material.set_shader_parameter("doorway", DOORWAY)
		material.set_shader_parameter("graded", false)


## The car is done with: its shut doors keep everybody out from now on, whether or not anybody still says where the player is
## (`track_player`).
func stay_shut() -> void:
	_stays_shut = true
	_sync_solids()


## The place is in the car, or in its doorway.
func contains(world_position: Vector3) -> bool:
	var at := _to_car(world_position)
	return at.z <= 0.2 and at.z >= WALLS[0][0].z and absf(at.x) <= 1.0 and at.y >= -0.4 and at.y <= WALLS[0][1].y


## Shuts the doors and travels to `floor_number` (0: no number lights for it). `reveals_hidden_floor` first shows the fourth button coming up in its
## empty place, and travels there. With `opens_on_floor` the car waits for its floor (`awaits_floor`) and opens there.
func start_ride(floor_number: int, reveals_hidden_floor: bool = false, opens_on_floor: bool = false) -> void:
	_ride_time = 0.0
	_opens_on_floor = opens_on_floor
	_on_floor = false
	_hum.volume_db = HUM_DB
	_ride_reveals = reveals_hidden_floor
	_ride_floor = HIDDEN_FLOOR if reveals_hidden_floor else floor_number
	_cues.clear()
	light_floor(0)
	_sync_solids()


## Plays only the fourth button's part of a ride, with the doors as they are (the viewer's preview).
func preview_hidden_floor() -> void:
	_lift_fourth_button(0.0)
	start_ride(HIDDEN_FLOOR, true)


func ride_playing() -> bool:
	return _ride_time >= 0.0


## How long the ride that plays takes, without the wait for its floor.
func ride_seconds() -> float:
	return _arrival() + (ARRIVAL_BEAT + DOORS_SECONDS if _opens_on_floor else 0.0)


## The doors are shut and the car travels: what stands outside may change now.
func awaits_floor() -> bool:
	return ride_playing() and _opens_on_floor and not _on_floor and _ride_time >= _travel_start() + FLOOR_MAY_CHANGE


## A ride is between its floors: the doors have not begun to open on the new one.
func sealed() -> bool:
	return ride_playing() and _opens_on_floor and _ride_time >= _travel_start() and doors_open <= 0.0


## Where the ride stands, or empty when none plays: its `progress` (0 to 1), and while the look is held on the fourth
## button's place its `weight` (0 the player's own look, 1 the look at it), `target`, `view_position` and `fov`.
func ride() -> Dictionary:
	if not ride_playing():
		return {}
	return {
		"progress": clampf(_ride_time / ride_seconds(), 0.0, 1.0),
		"weight": _reveal_weight(),
		"target": _to_world(SLOT),
		"view_position": _to_world(SLOT_VIEW),
		"fov": SLOT_FOV,
	}


## Moves the ride on; it ends once it has arrived, with the doors shut, or open on its floor. Answers whether it still
## plays.
func advance(delta: float, moves_doors: bool = true) -> bool:
	if _ride_time < 0.0 or _paused:
		return ride_playing()
	_ride_time += maxf(delta, 0.0)
	if _opens_on_floor and not _on_floor:
		_ride_time = minf(_ride_time, _arrival() - FLOOR_SETTLES)
	if moves_doors and _ride_time < _arrival():
		if _ride_time >= DOORS_WAIT and _cue("doors"):
			sound_doors()
		set_doors_open(minf(doors_open, 1.0 - smoothstep(DOORS_WAIT, DOORS_WAIT + DOORS_SECONDS, _ride_time)))
	if _ride_reveals:
		_advance_reveal()
	elif _ride_time >= FLOOR_LIT_AT and _cue("floor"):
		light_floor(_ride_floor)
	if _ride_time >= _travel_start() and moves_doors and _cue("hum"):
		_play(_hum)
	if _opens_on_floor:
		_hum.volume_db = HUM_DB - 40.0 * smoothstep(_arrival() - HUM_FADE_SECONDS, _arrival(), _ride_time)
		if _ride_time >= _arrival():
			_advance_arrival()
	if _ride_time >= ride_seconds():
		_ride_time = -1.0
		_hum.stop()
		_sync_solids()
	return ride_playing()


func set_paused(paused: bool) -> void:
	_paused = paused
	for player: AudioStreamPlayer3D in [_ding, _door_sound, _hum, _click]:
		if player != null:
			player.stream_paused = paused


func _process(_delta: float) -> void:
	_place_in_world()
	if not _through_doorway_only or not is_visible_in_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		track_eye(camera.global_position)


## Follows the eye, which trails the player: once both are in, the car shows from every side, until the eye is out again.
func track_eye(world_position: Vector3) -> void:
	var inside := _eye_inside
	if _to_car(world_position).z > 0.0:
		inside = false
	elif _player_inside:
		inside = true
	if inside == _eye_inside:
		return
	_eye_inside = inside
	for material in _all_materials():
		material.set_shader_parameter("unclipped", inside or _watched)


func _advance_arrival() -> void:
	if _cue("arrival"):
		_hum.stop()
		ding()
	var doors_at := _arrival() + ARRIVAL_BEAT
	if _ride_time >= doors_at and _cue("arrival_doors"):
		sound_doors()
	set_doors_open(smoothstep(doors_at, doors_at + DOORS_SECONDS, _ride_time))


func _arrival() -> float:
	return _travel_start() + TRAVEL_SECONDS


func _travel_start() -> float:
	var doors_shut := DOORS_WAIT + DOORS_SECONDS
	if not _ride_reveals:
		return doors_shut
	return maxf(doors_shut, REVEAL_START + REVEAL_TURN + REVEAL_EMPTY + REVEAL_RISE + REVEAL_LIT + REVEAL_RETURN)


func _reveal_weight() -> float:
	if not _ride_reveals:
		return 0.0
	var time := _ride_time - REVEAL_START
	var back := REVEAL_TURN + REVEAL_EMPTY + REVEAL_RISE + REVEAL_LIT
	return smoothstep(0.0, REVEAL_TURN, time) * (1.0 - smoothstep(back, back + REVEAL_RETURN, time))


func _advance_reveal() -> void:
	set_light_level(lerpf(1.0, REVEAL_LIGHT, _reveal_weight()))
	var rise_at := REVEAL_START + REVEAL_TURN + REVEAL_EMPTY
	if _ride_time < rise_at:
		return
	if _cue("button"):
		_play(_click)
	_lift_fourth_button(smoothstep(rise_at, rise_at + REVEAL_RISE * 0.6, _ride_time))
	if _ride_time >= rise_at + REVEAL_RISE * 0.7 and _cue("floor"):
		light_floor(HIDDEN_FLOOR)
		ding()


## The cover plate sinks away and the button comes up where it was: 0 is the empty place, 1 the button.
func _lift_fourth_button(ratio: float) -> void:
	if _fourth_button == null or _cover_plate == null:
		return
	_fourth_button.visible = ratio > 0.0
	_fourth_button.position = Vector3(0.0, BUTTON_ROW, BUTTON_DEPTH * (1.0 - ratio))
	_cover_plate.visible = ratio < 0.5
	for node: Node3D in [_fourth_digit, _model.find_child("Ind_4", true, false)]:
		if node != null:
			node.visible = ratio >= 1.0


func _bind_fourth_button() -> void:
	_cover_plate = _model.find_child("COP_Blank_4", true, false) as Node3D
	_fourth_digit = _model.find_child("Btn_4", true, false) as Node3D
	var third := _model.find_child("COP_Button_3", true, false) as MeshInstance3D
	if third == null or _cover_plate == null or _fourth_digit == null:
		push_error("The elevator model has no place for a fourth button")
		return
	_fourth_button = third.duplicate() as MeshInstance3D
	_fourth_button.name = "COP_Button_4"
	third.get_parent().add_child(_fourth_button)


## Gives every part of the model the car's shader with its surface; the numbers and the light get one of their own each.
func _dress() -> void:
	var light_map := load(LIGHT_MAP_PATH) as Texture2D
	var shared: Dictionary = {}
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var source := part.mesh.surface_get_material(0)
		var kind := source.resource_name if source != null else "WB_Wall"
		var numbered := part.name.begins_with("Btn_") or part.name.begins_with("Ind_")
		var own := kind == "WB_Digit" and (numbered or part.name == "Arrow_Down")
		var material: ShaderMaterial = null if own else shared.get(kind)
		if material == null:
			material = ShaderMaterial.new()
			material.shader = SURFACE_SHADER
			_lay_surface(material, SURFACES.get(kind, {}))
			material.set_shader_parameter("light_map", light_map)
			material.set_shader_parameter("doorway", DOORWAY)
			material.set_shader_parameter("unclipped", not _through_doorway_only)
			material.set_shader_parameter("wall_or_ceiling", kind in ["WB_Wall", "WB_Ceiling", "WB_Light"])
			if kind == "WB_Light":
				material.set_shader_parameter("glow", LAMP_COLOR)
				material.set_shader_parameter("glow_energy", LIGHT_ENERGY)
				_light_panels.append(material)
			else:
				_materials.append(material)
			if part.name == "Arrow_Down":
				_light_sign(material, LIT_ARROW, true)
			if numbered:
				var number := int(String(part.name).get_slice("_", 1))
				if not _digits.has(number):
					_digits[number] = []
				(_digits[number] as Array).append(material)
			elif not own:
				shared[kind] = material
		part.material_override = material


## A sign lit from behind shows its own colour; unlit it is a pale print.
func _light_sign(material: ShaderMaterial, color: Color, lit: bool) -> void:
	var print_tint: Vector3 = SURFACES["WB_Digit"]["tint"]
	material.set_shader_parameter("tint", print_tint * (0.05 if lit else 1.0))
	material.set_shader_parameter("glow", color)
	material.set_shader_parameter("glow_energy", SIGN_ENERGY if lit else 0.0)


## Puts one entry of SURFACES on a material: pictures are named by their path, and dirt and grain bring their own.
func _lay_surface(material: ShaderMaterial, surface: Dictionary) -> void:
	for key: String in surface:
		var value: Variant = surface[key]
		material.set_shader_parameter(key, load(value) as Texture2D if value is String else value)
	material.set_shader_parameter("has_surface", surface.has("surface_map"))
	if surface.has("grime"):
		material.set_shader_parameter("grime_map", load(GRIME_PATH) as Texture2D)
	if surface.has("brushed"):
		material.set_shader_parameter("brushed_map", load(STEEL_PATH) as Texture2D)


func _all_materials() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = []
	all.append_array(_materials)
	all.append_array(_light_panels)
	return all


## Tells the shader where the doorway is, when the car has been put somewhere else.
func _place_in_world() -> void:
	if not is_inside_tree():
		return
	var to_door := global_transform.affine_inverse()
	if not _materials.is_empty() and _materials[0].get_shader_parameter("to_door") == Projection(to_door):
		return
	for material in _all_materials():
		material.set_shader_parameter("to_door", Projection(to_door))


## A floor of its own, for a player who stands in it on their own feet.
func lay_floor() -> void:
	if not has_node("ElevatorFloor"):
		_body("ElevatorFloor", [OWN_FLOOR]).collision_layer = 1


## The car is solid for a player in it or in front of its doorway. Beside and behind the door there is nothing.
func _sync_solids() -> void:
	if _walls == null or _shut == null:
		return
	var near := visible and (not _through_doorway_only or _player_inside or (_player_known and _player.z > 0.0 and absf(_player.x) < DOORWAY.x))
	_walls.collision_layer = 1 if near else 0
	var shut := doors_open < 0.95 or (ride_playing() and _through_doorway_only)
	_shut.collision_layer = 1 if (near or _stays_shut) and shut else 0


func _body(node_name: String, boxes: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_mask = 0
	for corners: Array in boxes:
		var low: Vector3 = corners[0]
		var high: Vector3 = corners[1]
		var shape := BoxShape3D.new()
		shape.size = high - low
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = (low + high) * 0.5
		body.add_child(collision)
	add_child(body)
	return body


func _sound(node_name: String, path: String, at: Vector3, unit_size: float, volume_db: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = node_name
	player.stream = load(path) as AudioStream
	player.unit_size = unit_size
	player.volume_db = volume_db
	player.position = at
	add_child(player)
	return player


func _play(player: AudioStreamPlayer3D) -> void:
	if player != null and player.stream != null and player.is_inside_tree():
		player.play()


## True the first time a ride asks for this cue.
func _cue(cue_name: String) -> bool:
	if cue_name in _cues:
		return false
	_cues.append(cue_name)
	return true


func _to_car(world_position: Vector3) -> Vector3:
	return (global_transform if is_inside_tree() else transform).affine_inverse() * world_position


func _to_world(car_position: Vector3) -> Vector3:
	return (global_transform if is_inside_tree() else transform) * car_position
