extends Node3D
## An exit lamp as it is put up low on a wall, a little above the skirting: a flat metal case, behind green glass the running man, and beside him the
## word, which comes off (`word_sign.gd`) and leaves a white tray with a dead strip in it. For any level: it is built here, out of nothing but the
## picture of the man. This node's own axes: x to the right of whoever reads it, y up, z out of the wall; its middle lies on the wall.
##
## `body` is the lamp itself, which words may move and take away; what it throws on the floor and the wall comes from where that is just now.

const Sign = preload("res://scripts/words/word_sign.gd")
const Tile = preload("res://scripts/words/word_tile.gd")
const Lying = preload("res://scripts/words/word_lying.gd")
const GLOW := preload("res://shaders/words_glow.gdshader")
const NOTHING := preload("res://shaders/words_nothing.gdshader")

const SIZE := Vector2(0.352, 0.137)
const DEEP := 0.026
const RIM := 0.0105
const BETWEEN := 0.0030
const GLASS := 0.0030
## The outline of the case, from the wall forward and in to the glass: how far in from the edge, how far out of the wall.
const EDGE := [Vector2(0.0, 0.0), Vector2(0.0, DEEP - 0.0028), Vector2(0.0008, DEEP - 0.0010), Vector2(0.0028, DEEP), Vector2(RIM - 0.0012, DEEP), Vector2(RIM - 0.0002, DEEP - 0.0010), Vector2(RIM, DEEP - 0.0075)]
## The colour of its light, linear.
const GREEN := Vector3(0.05, 0.80, 0.34)
## How fast it goes out and comes on again (a second's share).
const FADES := 18.0

## The word is off, or on again.
signal came_off(word_id: String, gone: bool)

var body := Node3D.new()
var sign: Sign
## 0 is out: what the level says of it.
var burns := 1.0

var _man: MeshInstance3D
var _case: Lying
var _pools: Array[ShaderMaterial] = []
var _burns_now := 1.0
var _word_is_on := true
var _strong := 1.0


## `said`: the word in each language; `white`: how bright white paper is there under a lamp (linear), black where real light falls; `man`: the
## picture of the running man; `points` to the left (-1) or to the right (1), as he runs.
func _init(id: String, said: Dictionary, white := Color.BLACK, man: Texture2D = null, points := -1, glows := 0.8) -> void:
	name = "Lamp_" + id
	var inner := SIZE - Vector2.ONE * RIM * 2.0
	var square := inner.y
	var middle := DEEP - 0.0024 - GLASS * 0.5
	_case = Lying.new()
	_case.lay(_make_case(inner, square), white)
	body.name = "Body"
	add_child(body)
	body.add_child(_case)
	_man = MeshInstance3D.new()
	_man.name = "Man"
	_man.mesh = Tile.board(Vector2(square, square), GLASS)
	_man.material_override = Tile.skin(man, glows)
	if points > 0:
		(_man.material_override as StandardMaterial3D).uv1_scale = Vector3(-1.0, 1.0, 1.0)
		(_man.material_override as StandardMaterial3D).uv1_offset = Vector3(1.0, 0.0, 0.0)
	_man.position = Vector3(-inner.x * 0.5 + square * 0.5, 0.0, middle)
	body.add_child(_man)
	sign = Sign.new(id)
	sign.glows = glows
	sign.put("exit", said, Vector3((square + BETWEEN) * 0.5, 0.0, middle - GLASS * 0.5), Vector2(inner.x - square - BETWEEN, square), "pane")
	sign.came_off.connect(_on_came_off)
	body.add_child(sign)
	_strong = glows


## The green it throws: on the wall about it, and on the floor so far (metres) under its middle. `rough`: a carpet.
func shed(floor_under: float, white: Color, rough := 1.0) -> void:
	for ground in 2:
		var quad := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(1.5, 1.15) if ground == 1 else Vector2(1.0, 0.8)
		quad.mesh = plane
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var skin := ShaderMaterial.new()
		skin.shader = GLOW
		skin.set_shader_parameter(&"measure", Vector3(white.r, white.g, white.b))
		skin.set_shader_parameter(&"pile", rough if ground == 1 else 0.0)
		skin.set_shader_parameter(&"strong", 0.0105 if ground == 1 else 0.0040)
		quad.material_override = skin
		if ground == 1:
			quad.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -floor_under + 0.004, plane.size.y * 0.5))
		else:
			quad.position = Vector3(0.0, 0.0, 0.0025)
		add_child(quad)
		_pools.append(skin)


## The light of the room it hangs in: this much of what that was when it was hung up. It burns on by itself when the room goes dark.
func stands_in(share: float) -> void:
	_case.shine(share)


## What it throws has this colour (linear), if not its own green.
func throws(colour := GREEN) -> void:
	for pool in _pools:
		pool.set_shader_parameter(&"colour", colour)


## Signs of a model that hang where this one is to be instead: what is made of these (`called`, the names of its surfaces) is not drawn any more.
static func take_down(ground: Node, called: Array[String]) -> void:
	var nothing: ShaderMaterial = null
	for mesh: Node in [ground] + ground.find_children("*", "MeshInstance3D", true, false):
		var made := (mesh as MeshInstance3D).mesh as ArrayMesh if mesh is MeshInstance3D else null
		for index in made.get_surface_count() if made != null else 0:
			if called.is_empty() or called.has(made.surface_get_name(index)):
				if nothing == null:
					nothing = ShaderMaterial.new()
					nothing.shader = NOTHING
				(mesh as MeshInstance3D).set_surface_override_material(index, nothing)


func _process(delta: float) -> void:
	_burns_now = lerpf(_burns_now, burns, 1.0 - exp(-delta * FADES))
	var skin := _man.material_override as StandardMaterial3D
	skin.emission_energy_multiplier = _strong * _burns_now
	for pool in _pools:
		pool.set_shader_parameter(&"pane", body.global_transform * Vector3(0.0, 0.0, DEEP))
		pool.set_shader_parameter(&"out_of", body.global_basis.z.normalized())
		pool.set_shader_parameter(&"side", body.global_basis.x * SIZE.x * 0.5)
		pool.set_shader_parameter(&"burns", _burns_now * (1.0 if _word_is_on else 0.42))


func _on_came_off(word_id: String, gone: bool) -> void:
	_word_is_on = not gone
	came_off.emit(word_id, gone)


## Case, mullion and tray in one mesh of three skins.
static func _make_case(inner: Vector2, square: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Case"
	var mesh := ArrayMesh.new()
	var metal := SurfaceTool.new()
	metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in EDGE.size() - 1:
		_ring(metal, SIZE, EDGE[step], EDGE[step + 1])
	var from := -inner.x * 0.5 + square
	_box(metal, Vector3(from, -inner.y * 0.5, 0.002), Vector3(from + BETWEEN, inner.y * 0.5, DEEP - 0.0030))
	metal.commit(mesh)
	var white := SurfaceTool.new()
	white.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(white, Vector3(-inner.x * 0.5, -inner.y * 0.5, 0.0005), Vector3(inner.x * 0.5, inner.y * 0.5, 0.0030))
	var strip := Rect2(from + 0.016, -0.0065, inner.x * 0.5 - from - 0.030, 0.0130)
	_box(white, Vector3(strip.position.x, strip.position.y, 0.0030), Vector3(strip.end.x, strip.end.y, 0.0048))
	white.commit(mesh)
	var diodes := SurfaceTool.new()
	diodes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for number in 5:
		var x := strip.position.x + strip.size.x * (number + 0.5) / 5.0
		_box(diodes, Vector3(x - 0.0026, -0.0022, 0.0048), Vector3(x + 0.0026, 0.0022, 0.0060))
	diodes.commit(mesh)
	node.mesh = mesh
	node.set_surface_override_material(0, _skin(Color(0.70, 0.71, 0.70), 0.86, 0.36))
	node.set_surface_override_material(1, _skin(Color(0.80, 0.79, 0.74), 0.0, 0.55))
	node.set_surface_override_material(2, _skin(Color(0.78, 0.66, 0.22), 0.0, 0.22))
	return node


static func _skin(colour: Color, metal: float, rough: float) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = colour
	skin.metallic = metal
	skin.roughness = rough
	return skin


## All round the outline, from one step of its profile to the next.
static func _ring(made: SurfaceTool, size: Vector2, a: Vector2, b: Vector2) -> void:
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for index in 4:
		var from: Vector2 = corners[index]
		var to: Vector2 = corners[(index + 1) % 4]
		var near := size * 0.5 - Vector2.ONE * a.x
		var far := size * 0.5 - Vector2.ONE * b.x
		_quad(made, Vector3(from.x * near.x, from.y * near.y, a.y), Vector3(to.x * near.x, to.y * near.y, a.y), Vector3(to.x * far.x, to.y * far.y, b.y), Vector3(from.x * far.x, from.y * far.y, b.y))


static func _box(made: SurfaceTool, a: Vector3, b: Vector3) -> void:
	_quad(made, Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z))
	_quad(made, Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z))
	_quad(made, Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z))
	_quad(made, Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z))
	_quad(made, Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z))


## Seen from where a, b, c, d go round against the clock.
static func _quad(made: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for at: Vector3 in [a, c, b, a, d, c]:
		made.set_normal(normal)
		made.add_vertex(at)
