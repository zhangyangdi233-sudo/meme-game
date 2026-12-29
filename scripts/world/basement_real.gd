class_name BasementReal
extends Node3D
## The basement made to look real (planner, 2026-12-16): its shell is scanned concrete under the old green wallpaper,
## used and stained but whole but for a few lifted seams, a thick carpet lies on the slab, and the lamps' light comes back off every surface as baked in Blender
## (`source_assets/basement_real_v1`). The stage builds its room as before and hands it over (`dress`): only what the
## room looks like changes. Nodes, names, places, colliders and what the stage switches stay as they are.
## Each lamp's bounced light follows the lamp itself, so a flicker, an outage or a shut elevator needs no word here.

const FOLDER := "res://assets/chapter1/real/"
const SHELL_PATH := FOLDER + "Basement_Real_v1.glb"
## The furniture, the sealed door and the television modelled anew (`make_props.py`, `make_tv.py`).
const FINE_PROPS_PATH := FOLDER + "Basement_Real_Props_v1.glb"
const FINE_TV_PATH := FOLDER + "Basement_Real_Tv_v1.glb"
const SMALL_PROPS_PATH := "res://assets/chapter1/Basement_Loop_v4_runtime_props.glb"
const WALLPAPER := "res://assets/chapter1/Basement_Loop_v3b_V4_wallpaper_%s.png"
const PLASTER := "res://assets/chapter1/Basement_Loop_v3b_V4_ceiling_%s.png"
const CONCRETE_SHADER := preload("res://shaders/basement_concrete.gdshader")
const PROP_SHADER := preload("res://shaders/basement_prop.gdshader")
const CARPET_SHADER := preload("res://shaders/basement_carpet.gdshader")
const PAPER_SHADER := preload("res://shaders/basement_paper.gdshader")
const FINE_SHADER := preload("res://shaders/basement_fine.gdshader")
const TV_SHADER := preload("res://shaders/basement_tv.gdshader")
const TV_GLASS_SHADER := preload("res://shaders/basement_tv_glass.gdshader")
const TV_STANDBY_SHADER := preload("res://shaders/basement_tv_standby.gdshader")
const TAPE_SHADER := preload("res://shaders/basement_tape.gdshader")

## The ambient cubes: how many across, up and along, with one layer for each of their six sides.
const CUBES := Vector3i(26, 21, 34)
const WALL := 0
const CEILING := 1
const SLAB := 2
## Which surface of the shell the model's materials stand for.
const SHELL_KINDS := {"V3B_Wallpaper": WALL, "V3B_PopcornCeiling": CEILING}
const CARPET_MATERIAL := "V3B_Carpet"
const CARPET_LAYERS := 26
const CARPET_PILE := 0.019
const CARPET_SIZE := Vector2(6.4, 8.4)
## The floor's carpet is cut into squares: those out of sight cost nothing, those far off need fewer layers.
const CARPET_SQUARES := Vector2i(4, 6)
## Up to this far from the eye (metres), this many layers; past the last, `CARPET_LAYERS_FAR`.
const CARPET_REACHES := [[1.7, 26], [2.6, 17], [3.6, 11]]
const CARPET_LAYERS_FAR := 6
const CARPET_BACKING := Color(0.045, 0.055, 0.035)
## Materials that shine or are seen through keep their own.
const KEPT_MATERIALS := ["V4_OpalGlass_Lit", "V4_Glass", "APH3_CRT_Green_Standby", "APH_XRay_Handpaint_Red", "LD_Phone_Screen"]
## Parts of the model whose finer mesh takes their place on the same node: what the stage does with them goes on.
const FINE_PARTS := ["StairCloset_Door", "StairCloset_Casing", "StairCloset_Knob", "StairCloset_Tape"]
## Props whose wooden parts one finer mesh stands for: the prop, its mesh, and whether that is laid out in the prop's own
## space (else in the model's).
const FINE_PROPS := {
	"Prop_ChildTable": ["Fine_ChildTable", false], "Prop_Windsor_A": ["Fine_Windsor", true], "Prop_Windsor_B": ["Fine_Windsor", true],
	"Prop_MediaConsole": ["Fine_MediaConsole", false], "Prop_RearSideTable": ["Fine_RearSideTable", false],
}
## The old parts of those props that stay: what is not wood.
const FINE_KEEPS := ["DVD", "Brass", "HandlePlate", "Pull", "MediaCase", "MediaSpine"]
## What the finer meshes' materials are in `FINE_SHADER`.
const FINE_KINDS := {"Real_Wood": 0, "Real_Paint": 1, "Real_Brass": 2, "Real_Dark": 3}
## The rings cups have left on the table: place, radius, strength.
const CUP_RINGS := [Vector4(-1.16, 0.60, 0.038, 0.55), Vector4(-0.93, -0.42, 0.041, 0.40), Vector4(-1.12, 0.565, 0.038, 0.30), Vector4.ZERO]
## The television, and its glass: that stays the model's own, for the terminal and the recordings are shown on it.
const TV := "Prop_CRT_TV"
const TV_GLASS := "Prop_CRT_TV_Screen_Video"
const TV_MATERIAL := "Real_Tv"
## How dirty and how dusty each kind of part is.
const CARE := {"V3B_PaintSatin": Vector2(0.95, 0.5), "V4_Prop_CRT_TV": Vector2(0.5, 0.9), "V4_Prop_Table": Vector2(0.35, 0.7), "V4_SealedDoor": Vector2(0.9, 0.2)}
const DEFAULT_CARE := Vector2(0.5, 0.6)
## The cream paint has yellowed and is knocked here and there.
const PAINT_MATERIAL := "V3B_PaintSatin"
const PAINT_AGED := Color(0.76, 0.745, 0.70)
const PAINT_CHIPPED := 0.07

## No camera draws this layer (theirs are 1 to 20), yet every lamp still knows what is on it. With no layer at all the
## engine cannot part the mesh from its lamps when the room is taken down.
const UNSEEN_LAYER := 1 << 20

var _materials: Array[ShaderMaterial] = []
var _carpets: Array[MultiMeshInstance3D] = []
var _props: Dictionary = {}
var _concrete: Dictionary = {}
## The stage's lights whose bounce is baked, in the shaders' order: the main lamp, the rear one, the CRT's, the elevator's.
var _lamps: Array[Light3D] = [null, null, null, null]
var _lamp_levels := Vector4(-1.0, -1.0, -1.0, -1.0)
var _stands := Transform3D(Basis.IDENTITY, Vector3.INF)
var _stage: Node3D


## Puts the finer furniture and door into the model as soon as it stands, before the stage reads its parts: the torn tape,
## the scattered chairs and the rest are made from what is here then. Nodes the stage looks up keep their names and places.
static func refine(model: Node3D) -> void:
	var scene := load(FINE_PROPS_PATH) as PackedScene
	if scene == null:
		push_error("The basement's finer furniture did not load: %s" % FINE_PROPS_PATH)
		return
	var fine := scene.instantiate()
	for part_name: String in FINE_PARTS:
		var part := model.find_child(part_name, true, false) as MeshInstance3D
		var better := fine.find_child(part_name, true, false) as MeshInstance3D
		if part != null and better != null:
			part.mesh = better.mesh
	for prop_name: String in FINE_PROPS:
		var prop := model.find_child(prop_name, true, false) as Node3D
		var better := fine.find_child(str(FINE_PROPS[prop_name][0]), true, false) as MeshInstance3D
		if prop == null or better == null:
			continue
		for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
			if not FINE_KEEPS.any(func(word: String) -> bool: return word in node.name):
				node.get_parent().remove_child(node)
				node.free()
		var piece := MeshInstance3D.new()
		piece.name = "%s_Fine" % prop_name
		piece.mesh = better.mesh
		prop.add_child(piece)
		if not bool(FINE_PROPS[prop_name][1]):
			piece.transform = prop.transform.affine_inverse()
	fine.free()
	_refine_tv(model)


## The cabinet and the knob go under the names the stage finds the CRT's parts by.
static func _refine_tv(model: Node3D) -> void:
	var scene := load(FINE_TV_PATH) as PackedScene
	var tv := model.find_child(TV, true, false) as Node3D
	var glass := model.find_child(TV_GLASS, true, false) as MeshInstance3D
	if scene == null or tv == null or glass == null:
		push_error("The basement's finer television did not load: %s" % FINE_TV_PATH)
		return
	for node: Node in tv.find_children("*", "MeshInstance3D", true, false):
		if node != glass and not node.is_ancestor_of(glass):
			node.get_parent().remove_child(node)
			node.free()
	var fine := scene.instantiate()
	for node: Node in fine.find_children("*", "MeshInstance3D", true, false):
		var piece := MeshInstance3D.new()
		piece.name = node.name
		piece.mesh = (node as MeshInstance3D).mesh
		tv.add_child(piece)
	fine.free()
	var sheen := ShaderMaterial.new()
	sheen.shader = TV_GLASS_SHADER
	sheen.set_shader_parameter("masks", load(FOLDER + "Real_Wall_masks.png"))
	glass.material_overlay = sheen
	# What the glass shows with nothing on it is its mesh's own material: the mesh the terminal reads stays the same.
	var standby := ShaderMaterial.new()
	standby.shader = TV_STANDBY_SHADER
	var tube := glass.mesh.duplicate() as Mesh
	tube.surface_set_material(0, standby)
	glass.mesh = tube


## Dresses the stage's finished room. `model` is its basement model.
func dress(stage: Node3D, model: Node3D, main: Light3D, rear: Light3D, crt: Light3D, elevator: Node3D) -> bool:
	_stage = stage
	_lamps[0] = main
	_lamps[1] = rear
	_lamps[2] = crt
	_lamps[3] = elevator.find_child("ElevatorSpill", true, false) as Light3D if elevator != null else null
	var shell := _swap_shell(model)
	if shell.is_empty():
		return false
	_stand_small_props()
	var carpeted: Array[MeshInstance3D] = []
	for node: Node in stage.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or (elevator != null and elevator.is_ancestor_of(part)):
			continue
		for surface in part.mesh.get_surface_count():
			var source := part.get_active_material(surface) as BaseMaterial3D
			if source == null or source.resource_name in KEPT_MATERIALS or source.emission_enabled or source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			var mapped := shell.has(part)
			var made: ShaderMaterial
			if source.resource_name == CARPET_MATERIAL:
				made = _slab(mapped) if part.name == "Room_Floor" else _backing()
				if mapped and part.name != "Room_Floor" and part not in carpeted:
					carpeted.append(part)
			elif SHELL_KINDS.has(source.resource_name):
				made = _shell_material(int(SHELL_KINDS[source.resource_name]), mapped, true)
			else:
				made = _prop(source)
			if part.material_override != null:
				part.material_override = made
			else:
				part.set_surface_override_material(surface, made)
	var floor_part := model.find_child("Room_Floor", true, false) as MeshInstance3D
	_lay_floor_carpet(floor_part)
	_lay_stair_carpet(carpeted)
	_hang_loose_paper()
	_follow()
	return true


func _process(_delta: float) -> void:
	_follow()
	_thin_the_far_carpet()


## Keeps the baked light with the lamps, and the shaders with the stage.
func _follow() -> void:
	if _stage == null:
		return
	var levels := Vector4.ZERO
	for index in _lamps.size():
		var lamp := _lamps[index]
		if lamp != null and is_instance_valid(lamp) and lamp.visible:
			levels[index] = lamp.light_energy
	if not levels.is_equal_approx(_lamp_levels):
		_lamp_levels = levels
		for material in _materials:
			material.set_shader_parameter("lamps", levels)
	var stands := _stage.global_transform if _stage.is_inside_tree() else _stage.transform
	if stands != _stands:
		_stands = stands
		var to_stage := Projection(stands.affine_inverse())
		for material in _materials:
			material.set_shader_parameter("to_stage", to_stage)


## Gives the model's shell the meshes that carry a light map. Returns the parts that got one.
func _swap_shell(model: Node3D) -> Dictionary:
	var scene := load(SHELL_PATH) as PackedScene
	if scene == null:
		push_error("The real basement's shell did not load: %s" % SHELL_PATH)
		return {}
	var shell := scene.instantiate()
	var swapped := {}
	for node: Node in shell.find_children("*", "MeshInstance3D", true, false):
		var part := model.find_child(node.name, true, false) as MeshInstance3D
		if part == null:
			# A round whose entry is a door, or a part the stage has left out.
			continue
		var worn: Array[Material] = []
		for surface in part.mesh.get_surface_count():
			worn.append(part.get_active_material(surface))
		part.mesh = (node as MeshInstance3D).mesh
		for surface in part.mesh.get_surface_count():
			part.set_surface_override_material(surface, worn[mini(surface, worn.size() - 1)])
		swapped[part] = true
	shell.free()
	return swapped


## The stage's box table, phone and clock show the v4 models; the boxes stay for what the stage does with them.
func _stand_small_props() -> void:
	var scene := load(SMALL_PROPS_PATH) as PackedScene
	if scene == null:
		push_error("The basement's small props did not load: %s" % SMALL_PROPS_PATH)
		return
	var props := scene.instantiate() as Node3D
	for pair: Array in [["BasementTable", "Prop_SideTable_v4"], ["BasementPhone", "Prop_Phone_v4"], ["BasementClock", "Prop_WallClock_v4"]]:
		var stand_in := _stage.get_node_or_null(str(pair[0])) as Node3D
		var real := props.find_child(str(pair[1]), true, false) as Node3D
		if stand_in == null or real == null:
			continue
		var place := real.transform
		var step := real.get_parent()
		while step is Node3D and step != props:
			place = (step as Node3D).transform * place
			step = step.get_parent()
		for mesh: Node in stand_in.find_children("*", "MeshInstance3D", true, false) + ([stand_in] if stand_in is MeshInstance3D else []):
			(mesh as MeshInstance3D).layers = UNSEEN_LAYER
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		real.get_parent().remove_child(real)
		real.owner = null
		stand_in.add_child(real)
		real.transform = stand_in.transform.affine_inverse() * place
		if str(pair[0]) == "BasementTable":
			_refine_side_table(real)
	props.free()


func _refine_side_table(table: Node3D) -> void:
	var scene := load(FINE_PROPS_PATH) as PackedScene
	var fine := scene.instantiate() if scene != null else null
	var better := fine.find_child("Fine_SideTable", true, false) as MeshInstance3D if fine != null else null
	if better != null:
		for node: Node in table.find_children("*", "MeshInstance3D", true, false):
			node.get_parent().remove_child(node)
			node.free()
		var piece := MeshInstance3D.new()
		piece.name = "SideTable_Fine"
		piece.mesh = better.mesh
		table.add_child(piece)
	if fine != null:
		fine.free()


func _new_material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("light_cubes", _light_cubes())
	material.set_shader_parameter("masks", load(FOLDER + "Real_Wall_masks.png"))
	_materials.append(material)
	return material


func _give_light_map(material: ShaderMaterial) -> void:
	for lamp: String in ["main", "rear", "other"]:
		material.set_shader_parameter("light_" + lamp, load(FOLDER + "Real_Light_%s.exr" % lamp))


func _shell_material(kind: int, mapped: bool, papered: bool) -> ShaderMaterial:
	var key := [kind, mapped, papered]
	if _concrete.has(key):
		return _concrete[key]
	var material := _new_material(CONCRETE_SHADER)
	_concrete[key] = material
	material.set_shader_parameter("kind", kind)
	material.set_shader_parameter("mapped", mapped)
	material.set_shader_parameter("papered", papered)
	_give_light_map(material)
	for part: String in ["base", "normal", "orm"]:
		material.set_shader_parameter(part + "_map", load(PLASTER % part if kind == CEILING else FOLDER + "Real_Concrete_%s.jpg" % part))
	_give_paper(material)
	material.set_shader_parameter("paper_normal", load(WALLPAPER % "normal"))
	return material


func _slab(mapped: bool) -> ShaderMaterial:
	return _shell_material(SLAB, mapped, false)


## What the carpet's strands are tufted into.
func _backing() -> ShaderMaterial:
	if not _props.has(CARPET_MATERIAL):
		var material := _new_material(PROP_SHADER)
		material.set_shader_parameter("albedo", CARPET_BACKING)
		material.set_shader_parameter("dust", 0.0)
		_props[CARPET_MATERIAL] = material
	return _props[CARPET_MATERIAL]


func _prop(source: BaseMaterial3D) -> ShaderMaterial:
	if _props.has(source):
		return _props[source]
	if source.resource_name == TV_MATERIAL:
		var shown := _new_material(TV_SHADER)
		shown.set_shader_parameter("print_map", load(FOLDER + "Real_Tv_print.png"))
		_props[source] = shown
		return shown
	if FINE_KINDS.has(source.resource_name) or source.resource_name.ends_with("Tape") and source.resource_name.begins_with("Real_"):
		_props[source] = _fine(source.resource_name)
		return _props[source]
	var material := _new_material(PROP_SHADER)
	_props[source] = material
	var care: Vector2 = CARE.get(source.resource_name, DEFAULT_CARE)
	material.set_shader_parameter("albedo", source.albedo_color)
	if source.albedo_texture != null:
		material.set_shader_parameter("albedo_map", source.albedo_texture)
	if source.normal_enabled and source.normal_texture != null:
		material.set_shader_parameter("has_normal", true)
		material.set_shader_parameter("normal_map", source.normal_texture)
		material.set_shader_parameter("normal_strength", source.normal_scale)
	if source.roughness_texture != null:
		material.set_shader_parameter("orm_map", source.roughness_texture)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("metallic", source.metallic if source.metallic_texture != null or source.roughness_texture == null else 0.0)
	material.set_shader_parameter("dirt", care.x)
	material.set_shader_parameter("dust", care.y)
	if source.resource_name == PAINT_MATERIAL:
		material.set_shader_parameter("albedo", PAINT_AGED)
		material.set_shader_parameter("chipped", PAINT_CHIPPED)
	return material


func _fine(material_name: String) -> ShaderMaterial:
	if not FINE_KINDS.has(material_name):
		var tape := _new_material(TAPE_SHADER)
		tape.set_shader_parameter("packing", material_name == "Real_PackingTape")
		return tape
	var material := _new_material(FINE_SHADER)
	material.set_shader_parameter("kind", int(FINE_KINDS[material_name]))
	for part: String in ["base", "normal", "orm"]:
		material.set_shader_parameter("wood_" + part, load(FOLDER + "Real_Wood_%s.jpg" % part))
	material.set_shader_parameter("cups", CUP_RINGS)
	return material


static var _cubes: ImageTexture3D


static func _light_cubes() -> ImageTexture3D:
	if _cubes != null:
		return _cubes
	var tall := load(FOLDER + "Real_Light_cubes.res") as Image
	var layers: Array[Image] = []
	for layer in CUBES.z * 6:
		layers.append(tall.get_region(Rect2i(0, layer * CUBES.y, CUBES.x, CUBES.y)))
	_cubes = ImageTexture3D.new()
	_cubes.create(Image.FORMAT_RGBAH, CUBES.x, CUBES.y, CUBES.z * 6, false, layers)
	return _cubes


func _carpet_material(on_stairs: bool) -> ShaderMaterial:
	var material := _new_material(CARPET_SHADER)
	_give_light_map(material)
	material.set_shader_parameter("pile_map", load(FOLDER + "Real_Carpet_pile.png"))
	material.set_shader_parameter("plan", load(FOLDER + "Real_Carpet_plan.png"))
	material.set_shader_parameter("pile", CARPET_PILE if not on_stairs else CARPET_PILE * 0.7)
	material.set_shader_parameter("on_stairs", on_stairs)
	return material


## The same mesh once for each layer, the tips first; the shader lifts them.
func _layers_of(mesh: Mesh, material: ShaderMaterial, node_name: String, middle := Vector3.ZERO) -> void:
	var layers := MultiMesh.new()
	layers.transform_format = MultiMesh.TRANSFORM_3D
	layers.mesh = mesh
	layers.instance_count = CARPET_LAYERS
	for index in CARPET_LAYERS:
		layers.set_instance_transform(index, Transform3D.IDENTITY)
	var carpet := MultiMeshInstance3D.new()
	carpet.name = node_name
	carpet.multimesh = layers
	carpet.material_override = material
	carpet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carpet.position = middle
	carpet.set_instance_shader_parameter("layers", float(CARPET_LAYERS))
	add_child(carpet)
	_carpets.append(carpet)


## The carpet close by keeps all its layers; the strands of what lies further off run together in the picture anyway.
func _thin_the_far_carpet() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	for carpet in _carpets:
		var eye := carpet.to_local(camera.global_position)
		var bounds := carpet.multimesh.mesh.get_aabb()
		var away := eye.distance_to(eye.clamp(bounds.position, bounds.end))
		var layers := CARPET_LAYERS_FAR
		for reach: Array in CARPET_REACHES:
			if away < float(reach[0]):
				layers = int(reach[1])
				break
		if carpet.multimesh.visible_instance_count != layers:
			carpet.multimesh.visible_instance_count = layers
			carpet.set_instance_shader_parameter("layers", float(layers))


func _lay_floor_carpet(slab: MeshInstance3D) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = CARPET_SIZE / Vector2(CARPET_SQUARES)
	var material := _carpet_material(false)
	# The slab's light map lies flat on it: three of its corners tell where any place on the floor is.
	var arrays := slab.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var lights: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var stands := _relative_to(slab)
	var corners: Array[int] = [-1, -1, -1]
	var best := [INF, -INF, -INF]
	for index in vertices.size():
		if normals[index].y < 0.95:
			continue
		var at := stands * vertices[index]
		for corner: Array in [[0, at.x + at.z, false], [1, at.x - at.z, true], [2, at.z - at.x, true]]:
			if (bool(corner[2]) and float(corner[1]) > float(best[corner[0]])) or (not bool(corner[2]) and float(corner[1]) < float(best[corner[0]])):
				best[corner[0]] = corner[1]
				corners[corner[0]] = index
	var rows := Basis()
	for row in 3:
		var at := stands * vertices[corners[row]]
		rows.x[row] = at.x
		rows.y[row] = at.z
		rows.z[row] = 1.0
	var solve := rows.inverse()
	material.set_shader_parameter("light_u", solve * Vector3(lights[corners[0]].x, lights[corners[1]].x, lights[corners[2]].x))
	material.set_shader_parameter("light_v", solve * Vector3(lights[corners[0]].y, lights[corners[1]].y, lights[corners[2]].y))
	for row in CARPET_SQUARES.y:
		for column in CARPET_SQUARES.x:
			var middle := (Vector2(column, row) + Vector2(0.5, 0.5)) * sheet.size - CARPET_SIZE * 0.5
			_layers_of(sheet, material, "FloorCarpet_%d_%d" % [column, row], Vector3(middle.x, 0.0, middle.y))


func _lay_stair_carpet(parts: Array[MeshInstance3D]) -> void:
	if parts.is_empty():
		return
	var sewn := SurfaceTool.new()
	sewn.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		for surface in part.mesh.get_surface_count():
			sewn.append_from(part.mesh, surface, _relative_to(part))
	_layers_of(sewn.commit(), _carpet_material(true), "StairCarpet")


func _give_paper(material: ShaderMaterial) -> void:
	material.set_shader_parameter("paper_base", load(WALLPAPER % "base"))
	material.set_shader_parameter("paper_marks", load(FOLDER + "Real_Paper_marks.png"))


## The wallpaper that stands off the wall where a seam has opened or a corner hangs.
func _hang_loose_paper() -> void:
	var material := _new_material(PAPER_SHADER)
	_give_paper(material)
	var loose := MeshInstance3D.new()
	loose.name = "LoosePaper"
	loose.mesh = load(FOLDER + "Real_Paper.obj") as Mesh
	loose.material_override = material
	add_child(loose)


func _relative_to(node: Node3D) -> Transform3D:
	var at := Transform3D.IDENTITY
	var step: Node = node
	while step != _stage and step is Node3D:
		at = (step as Node3D).transform * at
		step = step.get_parent()
	return at
