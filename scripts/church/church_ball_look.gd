extends Node3D
## How the church's ball looks (its physics: church_ball.gd): the dream's loud green under the four wells of sky, with the red water running off it, and the
## splash where it falls into the water. (No class_name: whoever wants it preloads it.)

const Ball := preload("res://scripts/church/church_ball.gd")
const SHADERS := "res://shaders/church/"
const DROPS := 40
const SPLASHES := 3
const LASTS := 1.2

var materials: Array[ShaderMaterial] = []

var _skin: ShaderMaterial
var _splashes: Array[MultiMeshInstance3D] = []
var _ages: Array[float] = []
var _turn := 0
var _level := 0.0
var _met := 0
var _chance := RandomNumberGenerator.new()


func dress(ball: Ball, drop: Mesh, wander: Texture2D, level: float, layers: int) -> void:
	_level = level
	var round_ := SphereMesh.new()
	round_.radius = Ball.RADIUS
	round_.height = Ball.RADIUS * 2.0
	round_.radial_segments = 48
	round_.rings = 24
	_skin = ShaderMaterial.new()
	_skin.shader = load(SHADERS + "church_ball.gdshader")
	_skin.set_shader_parameter("wander", wander)
	materials.append(_skin)
	var node := MeshInstance3D.new()
	node.name = "Skin"
	node.mesh = round_
	node.material_override = _skin
	node.layers = layers
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	ball.add_child(node)
	if drop == null:
		return
	for index in SPLASHES:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = drop
		many.instance_count = DROPS
		var material := ShaderMaterial.new()
		material.shader = load(SHADERS + "church_drops.gdshader")
		material.render_priority = 2
		materials.append(material)
		var splash_ := MultiMeshInstance3D.new()
		splash_.multimesh = many
		splash_.material_override = material
		splash_.custom_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 2.5, 4.0))
		splash_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(splash_)
		_splashes.append(splash_)
		_ages.append(INF)


## It falls into the water at `at`, this fast.
func splash(at: Vector3, speed: float) -> void:
	if _splashes.is_empty():
		return
	_turn = (_turn + 1) % SPLASHES
	var node := _splashes[_turn]
	node.position = Vector3(at.x, _level + 0.004, at.z)
	var hard := clampf(speed / 4.5, 0.2, 1.2)
	for index in DROPS:
		var there := index < int(DROPS * clampf(hard, 0.3, 1.0))
		var way := Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, TAU * (index + _chance.randf()) / DROPS)
		var fast := way * _chance.randf_range(0.35, 1.25) * hard + Vector3.UP * _chance.randf_range(0.5, 2.3) * hard
		node.multimesh.set_instance_transform(index, Transform3D(Basis(fast, Vector3.UP, Vector3.BACK), way * _chance.randf_range(0.06, 0.12)))
		node.multimesh.set_instance_custom_data(index, Color(0.0, 2.0 * fast.y / 9.81 if there else 0.0, _chance.randf_range(0.0022, 0.0075) * sqrt(hard), 0.0))
	_ages[_turn] = 0.0


func dry() -> void:
	for index in _ages.size():
		_ages[index] = INF


func advance(delta: float, ball: Ball, red: float) -> void:
	_met += 1
	_skin.set_shader_parameter("soaked", ball.soaked)
	_skin.set_shader_parameter("red", red)
	for index in _splashes.size():
		_ages[index] += delta
		_splashes[index].visible = _ages[index] < LASTS or _met < 4							# drawn once in the dark, so that the graphics card knows them
		materials[index + 1].set_shader_parameter("seconds", minf(_ages[index], 1000.0))
