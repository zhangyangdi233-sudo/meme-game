class_name DreamPassage
extends Node3D
## The way out of the last round: the open white door with the elevator in it, on black water. Walking up to it, the
## player loses the reins twice, each time they first cross a line. At LINE_ONE door and elevator draw back for good and
## a room with a lawn on its tiles gathers out of broken pieces of every size round them. A long, low, tiled passage
## leads on from an opening in its last wall. At LINE_TWO, a step into the great hall, the ceiling's lights come on row
## after row over the wood that stands there, and the whole of it, trees, lawn and the elevator's door in their midst,
## rushes up to the player and stops; the trees swing on, the door opens and red water bursts out of it. From then on they
## may walk anywhere: the hall repeats every PERIOD metres, in fog too thick to see it, so it has no end and every way
## leads to the elevator, which is a door standing by itself with the car behind it only for who looks in.
##
## The owner moves the player and calls `track_player` and `advance`; `staging()` says what the passage wants of the view
## and the player meanwhile, and `entered` is emitted once they step into the elevator.

signal entered
## Something to hear: its name and where it is.
signal cue(sound: String, at: Vector3)

const ElevatorCarScript = preload("res://scripts/world/elevator_car.gd")
const BallScript = preload("res://scripts/world/dream_ball.gd")
const DOOR_MODEL := "res://assets/chapter1/Opening_WhiteDoor_v2.glb"
const BASEMENT_MODEL := "res://assets/chapter1/Basement_Loop_v3b.glb"
const PINES := "res://assets/dream/Dream_Pines.glb"
const BUST := "res://assets/dream/Dream_Bust.glb"
const SURFACES := "res://assets/dream/Dream_%s_%s.png"
const GROUND := preload("res://assets/dream/Dream_Ground.png")
const SURFACE_SHADER := preload("res://shaders/dream_surface.gdshader")
const GROUND_SHADER := preload("res://shaders/dream_ground.gdshader")
const GRASS_SHADER := preload("res://shaders/dream_grass.gdshader")
const PINE_SHADER := preload("res://shaders/dream_pine.gdshader")
const BARK_SHADER := preload("res://shaders/dream_bark.gdshader")
const BIRDS_SHADER := preload("res://shaders/dream_birds.gdshader")
const CEILING_SHADER := preload("res://shaders/dream_ceiling.gdshader")
const TORRENT_SHADER := preload("res://shaders/dream_torrent.gdshader")
const HAZE_SHADER := preload("res://shaders/dream_haze.gdshader")
const DUST_SHADER := preload("res://shaders/dream_dust.gdshader")
const GRIT_SHADER := preload("res://shaders/dream_grit.gdshader")
const STATIC_SHADER := preload("res://shaders/dream_static.gdshader")

const START := Vector3(0.0, 0.03, 0.0)
const START_BOUNDS := 9.0
## The two lines, across the player's way (world z).
const LINE_ONE := -3.2
const LINE_TWO := -49.6

# The first room. Its windows and ceiling follow CELL; what it is made of is broken up at random (`_shatter`).
const CELL := 0.8
const ROOM_FROM := 1.6
const ROOM_TO := -19.2
const ROOM_HALF := 2.6
const ROOM_HIGH := 3.7
const DOOR_FROM := -13.5
## The windows' foot and head.
const WINDOW := Vector2(0.74, 2.96)
## The opening in the room's last wall, half as wide and as high.
const WAY_OUT := Vector2(0.70, 2.06)
## The pieces' areas in square metres, the smallest and the biggest, and the crack between two.
const SHARDS := Vector2(0.012, 1.25)
const CRACK := 0.0035
## Once it rests, how far a piece reaches in under its neighbours, so that no light comes through where two meet.
const LAP := 0.016
const GATHER_WHOLE := 21.0
## The hole in the ceiling (its middle, and how far it reaches in x and z), and the light that falls through it.
const HOLE := Vector3(0.20, ROOM_HIGH, -9.0)
const HOLE_REACH := Vector2(0.78, 1.05)
const SHAFT := 9.0
## Where on the hole's edge the ball comes over it, how it rolls there, and when it sets off, out of sight behind the edge.
const EDGE := Vector3(-0.44, 0.10, -0.86)
const EDGE_ROLL := Vector3(0.20, 0.0, 0.48)
const EDGE_RUN := 0.62
const EDGE_TIME := 1.75
## The middle of the piece that broke off the bust.
const SKULL := Vector3(0.0, 0.50, 0.02)
## The first pieces to show are the ones just ahead of LINE_ONE.
const GATHER_FIRST := 2.4
const GATHER_SECONDS := 4.6
const SHOW_ONE := 5.0

# The passage.
const PASSAGE_FROM := -19.3
const PASSAGE_TO := -46.3
const PASSAGE_HALF := 0.92
const PASSAGE_HIGH := 2.06
const ARCHES := [-26.0, -32.8, -39.6]
const TUBES := [-22.6, -29.4, -36.2, -43.0]

# The great hall.
const PERIOD := 160.0
const CHUNK := 16.0
const CHUNKS := 10
const CEILING := 13.5
## Pillars and walls go on a little above the ceiling, so that none shows a gap when it is pressed together.
const TALL := 14.6
## What stands among the trees beside the door: middle and size (x, z) from the door's place, and its turn to set off. The
## first is the wall with the stair.
const STRUCTURES := [[Vector2(-8.8, 5.5), Vector2(0.8, 9.0), 0.35], [Vector2(7.6, 6.5), Vector2(1.5, 1.5), 0.80], [Vector2(9.4, -3.0), Vector2(0.8, 6.5), 0.15]]
## What hangs in the hall's air however far one walks: the basement's things and the plaster bust, each as often as its
## number says, and its size from and to. Nothing in here has its right size.
const ADRIFT := [
	["Bust", 6, 1.7, 3.4], ["Prop_Windsor_A", 3, 1.2, 2.0], ["Prop_Windsor_B", 2, 1.2, 2.0], ["Prop_CRT_TV", 4, 1.5, 2.6],
	["Prop_TealChair", 2, 1.5, 2.4], ["Prop_RearSideTable", 2, 1.2, 2.0], ["Prop_ChildTable", 2, 1.1, 1.7], ["Clock", 4, 2.6, 5.0],
	["Door", 2, 0.9, 1.1], ["Stairs", 2, 0.9, 1.2], ["Lamp", 2, 2.6, 4.4], ["Prop_Frame_Partition", 2, 2.0, 3.6],
	["Prop_Cup", 1, 4.0, 7.0], ["Prop_Ledger", 1, 2.4, 3.6], ["Prop_Notebook", 1, 2.4, 3.6], ["Prop_Box_Rear", 1, 1.4, 2.2],
]
## What hangs beside the way to the door besides: its place from the door, its turn, its size, how much farther off than the
## wood it starts, and where it still drifts to.
const ALONG_THE_WAY := [
	["Bust", Vector3(-3.5, 3.3, 8.2), Vector3(0.12, 0.35, -0.16), 2.6, 18.0, Vector3(-0.5, 0.5, 1.4)],
	["Bust", Vector3(5.9, 7.2, 1.8), Vector3(-0.10, -0.55, 0.14), 6.4, 10.0, Vector3(0.6, 0.5, 1.2)],
	["Bust", Vector3(3.2, 2.3, 4.2), Vector3(0.20, -0.30, 0.25), 1.9, 24.0, Vector3(0.6, 0.4, 0.8)],
	["Clock", Vector3(3.4, 3.0, 11.0), Vector3(0.25, 0.20, 0.10), 3.4, 30.0, Vector3(0.8, 0.5, 1.0)],
	["Door", Vector3(-5.0, 3.6, 12.2), Vector3(0.30, 0.80, 0.35), 1.0, 14.0, Vector3(-0.8, 0.6, 0.8)],
	["Stairs", Vector3(1.6, 6.7, 6.5), Vector3(0.35, 0.60, -0.20), 1.1, 20.0, Vector3(0.4, 0.8, 1.2)],
	["Prop_RearSideTable", Vector3(-1.2, 8.4, 3.0), Vector3(0.50, 0.30, -0.45), 1.6, 26.0, Vector3(-0.4, 0.6, 1.2)],
	["Lamp", Vector3(-3.3, 6.3, 8.6), Vector3(0.40, 0.10, -0.50), 3.2, 12.0, Vector3(-0.8, 0.6, 1.0)],
	["Clock", Vector3(-3.6, 1.9, 2.8), Vector3(0.10, 0.35, -0.12), 2.8, 16.0, Vector3(-0.4, 0.3, 0.8)],
	["Prop_Cup", Vector3(3.9, 1.9, 8.4), Vector3(0.50, 0.40, 0.60), 5.0, 22.0, Vector3(0.6, 0.4, 0.8)],
]
## Every so many squares of the wood one bust as big as a room hangs high up, this big.
const GIANT_EVERY := 7
const GIANT := Vector2(6.0, 8.5)
## How high the things of one square hang: each one's middle, from and to.
const HANGING := [Vector2(1.5, 2.2), Vector2(2.2, 3.4), Vector2(3.4, 5.0), Vector2(5.0, 7.0), Vector2(6.6, 8.6), Vector2(8.2, 10.5)]
## Farther off than this the fog has them.
const ADRIFT_SIGHT := 38.0
## How high over the floor they are when somebody walks under them.
const OVERHEAD := 2.05
## How soon a bust follows with its face (1/s).
const LOOKS_ROUND := 0.5
const SIGHT := 50.0
const FULL_GRASS := 10.0
## Rows of chunks behind the entrance whose trees come past the player.
const ROWS_BEFORE := 3
const ORIGIN := Vector2(-8.0, PASSAGE_TO + 2.0)
const LIFT_NEAR := -67.0
## How far the trees, pillars, walls and the door still have to come when the player sets foot in the hall; how long each of
## them is on its way, and how far apart the first and the last set off.
const FAR := 48.0
const ON_THE_WAY := 1.6
const APART := 0.5
const SHOW_TWO := 9.4
const LIT_SPEED := 72.0
## The lights are heard coming on every so many metres.
const LAMP_EVERY := 13.0
const LAMP_ENERGY := 4.6
## The lamps' light before the show, as a part of their full one.
const GLIMMER := 0.042
## When the first of them sets off and when the last one stands; by STANDS the worst of their swing is spent too.
const LEAP := Vector2(1.9, 4.0)
const STANDS := 4.8
## The door's place in the order they set off in.
const DOOR_TURN := 0.62
## The lights fail one after the other, and the hall turns dark.
const FAILING := Vector2(4.5, 5.9)
## Where the dream goes on into floor two the hall goes dark round whoever walks up to the elevator (planner, 2026-12-26): from this far before its doorway
## the lamps begin to fail them, and this near there is nothing left but its light. How fast the dark follows them (1/s), and how thick it is in the end.
const DARK_FROM := 15.5
const DARK_AT := 1.4
const DARK_FOLLOWS := 2.2
const DARK_FOG := 0.21
## The lamps in the ceiling as its shader has them, and the light the wet floor mirrors when nothing else is there.
const CEILING_LAMPS := {"energy": 0.10, "lamp_energy": 1.2}
const FLOOR_HAZE := Vector3(0.030, 0.026, 0.029)
const DOORS := Vector2(5.6, 7.0)
const BURST := 6.25
const FLOOD_SPEED := 5.3

const VIEW_FOV := 58.0
const DAYLIGHT := Color(1.0, 0.91, 0.73)
const LAMP := Color(0.70, 0.92, 1.0)
## What all the far lamps together throw on the crowns.
const CROWN_LIGHT := 0.30
## The hall's air: while its lights blaze, and afterwards.
const HAZE_BRIGHT := Color(0.122, 0.154, 0.162)
const HAZE_DARK := Color(0.150, 0.185, 0.190)
const CAR_LIGHT := Color(1.0, 0.80, 0.45)
## What the car's light turns to once it shines through the red water.
const CAR_LIGHT_RED := Color(1.0, 0.42, 0.22)


## Something that hangs in the hall's air: where it is in its parent, how it is turned, its number (when it sets off), how
## much farther away than the wood it starts, where it still drifts to once it stands, its size, and how far it reaches
## down from its middle.
class Adrift:
	var node: Node3D
	var place := Vector3.ZERO
	var turn := Vector3.ZERO
	var own := 0.5
	var extra := 0.0
	var drift := Vector3.ZERO
	var size := 1.0
	var reach := 0.5
	## A bust turns its face to whoever walks here, this far past them, and slowly.
	var looks := false
	var past := 0.0
	var seen_at := -1.0


var environment: Environment
## The hall goes dark as the player comes up to the elevator. Set before they set foot in it.
var darkens := false
## How dark it is round the player now: 0 the hall as it stands, 1 nothing but the elevator.
var darkness := 0.0
var ball: DreamBall
## Seconds since the passage was built, held while paused.
var clock := 0.0

var _materials: Array[ShaderMaterial] = []
var _loose: Array[ShaderMaterial] = []
var _player := START
var _last := START
var _has_player := false
var _walker := START
var _show_one := -1.0
var _show_two := -1.0
var _done := false
var _cues := {}

var _door_world: Node3D
var _door_lights: Array = []
var _door_glow: Array = []
var _room: Node3D
var _room_solid: StaticBody3D
var _room_props: Array = []
var _sun: DirectionalLight3D
var _shaft: SpotLight3D
var _skull: Node3D
var _drifting: Array[ShaderMaterial] = []
var _passage: Node3D
var _tubes: Array = []
var _lift: Node3D
var _lift_solid: StaticBody3D
var _car: ElevatorCar
## The elevator goes on with the player in it: whoever took it moves its doors and its light.
var _lift_given := false
var _lift_light: SpotLight3D
var _lift_glow: OmniLight3D
var _torrent: MeshInstance3D
var _spray: GPUParticles3D
var _hall: Node3D
var _wood: Node3D
var _bays_node: Node3D
## What comes up beside the door and stays there, and the basement's things in the air there.
var _beside: Node3D
var _beside_solid: StaticBody3D
var _beside_boxes: Array[GeometryInstance3D] = []
var _flotsam: Array[Adrift] = []
## The basement's things as one mesh each, and what the busts are made of.
var _wholes := {}
var _static: ShaderMaterial
var _bust: Array[Mesh] = []
var _pale := {}
var _runners: Array = []
var _birds: ShaderMaterial
var _basement: Node
var _ground: MeshInstance3D
var _ceiling: MeshInstance3D
var _horizon: MeshInstance3D
var _distance: StandardMaterial3D
var _remnant: Node3D
var _remnant_solid: StaticBody3D
var _ground_material: ShaderMaterial
var _ceiling_material: ShaderMaterial
var _torrent_material: ShaderMaterial
var _pillar_surface: ShaderMaterial
## What the things that come up by themselves are drawn with.
var _travelling: Array[ShaderMaterial] = []
var _settled := false
var _green: Array[ShaderMaterial] = []

var _mask: PackedByteArray
var _mask_size := 0
var _lamps: PackedVector2Array = []
var _trees: Array = []
var _grown: Dictionary = {}
## The wood's chunks (lawn, trees, pillars) and the ceiling's lamps.
var _chunks: Dictionary = {}
var _bays: Dictionary = {}
var _growing := -1
var _tufts: Array[Mesh] = []
var _pines: Array = []
var _steps: PackedVector3Array = []
var _hall_lights: Array = []


func build() -> void:
	_build_environment()
	_basement = (load(BASEMENT_MODEL) as PackedScene).instantiate()
	_build_door()
	_build_lift()
	_build_room()
	_build_passage()
	_build_hall()
	_basement.free()
	var floor_body := StaticBody3D.new()
	var plane := CollisionShape3D.new()
	plane.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(plane)
	add_child(floor_body)
	for i in 8:
		_steps.append(Vector3(0.0, 0.0, -100.0))
	_sync(0.0)


func _exit_tree() -> void:
	if _growing != -1:
		WorkerThreadPool.wait_for_group_task_completion(_growing)
		_growing = -1


# --- What the owner asks ---


func start_position() -> Vector3:
	return START


## While a show plays: how far it holds the view (0..1), where to, the view's width, its shaking (metres, and degrees of
## roll in z) and how it carries the player. `holds` says whether the player may walk.
func staging() -> Dictionary:
	var out := {"holds": false, "weight": 0.0, "yaw": 0.0, "pitch": 0.0, "fov": VIEW_FOV, "shake": Vector3.ZERO, "carry": Vector3.ZERO}
	if _show_one >= 0.0 and _show_one < SHOW_ONE + 1.5:
		var t := _show_one
		out["holds"] = t < SHOW_ONE
		out["weight"] = smoothstep(0.0, 0.9, t) * (1.0 - smoothstep(SHOW_ONE - 0.9, SHOW_ONE, t))
		out["pitch"] = 1.0
		out["fov"] = _ease(t, [[0.0, VIEW_FOV], [1.7, 76.0], [SHOW_ONE + 1.4, VIEW_FOV]])
		# Standing beside the door's line they are brought in front of it.
		out["carry"] = Vector3(-_player.x * 1.6, 0.0, -0.55) * smoothstep(0.0, 0.7, t)
		out["shake"] = _shake(0.5 * smoothstep(0.2, 2.4, t) * (1.0 - smoothstep(3.5, 4.1, t)), 9.0)
	elif _show_two >= 0.0 and _show_two < SHOW_TWO + 3.0:
		var t := _show_two
		out["holds"] = t < SHOW_TWO
		out["weight"] = smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(SHOW_TWO - 0.8, SHOW_TWO, t))
		# The view holds still while everything comes up to it: no zoom, no step and no roll until the last one stands.
		out["pitch"] = _ease(t, [[0.0, 0.0], [1.4, 4.5], [DOORS.x, 4.5], [BURST, 0.6], [SHOW_TWO, -1.0]])
		out["fov"] = _ease(t, [[0.0, VIEW_FOV], [1.6, 72.0], [STANDS, 72.0], [BURST + 0.2, 38.0], [BURST + 1.2, 38.0], [SHOW_TWO - 0.2, VIEW_FOV]])
		out["carry"] = Vector3(-_player.x * 1.6 * (1.0 - smoothstep(1.2, LEAP.x, t)), 0.0, -0.35 * smoothstep(STANDS, STANDS + 0.8, t) * (1.0 - smoothstep(BURST - 0.2, BURST + 0.8, t)))
		var tremble := 0.30 * _rush() + 0.55 * smoothstep(LEAP.y - 0.5, LEAP.y - 0.1, t) * exp(-maxf(t - LEAP.y, 0.0) * 4.0) + 1.0 * smoothstep(BURST - 0.05, BURST + 0.35, t) * (1.0 - smoothstep(BURST + 0.9, BURST + 4.4, t))
		out["shake"] = _shake(0.55 * tremble, 11.0)
	return out


## The world is held, or goes on.
func hold(held: bool) -> void:
	ball.hold(held)


## The body that walks here: the ball rolls on past it instead of holding it up.
func meet(walker: PhysicsBody3D) -> void:
	ball.ignore(walker)


## Follows the player, once every physics tick: crossing a line for the first time starts its show. Without `boards` the
## elevator does not take them yet, though they stand in it.
func track_player(position: Vector3, boards: bool = true) -> void:
	_last = _player if _has_player else position
	_has_player = true
	_player = position
	if _show_one < 0.0 and _last.z > LINE_ONE and position.z <= LINE_ONE:
		_show_one = 0.0
		cue.emit("gather", Vector3(0.0, 1.5, position.z - 4.0))
	elif _show_one >= SHOW_ONE and _show_two < 0.0 and position.z <= LINE_TWO:
		_show_two = 0.0
	ball.touched_by(position, (position - _last) / get_physics_process_delta_time())
	_car.track_player(position)
	if _show_two >= SHOW_TWO and not _done and boards and _car.boarded():
		_done = true
		entered.emit()


## The player sets a foot down: rings run out on the red water.
func step_at(position: Vector3) -> void:
	_steps.remove_at(7)
	_steps.insert(0, Vector3(position.x, position.z, clock))
	_ground_material.set_shader_parameter("steps", _steps)


## What the player walks on at a place: "water", "grass", "tile" or "void" (the black water before the first room).
func footing(position: Vector3) -> String:
	if _show_one < 0.0:
		return "void"
	if position.z > ROOM_TO:
		return "grass"
	if position.z > PASSAGE_TO or _show_two < 3.0:
		return "tile"
	var at := _mask_at(Vector2(position.x, position.z))
	if at.y + smoothstep(0.40, 0.52, at.x) * 0.16 < _pool_level() or Vector2(position.x, position.z).distance_to(_source()) < 7.0:
		return "water"
	return "grass" if at.x > 0.42 else "tile"


## Where the player may stand before the first room has closed round them.
func clamp_to_playable(position: Vector3) -> Vector3:
	if _show_one >= 0.0:
		return position
	return Vector3(clampf(position.x, -START_BOUNDS, START_BOUNDS), position.y, minf(position.z, START_BOUNDS))


func lift_position() -> Vector3:
	return _lift.position


## The elevator the player stands in goes on to the next floor with them: from now on it is the caller's, its doors and its
## light too, and the red water runs off as they shut.
func give_lift() -> ElevatorCar:
	_lift_given = true
	_torrent_material.set_shader_parameter("in_car", false)
	return _car


func shows_played() -> int:
	return int(_show_one >= 0.0) + int(_show_two >= 0.0)


# --- Time ---


func advance(delta: float) -> void:
	clock += delta
	if _show_one >= 0.0 and _show_one < 100.0:
		_show_one += delta
	if _show_two >= 0.0 and _show_two < 10000.0:
		_show_two += delta
	_sync(delta)


func _sync(delta: float) -> void:
	_walker = _walker.lerp(_player, 1.0 - exp(-delta * 14.0)) if delta > 0.0 else _player
	for material in _materials:
		material.set_shader_parameter("clock", clock)
	_sync_darkness(delta)
	_sync_room()
	_sync_ball()
	_sync_passage()
	_sync_lift()
	_sync_hall()
	_sync_air()


## The nearer to the elevator, the darker. In it nothing of the hall is left.
func _sync_darkness(delta: float) -> void:
	if not darkens or _show_two < SHOW_TWO:
		return
	var near := 1.0 - smoothstep(DARK_AT, DARK_FROM, Vector2(_player.x - _lift.position.x, _player.z - _lift.position.z).length())
	if _done or _car.boarded():
		near = 1.0
	darkness += (near - darkness) * (1.0 - exp(-DARK_FOLLOWS * delta))
	if near >= 1.0 and darkness > 0.995:
		darkness = 1.0


func _sync_room() -> void:
	var t := _show_one
	var started := t >= 0.0
	var gathered := lerpf(GATHER_FIRST, GATHER_WHOLE, _ease_in_out(clampf(t / GATHER_SECONDS, 0.0, 1.0), 0.1)) if started else -1.0
	var here := _show_two < 0.6
	_room.visible = started and here
	_door_world.visible = t < 3.4
	if not here:
		_room_solid.collision_layer = 0
		return
	if t < SHOW_ONE + 1.0:
		for material in _loose:
			material.set_shader_parameter("gathered", gathered)
	_door_world.position.z = _lift_away() + 18.0
	_room_solid.collision_layer = 1 if t > SHOW_ONE - 0.3 else 0
	for light: Array in _door_lights:
		light[0].light_energy = light[1] * lerpf(0.010, 0.0, smoothstep(0.4, 2.6, t))
	for glow: Array in _door_glow:
		(glow[0] as StandardMaterial3D).emission_energy_multiplier = glow[1] * lerpf(0.10, 0.0, smoothstep(0.4, 2.6, t))
	_sun.light_energy = 2.3 * smoothstep(0.1, 1.5, t)
	_sun.visible = started and here and _player.z > PASSAGE_FROM - 12.0
	_shaft.light_energy = SHAFT * smoothstep(2.2, 4.6, t)
	_shaft.visible = _sun.visible
	for material in _drifting:
		material.set_shader_parameter("walker", _walker)
	# The piece that broke off the bust's skull never came down again.
	_skull.basis = Basis.from_euler(Vector3(0.10 + sin(clock * 0.31) * 0.03, sin(clock * 0.23) * 0.06, 0.13 + sin(clock * 0.37) * 0.03))
	_skull.position = SKULL + Vector3(-0.01, 0.055 + sin(clock * 0.45) * 0.010, 0.0) - _skull.basis * SKULL
	for prop: Array in _room_props:
		var come := smoothstep(float(prop[1]), float(prop[1]) + 1.1, t)
		var node: Node3D = prop[0]
		node.visible = come > 0.0
		if prop.size() < 4:
			continue
		# They drift in from the dark like everything else.
		var place: Vector3 = prop[2]
		var turn: Vector3 = prop[3]
		var left := pow(1.0 - come, 2.0)
		node.position = place + Vector3(signf(place.x) * 5.0, 2.0, 3.0) * left
		if prop[4]:
			node.rotation = turn + Vector3(sin(clock * 0.21 + turn.x) * 0.5, clock * 0.09, cos(clock * 0.17 + turn.z) * 0.5) + turn * left
			node.position.y += sin(clock * 0.5 + turn.y) * 0.07
		else:
			node.rotation = turn + Vector3(1.6, 2.2, -1.2) * left
	if started and t > 4.5 and _once("room_whole"):
		cue.emit("room_whole", Vector3(0.0, 1.5, ROOM_TO))


## The ball comes rolling over the edge of the hole, drops into the light, bounces a few times and is left lying in it;
## behind the player it is gone for good once the hall has closed the passage.
func _sync_ball() -> void:
	if ball.freeze and _show_two < 0.0 and _show_one > EDGE_TIME:
		ball.visible = true
		ball.let_go(EDGE_ROLL)
	if _show_two > 0.6 and ball.visible and ball.position.z > PASSAGE_TO - 0.3:
		ball.visible = false
		ball.freeze = true
	# On through the doorway, down the middle of the passage, and from there wherever it is kicked.
	var z := ball.position.z
	ball.aim = Vector3.INF if z < PASSAGE_TO else Vector3(0.0, 0.0, minf(PASSAGE_FROM - 1.0, z - 5.0))
	# Tiles hold it up less than grass.
	ball.linear_damp = 0.02 if ball.untouched else (0.08 if z < PASSAGE_FROM and z > PASSAGE_TO else 0.20)
	var since := _show_two - BURST
	ball.flow = Vector3.ZERO
	if z < ROOM_TO + 6.0 and z > PASSAGE_TO and ball.linear_velocity.z < -0.4:
		# The floor dips a little towards the way out.
		ball.flow.x = -0.35 * ball.position.x
	if since > 0.6 and since < 6.0 and ball.visible:
		var out := ball.position - _lift.position
		out.y = 0.0
		if out.length() < FLOOD_SPEED * (since - 0.3):
			ball.flow = out.normalized() * 1.5 * smoothstep(18.0, 7.0, out.length())


func _sync_passage() -> void:
	var here := _show_one > 2.7 and _show_two < 0.6
	_passage.visible = here
	for i in _tubes.size():
		var tube: Array = _tubes[i]
		var on := smoothstep(0.0, 0.1, _show_one - 3.3 - i * 0.22)
		var beat := floori(clock * 13.0)
		if i == 1 and hash(beat) % 5 == 0:
			on *= 0.25
		if i == 2:
			on *= 0.0 if hash(beat / 4) % 3 != 0 else (0.7 if hash(beat) % 2 == 0 else 0.2)
		(tube[0] as OmniLight3D).light_energy = float(tube[2]) * on
		(tube[1] as ShaderMaterial).set_shader_parameter("glow_energy", 1.5 * on)


func _sync_lift() -> void:
	var z := DOOR_FROM
	var form := Basis.IDENTITY
	var open := 1.0
	var level := 1.0
	var seen := true
	if _show_two >= 0.0:
		var t := _show_two
		var go := _journey(DOOR_TURN)
		z = LIFT_NEAR - FAR * go.x - 0.5 * go.z
		# It leans and stretches a little like everything else that comes.
		var swing := _swings_on(go.w, 8.0, 2.8)
		form = Basis(Vector3(1.0 - 0.06 * go.y, 0.0, 0.0), Vector3(0.0, 1.0 + 0.07 * go.y - 0.05 * go.z - 0.05 * swing, -0.15 * go.y - 0.07 * go.z + 0.11 * swing), Vector3.BACK)
		if t > LEAP.x + 0.1 and _once("rush"):
			cue.emit("rush", Vector3(0.0, 2.0, _player.z - 8.0))
		if t > LEAP.y - 0.35 and _once("stand"):
			cue.emit("stand", Vector3(0.0, 4.0, _player.z - 6.0))
		open = smoothstep(DOORS.x, DOORS.y, t)
		level = smoothstep(0.9, 1.2, t)
		if t > 0.8 and t < 1.7 and hash(int(clock * 15.0)) % 3 == 0:
			level *= 0.3
		if t > DOORS.x - 0.35 and _once("ding"):
			cue.emit("ding", _lift.position)
		if t > DOORS.x and _once("doors"):
			cue.emit("doors", _lift.position)
		if t > BURST and _once("burst"):
			cue.emit("burst", _lift.position)
	elif _show_one >= 0.0:
		var t := _show_one
		z = _lift_away()
		open = 1.0 - smoothstep(1.2, 2.7, t)
		if t > 0.1 and t < 1.2 and hash(int(clock * 14.0)) % 3 == 0:
			level = 0.25
		if t > 1.0 and _once("away"):
			cue.emit("away", _lift.position)
		seen = t < 3.4
	_lift.visible = seen
	# The hall repeats: the elevator is always the nearest of its places.
	var home := Vector3(0.0, 0.0, z)
	if _show_two > SHOW_TWO:
		home.x += PERIOD * roundf((_player.x - home.x) / PERIOD)
		home.z += PERIOD * roundf((_player.z - home.z) / PERIOD)
	_lift.transform = Transform3D(form if _show_two < STANDS + 2.0 else Basis.IDENTITY, home)
	_beside.position = home if _show_two > SHOW_TWO else Vector3(0.0, 0.0, LIFT_NEAR)
	_lift_solid.collision_layer = 1 if _show_two > STANDS else 0
	var flows := 1.0
	if _lift_given:
		open = _car.doors_open
		flows = smoothstep(0.05, 0.85, open)
	else:
		if absf(_car.doors_open - open) > 0.0005:
			_car.set_doors_open(open)
		_car.set_light_level(level)
	var out := level * open
	_lift_light.light_energy = (3.4 if _show_two >= 0.0 else 0.0) * out
	_lift_glow.light_energy = (0.7 if _show_two >= 0.0 else 0.0) * out
	var red := smoothstep(BURST, BURST + 1.2, _show_two)
	_lift_light.light_color = CAR_LIGHT.lerp(CAR_LIGHT_RED, red)
	_lift_glow.light_color = _lift_light.light_color
	var since := _show_two - BURST
	var running := since > 0.0
	_torrent.visible = running
	_spray.emitting = running and since < 6.0
	if running:
		_spray.amount_ratio = lerpf(0.85, 0.04, smoothstep(1.2, 5.2, since))
		var surge := smoothstep(0.0, 0.5, since) * lerpf(1.58, 0.15, smoothstep(1.5, 9.5, since)) + 0.02 * sin(clock * 1.7) * smoothstep(2.0, 5.0, since)
		_torrent_material.set_shader_parameter("head", surge * flows)
		_torrent_material.set_shader_parameter("front", -1.7 + since * 6.0)
		_torrent_material.set_shader_parameter("door", _lift.position)


## Where the first door goes when the room gathers: straight back, and away.
func _lift_away() -> float:
	return lerpf(DOOR_FROM, -66.0, pow(clampf((_show_one - 0.2) / 3.2, 0.0, 1.0), 2.1))


func _sync_hall() -> void:
	var t := _show_two
	_hall.visible = _show_one > SHOW_ONE
	if not _hall.visible:
		return
	_remnant.visible = t > 0.6
	_remnant_solid.collision_layer = 1 if t > 0.6 else 0
	_sync_coming()
	if _player.z < PASSAGE_FROM or t >= 0.0:
		_stream()
	var lit := (t - 0.25) * LIT_SPEED if t >= 0.0 else -1.0
	var glimmer := GLIMMER * smoothstep(PASSAGE_FROM - 8.0, PASSAGE_TO + 6.0, _player.z) if t < 3.0 else 0.0
	_ceiling_material.set_shader_parameter("lit", minf(lit, 1.0e5))
	_ceiling_material.set_shader_parameter("glimmer", glimmer)
	var blaze := _blaze()
	_ceiling_material.set_shader_parameter("blaze", smoothstep(0.0, 1.0, t) if t < FAILING.y + 0.6 else 0.0)
	_ceiling_material.set_shader_parameter("failing", smoothstep(FAILING.x, FAILING.y, t) * 1.2)
	var left := 1.0 - darkness
	if darkens:
		for energy: String in CEILING_LAMPS:
			_ceiling_material.set_shader_parameter(energy, float(CEILING_LAMPS[energy]) * left * left)
		_ground_material.set_shader_parameter("haze", FLOOR_HAZE * left)
	for tree in [_green[1], _green[2]]:
		tree.set_shader_parameter("crown", LAMP * CROWN_LIGHT * maxf(glimmer * 1.5, smoothstep(0.2, 1.2, t)) * (1.0 + 0.15 * blaze) * left)
	# Plaster stays pale in the hall's dim light, so that a face can be told from the fog; before there is any it is dark too.
	for grade: int in _pale:
		(_pale[grade] as StandardMaterial3D).emission_energy_multiplier = 0.07 * maxf(glimmer * 4.0, smoothstep(0.2, 1.2, t)) * left
	# The lawn begins behind the entrance; once everything stands it goes on behind the player too.
	var edge := 1.0e6 if t > STANDS else (PASSAGE_TO + 1.0 if t > 0.6 else PASSAGE_TO - 2.5)
	for material: ShaderMaterial in [_green[0], _ground_material]:
		material.set_shader_parameter("edge", edge)
		material.set_shader_parameter("walker", _walker)
	_green[0].set_shader_parameter("rush", _rush())
	_green[0].set_shader_parameter("stood", t - LEAP.y)
	var row := floori(lit / LAMP_EVERY)
	if lit > 0.0 and row < 9 and _once("row%d" % row):
		cue.emit("lamp", Vector3(0.0, CEILING, PASSAGE_TO - row * 5.0))
	if t > FAILING.x + 0.15 and _once("fails"):
		cue.emit("fails", Vector3(0.0, CEILING, _player.z - 12.0))
	for light: SpotLight3D in _hall_lights:
		var due := lit - (PASSAGE_TO - light.global_position.z)
		light.light_energy = LAMP_ENERGY * (maxf(smoothstep(0.0, 3.0, due), glimmer) if t < 12.0 else 1.0) * left * left
		light.visible = light.light_energy > 0.001
	var since := t - BURST
	var source := _source()
	_ground_material.set_shader_parameter("source", source)
	_ground_material.set_shader_parameter("reach", maxf(since, 0.0) * FLOOD_SPEED if since < 40.0 else 1.0e5)
	_ground_material.set_shader_parameter("depth", 0.16 * smoothstep(0.0, 0.4, since) * (1.0 - smoothstep(5.0, 15.0, since)))
	_ground_material.set_shader_parameter("pools", _pool_level())
	_ground.position = Vector3(roundf(_player.x / 8.0) * 8.0, 0.0, minf(roundf(_player.z / 8.0) * 8.0, 1.0e6))
	_ceiling.position = _ground.position + Vector3(0.0, CEILING, 0.0)
	_horizon.position = Vector3(_player.x, 0.0, _player.z)
	if t < 0.6:
		# Still behind the passage's end wall.
		_ground.position.z = PASSAGE_TO - 100.0
		_ceiling.position.z = PASSAGE_TO - 100.0


## What comes up to the player by itself: the trees, pillars and walls in their shaders, the things in the air here.
func _sync_coming() -> void:
	var t := _show_two
	var show := t - LEAP.x if t >= 0.0 else -10.0
	for material in _travelling:
		material.set_shader_parameter("show", show)
	var settled := t > STANDS + 2.0
	if t > LEAP.x - 0.6 and not settled:
		# The lamps redraw their shadows only for what has moved, and the shaders' movement does not count.
		var nudge := 0.0004 if _wood.position.y == 0.0 else 0.0
		_wood.position.y = nudge
		_beside.position.y = nudge
		for key: Vector2i in _chunks:
			for node: GeometryInstance3D in _chunks[key]["coming"]:
				node.custom_aabb = _bounds_now(node)
		for runner: GeometryInstance3D in _runners:
			runner.custom_aabb = _bounds_now(runner)
		for node: GeometryInstance3D in _beside_boxes:
			node.custom_aabb = _bounds_now(node)
	if settled and not _settled:
		_settled = true
		for runner: Node3D in _runners:
			runner.queue_free()
		_runners.clear()
		for node in _beside_boxes:
			node.custom_aabb = AABB()
		for key: Vector2i in _chunks:
			for node: GeometryInstance3D in _chunks[key]["coming"]:
				node.custom_aabb = node.get_meta("bounds")
	_beside_solid.collision_layer = 1 if t > STANDS else 0
	for thing in _flotsam:
		_hang(thing, _beside.position)
	for key: Vector2i in _chunks:
		var origin: Vector3 = (_chunks[key]["node"] as Node3D).position
		for thing: Adrift in _chunks[key]["adrift"]:
			_hang(thing, origin)
	_birds.set_shader_parameter("since", t - LEAP.y + 0.3 if t > 0.0 else -1.0)
	_birds.set_shader_parameter("door", _lift.position)


## Moves one of the things in the air whose parent stands at `origin`.
func _hang(thing: Adrift, origin: Vector3) -> void:
	var go := _journey(thing.own)
	var at := origin + thing.place
	var behind := (FAR + thing.extra) * go.x
	thing.node.visible = Vector2(at.x - _player.x, at.z - behind - _player.z).length() < ADRIFT_SIGHT
	if not thing.node.visible:
		return
	var turn := thing.turn
	if thing.looks:
		var wanted := atan2(at.x - _walker.x, at.z - behind - _walker.z) + thing.past
		thing.turn.y = wanted if thing.seen_at < 0.0 else lerp_angle(turn.y, wanted, 1.0 - exp(-(clock - thing.seen_at) * LOOKS_ROUND))
		thing.seen_at = clock
		turn = thing.turn
	# Come to a stop, they drift on a little and then all but hang still.
	var gone := 1.0 - exp(-go.w * 0.22)
	var place := thing.place + thing.drift * gone + Vector3(-at.x * 0.3 * go.x, sin(clock * 0.5 + turn.y * 3.0) * 0.10, -behind + 0.5 * _swings_on(go.w, 5.0, 1.8))
	# One that hangs low floats up out of the way of whoever walks under it.
	place.y += maxf(OVERHEAD + thing.reach - place.y, 0.0) * smoothstep(4.6, 1.3, Vector2(at.x - _walker.x, at.z - _walker.z).length())
	var spin := turn + Vector3(sin(clock * 0.21 + turn.x), clock * 0.13, cos(clock * 0.17 + turn.z)) * 0.6 + turn * go.x * 1.5
	if thing.looks:
		spin = turn + Vector3(sin(clock * 0.21 + thing.own * 9.0) * 0.12, sin(clock * 0.16 + thing.own * 5.0) * 0.18, cos(clock * 0.17 + thing.own * 7.0) * 0.12)
	thing.node.transform = Transform3D(Basis.from_scale(Vector3(1.0 - 0.08 * go.y, 1.0 - 0.08 * go.y, 1.0 + 0.35 * go.y)) * Basis.from_euler(spin) * Basis.from_scale(Vector3.ONE * thing.size), place)


func _sync_air() -> void:
	var day := smoothstep(0.1, 2.2, _show_one) * (1.0 - smoothstep(ROOM_TO + 3.0, ROOM_TO - 1.5, _player.z))
	var low := smoothstep(ROOM_TO + 3.0, ROOM_TO - 1.5, _player.z) if _show_one >= 0.0 else 0.0
	var hall := smoothstep(0.1, 1.1, _show_two)
	low *= 1.0 - hall
	var blaze := _blaze()
	environment.ambient_light_color = Color(0.74, 0.86, 0.90).lerp(Color(0.60, 0.80, 0.90), hall)
	var left := 1.0 - darkness
	environment.ambient_light_energy = 0.15 * day + lerpf(0.030, 0.010, smoothstep(PASSAGE_TO + 5.0, PASSAGE_TO - 1.0, _player.z)) * low + lerpf(0.13, 0.095, blaze) * hall * left
	var dark := Color(0.0, 0.0, 0.0)
	var haze := HAZE_DARK.lerp(HAZE_BRIGHT, blaze) * (left * left)
	haze.a = 1.0
	environment.background_color = dark.lerp(haze, hall)
	_distance.albedo_color = environment.background_color
	environment.fog_enabled = hall > 0.0
	environment.fog_light_color = haze
	# Thick from the first: what comes up comes out of it.
	environment.fog_density = lerpf(lerpf(0.032, 0.042, smoothstep(FAILING.x, 10.0, _show_two)), DARK_FOG, darkness * darkness) * hall
	environment.volumetric_fog_enabled = day + low + hall > 0.01
	environment.volumetric_fog_density = 0.022 * day + 0.016 * low + lerpf(0.022, 0.038, smoothstep(FAILING.x, 10.0, _show_two)) * hall * lerpf(1.0, 0.16, darkness * darkness)
	environment.volumetric_fog_albedo = Color(0.92, 0.90, 0.84).lerp(Color(0.78, 0.90, 0.94), maxf(hall, low))


## How far the hall's lights are up: from the moment they are on until they fail.
func _blaze() -> float:
	return smoothstep(0.2, 1.3, _show_two) * (1.0 - smoothstep(FAILING.x + 0.1, FAILING.y + 0.3, _show_two))


func _pool_level() -> float:
	return 0.47


func _source() -> Vector2:
	return Vector2(_lift.position.x, _lift.position.z)


## How the thing with the number `own` comes up to the player: the part of its way still before it, its speed (0..1), how far
## it draws back before it sets off (0..1) and the seconds it has stood. The same as `journey` in dream_common.gdshaderinc.
func _journey(own: float) -> Vector4:
	var t := (_show_two - LEAP.x - own * APART) / ON_THE_WAY if _show_two >= 0.0 else -10.0
	var u := clampf(t, 0.0, 1.0)
	var off := 0.36
	var stop := 0.18
	var top := 1.0 / (1.0 - off * 0.5 - stop * 0.5)
	var way := top * u * u / (2.0 * off) if u < off else (top * (u - off * 0.5) if u < 1.0 - stop else 1.0 - top * (1.0 - u) * (1.0 - u) / (2.0 * stop))
	var speed := minf(minf(u / off, (1.0 - u) / stop), 1.0)
	var back := smoothstep(-0.28, -0.04, t) * (1.0 - smoothstep(0.0, 0.22, t))
	return Vector4(1.0 - way, speed, back, maxf(t - 1.0, 0.0) * ON_THE_WAY)


func _swings_on(stood: float, pace: float, calm: float) -> float:
	return exp(-stood * calm) * sin(stood * pace)


## How fast most of them come, 0 to 1.
func _rush() -> float:
	return _journey(0.5).y


func _once(what: String) -> bool:
	if _cues.has(what):
		return false
	_cues[what] = true
	return true


func _shake(strength: float, pace: float) -> Vector3:
	return Vector3(sin(clock * pace * 2.1) + sin(clock * pace * 3.7), sin(clock * pace * 2.9 + 1.0) + sin(clock * pace * 4.3), sin(clock * pace * 1.7) * 40.0) * 0.012 * strength


static func _ease(t: float, keys: Array) -> float:
	if t <= keys[0][0]:
		return keys[0][1]
	for i in keys.size() - 1:
		if t < keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], t))
	return keys[-1][1]


static func _ease_in_out(t: float, how_much: float) -> float:
	return lerpf(t, t * t * (3.0 - 2.0 * t), how_much)


# --- Building ---


func _surface(picture: String, metres: float, tint := Color.WHITE, loose := false, more := {}) -> ShaderMaterial:
	var material := _shader(SURFACE_SHADER)
	material.set_shader_parameter("base_map", load(SURFACES % [picture, "base"]))
	material.set_shader_parameter("normal_map", load(SURFACES % [picture, "normal"]))
	material.set_shader_parameter("orm_map", load(SURFACES % [picture, "orm"]))
	material.set_shader_parameter("ground_map", GROUND)
	material.set_shader_parameter("metres", metres)
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	material.set_shader_parameter("loose", loose)
	for key: String in more:
		material.set_shader_parameter(key, more[key])
	if loose:
		_make_loose(material)
	return material


func _make_loose(material: ShaderMaterial) -> void:
	material.set_shader_parameter("loose", true)
	material.set_shader_parameter("gather_from", ROOM_FROM)
	material.set_shader_parameter("gathered", -1.0)
	_loose.append(material)


func _shader(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_materials.append(material)
	return material


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material, shadow := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Many boxes of one size and material.
func _boxes(parent: Node3D, places: Array, size: Vector3, material: Material, shadow := true) -> void:
	if places.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, places[i]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.custom_aabb = _room_bounds()
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _solid(parent: Node3D, boxes: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	for box: Array in boxes:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = box[0]
		body.add_child(collision)
	parent.add_child(body)
	return body


func _build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# The elevator's own light is painted for this curve.
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.6
	environment.ssr_enabled = true
	environment.ssr_max_steps = 40
	environment.ssr_fade_in = 0.12
	environment.ssr_fade_out = 2.0
	environment.ssr_depth_tolerance = 0.35
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.glow_hdr_threshold = 0.85
	environment.glow_map_strength = 0.45
	environment.glow_map = load("res://assets/dream/Dream_LensDirt.png")
	environment.volumetric_fog_length = 56.0
	environment.volumetric_fog_detail_spread = 1.6
	environment.volumetric_fog_anisotropy = 0.35
	environment.volumetric_fog_ambient_inject = 0.6
	environment.fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = environment
	add_child(node)


func _build_door() -> void:
	_door_world = (load(DOOR_MODEL) as PackedScene).instantiate() as Node3D
	add_child(_door_world)
	# The tiles of the first room come to lie on the black water.
	_door_world.position.y = -0.012
	(_door_world.find_child("OpeningDoorPivot", true, false) as Node3D).rotation_degrees.y = -105.0
	(_door_world.find_child("OpeningDoor_LightPlane", true, false) as Node3D).visible = false
	for light: Light3D in _door_world.find_children("*", "Light3D", true, false):
		_door_lights.append([light, light.light_energy])
	# The model shines by itself for the prologue's blaze; here the light comes out of the elevator.
	var own := {}
	for node: MeshInstance3D in _door_world.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).begins_with("LightSeam"):
			node.visible = false
			continue
		for surface in node.mesh.get_surface_count():
			var material := node.get_active_material(surface) as StandardMaterial3D
			if material == null or not material.emission_enabled:
				continue
			if not own.has(material):
				own[material] = material.duplicate()
				_door_glow.append([own[material], material.emission_energy_multiplier])
			node.set_surface_override_material(surface, own[material])


func _build_lift() -> void:
	_lift = Node3D.new()
	add_child(_lift)
	_car = ElevatorCarScript.new()
	_lift.add_child(_car)
	_car.position.z = -0.105
	# A door by itself: the car is there only through its doorway.
	_car.build()
	for part: Node in _car.find_children("LandingWall*", "", true, false):
		if is_instance_valid(part):
			part.free()
	_car.set_doors_open(1.0)
	_car.light_floor(1)
	var steel := _surface("Concrete", 2.2, Color(0.55, 0.58, 0.60), false, {"metal": 0.85, "bump": 0.15, "stained": 0.8, "wet": 0.8})
	# No wall and no surround, only the rim the doorway itself ends in.
	for x: float in [-0.572, 0.572]:
		_box(_lift, Vector3(x, 1.137, -0.03), Vector3(0.024, 2.274, 0.10), steel)
	_box(_lift, Vector3(0.0, 2.262, -0.03), Vector3(1.168, 0.024, 0.10), steel)
	_lift_solid = _solid(_lift, [[Vector3(-0.61, 1.2, -0.03), Vector3(0.1, 2.4, 0.16)], [Vector3(0.61, 1.2, -0.03), Vector3(0.1, 2.4, 0.16)]])
	_lift_light = SpotLight3D.new()
	_lift_light.light_color = CAR_LIGHT
	_lift_light.spot_range = 24.0
	_lift_light.spot_angle = 38.0
	_lift_light.spot_attenuation = 0.8
	_lift_light.shadow_enabled = true
	_lift_light.light_volumetric_fog_energy = 0.55
	_lift_light.light_specular = 0.12
	_lift_light.transform = Transform3D(Basis.looking_at(Vector3(0.0, -0.28, 1.0)), Vector3(0.0, 1.95, 0.12))
	_lift.add_child(_lift_light)
	_lift_glow = OmniLight3D.new()
	_lift_glow.light_color = CAR_LIGHT
	_lift_glow.omni_range = 6.0
	_lift_glow.position = Vector3(0.0, 1.5, 0.7)
	_lift_glow.light_volumetric_fog_energy = 0.35
	_lift_glow.light_specular = 0.2
	for light: Light3D in _car.find_children("*", "Light3D", true, false):
		light.light_volumetric_fog_energy = 0.2
		light.light_specular = minf(light.light_specular, 0.3)
	_lift.add_child(_lift_glow)
	_build_torrent()


func _build_torrent() -> void:
	_torrent_material = _shader(TORRENT_SHADER)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	sheet.subdivide_width = 90
	sheet.subdivide_depth = 190
	_torrent = MeshInstance3D.new()
	_torrent.mesh = sheet
	_torrent.material_override = _torrent_material
	_torrent.top_level = true
	_torrent.custom_aabb = AABB(Vector3(-1.0e5, -2.0, -1.0e5), Vector3(2.0e5, 6.0, 2.0e5))
	add_child(_torrent)
	_spray = GPUParticles3D.new()
	_spray.amount = 900
	_spray.lifetime = 1.0
	_spray.fixed_fps = 60
	_spray.visibility_aabb = AABB(Vector3(-8.0, -1.0, -3.0), Vector3(16.0, 6.0, 14.0))
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(0.55, 0.45, 0.4)
	move.direction = Vector3(0.0, 0.42, 1.0)
	move.spread = 24.0
	move.initial_velocity_min = 2.2
	move.initial_velocity_max = 5.8
	move.gravity = Vector3(0.0, -9.8, 0.0)
	move.scale_min = 0.25
	move.scale_max = 1.5
	move.particle_flag_align_y = true
	_spray.process_material = move
	var drop := SphereMesh.new()
	drop.radius = 0.011
	drop.height = 0.06
	drop.radial_segments = 6
	drop.rings = 3
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.42, 0.02, 0.02)
	red.roughness = 0.08
	drop.material = red
	_spray.draw_pass_1 = drop
	_spray.position = Vector3(0.0, 0.8, 0.1)
	_spray.emitting = false
	_lift.add_child(_spray)


func _build_room() -> void:
	_room = Node3D.new()
	add_child(_room)
	var floor_tile := _surface("FloorTile", 1.6, Color(1.05, 1.08, 1.04), true, {"stained": 0.5, "wet": 0.25})
	var wall_tile := _surface("WallTile", 1.6, Color(1.05, 1.06, 1.0), true, {"stained": 0.65})
	var plaster := _surface("Concrete", 3.4, Color(2.35, 2.30, 2.12), true, {"stained": 0.75, "bump": 0.7})
	var frame := _surface("Concrete", 1.9, Color(2.5, 2.5, 2.35), true, {"stained": 0.5, "bump": 0.3})
	var ceiling := _surface("Concrete", 3.0, Color(2.1, 2.1, 1.98), true, {"stained": 0.7, "bump": 0.5})
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var long := ROOM_FROM - ROOM_TO
	var away := Vector3(0.0, 0.0, -1.0)
	var tiles := 1.48
	# The floor, and the lawn on its pieces.
	var floors := _shatter(Vector3(-ROOM_HALF - 0.2, 0.0, ROOM_FROM), Vector3.RIGHT * (ROOM_HALF + 0.2) * 2.0, away * long, Vector3.UP, random)
	_shards(_room, floors, 0.12, 0.004, floor_tile)
	_grow_room_lawn(floors)
	# Tiles below, plaster above: the right wall, the last one with the way out in it, the one behind the player.
	var low := _shatter(Vector3(ROOM_HALF, 0.0, ROOM_FROM), away * long, Vector3.UP * tiles, Vector3.LEFT, random)
	var high := _shatter(Vector3(ROOM_HALF, tiles, ROOM_FROM), away * long, Vector3.UP * (ROOM_HIGH - tiles), Vector3.LEFT, random)
	for side: float in [-1.0, 1.0]:
		var corner := Vector3(-ROOM_HALF if side < 0.0 else WAY_OUT.x, 0.0, ROOM_TO + 0.1)
		var wide := Vector3.RIGHT * (ROOM_HALF - WAY_OUT.x)
		low.append_array(_shatter(corner, wide, Vector3.UP * tiles, Vector3.BACK, random))
		high.append_array(_shatter(corner + Vector3.UP * tiles, wide, Vector3.UP * (WAY_OUT.y - tiles), Vector3.BACK, random))
	high.append_array(_shatter(Vector3(-ROOM_HALF, WAY_OUT.y, ROOM_TO + 0.1), Vector3.RIGHT * ROOM_HALF * 2.0, Vector3.UP * (ROOM_HIGH - WAY_OUT.y), Vector3.BACK, random))
	low.append_array(_shatter(Vector3(-ROOM_HALF, 0.0, ROOM_FROM), Vector3.RIGHT * ROOM_HALF * 2.0, Vector3.UP * tiles, away, random))
	high.append_array(_shatter(Vector3(-ROOM_HALF, tiles, ROOM_FROM), Vector3.RIGHT * ROOM_HALF * 2.0, Vector3.UP * (ROOM_HIGH - tiles), away, random))
	_shards(_room, low, 0.2, 0.007, wall_tile)
	_shards(_room, high, 0.2, 0.009, plaster)
	# The wall with the windows is as thick as an old house's.
	low.clear()
	high.clear()
	var posts: Array = []
	var rails: Array = []
	low.append_array(_shatter(Vector3(-ROOM_HALF, 0.0, ROOM_FROM), away * long, Vector3.UP * WINDOW.x, Vector3.RIGHT, random))
	high.append_array(_shatter(Vector3(-ROOM_HALF, WINDOW.y, ROOM_FROM), away * long, Vector3.UP * (ROOM_HIGH - WINDOW.y), Vector3.RIGHT, random))
	var cells := roundi(long / CELL)
	var first := 0
	for i in cells + 1:
		var window := i < cells and i % 6 in [1, 2, 3, 4]
		if window:
			var z := ROOM_FROM - (i + 0.5) * CELL
			for k in 2:
				posts.append(Vector3(-ROOM_HALF - 0.16, (WINDOW.x + WINDOW.y) * 0.5, z + CELL * (0.25 - k * 0.5)))
			for k in 4:
				rails.append(Vector3(-ROOM_HALF - 0.16, lerpf(WINDOW.x + 0.03, WINDOW.y - 0.03, k / 3.0), z))
		if (window or i == cells) and first < i:
			# The wall between two windows ends here.
			var from := Vector3(-ROOM_HALF, WINDOW.x, ROOM_FROM - first * CELL)
			low.append_array(_shatter(from, away * (i - first) * CELL, Vector3.UP * (tiles - WINDOW.x), Vector3.RIGHT, random))
			high.append_array(_shatter(from + Vector3.UP * (tiles - WINDOW.x), away * (i - first) * CELL, Vector3.UP * (WINDOW.y - tiles), Vector3.RIGHT, random))
		if window:
			first = i + 1
	_shards(_room, low, 0.34, 0.007, wall_tile)
	_shards(_room, high, 0.34, 0.009, plaster)
	_boxes(_room, posts, Vector3(0.07, WINDOW.y - WINDOW.x, 0.045), frame)
	_boxes(_room, rails, Vector3(0.06, 0.05, CELL), frame)
	# The ceiling: all of it comes but the pieces that leave the hole.
	var above: Array = []
	for piece: Array in _shatter(Vector3(-ROOM_HALF - 0.2, ROOM_HIGH, ROOM_FROM), Vector3.RIGHT * (ROOM_HALF + 0.2) * 2.0, away * long, Vector3.DOWN, random, HOLE):
		var off: Vector3 = piece[1] - HOLE
		var way := atan2(off.z, off.x)
		if Vector2(off.x / HOLE_REACH.x, off.z / HOLE_REACH.y).length() > 1.0 + 0.16 * sin(way * 3.0 + 0.7) + 0.10 * sin(way * 7.0):
			above.append(piece)
	_shards(_room, above, 0.07, 0.012, ceiling)
	_build_shaft()
	_hang_dust(random)
	# A strip of wood over the line where the tiles end.
	var strip := _surface("Concrete", 1.3, Color(1.55, 1.42, 1.20), true, {"stained": 0.7, "bump": 0.4})
	var sides: Array = []
	for i in cells:
		var z := ROOM_FROM - (i + 0.5) * CELL
		sides.append(Vector3(ROOM_HALF, tiles, z))
		if not i % 6 in [1, 2, 3, 4]:
			sides.append(Vector3(-ROOM_HALF, tiles, z))
	_boxes(_room, sides, Vector3(0.036, 0.058, CELL), strip)
	var ends: Array = []
	for k in 4:
		for side: float in [-1.0, 1.0]:
			ends.append(Vector3(side * (WAY_OUT.x + (ROOM_HALF - WAY_OUT.x) * (k + 0.5) / 4.0), tiles, ROOM_TO + 0.1))
	_boxes(_room, ends, Vector3((ROOM_HALF - WAY_OUT.x) / 4.0, 0.058, 0.036), strip)
	# Bright haze outside the windows.
	var sky := _box(_room, Vector3(-ROOM_HALF - 2.4, 2.4, -8.5), Vector3(0.02, 9.0, 34.0), null, false)
	var haze := _shader(HAZE_SHADER)
	_make_loose(haze)
	sky.material_override = haze
	_room_props.append([sky, 0.5])
	_sun = DirectionalLight3D.new()
	_sun.light_color = DAYLIGHT
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 32.0
	_sun.light_angular_distance = 0.6
	_sun.light_volumetric_fog_energy = 1.6
	_sun.look_at_from_position(Vector3(-6.0, 3.7, 1.5), Vector3.ZERO)
	_room.add_child(_sun)
	_furnish_room()
	var side_wall := Vector3(0.3, 4.0, long + 1.0)
	var middle := (ROOM_FROM + ROOM_TO) * 0.5
	var beside := ROOM_HALF + 0.3 - WAY_OUT.x
	_room_solid = _solid(_room, [
		[Vector3(-ROOM_HALF - 0.1, 2.0, middle), side_wall], [Vector3(ROOM_HALF + 0.1, 2.0, middle), side_wall],
		[Vector3(0.0, 2.0, ROOM_FROM + 0.3), Vector3(6.0, 4.0, 0.6)],
		[Vector3(-WAY_OUT.x - beside * 0.5, 2.0, ROOM_TO), Vector3(beside, 4.0, 0.24)], [Vector3(WAY_OUT.x + beside * 0.5, 2.0, ROOM_TO), Vector3(beside, 4.0, 0.24)],
		[Vector3(1.75, 0.6, -13.6), Vector3(0.7, 1.2, 0.6)],
		[Vector3(-1.38, 0.8, -10.9), Vector3(0.46, 1.6, 0.46)],
		[Vector3(1.55, 0.4, -6.2), Vector3(0.5, 0.8, 0.5)],
		[Vector3(-1.45, 0.3, -14.6), Vector3(0.7, 0.6, 0.6)],
		[Vector3(1.95, 0.2, -16.4), Vector3(0.45, 0.4, 0.4)],
	])
	var way := EDGE_ROLL.normalized()
	var ledge := _solid(_room, [[Vector3(0.0, -0.05, 0.6), Vector3(1.0, 0.1, 1.2)]])
	ledge.collision_layer = BallScript.EDGE_LAYER
	ledge.transform = Transform3D(Basis.looking_at(way), HOLE + EDGE)
	ball = BallScript.new()
	ball.freeze = true
	ball.visible = false
	ball.position = HOLE + EDGE - way * EDGE_RUN + Vector3.UP * DreamBall.RADIUS
	add_child(ball)


## Breaks a rectangle (a corner and its two sides) up by cuts at random, so that big pieces lie among small ones. Every
## piece is [its corners, its middle, the way it faces, how far it reaches, its whole corners, its lapping ones]. Every
## piece also carries its whole outline without the crack, and how far it laps under its neighbours. Round `hole` (if
## given) all of it is small.
func _shatter(corner: Vector3, along: Vector3, up: Vector3, out: Vector3, random: RandomNumberGenerator, hole := Vector3.INF) -> Array:
	var size := Vector2(along.length(), up.length())
	var pieces: Array = []
	var open: Array = [[PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]), _shard_area(random)]]
	while not open.is_empty():
		var next: Array = open.pop_back()
		var shape: PackedVector2Array = next[0]
		var goal: float = next[1]
		var area := 0.0
		var middle := Vector2.ZERO
		for k in shape.size():
			var a := shape[k]
			var b := shape[(k + 1) % shape.size()]
			area += a.cross(b) * 0.5
			middle += (a + b) * a.cross(b) / 6.0
		middle /= area
		if hole.is_finite() and (corner + along * (middle.x / size.x) + up * (middle.y / size.y)).distance_to(hole) < 1.9:
			goal = minf(goal, 0.014)
		if area <= goal or area <= minf(SHARDS.x, goal):
			var points := PackedVector3Array()
			var whole := PackedVector3Array()
			var laps := PackedVector3Array()
			var reach := 0.0
			for at in shape:
				reach = maxf(reach, at.distance_to(middle))
				var inside := at.move_toward(middle, CRACK)
				points.append(corner + along * (inside.x / size.x) + up * (inside.y / size.y))
				whole.append(corner + along * (at.x / size.x) + up * (at.y / size.y))
				var over := (at + (at - middle).normalized() * LAP).clamp(Vector2.ONE * -0.003, size + Vector2.ONE * 0.003)
				laps.append(corner + along * (over.x / size.x) + up * (over.y / size.y))
			pieces.append([points, corner + along * (middle.x / size.x) + up * (middle.y / size.y), out, reach, whole, laps])
			continue
		# Cut across the longest way, never quite square and never quite in the middle.
		var far := Vector2.ZERO
		for a in shape:
			for b in shape:
				if a.distance_squared_to(b) > far.length_squared():
					far = b - a
		var across := far.normalized().rotated(random.randf_range(-0.75, 0.75))
		var through := middle + far * random.randf_range(-0.20, 0.20)
		for s: float in [-1.0, 1.0]:
			var half := PackedVector2Array()
			for k in shape.size():
				var a := shape[k]
				var b := shape[(k + 1) % shape.size()]
				var da := (a - through).dot(across) * s
				var db := (b - through).dot(across) * s
				if da >= 0.0:
					half.append(a)
				if (da >= 0.0) != (db >= 0.0):
					half.append(a.lerp(b, da / (da - db)))
			if half.size() > 2:
				# Now and then a part of it breaks to its own size.
				open.append([half, _shard_area(random) if area > 2.0 or random.randf() < 0.35 else goal])
	return pieces


func _shard_area(random: RandomNumberGenerator) -> float:
	return SHARDS.x * pow(SHARDS.y / SHARDS.x, pow(random.randf(), 0.62))


## The pieces of one material as one mesh: each `thick`, its face up to `uneven` out of line, its rim broken off. Once a
## piece rests (`dream_surface`), its face moves into line and grows to its whole outline, and the rim laps under the next
## ones: what is left is one plain wall.
func _shards(parent: Node3D, pieces: Array, thick: float, uneven: float, material: ShaderMaterial, shadow := true) -> void:
	if pieces.is_empty():
		return
	material.set_shader_parameter("shards", true)
	var random := RandomNumberGenerator.new()
	random.seed = pieces.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var custom := PackedFloat32Array()
	var closing := PackedVector3Array()
	var rim := 0.007
	for piece: Array in pieces:
		var points: PackedVector3Array = piece[0]
		var whole: PackedVector3Array = piece[4]
		var laps: PackedVector3Array = piece[5]
		var out: Vector3 = piece[2]
		var middle: Vector3 = piece[1]
		var lift := out * random.randf_range(-uneven, uneven)
		var count := points.size()
		var first := verts.size()
		var face := PackedVector3Array()
		var edge := PackedVector3Array()
		var back := PackedVector3Array()
		var goes := {}
		for k in count:
			var at := points[k]
			face.append(at.move_toward(middle, rim) + lift)
			edge.append(at - out * rim * 0.8 + lift)
			back.append(at.move_toward(middle, thick * 0.12) - out * thick + lift)
			goes[face[k]] = whole[k] - face[k]
			goes[edge[k]] = laps[k] - out * 0.004 - edge[k]
		for k in range(1, count - 1):
			_triangle(verts, normals, uvs, face[0], face[k], face[k + 1], out, 0.0)
			_triangle(verts, normals, uvs, back[0], back[k], back[k + 1], -out, 1.0)
		for k in count:
			var n := (k + 1) % count
			var side := (points[n] - points[k]).cross(out).normalized()
			if side.dot(points[k] - middle) < 0.0:
				side = -side
			var slant := (out * 1.3 + side).normalized()
			_triangle(verts, normals, uvs, face[k], face[n], edge[n], slant, 1.0, 1.0)
			_triangle(verts, normals, uvs, face[k], edge[n], edge[k], slant, 1.0, 1.0)
			_triangle(verts, normals, uvs, edge[k], edge[n], back[n], side, 1.0)
			_triangle(verts, normals, uvs, edge[k], back[n], back[k], side, 1.0)
		for k in verts.size() - first:
			custom.append_array(PackedFloat32Array([middle.x, middle.y, middle.z, float(piece[3])]))
			closing.append(goes.get(verts[first + k], Vector3.ZERO))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_CUSTOM1] = closing.to_byte_array().to_float32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.custom_aabb = _room_bounds()
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _triangle(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, broken: float, closes := 0.0) -> void:
	# Godot's front faces run clockwise.
	if (b - a).cross(c - a).dot(normal) > 0.0:
		verts.append_array(PackedVector3Array([a, c, b]))
	else:
		verts.append_array(PackedVector3Array([a, b, c]))
	for k in 3:
		normals.append(normal)
		uvs.append(Vector2(broken, closes))


func _room_bounds() -> AABB:
	return AABB(Vector3(-14.0, -10.0, ROOM_TO - 12.0), Vector3(28.0, 26.0, 48.0))


## The light that falls through the hole, and the bright haze above it.
func _build_shaft() -> void:
	var above := _box(_room, HOLE + Vector3(0.0, 1.1, 0.0), Vector3(7.0, 0.02, 7.0), null, false)
	var haze := _shader(HAZE_SHADER)
	_make_loose(haze)
	above.material_override = haze
	_shaft = SpotLight3D.new()
	_shaft.light_color = Color(1.0, 0.97, 0.88)
	_shaft.light_energy = 0.0
	_shaft.spot_range = 13.0
	_shaft.spot_angle = 15.0
	_shaft.spot_angle_attenuation = 0.35
	_shaft.spot_attenuation = 0.25
	_shaft.light_size = 0.05
	_shaft.shadow_enabled = true
	_shaft.light_volumetric_fog_energy = 2.6
	_shaft.position = HOLE + Vector3(0.35, 6.0, 0.25)
	_room.add_child(_shaft)
	_shaft.look_at(HOLE, Vector3.BACK)


## Dust, crumbs of plaster and small stones hang in the room's air; under the hole they are thicker and bigger.
func _hang_dust(random: RandomNumberGenerator) -> void:
	var dust := _shader(DUST_SHADER)
	_make_loose(dust)
	_drifting.append(dust)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var motes := PackedFloat32Array()
	for n in 2600:
		var at := Vector3(random.randf_range(-2.5, 2.5), random.randf_range(0.05, 3.6), random.randf_range(ROOM_TO + 0.2, ROOM_FROM))
		motes.append_array(PackedFloat32Array([1.0, 0.0, 0.0, at.x, 0.0, 1.0, 0.0, at.y, 0.0, 0.0, 1.0, at.z, random.randf(), random.randf(), random.randf(), random.randf_range(0.35, 1.0)]))
	_room.add_child(_tufts_node(motes, quad, dust, _room_bounds()))
	var grit := _shader(GRIT_SHADER)
	_make_loose(grit)
	_drifting.append(grit)
	grit.set_shader_parameter("grain_map", load(SURFACES % ["Concrete", "base"]))
	for kind in 3:
		var stones := PackedFloat32Array()
		for n in [260, 170, 46][kind]:
			var size: float = [random.randf_range(0.003, 0.009), random.randf_range(0.009, 0.022), random.randf_range(0.022, 0.060)][kind]
			var at := Vector3(random.randf_range(-2.45, 2.45), random.randf_range(0.15, 3.5), random.randf_range(ROOM_TO + 0.4, ROOM_FROM - 0.6))
			if n % 3 == 0 or kind == 2:
				# What came down out of the hole, and stopped.
				var way := random.randf_range(0.0, TAU)
				var far := sqrt(random.randf()) * 1.5
				at = Vector3(HOLE.x + cos(way) * far, lerpf(3.6, 0.5, pow(random.randf(), 1.5)), HOLE.z + sin(way) * far * 1.3)
			var squash := Vector3(size, size * random.randf_range(0.6, 1.0), size * random.randf_range(0.7, 1.2))
			stones.append_array(PackedFloat32Array([squash.x, 0.0, 0.0, at.x, 0.0, squash.y, 0.0, at.y, 0.0, 0.0, squash.z, at.z, random.randf(), random.randf(), random.randf(), 0.0]))
		var node := _tufts_node(stones, _stone_mesh(kind), grit, _room_bounds())
		if kind == 2:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_room.add_child(node)


## A broken lump about 1 across.
func _stone_mesh(seed_value: int) -> Mesh:
	var random := RandomNumberGenerator.new()
	random.seed = 31 + seed_value
	var points := PackedVector3Array()
	for n in 18:
		var y := 1.0 - 2.0 * (n + 0.5) / 18.0
		var way := n * 2.39996
		points.append(Vector3(cos(way) * sqrt(1.0 - y * y), y, sin(way) * sqrt(1.0 - y * y)) * random.randf_range(0.36, 0.58))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Every triangle with all the other points behind it is a face of the hull.
	for a in points.size():
		for b in range(a + 1, points.size()):
			for c in range(b + 1, points.size()):
				var normal := (points[b] - points[a]).cross(points[c] - points[a]).normalized()
				var ahead := 0
				var behind := 0
				for k in points.size():
					if k == a or k == b or k == c:
						continue
					if (points[k] - points[a]).dot(normal) > 0.0:
						ahead += 1
					else:
						behind += 1
				if ahead > 0 and behind > 0:
					continue
				var out := normal if ahead == 0 else -normal
				var face := [points[a], points[b], points[c]] if ahead > 0 else [points[a], points[c], points[b]]
				for at: Vector3 in face:
					tool.set_normal(out)
					tool.add_vertex(at)
	return tool.commit()


## The basement's own things have drifted in here, and a plaster bust that was never there: each is [node, when it comes,
## its place, its turn, whether it floats].
func _furnish_room() -> void:
	var television := _basement.find_child("Prop_CRT_TV", true, false).duplicate() as Node3D
	_room.add_child(television)
	var leg := StandardMaterial3D.new()
	leg.albedo_color = Color(0.10, 0.065, 0.04)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.15, 0.15]:
			_box(television, Vector3(x, -0.40, z), Vector3(0.025, 0.78, 0.025), leg)
	_room_props.append([television, 2.2, Vector3(1.75, 0.80, -13.6), Vector3(0.0, deg_to_rad(-28.0), 0.0), false])
	_tune_out(television)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i in 7:
		var chair := _thing(_room, "Prop_Windsor_A" if i % 2 else "Prop_Windsor_B", true)
		# None of them under the hole: nothing may stand between it and the ball.
		var place := Vector3(random.randf_range(-1.9, 1.9), random.randf_range(2.1, 2.9), -4.6 - i * 2.1)
		if absf(place.z - HOLE.z) < 1.6:
			place.x = -1.75 if place.x < HOLE.x else 1.85
		var turn := Vector3(random.randf_range(-2.0, 2.0), random.randf_range(-3.0, 3.0), random.randf_range(-2.0, 2.0))
		_room_props.append([chair, 1.1 + i * 0.3, place, turn, true])
	for spec: Array in [
		["Prop_TealChair", Vector3(1.55, 0.0, -6.2), Vector3(0.0, -0.9, 0.0), false, 1.5],
		["Prop_ChildTable", Vector3(-1.45, 0.0, -14.6), Vector3(0.0, 0.5, 0.0), false, 2.4],
		["Prop_Box_Rear", Vector3(1.95, 0.0, -16.4), Vector3(0.0, 0.4, 0.0), false, 2.7],
		["Prop_Box_UnderStairs", Vector3(-1.2, 1.55, -12.4), Vector3(0.5, 1.1, 0.3), true, 2.3],
		["Prop_Frame_Rear", Vector3(1.3, 2.0, -8.0), Vector3(0.25, -1.1, 0.35), true, 1.9],
		["Prop_Frame_Partition", Vector3(-1.5, 1.75, -16.6), Vector3(0.1, 0.7, -0.3), true, 2.8],
		["Prop_Ledger", Vector3(0.9, 1.35, -11.6), Vector3(0.6, 0.4, 0.5), true, 2.1],
		["Prop_Cup", Vector3(-0.55, 1.2, -7.2), Vector3(0.5, 0.2, 0.9), true, 1.7],
	]:
		_room_props.append([_thing(_room, spec[0], spec[3]), spec[4], spec[1], spec[2], spec[3]])
	_room_props.append([_build_bust(), 1.9, Vector3(-1.38, 0.0, -10.9), Vector3(0.0, deg_to_rad(24.0), 0.0), false])


## A copy of one of the basement's things, its foot at the origin, or its middle for one that floats.
func _thing(parent: Node3D, named: String, by_the_middle: bool) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	var thing := _basement.find_child(named, true, false).duplicate() as Node3D
	holder.add_child(thing)
	thing.transform = Transform3D(thing.transform.basis, Vector3.ZERO)
	var bounds := AABB()
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var way := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != holder:
			way = node.transform * way
			node = node.get_parent() as Node3D
		var own := way * mesh.mesh.get_aabb()
		bounds = own if bounds.size == Vector3.ZERO else bounds.merge(own)
	var middle := bounds.get_center()
	thing.position = -Vector3(middle.x, middle.y if by_the_middle else bounds.position.y, middle.z)
	return holder


## Hangs one of the hall's things in `parent`; `own`, the number it sets off by, is the caller's to give.
func _adrift(parent: Node3D, kind: String, place: Vector3, turn: Vector3, size: float, extra := 0.0, drift := Vector3.ZERO) -> Adrift:
	var thing := Adrift.new()
	thing.node = Node3D.new()
	thing.place = place
	thing.turn = turn
	thing.size = size
	thing.extra = extra
	thing.drift = drift
	if kind == "Bust":
		_float_bust(thing)
	else:
		var node := MeshInstance3D.new()
		node.mesh = _whole(kind)
		thing.node.add_child(node)
		thing.reach = node.mesh.get_aabb().size.length() * 0.5 * size
	parent.add_child(thing.node)
	return thing


## A bust round its own middle, and the piece that broke off its skull beside it.
func _float_bust(thing: Adrift) -> void:
	if _bust.is_empty():
		var model := (load(BUST) as PackedScene).instantiate()
		for part: String in ["Bust_Body", "Bust_Skull"]:
			_bust.append((model.find_child(part, true, false) as MeshInstance3D).mesh)
		model.free()
	# The bigger the bust, the oftener its grain repeats on it.
	var grade := ceili(thing.size)
	if not _pale.has(grade):
		_pale[grade] = _plaster(2.2 * grade / 1.2)
		_pale[grade].emission_enabled = true
		_pale[grade].emission = Color(0.55, 0.66, 0.68)
	var plaster: StandardMaterial3D = _pale[grade]
	var middle := _bust[0].get_aabb().get_center()
	for mesh in _bust:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = plaster
		node.position = -middle
		thing.node.add_child(node)
	var skull := thing.node.get_child(1) as Node3D
	skull.basis = Basis.from_euler(Vector3(0.10, 0.06, 0.16))
	skull.position = SKULL - middle + Vector3(-0.012, 0.055, 0.0) - skull.basis * SKULL
	thing.reach = 0.30 * thing.size
	thing.looks = true
	thing.past = thing.turn.y


## One of the basement's things as a single mesh round its own middle, a surface for each of its materials: dozens of them
## hang in the hall, and each is made of many small parts.
func _whole(kind: String) -> Mesh:
	if _wholes.has(kind):
		return _wholes[kind]
	var parts: Array = []
	match kind:
		"Clock":
			parts = _clock_parts()
		"Door":
			parts = _parts_of(_basement.find_child("ExitDoorPivot", true, false) as Node3D)
		"Lamp":
			parts = _parts_of(_basement.find_child("Prop_CeilingLamp_Main", true, false) as Node3D)
			var globe := _basement.find_child("Main_OpalGlobe", true, false) as MeshInstance3D
			var away := (_basement.find_child("Prop_CeilingLamp_Main", true, false) as Node3D).position
			# Out here it hangs on no wire: its glass is only white.
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.90, 0.88, 0.82)
			glass.roughness = 0.30
			parts.append([globe.mesh, Transform3D(globe.transform.basis, globe.position - away), glass])
		"Stairs":
			for step in range(2, 10):
				for part: String in ["Carpet_Tread_%02d", "Carpet_Riser_%02d"]:
					var node := _basement.find_child(part % step, true, false) as MeshInstance3D
					parts.append([node.mesh, node.transform, null])
		_:
			parts = _parts_of(_basement.find_child(kind, true, false) as Node3D)
	var tools := {}
	for part: Array in parts:
		var mesh: Mesh = part[0]
		for surface in mesh.get_surface_count():
			var material: Material = part[2] if part[2] != null else mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
			(tools[material] as SurfaceTool).append_from(mesh, surface, part[1])
	var rough := ArrayMesh.new()
	for material: Material in tools:
		(tools[material] as SurfaceTool).commit(rough)
	var middle := Transform3D(Basis.IDENTITY, -rough.get_aabb().get_center())
	var whole := ArrayMesh.new()
	for surface in rough.get_surface_count():
		var tool := SurfaceTool.new()
		tool.append_from(rough, surface, middle)
		tool.set_material(tools.keys()[surface])
		tool.commit(whole)
	_wholes[kind] = whole
	return whole


## The meshes of one of the basement's things: [mesh, where it is in the thing, its own material or nothing].
func _parts_of(thing: Node3D) -> Array:
	var out: Array = []
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var way := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != thing:
			way = node.transform * way
			node = node.get_parent() as Node3D
		var material: Material = mesh.material_override
		if mesh.name.contains("Screen_Video"):
			if _static == null:
				_static = _shader(STATIC_SHADER)
			material = _static
		out.append([mesh.mesh, Transform3D(thing.transform.basis, Vector3.ZERO) * way, material])
	return out


## The basement's wall clock (`ChapterOneStage` builds the same one), here with a face on both sides and its hours marked.
func _clock_parts() -> Array:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = ChapterOneStage.CLOCK_RIM_COLOR
	dark.roughness = 0.6
	var pale := StandardMaterial3D.new()
	pale.albedo_color = ChapterOneStage.CLOCK_FACE_COLOR
	pale.roughness = 0.7
	var wide := ChapterOneStage.CLOCK_RADIUS
	var out: Array = []
	for disc: Array in [[1.0, 0.05, dark], [0.88, 0.056, pale]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = wide * float(disc[0])
		mesh.bottom_radius = mesh.top_radius
		mesh.height = disc[1]
		mesh.rings = 1
		out.append([mesh, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), disc[2]])
	# How far round, from where to where along the radius, and how broad: the hours, then the two hands.
	var marks: Array = []
	for hour in 12:
		marks.append([hour * 30.0, 0.70, 0.82, 0.010 if hour % 3 == 0 else 0.005])
	marks.append([0.0, -0.06, 0.65, 0.012])
	marks.append([125.0, -0.06, 0.44, 0.012])
	for side: float in [0.0, PI]:
		var about := Basis(Vector3.UP, side)
		for mark: Array in marks:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(mark[3], wide * (float(mark[2]) - float(mark[1])), 0.004)
			var way := about * Basis(Vector3.BACK, -deg_to_rad(float(mark[0])))
			out.append([mesh, Transform3D(way, way * Vector3(0.0, wide * (float(mark[1]) + float(mark[2])) * 0.5, 0.030)), dark])
	return out


## A television shows nothing but static here.
func _tune_out(television: Node3D) -> void:
	var screen := television.find_child("*Screen_Video*", true, false) as MeshInstance3D
	if screen != null:
		screen.material_override = _shader(STATIC_SHADER)


## What the busts are made of; `fine` is how often its grain repeats on a metre.
func _plaster(fine: float) -> StandardMaterial3D:
	var plaster := StandardMaterial3D.new()
	plaster.vertex_color_use_as_albedo = true
	plaster.roughness = 0.82
	plaster.metallic_specular = 0.35
	plaster.normal_enabled = true
	plaster.normal_texture = load(SURFACES % ["Concrete", "normal"])
	plaster.normal_scale = 0.25
	plaster.uv1_triplanar = true
	plaster.uv1_scale = Vector3.ONE * fine
	return plaster


## The bust on its pedestal. It looks at whoever comes in.
func _build_bust() -> Node3D:
	var holder := Node3D.new()
	_room.add_child(holder)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load(SURFACES % ["Concrete", "base"])
	stone.normal_enabled = true
	stone.normal_texture = load(SURFACES % ["Concrete", "normal"])
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.8
	stone.albedo_color = Color(2.2, 2.15, 1.95)
	stone.roughness = 0.9
	for slab: Array in [[0.04, Vector3(0.46, 0.08, 0.46)], [0.10, Vector3(0.40, 0.04, 0.40)], [0.52, Vector3(0.34, 0.80, 0.34)], [0.94, Vector3(0.40, 0.04, 0.40)], [0.985, Vector3(0.45, 0.05, 0.45)]]:
		_box(holder, Vector3(0.0, slab[0], 0.0), slab[1], stone)
	var bust := (load(BUST) as PackedScene).instantiate() as Node3D
	holder.add_child(bust)
	bust.position.y = 1.01
	bust.rotation.y = PI
	bust.scale = Vector3.ONE * 1.2
	var plaster := _plaster(2.2)
	for part: MeshInstance3D in bust.find_children("*", "MeshInstance3D", true, false):
		part.material_override = plaster
	_skull = bust.find_child("Bust_Skull", true, false) as Node3D
	return holder


## Each tuft belongs to the piece of floor it stands on, and flies in with it.
func _grow_room_lawn(floors: Array) -> void:
	var material := _shader(GRASS_SHADER)
	_make_loose(material)
	material.set_shader_parameter("wind", 0.35)
	var petals := _shader(GRASS_SHADER)
	_make_loose(petals)
	petals.set_shader_parameter("flower", true)
	petals.set_shader_parameter("wind", 0.35)
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var buffer := PackedFloat32Array()
	var flowers := PackedFloat32Array()
	for piece: Array in floors:
		var shape := PackedVector2Array()
		var low := Vector2(1.0e3, 1.0e3)
		var high := -low
		for at: Vector3 in piece[0]:
			shape.append(Vector2(at.x, at.z))
			low = low.min(shape[-1])
			high = high.max(shape[-1])
		var middle: Vector3 = piece[1]
		var space := (high.x - low.x) * (high.y - low.y)
		for n in roundi(space * 175.0):
			var at := Vector2(random.randf_range(low.x, high.x), random.randf_range(low.y, high.y))
			var thick := _room_lawn(at.x, at.y)
			if random.randf() > thick or absf(at.x) > ROOM_HALF - 0.03 or at.y < ROOM_TO + 0.2 or not Geometry2D.is_point_in_polygon(at, shape):
				continue
			_tuft(buffer, Vector3(at.x, 0.0, at.y), random, lerpf(0.50, 1.20, thick * random.randf_range(0.6, 1.0)), 1.0, PackedFloat32Array([middle.x, middle.y, middle.z, float(piece[3])]))
		for n in roundi(space * 46.0):
			var at := Vector2(random.randf_range(low.x, high.x), random.randf_range(low.y, high.y))
			if random.randf() > _room_lawn(at.x, at.y) * _flowers_at(at) or absf(at.x) > ROOM_HALF - 0.05 or at.y < ROOM_TO + 0.3 or not Geometry2D.is_point_in_polygon(at, shape):
				continue
			_tuft(flowers, Vector3(at.x, 0.0, at.y), random, 1.25, 1.5, PackedFloat32Array([middle.x, middle.y, middle.z, float(piece[3])]), _flower_kind(at))
	_room.add_child(_tufts_node(buffer, _tuft_mesh(false), material, _room_bounds(), true))
	_room.add_child(_tufts_node(flowers, _flower_mesh(), petals, _room_bounds(), true))


## The lawn lies in drifts and lets the tiles show between them.
func _room_lawn(x: float, z: float) -> float:
	var drift := sin(x * 1.7 + 0.6) * sin(z * 0.9) + 0.6 * sin(x * 3.1 - z * 1.6) + 0.5 * sin(z * 2.3 + 1.0)
	var lit := exp(-Vector2(x - HOLE.x, (z - HOLE.z) * 0.8).length_squared() * 0.9)
	return clampf(0.84 + drift * 0.34 + absf(x) * 0.10 + lit * 0.25, 0.0, 1.0)


## Flowers stand together in drifts of their own, thickest where the light falls in.
func _flowers_at(at: Vector2) -> float:
	var drift := sin(at.x * 2.3 + at.y * 1.1) * sin(at.y * 1.7 - at.x * 0.8 + 2.0) + 0.5 * sin(at.x * 5.1 + 1.0) * sin(at.y * 4.3)
	var lit := exp(-Vector2(at.x - HOLE.x, (at.y - HOLE.z) * 0.8).length_squared() * 0.5)
	return clampf(0.10 + smoothstep(0.15, 0.9, drift) * 0.75 + lit * 0.45, 0.0, 1.0)


## Which flower grows at a place (0..1, `dream_grass` gives each its colour): one kind to a drift, with strays.
func _flower_kind(at: Vector2) -> float:
	return fposmod(0.5 + 0.5 * sin(at.x * 0.9 + at.y * 0.63 + 0.4) + 0.5 * sin(at.y * 0.37) , 1.0)


func _build_passage() -> void:
	_passage = Node3D.new()
	add_child(_passage)
	var wall := _surface("WallTile", 1.6, Color(0.92, 0.98, 0.98), false, {"stained": 1.0, "wet": 0.45})
	var ground := _surface("FloorTile", 1.6, Color(0.85, 0.9, 0.9), false, {"stained": 0.8, "wet": 1.0})
	var concrete := _surface("Concrete", 2.4, Color(0.95, 0.97, 0.95), false, {"stained": 0.9, "wet": 0.4})
	var middle := (PASSAGE_FROM + PASSAGE_TO) * 0.5
	var long := PASSAGE_FROM - PASSAGE_TO
	for side: float in [-1.0, 1.0]:
		_box(_passage, Vector3(side * (PASSAGE_HALF + 0.1), PASSAGE_HIGH * 0.5, middle), Vector3(0.2, PASSAGE_HIGH, long), wall)
	_box(_passage, Vector3(0.0, -0.1, middle), Vector3(2.4, 0.2, long), ground)
	_box(_passage, Vector3(0.0, PASSAGE_HIGH + 0.1, middle), Vector3(2.4, 0.2, long), concrete)
	var solid: Array = [
		[Vector3(-PASSAGE_HALF - 0.1, 1.5, middle), Vector3(0.2, 3.0, long)],
		[Vector3(PASSAGE_HALF + 0.1, 1.5, middle), Vector3(0.2, 3.0, long)],
	]
	# Doorway within doorway.
	for z: float in ARCHES + [PASSAGE_TO + 0.14]:
		for side: float in [-1.0, 1.0]:
			_box(_passage, Vector3(side * 0.76, PASSAGE_HIGH * 0.5, z), Vector3(0.36, PASSAGE_HIGH, 0.28), concrete)
			solid.append([Vector3(side * 0.76, 1.5, z), Vector3(0.36, 3.0, 0.28)])
		_box(_passage, Vector3(0.0, PASSAGE_HIGH - 0.06, z), Vector3(1.2, 0.12, 0.28), concrete)
	# Pipes along the ceiling.
	var rust := _surface("Concrete", 0.9, Color(0.72, 0.50, 0.38), false, {"stained": 1.0, "metal": 0.35})
	for spec: Array in [[-0.80, 1.93, 0.045], [-0.69, 1.97, 0.026]]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = spec[2]
		pipe.bottom_radius = spec[2]
		pipe.height = long
		pipe.radial_segments = 12
		var node := MeshInstance3D.new()
		node.mesh = pipe
		node.material_override = rust
		node.position = Vector3(spec[0], spec[1], middle)
		node.rotation_degrees.x = 90.0
		_passage.add_child(node)
	for i in TUBES.size():
		var glass := _surface("Concrete", 2.0, Color(1.5, 1.5, 1.5), false, {"glow": LAMP, "bump": 0.0, "stained": 0.3})
		_box(_passage, Vector3(0.12, PASSAGE_HIGH - 0.045, TUBES[i]), Vector3(0.045, 0.035, 0.95), glass, false)
		_box(_passage, Vector3(0.12, PASSAGE_HIGH - 0.012, TUBES[i]), Vector3(0.12, 0.03, 1.05), concrete, false)
		var light := OmniLight3D.new()
		light.light_color = LAMP
		light.omni_range = 4.6
		light.omni_attenuation = 1.3
		light.light_size = 0.12
		light.shadow_enabled = true
		light.shadow_bias = 0.04
		light.light_volumetric_fog_energy = 1.5
		light.position = Vector3(0.12, PASSAGE_HIGH - 0.16, TUBES[i])
		_passage.add_child(light)
		_tubes.append([light, glass, [0.36, 0.28, 0.34, 0.16][i]])
	# The hall's front wall, seen from its first steps.
	var solid_body := _solid(_passage, solid)
	solid_body.name = "PassageWalls"


# --- The great hall ---


func _build_hall() -> void:
	_hall = Node3D.new()
	add_child(_hall)
	_wood = Node3D.new()
	_hall.add_child(_wood)
	_bays_node = Node3D.new()
	_hall.add_child(_bays_node)
	var image := GROUND.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	_mask_size = image.get_width()
	_mask = image.get_data()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(320.0, 320.0)
	_ground_material = _shader(GROUND_SHADER)
	for pair: Array in [["base_map", "FloorTile", "base"], ["normal_map", "FloorTile", "normal"], ["orm_map", "FloorTile", "orm"], ["soil_base", "Soil", "base"], ["soil_normal", "Soil", "normal"]]:
		_ground_material.set_shader_parameter(pair[0], load(SURFACES % [pair[1], pair[2]]))
	_ground_material.set_shader_parameter("ground_map", GROUND)
	_ground_material.set_shader_parameter("period", PERIOD)
	_ground_material.set_shader_parameter("origin", ORIGIN)
	_ground = MeshInstance3D.new()
	_ground.mesh = sheet
	_ground.material_override = _ground_material
	_hall.add_child(_ground)
	# The haze closes the hall off before floor and ceiling end.
	var far := SphereMesh.new()
	far.radius = 150.0
	far.height = 300.0
	_distance = StandardMaterial3D.new()
	_distance.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_distance.cull_mode = BaseMaterial3D.CULL_FRONT
	far.material = _distance
	_horizon = MeshInstance3D.new()
	_horizon.mesh = far
	_horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hall.add_child(_horizon)
	_place_lamps()
	_ceiling_material = _shader(CEILING_SHADER)
	_ceiling_material.set_shader_parameter("ground_map", GROUND)
	_ceiling_material.set_shader_parameter("period", PERIOD)
	_ceiling_material.set_shader_parameter("entrance", PASSAGE_TO)
	_ceiling_material.set_shader_parameter("lamp_cell", CHUNK)
	var spots := Image.create(CHUNKS, CHUNKS, false, Image.FORMAT_RGF)
	for j in CHUNKS:
		for i in CHUNKS:
			var at := _lamps[j * CHUNKS + i] / CHUNK
			spots.set_pixel(i, j, Color(at.x, at.y, 0.0))
	_ceiling_material.set_shader_parameter("lamps", ImageTexture.create_from_image(spots))
	_ceiling = MeshInstance3D.new()
	_ceiling.mesh = sheet
	_ceiling.material_override = _ceiling_material
	_ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hall.add_child(_ceiling)
	_tufts = [_tuft_mesh(false), _tuft_mesh(true)]
	_green = [_shader(GRASS_SHADER), _shader(PINE_SHADER), _shader(BARK_SHADER)]
	for tree: ShaderMaterial in [_green[1], _green[2]]:
		_travels(tree)
	_green[1].set_shader_parameter("base_map", load(SURFACES % ["Needles", "base"]))
	_green[1].set_shader_parameter("normal_map", load(SURFACES % ["Needles", "normal"]))
	_green[2].set_shader_parameter("base_map", load(SURFACES % ["Bark", "base"]))
	_green[2].set_shader_parameter("normal_map", load(SURFACES % ["Bark", "normal"]))
	var pines := (load(PINES) as PackedScene).instantiate()
	for kind: String in ["PineA", "PineB", "PineC"]:
		var pine := []
		for part: String in ["_Trunk", "_Needles", "_Far_Trunk", "_Far_Needles"]:
			pine.append((pines.find_child(kind + part, true, false) as MeshInstance3D).mesh)
		_pines.append(pine)
	pines.free()
	_plant_trees()
	_build_remnant()
	# The wood hangs these up as the player walks on, when the basement's model is long gone.
	for kind: Array in ADRIFT:
		if kind[0] != "Bust":
			_whole(kind[0])
	_build_beside()
	_growing = WorkerThreadPool.add_group_task(_grow, CHUNKS * CHUNKS)


## What is left of the passage once the lights are on: its last doorway, standing by itself with the dark in it.
func _build_remnant() -> void:
	_remnant = Node3D.new()
	_hall.add_child(_remnant)
	var wall := _surface("WallTile", 1.6, Color(0.92, 0.98, 0.98), false, {"stained": 1.0, "wet": 0.45})
	var concrete := _surface("Concrete", 2.4, Color(0.95, 0.97, 0.95), false, {"stained": 0.9})
	for side: float in [-1.0, 1.0]:
		_box(_remnant, Vector3(side * 1.05, 1.35, PASSAGE_TO + 0.5), Vector3(0.9, 2.7, 1.0), wall)
	_box(_remnant, Vector3(0.0, 2.38, PASSAGE_TO + 0.5), Vector3(1.2, 0.64, 1.0), concrete)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	_box(_remnant, Vector3(0.0, 1.05, PASSAGE_TO + 0.75), Vector3(1.2, 2.1, 0.4), black)
	var body := _solid(_remnant, [[Vector3(0.0, 1.5, PASSAGE_TO + 0.5), Vector3(3.0, 3.0, 1.0)]])
	body.name = "RemnantBody"
	body.collision_layer = 0
	_remnant_solid = body


## Among the trees beside the door: a wall with a stair that climbs to an opening high up, a pillar and a piece of wall across
## from it, the basement's things in the air, and birds. A few more pillars and walls only run past the player and are gone.
func _build_beside() -> void:
	_beside = Node3D.new()
	_beside.position.z = LIFT_NEAR
	_hall.add_child(_beside)
	var plaster := _pillar_material()
	var black := _surface("Concrete", 4.3, Color(0.03, 0.035, 0.035), false, {"travels": true})
	_travels(black)
	var solid: Array = []
	for part: Array in STRUCTURES:
		var at: Vector2 = part[0]
		var size: Vector2 = part[1]
		_goes(_box(_beside, Vector3(at.x, TALL * 0.5, at.y), Vector3(size.x, TALL, size.y), plaster), at + Vector2(0.0, LIFT_NEAR), part[2])
		solid.append([Vector3(at.x, 2.0, at.y), Vector3(size.x, 4.0, size.y)])
	var wall: Vector2 = STRUCTURES[0][0]
	var number: float = STRUCTURES[0][2]
	var from := wall.y + (STRUCTURES[0][1] as Vector2).y * 0.5 - 0.5
	var steps := 18
	for k in steps:
		var high := 0.21 * (k + 1)
		_goes(_box(_beside, Vector3(wall.x + 1.1, high * 0.5, from - k * 0.34), Vector3(1.4, high, 0.345), plaster), wall + Vector2(0.0, LIFT_NEAR), number)
	var landing := from - steps * 0.34 - 0.55
	_goes(_box(_beside, Vector3(wall.x + 1.1, 0.21 * steps * 0.5, landing), Vector3(1.4, 0.21 * steps, 1.45), plaster), wall + Vector2(0.0, LIFT_NEAR), number)
	_goes(_box(_beside, Vector3(wall.x + 0.41, 0.21 * steps + 1.02, landing), Vector3(0.06, 2.05, 1.0), black, false), wall + Vector2(0.0, LIFT_NEAR), number)
	solid.append([Vector3(wall.x + 1.1, 2.0, (from + landing) * 0.5), Vector3(1.4, 4.0, from - landing + 1.6)])
	_beside_solid = _solid(_beside, solid)
	_beside_solid.collision_layer = 0
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for spec: Array in [
		# Where it ends up from the door, how much farther off than the hall it starts, and where it still drifts to.
		["Prop_Windsor_A", Vector3(-4.4, 4.5, 10.0), 26.0, Vector3(-1.6, 1.4, 2.6)],
		["Prop_CRT_TV", Vector3(4.3, 4.9, 9.4), 34.0, Vector3(2.0, 1.2, 2.2)],
		["Prop_Windsor_B", Vector3(5.3, 2.9, 10.6), 16.0, Vector3(0.8, 2.6, 2.4)],
		["Prop_TealChair", Vector3(-2.7, 3.4, 7.0), 12.0, Vector3(-1.8, 1.0, 1.2)],
		["Prop_Windsor_A", Vector3(3.1, 7.4, 1.5), 20.0, Vector3(0.6, 1.0, 2.0)],
		["Prop_Windsor_B", Vector3(-5.8, 8.2, 1.0), 14.0, Vector3(-1.0, 0.6, 1.4)],
		["Prop_Frame_Partition", Vector3(-1.6, 5.3, 8.6), 30.0, Vector3(-0.8, 1.4, 1.6)],
		["Prop_ChildTable", Vector3(1.7, 4.4, 5.4), 10.0, Vector3(1.4, 1.2, 1.0)],
		["Prop_Box_Rear", Vector3(-1.1, 4.1, 3.6), 24.0, Vector3(0.4, 1.8, 1.4)],
		["Prop_Frame_Rear", Vector3(4.4, 4.3, 3.8), 22.0, Vector3(1.6, 0.8, 1.2)],
		["Prop_Windsor_A", Vector3(9.4, 7.0, 3.6), 18.0, Vector3(1.2, 0.8, 1.6)],
		["Prop_CRT_TV", Vector3(-6.2, 6.4, 4.4), 12.0, Vector3(-0.6, 1.6, 1.0)],
		["Prop_Windsor_B", Vector3(0.4, 9.3, 4.4), 28.0, Vector3(-1.2, 0.6, 2.4)],
	]:
		var turn := Vector3(random.randf_range(-1.6, 1.6), random.randf_range(-3.0, 3.0), random.randf_range(-1.6, 1.6))
		_flotsam.append(_adrift(_beside, spec[0], spec[1], turn, random.randf_range(1.25, 1.7), spec[2], spec[3]))
		_flotsam[-1].own = fposmod(turn.x * 3.7, 1.0)
	# More of them on both sides of the way, and busts: from the door, turn, size, how much farther off they start, drift.
	for spec: Array in ALONG_THE_WAY:
		_flotsam.append(_adrift(_beside, spec[0], spec[1], spec[2], spec[3], spec[4], spec[5]))
		_flotsam[-1].own = fposmod(_flotsam.size() * 0.381966, 1.0)
	for spec: Array in [
		# x, z, width, depth.
		[-5.6, -38.0, 1.1, 1.1], [6.4, -33.0, 0.8, 4.4], [-7.2, -24.0, 0.8, 5.0], [5.2, -19.0, 1.1, 1.1], [-5.0, -11.0, 1.1, 1.1], [7.6, -8.0, 0.8, 4.0],
	]:
		var runner := _box(_hall, Vector3(spec[0], TALL * 0.5, spec[1]), Vector3(spec[2], TALL, spec[3]), plaster)
		_goes(runner, Vector2(spec[0], spec[1]), random.randf())
		_runners.append(runner)
	_birds = _shader(BIRDS_SHADER)
	var flock := PackedFloat32Array()
	for n in 46:
		var size := random.randf_range(0.75, 1.25)
		flock.append_array(PackedFloat32Array([size, 0.0, 0.0, 0.0, 0.0, size, 0.0, 0.0, 0.0, 0.0, size, 0.0, random.randf(), random.randf(), random.randf(), random.randf()]))
	var birds := _tufts_node(flock, _bird_mesh(), _birds, AABB(Vector3(-1000.0, -1.0, -1000.0), Vector3(2000.0, 30.0, 2000.0)))
	_hall.add_child(birds)


## A bird with its wings out, half a metre across, its head towards +z.
func _bird_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(points: Array) -> void:
		for at: Vector3 in points:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(clampf(absf(at.x) / 0.27, 0.0, 1.0), signf(at.x)))
			tool.add_vertex(at)
	for s: float in [-1.0, 1.0]:
		add.call([Vector3(0.0, 0.0, 0.07), Vector3(0.13 * s, 0.0, 0.075), Vector3(0.0, 0.0, -0.05)])
		add.call([Vector3(0.0, 0.0, -0.05), Vector3(0.13 * s, 0.0, 0.075), Vector3(0.12 * s, 0.0, -0.045)])
		add.call([Vector3(0.13 * s, 0.0, 0.075), Vector3(0.27 * s, 0.0, 0.0), Vector3(0.12 * s, 0.0, -0.045)])
	add.call([Vector3(0.0, 0.015, 0.15), Vector3(0.022, 0.0, 0.03), Vector3(-0.022, 0.0, 0.03)])
	add.call([Vector3(0.022, 0.0, 0.03), Vector3(0.035, 0.0, -0.17), Vector3(-0.035, 0.0, -0.17)])
	add.call([Vector3(0.022, 0.0, 0.03), Vector3(-0.035, 0.0, -0.17), Vector3(-0.022, 0.0, 0.03)])
	return tool.commit()


func _place_lamps() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	for j in CHUNKS:
		for i in CHUNKS:
			_lamps.append(Vector2(floorf(random.randf_range(3.0, CHUNK - 3.0)) + 0.5, floorf(random.randf_range(3.0, CHUNK - 3.0)) + 0.5))


## The mask at a place of the hall: lawn, floor height, wear. Bilinear, and it repeats like everything else.
func _mask_at(at: Vector2) -> Vector3:
	var p := (at - ORIGIN) / PERIOD
	var x := fposmod(p.x, 1.0) * _mask_size - 0.5
	var y := fposmod(p.y, 1.0) * _mask_size - 0.5
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var out := Vector3.ZERO
	for corner: Array in [[0, 0, (1.0 - fx) * (1.0 - fy)], [1, 0, fx * (1.0 - fy)], [0, 1, (1.0 - fx) * fy], [1, 1, fx * fy]]:
		var k := (posmod(y0 + corner[1], _mask_size) * _mask_size + posmod(x0 + corner[0], _mask_size)) * 3
		out += Vector3(_mask[k], _mask[k + 1], _mask[k + 2]) * (float(corner[2]) / 255.0)
	return out


## How far a place is from the way that has to stay clear: from the entrance to the elevator, and round both.
func _off_the_way(at: Vector2) -> float:
	# The wood comes past the player on its way: nothing that stands in their path may be as far forward as it has come.
	var y := at.y + PERIOD if at.y < LIFT_NEAR - PERIOD * 0.5 else at.y
	var z := clampf(y, LIFT_NEAR - 1.5, PASSAGE_TO + ROWS_BEFORE * CHUNK + 8.0)
	return Vector2(at.x, y - z).length()


func _plant_trees() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	_trees.resize(CHUNKS * CHUNKS)
	for k in _trees.size():
		_trees[k] = []
	var step := 4.0
	var count := roundi(PERIOD / step)
	var stand := {}
	for j in count:
		for i in count:
			var local := Vector2(i + random.randf_range(0.08, 0.92), j + random.randf_range(0.08, 0.92)) * step
			# ORIGIN is the corner nearest the entrance; the period runs towards -z.
			var at := Vector2(ORIGIN.x + local.x, ORIGIN.y - local.y)
			var near := at
			near.x -= PERIOD * roundf(near.x / PERIOD)
			var clear := _off_the_way(near)
			var keep := random.randf()
			var size := random.randf_range(0.62, 1.02)
			var turn := random.randf_range(0.0, TAU)
			var kind := random.randi() % 3
			var mask := _mask_at(at)
			if clear < 3.6 or _by_the_stair(near) or keep > 0.22 + 0.75 * smoothstep(0.35, 0.7, mask.x) + 0.60 * smoothstep(18.0, 5.0, clear):
				continue
			var chunk := Vector2i(floori(local.x / CHUNK), floori(local.y / CHUNK))
			var corner := Vector2(fposmod(local.x, CHUNK), fposmod(local.y, CHUNK))
			# No gap between a trunk and a pillar that a player could wedge in.
			if _by_a_pillar(chunk, corner):
				continue
			if _by_a_tree(stand, Vector2i(i, j), local, count):
				continue
			stand[Vector2i(i, j)] = local
			_trees[chunk.y * CHUNKS + chunk.x].append([Vector3(corner.x, 0.0, -corner.y), turn, size, kind])


## Whether a place is taken by a wall, the stair or a pillar beside the door, or too close to them to walk between.
func _by_the_stair(at: Vector2) -> bool:
	for part: Array in STRUCTURES:
		var size: Vector2 = part[1]
		if Rect2((part[0] as Vector2) + Vector2(0.0, LIFT_NEAR) - size * 0.5, size).grow(1.6).has_point(at):
			return true
	var wall: Vector2 = STRUCTURES[0][0]
	return Rect2(wall.x, LIFT_NEAR + wall.y - 5.0, 3.4, 10.0).has_point(at)


## Whether a tree already stands too close for a player to walk between; the wood repeats, so its edges are neighbours.
func _by_a_tree(stand: Dictionary, cell: Vector2i, at: Vector2, count: int) -> bool:
	for j in range(-1, 2):
		for i in range(-1, 2):
			var other: Variant = stand.get(Vector2i(posmod(cell.x + i, count), posmod(cell.y + j, count)))
			if other == null:
				continue
			var off := (other as Vector2) - at
			off -= PERIOD * (off / PERIOD).round()
			if off.length() < 1.7:
				return true
	return false


func _by_a_pillar(chunk: Vector2i, at: Vector2) -> bool:
	for side: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		if _pillar(chunk.x + side.x, chunk.y + side.y) and at.distance_to(Vector2(side) * CHUNK) < 2.2:
			return true
	return false


## A concrete pillar stands at every other corner of the chunks.
func _pillar(i: int, j: int) -> bool:
	return posmod(i + j, 2) == 0


## Grows one chunk's lawn (on a worker thread): the tufts for close by and a thinner set for the distance.
func _grow(index: int) -> void:
	var i := index % CHUNKS
	var j := index / CHUNKS
	var random := RandomNumberGenerator.new()
	random.seed = 1000 + index
	var near := PackedFloat32Array()
	var far := PackedFloat32Array()
	for n in 9000:
		var x := random.randf() * CHUNK
		var y := random.randf() * CHUNK
		var at := Vector2(ORIGIN.x + i * CHUNK + x, ORIGIN.y - j * CHUNK - y)
		var mask := _mask_at(at)
		var thick := smoothstep(0.37, 0.50, mask.x + random.randf_range(-0.06, 0.06))
		# Stragglers in the joints, and reeds at the pools' edges.
		thick = maxf(thick, 0.05) * lerpf(1.0, 0.42, smoothstep(0.0, 0.05, _pool_level() - mask.y - smoothstep(0.40, 0.52, mask.x) * 0.16))
		var clear := _off_the_way(Vector2(at.x - PERIOD * roundf(at.x / PERIOD), at.y)) if at.y > LIFT_NEAR - 10.0 else 9.0
		thick *= lerpf(0.10, 1.0, smoothstep(0.5, 2.0, clear))
		if random.randf() > thick:
			continue
		var tall := lerpf(0.85, 2.2, thick * random.randf())
		_tuft(near, Vector3(x, 0.0, -y), random, tall)
		if n % 4 == 0:
			_tuft(far, Vector3(x, 0.0, -y), random, tall * 1.1, 1.7)
	_grown[index] = [near, far]


## One tuft into a MultiMesh buffer: twelve numbers of place, four of the piece it flies with if it does, four of its own.
func _tuft(buffer: PackedFloat32Array, at: Vector3, random: RandomNumberGenerator, tall: float, wide := 1.0, piece := PackedFloat32Array(), kind := -1.0) -> void:
	var yaw := random.randf_range(0.0, TAU)
	var size := random.randf_range(0.8, 1.2) * wide
	var c := cos(yaw) * size
	var s := sin(yaw) * size
	var high := tall * random.randf_range(0.7, 1.25)
	buffer.append_array(PackedFloat32Array([c, 0.0, s, at.x, 0.0, high, 0.0, at.y, -s, 0.0, c, at.z]))
	buffer.append_array(piece)
	var own := random.randf()
	buffer.append_array(PackedFloat32Array([random.randf(), random.randf(), own if kind < 0.0 or own < 0.18 else kind, 0.0]))


func _tufts_node(buffer: PackedFloat32Array, mesh: Mesh, material: Material, bounds: AABB, loose := false) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = loose
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = buffer.size() / (20 if loose else 16)
	if not buffer.is_empty():
		multi.buffer = buffer
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.custom_aabb = bounds
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A handful of blades leaning apart, about a quarter of a metre high.
func _tuft_mesh(far: bool) -> Mesh:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var parts := 1 if far else 3
	for blade in (4 if far else 8):
		var yaw := random.randf_range(0.0, TAU)
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var across := Vector3(-out.z, 0.0, out.x)
		var root := out * random.randf_range(0.0, 0.055) + across * random.randf_range(-0.05, 0.05)
		var tall := random.randf_range(0.14, 0.31)
		var lean := random.randf_range(0.02, 0.16)
		var wide := random.randf_range(0.0032, 0.0060) * (1.9 if far else 1.0)
		var first := verts.size()
		for k in parts + 1:
			var t := float(k) / parts
			var at := root + out * lean * t * t + Vector3.UP * tall * (t - 0.16 * t * t)
			var half := wide * (1.0 - t * t * 0.92)
			var normal := (out * (0.8 - t * 0.2) + Vector3.UP * (0.25 + t * 0.6)).normalized()
			for s: float in [-1.0, 1.0]:
				verts.append(at + across * half * s)
				normals.append(normal)
				uvs.append(Vector2(s * 0.5 + 0.5, t))
		for k in parts:
			var a := first + k * 2
			index.append_array(PackedInt32Array([a, a + 1, a + 3, a, a + 3, a + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A small flower on its stem, about a hand high: five petals round a button.
func _flower_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.018, 0.205, 0.006)
	var add := func(points: Array, part: float, along: float, normal: Vector3) -> void:
		for at: Vector3 in points:
			tool.set_normal(normal)
			tool.set_uv(Vector2(part, along if at.y > 0.02 else 0.0))
			tool.add_vertex(at)
	for way: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var half := way * 0.0016
		add.call([-half, half, top + half, -half, top + half, top - half], 0.0, 0.8, way.cross(Vector3.UP))
	# A leaf or two low on it.
	for k in 2:
		var way := Vector3(cos(k * 2.6 + 0.4), 0.0, sin(k * 2.6 + 0.4))
		var side := Vector3(-way.z, 0.0, way.x) * 0.006
		var low := Vector3(0.0, 0.035 + k * 0.03, 0.0)
		add.call([low, low + way * 0.03 + side + Vector3.UP * 0.02, low + way * 0.055 + Vector3.UP * 0.022], 0.0, 0.3, Vector3.UP)
		add.call([low, low + way * 0.055 + Vector3.UP * 0.022, low + way * 0.03 - side + Vector3.UP * 0.02], 0.0, 0.3, Vector3.UP)
	for k in 5:
		var turn := TAU * k / 5.0
		var way := Vector3(cos(turn), 0.0, sin(turn))
		var side := Vector3(-way.z, 0.0, way.x) * 0.0105
		var lift := Vector3.UP * 0.006
		var a := top + way * 0.004
		var b := top + way * 0.017 + side + lift * 0.7
		var c := top + way * 0.028 + lift
		var d := top + way * 0.017 - side + lift * 0.7
		add.call([a, b, c, a, c, d], 1.0, 1.0, (Vector3.UP - way * 0.3).normalized())
	for k in 6:
		var a := TAU * k / 6.0
		var b := TAU * (k + 1) / 6.0
		add.call([top + Vector3.UP * 0.008, top + Vector3(cos(a), 0.3, sin(a)) * 0.0072, top + Vector3(cos(b), 0.3, sin(b)) * 0.0072], 0.5, 1.0, Vector3.UP)
	return tool.commit()


## Keeps the chunks round the player standing: new ones at the edge of sight, out of the fog's reach, a few a frame.
func _stream() -> void:
	if _growing != -1:
		WorkerThreadPool.wait_for_group_task_completion(_growing)
		_growing = -1
	var standing := _show_two > STANDS
	# Until the passage is gone no lamp may hang where it is.
	_keep(_bays, 0 if _show_two < 0.6 else -1000000, _build_bay)
	_keep(_chunks, -1000000 if standing else -ROWS_BEFORE, _build_chunk)
	# The trees that end up here are still this far off.
	var to_come := Vector3(_player.x, 0.0, _player.z + FAR * _journey(0.5).x)
	for key: Vector2i in _chunks:
		var chunk: Dictionary = _chunks[key]
		var away := _chunk_distance(key, _player)
		(chunk["lawn"][0] as Node3D).visible = away < FULL_GRASS
		(chunk["lawn"][1] as Node3D).visible = away >= FULL_GRASS
		(chunk["body"] as StaticBody3D).collision_layer = 1 if standing and away < CHUNK else 0
		var close := _chunk_distance(key, to_come) < FULL_GRASS
		if chunk["close"] == int(close):
			continue
		# Only when it changes: setting it makes every lamp near by draw its shadows again.
		chunk["close"] = int(close)
		for node: Node3D in chunk["near"]:
			node.visible = close
		for node: GeometryInstance3D in chunk["far"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if close else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Builds what is missing of `kept` within sight of the player, the nearest first, and lets go of what has fallen out of it.
## Nothing stands in rows below `first_row`.
func _keep(kept: Dictionary, first_row: int, build_one: Callable) -> void:
	var low := Vector2i(floori((_player.x - SIGHT - ORIGIN.x) / CHUNK), maxi(first_row, floori((ORIGIN.y - _player.z - SIGHT) / CHUNK)))
	var high := Vector2i(floori((_player.x + SIGHT - ORIGIN.x) / CHUNK), floori((ORIGIN.y - _player.z + SIGHT) / CHUNK))
	for n in 2:
		var best := Vector2i.ZERO
		var least := SIGHT
		for j in range(low.y, high.y + 1):
			for i in range(low.x, high.x + 1):
				var key := Vector2i(i, j)
				if kept.has(key):
					continue
				var away := _chunk_distance(key, _player)
				if away < least:
					least = away
					best = key
		if least >= SIGHT:
			break
		kept[best] = build_one.call(best)
	for key: Vector2i in kept.keys():
		if _chunk_distance(key, _player) <= SIGHT + CHUNK * 0.75:
			continue
		for light: SpotLight3D in kept[key]["lights"]:
			_hall_lights.erase(light)
		(kept[key]["node"] as Node3D).queue_free()
		kept.erase(key)


## How far a chunk is from a place.
func _chunk_distance(key: Vector2i, from: Vector3) -> float:
	var low := Vector2(ORIGIN.x + key.x * CHUNK, ORIGIN.y - (key.y + 1) * CHUNK)
	var high := low + Vector2(CHUNK, CHUNK)
	var dx := maxf(maxf(low.x - from.x, from.x - high.x), 0.0)
	var dz := maxf(maxf(low.y - from.z, from.z - high.y), 0.0)
	return Vector2(dx, dz).length()


## A square of the wood: its lawn, its trees and at some corners a pillar.
func _build_chunk(key: Vector2i) -> Dictionary:
	var i := posmod(key.x, CHUNKS)
	var j := posmod(key.y, CHUNKS)
	var index := j * CHUNKS + i
	var node := Node3D.new()
	node.position = Vector3(ORIGIN.x + key.x * CHUNK, 0.0, ORIGIN.y - key.y * CHUNK)
	_wood.add_child(node)
	var bounds := AABB(Vector3(-3.0, -0.5, -CHUNK - 3.0), Vector3(CHUNK + 6.0, 15.0, CHUNK + 6.0))
	var chunk := {"node": node, "lawn": [], "near": [], "far": [], "coming": [], "close": -1, "lights": [], "body": null, "adrift": _hang_up(node, index)}
	for far in 2:
		var lawn := _tufts_node(_grown[index][far], _tufts[far], _green[0], bounds)
		node.add_child(lawn)
		chunk["lawn"].append(lawn)
	var body := StaticBody3D.new()
	body.collision_layer = 0
	for kind in _pines.size():
		var places: Array = []
		for tree: Array in _trees[index]:
			if tree[3] != kind:
				continue
			places.append(Transform3D(Basis(Vector3.UP, tree[1]).scaled(Vector3.ONE * float(tree[2])), tree[0]))
			var trunk := CylinderShape3D.new()
			trunk.radius = 0.24
			trunk.height = 4.0
			var collision := CollisionShape3D.new()
			collision.shape = trunk
			collision.position = (tree[0] as Vector3) + Vector3(0.0, 2.0, 0.0)
			body.add_child(collision)
		if places.is_empty():
			continue
		for part in 4:
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = _pines[kind][part]
			multi.instance_count = places.size()
			for n in places.size():
				multi.set_instance_transform(n, places[n])
			var trees := MultiMeshInstance3D.new()
			trees.multimesh = multi
			trees.material_override = _green[2 if part % 2 == 0 else 1]
			trees.set_meta("bounds", bounds)
			trees.set_meta("across", Vector2(node.position.x, node.position.x + CHUNK))
			trees.set_meta("numbers", Vector2(0.0, 1.0))
			trees.custom_aabb = bounds if _settled else _bounds_now(trees)
			# Close by, the plain far tree throws the shadow for the full one.
			trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if part < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.add_child(trees)
			chunk["near" if part < 2 else "far"].append(trees)
			chunk["coming"].append(trees)
	if _pillar(key.x, key.y):
		var number := fposmod(sin(key.x * 12.9898 + key.y * 78.233) * 43758.5453, 1.0)
		var pillar := _goes(_box(node, Vector3(0.0, TALL * 0.5, 0.0), Vector3(1.1, TALL, 1.1), _pillar_material()), Vector2(node.position.x, node.position.z), number)
		chunk["coming"].append(pillar)
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.1, 4.0, 1.1)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = 2.0
		body.add_child(collision)
	node.add_child(body)
	chunk["body"] = body
	return chunk


## The things in the air over a square of the wood, each in the widest gap its trees and pillars leave it.
func _hang_up(node: Node3D, index: int) -> Array[Adrift]:
	var random := RandomNumberGenerator.new()
	random.seed = 400 + index
	var out: Array[Adrift] = []
	var giant := index % GIANT_EVERY == 3
	for level in HANGING.size():
		var kind := ADRIFT[_one_of_adrift(random.randf())] as Array
		var size := random.randf_range(kind[2], kind[3])
		var high := random.randf_range(HANGING[level].x, HANGING[level].y)
		if giant and level == 3:
			kind = ADRIFT[0]
			size = random.randf_range(GIANT.x, GIANT.y)
			high = random.randf_range(6.0, 7.6)
		var best := Vector2.ZERO
		var widest := 0.0
		for n in 9:
			var corner := Vector2(random.randf_range(0.5, CHUNK - 0.5), random.randf_range(0.5, CHUNK - 0.5))
			var gap := _gap_at(index, corner, Vector2(node.position.x + corner.x, node.position.z - corner.y), high)
			for other in out:
				gap = minf(gap, other.place.distance_to(Vector3(corner.x, high, -corner.y)) - other.reach)
			if gap > widest:
				widest = gap
				best = corner
		var turn := Vector3(random.randf_range(-1.4, 1.4), random.randf_range(-3.0, 3.0), random.randf_range(-1.4, 1.4))
		var own := random.randf()
		var extra := random.randf_range(0.0, 18.0)
		if widest < 1.5:
			continue
		if kind[0] == "Bust":
			turn *= 0.22
		elif kind[0] in ["Stairs", "Door"]:
			# Lying flat, nobody would know them.
			turn *= Vector3(0.35, 1.0, 0.35)
		var thing := _adrift(node, kind[0], Vector3(best.x, high, -best.y), turn, size, extra)
		thing.own = own
		# They would make every lamp near by draw its shadows again all the time.
		for part: GeometryInstance3D in thing.node.get_children():
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(thing)
	return out


func _one_of_adrift(chance: float) -> int:
	var whole := 0
	for kind: Array in ADRIFT:
		whole += kind[1]
	var left := chance * whole
	for k in ADRIFT.size():
		left -= ADRIFT[k][1]
		if left < 0.0:
			return k
	return 0


## How much room something that hangs `high` over a place has: to the trees and pillars, to what already hangs beside the
## door, and, hanging low, to the way that stays clear.
func _gap_at(index: int, corner: Vector2, at: Vector2, high: float) -> float:
	var near := Vector2(at.x - PERIOD * roundf(at.x / PERIOD), at.y - PERIOD * roundf((at.y - LIFT_NEAR) / PERIOD))
	# The door is seen against nothing but the wood.
	if absf(near.x) < 4.0 and absf(near.y - LIFT_NEAR + 12.0) < 18.0 and high < 9.0:
		return 0.0
	if _by_the_stair(near) or _off_the_way(near) < lerpf(2.8, 0.0, smoothstep(4.0, 7.0, high)):
		return 0.0
	var gap := 6.0
	for thing in _flotsam:
		gap = minf(gap, (thing.place + Vector3(0.0, 0.0, LIFT_NEAR)).distance_to(Vector3(near.x, high, near.y)) - 1.2)
	var i := index % CHUNKS
	var j := index / CHUNKS
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var off := Vector2(dx, dy) * CHUNK
			for tree: Array in _trees[posmod(j + dy, CHUNKS) * CHUNKS + posmod(i + dx, CHUNKS)]:
				var root: Vector3 = tree[0]
				gap = minf(gap, corner.distance_to(off + Vector2(root.x, -root.z)))
	for side: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		if _pillar(i + side.x, j + side.y):
			gap = minf(gap, corner.distance_to(Vector2(side) * CHUNK) - 0.6)
	return gap


## A square of the ceiling: its lamp.
func _build_bay(key: Vector2i) -> Dictionary:
	var node := Node3D.new()
	node.position = Vector3(ORIGIN.x + key.x * CHUNK, 0.0, ORIGIN.y - key.y * CHUNK)
	_bays_node.add_child(node)
	var chunk := {"node": node, "lights": []}
	# The lamp's light stands under its panels (`dream_ceiling` finds them in the same table, by the hall's own squares).
	var corner := Vector2(node.position.x, node.position.z - CHUNK)
	var square := Vector2i(floori(corner.x / CHUNK), floori(corner.y / CHUNK))
	for dy in 2:
		for dx in 2:
			var cell := square + Vector2i(dx, dy)
			var at := Vector2(cell) * CHUNK + _lamps[posmod(cell.y, CHUNKS) * CHUNKS + posmod(cell.x, CHUNKS)]
			if at.x < corner.x or at.x >= corner.x + CHUNK or at.y < corner.y or at.y >= corner.y + CHUNK:
				continue
			var light := SpotLight3D.new()
			light.light_color = LAMP
			light.light_energy = 0.0
			light.spot_range = 19.0
			light.spot_angle = 37.0
			light.spot_angle_attenuation = 1.4
			light.spot_attenuation = 0.7
			light.light_size = 0.5
			light.shadow_enabled = true
			light.distance_fade_enabled = true
			light.distance_fade_begin = 28.0
			light.distance_fade_length = 12.0
			light.distance_fade_shadow = 14.0
			light.light_volumetric_fog_energy = 1.5
			light.rotation_degrees.x = -90.0
			node.add_child(light)
			light.position = Vector3(at.x, CEILING - 0.3, at.y) - node.position
			chunk["lights"].append(light)
			_hall_lights.append(light)
	return chunk


## Lets a box of the hall come up with what stands at `middle` (x, z) and has this number.
func _goes(box: MeshInstance3D, middle: Vector2, number: float) -> MeshInstance3D:
	var mesh := box.mesh as BoxMesh
	mesh.subdivide_height = ceili(mesh.size.y / 1.2)
	box.set_instance_shader_parameter("goes", Vector3(middle.x, middle.y, number))
	if not _settled:
		box.set_meta("bounds", AABB(mesh.size * -0.5, mesh.size).grow(2.2))
		box.set_meta("across", Vector2(middle.x, middle.x))
		box.set_meta("numbers", Vector2(number, number))
		box.custom_aabb = _bounds_now(box)
	if box.get_parent() == _beside:
		_beside_boxes.append(box)
	return box


## Where something that comes up is drawn just now, round its own place: what is left out of sight or out of a lamp's reach
## by this is not drawn, so it must be close, or every lamp draws the shadows of the whole wood. It holds things standing
## from x to y (`across`) with numbers from x to y (`numbers`).
func _bounds_now(node: GeometryInstance3D) -> AABB:
	var home: AABB = node.get_meta("bounds")
	var across: Vector2 = node.get_meta("across")
	var numbers: Vector2 = node.get_meta("numbers")
	# The first to set off is the nearest, the last the farthest.
	var first := _journey(numbers.x).x
	var last := _journey(numbers.y).x
	var left := minf(minf(-across.x * first, -across.x * last), minf(-across.y * first, -across.y * last)) * 0.20 - 0.5
	var right := maxf(maxf(-across.x * first, -across.x * last), maxf(-across.y * first, -across.y * last)) * 0.20 + 0.5
	var near := -FAR * (0.88 + 0.24 * numbers.x) * first
	var far := -FAR * (0.88 + 0.24 * numbers.y) * last - 0.5
	home.position += Vector3(left, 0.0, far)
	home.size += Vector3(right - left, 0.0, near - far)
	return home


func _travels(material: ShaderMaterial) -> void:
	material.set_shader_parameter("travel", Vector3(FAR, ON_THE_WAY, APART))
	material.set_shader_parameter("show", -10.0)
	_travelling.append(material)


func _pillar_material() -> ShaderMaterial:
	if _pillar_surface == null:
		_pillar_surface = _surface("Concrete", 4.3, Color(2.15, 2.22, 2.16), false, {"stained": 0.16, "wet": 0.3, "bump": 0.30, "plain": 0.78, "travels": true})
		_travels(_pillar_surface)
	return _pillar_surface
