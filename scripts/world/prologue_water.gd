class_name PrologueWater
extends Node3D
## The prologue's black floor made real (planner, 2026-12-16): shallow water lies over old concrete, and the only light is
## the white door's, as it was before. The stage builds its world as before and hands it over (`flood`); the ground's
## collider, the door and the way to it stay as they are. The stage says how far the white door stands open (`set_door`)
## and where the player walks (`follow`).

const FOLDER := "res://assets/chapter1/real/"
const WATER_SHADER := preload("res://shaders/prologue_water.gdshader")
const GROUND := "Opening_Ground_Visual"
## The shining frame and the doorway in it, as the water mirrors them: half the width, and the height (metres).
const FRAME := Vector2(0.70, 2.42)
const DOORWAY := Vector2(0.53, 2.17)
## What the shut door and, once it stands open, the elevator's doors behind it send onto the water.
const DOOR_GLOW := Color(1.25, 1.25, 1.24)
const CAR_GLOW := Color(0.125, 0.072, 0.014)
const DOOR_FADES_FROM := 0.35
const RINGS := 10
const RING_EVERY := 0.74
const RING_BESIDE := 0.11

var _water := ShaderMaterial.new()
var _rings: Array[Vector4] = []
var _next_ring := 0
var _walked_from := Vector3.INF
var _left := false


func flood(model: Node3D, door: Vector3) -> bool:
	var ground := model.find_child(GROUND, true, false) as MeshInstance3D
	if ground == null:
		push_error("The opening model has no %s" % GROUND)
		return false
	_water.shader = WATER_SHADER
	for part: String in ["base", "normal"]:
		_water.set_shader_parameter("concrete_" + part, load(FOLDER + "Real_Concrete_%s.jpg" % part))
	_water.set_shader_parameter("masks", load(FOLDER + "Real_Wall_masks.png"))
	_water.set_shader_parameter("door_at", door.z + 0.07)
	_water.set_shader_parameter("door", Vector4(door.x - FRAME.x, door.x + FRAME.x, 0.0, FRAME.y))
	_water.set_shader_parameter("doorway", Vector4(door.x - DOORWAY.x, door.x + DOORWAY.x, 0.0, DOORWAY.y))
	_water.set_shader_parameter("door_light", _sent(DOOR_GLOW))
	ground.material_override = _water
	for index in RINGS:
		_rings.append(Vector4(0.0, 0.0, -1.0, 0.0))
	_water.set_shader_parameter("rings", _rings)
	set_door(0.0)
	return true


## 0 with the white door shut and full of light, 1 with it open on the elevator: its frame goes on shining.
func set_door(open: float) -> void:
	_water.set_shader_parameter("doorway_light", _sent(DOOR_GLOW.lerp(CAR_GLOW, smoothstep(DOOR_FADES_FROM, 1.0, open))))


## Each step of the player's leaves a ring.
func follow(feet: Vector3) -> void:
	if _walked_from == Vector3.INF:
		_walked_from = feet
		return
	var gone := Vector2(feet.x - _walked_from.x, feet.z - _walked_from.z)
	if gone.length() < RING_EVERY:
		return
	_walked_from = feet
	if gone.length() > RING_EVERY * 3.0:
		return
	_left = not _left
	var beside := Vector2(-gone.y, gone.x).normalized() * (RING_BESIDE if _left else -RING_BESIDE)
	_rings[_next_ring] = Vector4(feet.x + beside.x, feet.z + beside.y, 0.0, 1.0)
	_next_ring = (_next_ring + 1) % RINGS


func _process(delta: float) -> void:
	for index in _rings.size():
		if _rings[index].z >= 0.0:
			_rings[index].z = _rings[index].z + delta if _rings[index].z < 4.0 else -1.0
	_water.set_shader_parameter("rings", _rings)


static func _sent(light: Color) -> Vector3:
	return Vector3(light.r, light.g, light.b)
