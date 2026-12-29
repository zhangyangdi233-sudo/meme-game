extends Node3D
## The water that stands on the white tiles of the film `sub`: a finger deep, clear, a little blue. It mirrors the room, and every step in it spreads its rings
## and is heard. It lies in the film's own frame, whose axes are the plan's.
## (No class_name: whoever wants it preloads it.)

const Mirror = preload("res://scripts/church/water_mirror.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const SHADER := "res://shaders/film_floors/film_water.gdshader"
const TEXTURES := "res://assets/floor_three_church/"
const SOUNDS := "res://assets/film_floors/sound/wet_%d.res"

## The film it is in, and the layer it is drawn on itself: what mirrors must not mirror itself.
const FILM := &"sub"
const LAYER := 1 << 15
## So high over the tiles (metres). The corridor and the hall, as the plan has them: from there to there, x and y.
const LEVEL := 0.014
const CORRIDOR := Rect2(-0.8, -8.8, 1.6, 10.4)
const HALL := Rect2(-4.5, 1.6, 9.0, 10.4)
## It begins here (y of the plan), about so far in or out, its edge so soft (metres).
const BEGINS := Vector3(-0.35, 0.30, 0.05)
const FOOT := 0.34
const DROPS := 24
const DROP_SECONDS := 4.0
const STEP_DB := Vector2(-21.0, -14.0)
## Now and then a drop falls from the ceiling (seconds).
const DRIPS := Vector2(1.4, 5.0)

var _mirror := Mirror.new()
var _water := ShaderMaterial.new()
var _drops: Array[Vector4] = []
var _clock := 0.0
var _next_drip := 2.0
var _side := 1.0
var _wet: Array[AudioStream] = []
var _last := -1
var _player := AudioStreamPlayer.new()


static func is_here() -> bool:
	return ResourceLoader.exists(SHADER) and ResourceLoader.exists(TEXTURES + "ring.res")


## `pieces` are the film's: their floor is not to be seen from below, where the mirror looks from.
func lie(pieces: Array[RealPiece], to_y_up: Transform3D) -> void:
	name = "Water"
	transform = to_y_up
	for piece in pieces:
		for material in piece.materials():
			if material.shader.resource_path.get_file() == "hotel_hall_tile.gdshader":
				material.shader = _one_sided(material.shader)
	_water.shader = load(SHADER)
	for picture: String in ["ring", "wander"]:
		_water.set_shader_parameter(picture, load(TEXTURES + picture + ".res"))
	_water.set_shader_parameter("begins", Vector3(-BEGINS.x, BEGINS.y, BEGINS.z))
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sheet()
	sheet.material_override = _water
	sheet.layers = LAYER
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	_mirror.level = LEVEL
	_mirror.layers = pieces[0].parts()[0].layers
	add_child(_mirror)
	_water.set_shader_parameter("mirror", _mirror.picture())
	_water.set_shader_parameter("mirror_wide", Mirror.WIDE)
	for take in range(1, 13):
		if ResourceLoader.exists(SOUNDS % take):
			_wet.append(load(SOUNDS % take))
	_player.max_polyphony = 3
	add_child(_player)


## A foot comes down at `feet`, in the plan's axes of the film. Whether there is water.
func step(feet: Vector3, yaw: float, weight: float, running: float) -> bool:
	if not is_wet(feet):
		return false
	_side = -_side
	var foot := Vector2(feet.x + 0.10 * _side * cos(yaw), feet.y + 0.10 * _side * sin(yaw))
	_touch(foot, FOOT * lerpf(0.8, 1.5, running))
	if not _wet.is_empty():
		_last = (_last + randi_range(1, maxi(1, _wet.size() - 1))) % _wet.size()
		_player.stream = _wet[_last]
		_player.volume_db = lerpf(STEP_DB.x, STEP_DB.y, running) + linear_to_db(clampf(weight, 0.5, 1.5))
		_player.pitch_scale = randf_range(0.94, 1.07)
		_player.play()
	return true


static func is_wet(feet: Vector3) -> bool:
	var at := Vector2(feet.x, feet.y)
	return feet.z < 0.1 and at.y > BEGINS.x and (CORRIDOR.has_point(at) or HALL.has_point(at))


func set_paused(paused: bool) -> void:
	_player.stream_paused = paused


func _touch(at: Vector2, strength: float) -> void:
	if _drops.size() >= DROPS:
		_drops.pop_front()
	_drops.append(Vector4(at.x, at.y, _clock, strength))


func _process(delta: float) -> void:
	var seen := is_visible_in_tree()
	_mirror.set_running(seen)
	if not seen:
		return
	_clock += delta
	_next_drip -= delta
	if _next_drip < 0.0:
		_next_drip = randf_range(DRIPS.x, DRIPS.y)
		_touch(Vector2(randf_range(HALL.position.x + 0.5, HALL.end.x - 0.5), randf_range(HALL.position.y + 0.5, HALL.end.y - 0.5)), randf_range(0.05, 0.12))
	while not _drops.is_empty() and _clock - _drops[0].z > DROP_SECONDS:
		_drops.pop_front()
	var told := PackedVector4Array()
	for drop in _drops:
		var at := to_global(Vector3(drop.x, 0.0, -drop.y))
		told.append(Vector4(at.x, at.z, _clock - drop.z, drop.w))
	_water.set_shader_parameter("drop_count", told.size())
	told.resize(DROPS)
	_water.set_shader_parameter("drops", told)
	_water.set_shader_parameter("clock", _clock)


## The water lies in one plane, y up.
static func _sheet() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for floor_of: Rect2 in [CORRIDOR, HALL]:
		var a := floor_of.position
		var b := floor_of.end
		var corners: Array[Vector2] = [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(corners[index].x, LEVEL, -corners[index].y))
	return tool.commit()


## The same tiles, seen from the room only.
static func _one_sided(tiles: Shader) -> Shader:
	var made := Shader.new()
	made.code = tiles.code.replace("cull_disabled", "cull_back")
	return made
