extends RefCounted
## Another colour for one kind of surface of a whole house: the wallpaper, the carpet, the ceilings. The surface keeps its own material,
## its light and its wear; a coat of paint is laid over it. It is there only as long as it is worn.

const Cutter = preload("res://scripts/words/thing_cutter.gd")
const Changer = preload("res://scripts/words/thing_changer.gd")
const PAINT := preload("res://shaders/words_paint.gdshader")
## What the materials say to all meshes at once and change while the game runs: the coat's copies have to hear it too.
const TOLD := [&"lit", &"dimmed", &"looks_table", &"looks_on"]
const STRENGTH := 0.93

## Lets the paint end where the wall it lies on does: `func(paint: ShaderMaterial)`, or nothing.
var ends := Callable()

var _walls: Array[MeshInstance3D] = []
var _called: Array = []
var _typical := 0.5
var _only := 0
var _colour := ""
var _paint: ShaderMaterial
## The material of the house -> its copy with the paint on it.
var _twins: Dictionary[Material, ShaderMaterial] = {}
## What a mesh wore before in place of its own material, by the mesh and the number of the surface.
var _before := {}


## `walls`: the meshes; `called`: how the names of the materials to be painted begin; `typical`: how light (0 to 1) they are; `only`:
## where one material is on the walls and on the floor, which of its sides (as in the shader).
func _init(walls: Array, called: Array, typical: float, only := 0) -> void:
	_typical = typical
	_only = only
	for wall: Node in walls:
		if wall is MeshInstance3D and (wall as MeshInstance3D).mesh is ArrayMesh:
			_walls.append(wall)
	_called = called


## "" takes it off.
func wear(colour: String) -> void:
	if colour == _colour:
		return
	var was_bare := _colour.is_empty()
	_colour = colour
	if not colour.is_empty():
		if _paint == null:
			_paint = ShaderMaterial.new()
			_paint.shader = PAINT
			_paint.set_shader_parameter(&"typical", _typical)
			_paint.set_shader_parameter(&"only", _only)
			if ends.is_valid():
				ends.call(_paint)
		var tint := Changer.dye(colour, _typical)
		_paint.set_shader_parameter(&"tint", Color(tint.r, tint.g, tint.b, STRENGTH))
	if colour.is_empty() or was_bare:
		_put_on(not colour.is_empty())


func _put_on(worn: bool) -> void:
	for wall in _walls:
		if not is_instance_valid(wall):
			continue
		for number in wall.mesh.get_surface_count():
			var name := Cutter.name_of(wall.mesh, number)
			if not _called.any(func(begins: String) -> bool: return name.begins_with(begins)):
				continue
			if worn:
				_before[[wall, number]] = wall.get_surface_override_material(number)
				wall.set_surface_override_material(number, _twin(wall.get_active_material(number)))
			else:
				wall.set_surface_override_material(number, _before.get([wall, number]))
	if not worn:
		_twins.clear()
		_before.clear()


func _twin(material: Material) -> Material:
	if not material is ShaderMaterial:
		return material
	if not _twins.has(material):
		var twin := material.duplicate() as ShaderMaterial
		twin.next_pass = _paint
		_twins[material] = twin
	return _twins[material]


## Every frame while it is worn.
func keep_up() -> void:
	for material in _twins:
		for what: StringName in TOLD:
			var now: Variant = (material as ShaderMaterial).get_shader_parameter(what)
			if now != null and now != _twins[material].get_shader_parameter(what):
				_twins[material].set_shader_parameter(what, now)
