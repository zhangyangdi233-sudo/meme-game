class_name FloorTwoPieces
extends RefCounted
## The one place where a piece of floor two gets its model by name. The names are those of
## `source_assets/floor_two_whitebox/pieces.json`. A piece modelled for real lies in MODELS as `<name>.tscn` (or .scn,
## .glb) and is used as soon as it is there; every other piece is the white box's. The two may be mixed freely.
##
## A model stands the way Blender exports it, y up: its origin, its directions and its size are the white box's, whose
## x, y, z are Blender's own. Its lamps are taken care of here: every Light3D in it is dimmed by the piece's level, and so
## is every material whose emission shines. A scene that needs more than that has a root that extends FloorTwoPiece, and
## then lies in the plan's axes itself.

const Piece = preload("res://scripts/world/floor_two/floor_two_piece.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Light = preload("res://scripts/world/floor_two/floor_two_light.gd")
const MODELS := "res://assets/floor_two/models/"
const WHITEBOX := "res://assets/floor_two/whitebox/"
const MODEL_FILES := [".tscn", ".scn", ".glb"]
const SURFACE := preload("res://shaders/floor_two_surface.gdshader")
const SIGNS := "res://assets/floor_two/exit_signs.res"
## A model lit for the lens, seen without one: the exposure and the white balance `BodyLens` would give it.
const FOR_EYE := Vector3(10.8, 16.7, 28.8)
## No crossing whose lamps flicker (`set_flicker`).
const STEADY := Vector4(0.0, 0.0, 0.0, 1.0)
## Walls and ceilings that may end in the middle of a room: from behind they are bare board.
const BOARDS: PackedStringArray = ["paper", "paper_raked", "soffit", "cornice", "room_wall", "room_ceiling"]
## Surfaces with pictures of their own that are made of the same as others: a look gives them the same colour.
const SAME_AS: Dictionary[String, String] = {
	"cut_door_film": "door_film", "cut_door_film_frame": "door_film_frame", "carpet_empty": "carpet", "flips_navy": "navy",
	"dn_film_a": "door_film", "dn_film_b": "door_film", "dn_film_c": "door_film", "dn_film_d": "door_film", "dn_film_e": "door_film",
	"dn_frame": "door_film_frame",
}
## So many parts are bared in one step (`bare`).
const AT_ONCE := 24
## The plan's axes in Godot's: x stays, y ahead is -z, z up is y.
const PLAN := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))

## Where the models lie and where their light: for pieces that are lit by a small book of their own.
var _models := MODELS
var _light := Light.HOME
## Off, the white box's pieces are used even where there is a model.
var uses_models := true
## The white box puts its light on a curve of its own; off, that is left to the environment.
var own_curve := true
## For a filmed floor: what the white box's light is multiplied by to be light in the lens's own measure. White: not filmed.
var for_film := Vector3.ONE
var _flicker := STEADY
var _surface := ShaderMaterial.new()
var _loaded := {}
## The materials of the real models; pieces share them.
var _real: Array[ShaderMaterial] = []
## Those that end where the look does in which they are there, by the ones they are twins of, and their shaders likewise.
var _twins := {}
var _twin_shaders := {}
## Whatever else is drawn on this floor and has to know of the looks.
var _others: Array[ShaderMaterial] = []
## What is known of them (`FloorTwoLight.of_looks`), the table that says which one is where (`FloorTwoLooks`), and whether there is
## any but the hotel's own to be seen.
var looks: Resource
var _table: Texture2D
var _on := false


## A piece of the white box: one mesh with its light baked into it.
class WhiteboxPiece extends Piece:
	var _mesh := MeshInstance3D.new()

	func _init(mesh: Mesh, surface: Material) -> void:
		_mesh.mesh = mesh
		_mesh.material_override = surface
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)

	func set_light(level: float) -> void:
		_mesh.set_instance_shader_parameter("light", level)

	func be_seen(looks: int) -> void:
		_mesh.set_instance_shader_parameter("cut", float(looks))


## A piece made for real: whatever is in its scene, with its lamps dimmed together.
class ModelPiece extends Piece:
	var _level := 1.0
	var _lamps := {}
	var _shining: Array[StandardMaterial3D] = []
	var _shine: Array[float] = []

	func _init(model: Node3D) -> void:
		model.transform = Transform3D(PLAN.inverse(), Vector3.ZERO) * model.transform
		add_child(model)
		for lamp: Light3D in model.find_children("*", "Light3D", true, false):
			_lamps[lamp] = lamp.light_energy
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for index in part.get_surface_override_material_count():
				var material := part.get_active_material(index) as StandardMaterial3D
				if material == null or not material.emission_enabled:
					continue
				# Every piece dims by itself, so it needs a material of its own.
				var own := material.duplicate() as StandardMaterial3D
				part.set_surface_override_material(index, own)
				_shining.append(own)
				_shine.append(own.emission_energy_multiplier)

	func set_light(level: float) -> void:
		if is_equal_approx(level, _level):
			return
		_level = level
		for lamp: Light3D in _lamps:
			lamp.light_energy = float(_lamps[lamp]) * level
			lamp.visible = level > 0.001
		for index in _shining.size():
			_shining[index].emission_energy_multiplier = _shine[index] * level


func _init() -> void:
	_surface.shader = SURFACE
	_surface.set_shader_parameter("signs", load(SIGNS))
	looks = Light.of_looks(_light)


## Takes the models and their light from another folder, one that holds `models/` and `real/`.
func set_home(home: String) -> void:
	_models = home + "models/"
	_light = home + "real/"
	looks = Light.of_looks(_light)


## A new piece of that name, or null with an error if there is none. `by_looks`: it can be told to be there in some of the floor's
## looks only (`Piece.be_seen`).
func piece(name: String, by_looks := false) -> Piece:
	var source: Resource = _source(name)
	if source is Mesh:
		return WhiteboxPiece.new(source as Mesh, _surface)
	if source is PackedScene:
		var model := (source as PackedScene).instantiate() as Node3D
		if model is RealPiece:
			for material in (model as RealPiece).materials():
				if not _real.has(material):
					Light.lend(material, _light)
					material.set_shader_parameter("lit", 1.0)
					material.set_shader_parameter("for_eye", FOR_EYE if own_curve else Vector3.ZERO)
					_take(material, _real)
		var made: Piece = model as Piece if model is Piece else ModelPiece.new(model)
		if by_looks:
			let_be_left_out(made)
		return made
	push_error("Floor two has no piece named %s" % name)
	return null


## No piece is asked for or told anything any more: the steps in which what was read for them is given back.
func let_go() -> Array[Callable]:
	_real.clear()
	_twins.clear()
	_twin_shaders.clear()
	_others.clear()
	var steps: Array[Callable] = []
	for name: String in _loaded:
		steps.append(func() -> void: _loaded.erase(name))
	return steps


## Nothing below `top` is drawn any more: the steps in which the shapes go and what they wear. The nodes stay for whoever still asks them something.
static func bare(top: Node) -> Array[Callable]:
	var parts := top.find_children("*", "GeometryInstance3D", true, false)
	var steps: Array[Callable] = []
	for first in range(0, parts.size(), AT_ONCE):
		steps.append(_bare.bind(parts.slice(first, first + AT_ONCE)))
	return steps


static func _bare(parts: Array[Node]) -> void:
	for part: GeometryInstance3D in parts:
		part.material_override = null
		if part is MeshInstance3D:
			for index in (part as MeshInstance3D).get_surface_override_material_count():
				(part as MeshInstance3D).set_surface_override_material(index, null)
			(part as MeshInstance3D).mesh = null
		elif part is MultiMeshInstance3D:
			(part as MultiMeshInstance3D).multimesh = null


## From now on it can be told to be there in some of the looks only. For a piece of which a part was taken away first (`RealPiece.keep_only`).
func let_be_left_out(made: Piece) -> void:
	if made is RealPiece:
		(made as RealPiece).wear(_twin_of)


func _take(material: ShaderMaterial, among: Array[ShaderMaterial]) -> void:
	among.append(material)
	material.set_shader_parameter("looks_table", _table)
	material.set_shader_parameter("looks_on", float(_on))
	var dyes: Dictionary = looks.get_meta("dyes") if looks != null else {}
	var made_of := material.shader.resource_path.get_file().trim_prefix("hotel_").get_basename()
	made_of = SAME_AS.get(made_of, made_of)
	if dyes.has(made_of):
		material.set_shader_parameter("dye_ref", dyes[made_of][0])
		material.set_shader_parameter("dyes", dyes[made_of][1])


## The same material, but it ends where a look does. Only what is not the same in all of them wears it: a card draws everything
## else faster for knowing that it has no holes.
func _twin_of(material: ShaderMaterial) -> ShaderMaterial:
	if not _twins.has(material):
		var twin := material.duplicate() as ShaderMaterial
		if not _twin_shaders.has(material.shader):
			var shader := Shader.new()
			var made_of := material.shader.resource_path.get_file().trim_prefix("hotel_").get_basename()
			shader.code = _cut_open(material.shader.code, BOARDS.has(made_of), made_of == "room_wall")
			_twin_shaders[material.shader] = shader
		twin.shader = _twin_shaders[material.shader]
		_twins[material] = twin
		_take(twin, _real)
	return _twins[material]


## What a cut takes off and how a board shows its back stands in the shaders themselves (`shaders/hotel_kinds`), behind these two words.
static func _cut_open(code: String, board: bool, wall: bool) -> String:
	const KIND := "shader_type spatial;"
	return code.replace(KIND, KIND + "\n#define CUT %.1f" % (0.5 if wall else 0.0) + ("\n#define CUT_BACK" if board else ""))


## A material that is no piece's, but has to know in which look it is seen.
func let_know(material: ShaderMaterial) -> void:
	if not _others.has(material):
		_take(material, _others)
		material.set_shader_parameter("for_eye", FOR_EYE if own_curve else Vector3.ZERO)


## The same for paint that lies on a piece: whatever wears it ends where that piece does (`cut`, as a mesh's own number).
func let_end(material: ShaderMaterial) -> void:
	const LOOKS := "#include \"res://shaders/floor_two_looks.gdshaderinc\"\n\n"
	const START := "void fragment() {"
	if material.shader in _twin_shaders.values():
		return
	if not _twin_shaders.has(material.shader):
		var shader := Shader.new()
		shader.code = material.shader.code.replace(START, LOOKS + START + "\n\tif (is_cut_off((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, INV_VIEW_MATRIX[3].xyz)) {\n\t\tdiscard;\n\t}")
		_twin_shaders[material.shader] = shader
	material.shader = _twin_shaders[material.shader]
	let_know(material)


## Which look is where (`FloorTwoLooks.table`), and whether any but the hotel's own is near enough to be asked for.
func set_looks(table: Texture2D, on: bool) -> void:
	if table == _table and on == _on:
		return
	for material in [_surface] + _real + _others:
		if table != _table:
			material.set_shader_parameter("looks_table", table)
		material.set_shader_parameter("looks_on", float(on))
	_table = table
	_on = on


## Whether there is a piece of that name at all.
func has(name: String) -> bool:
	return _source(name) != null


## Whether a piece has been modelled for real.
func modelled(name: String) -> bool:
	return _source(name) is PackedScene


## All the lamps at once, but for those of a model that is not a RealPiece: a blink puts them out.
func set_lit(level: float) -> void:
	_surface.set_shader_parameter("lit", level)
	for material in _real + _others:
		material.set_shader_parameter("lit", level)


## The lamps of one crossing flicker: where it is in the plan, how far that is seen (metres), and how bright they are.
func set_flicker(place: Vector2, reach: float, level: float) -> void:
	var now := Vector4(place.x, place.y, reach, level) if level < 1.0 else STEADY
	if now == _flicker:
		return
	_flicker = now
	for material in _real:
		material.set_shader_parameter("dimmed", now)


func set_own_curve(own: bool) -> void:
	own_curve = own
	_surface.set_shader_parameter("own_curve", own)


func set_for_film(light: Vector3) -> void:
	for_film = light
	_surface.set_shader_parameter("for_film", light)


func _source(name: String) -> Resource:
	if not _loaded.has(name):
		_loaded[name] = _find(name)
	return _loaded[name]


func _find(name: String) -> Resource:
	if uses_models:
		for ending: String in MODEL_FILES:
			if ResourceLoader.exists(_models + name + ending):
				return load(_models + name + ending)
	var path := WHITEBOX + name + ".res"
	return load(path) if ResourceLoader.exists(path) else null
