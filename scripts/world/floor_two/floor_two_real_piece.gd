class_name FloorTwoRealPiece
extends "res://scripts/world/floor_two/floor_two_piece.gd"
## A piece of floor two as it was modelled and lit in Blender (`source_assets/floor_two_models`). Its scene holds one mesh
## or, for the maze, one for every corridor and crossing; all their light is baked, so to dim the piece is to dim that.
## The numbers its shaders want of every single mesh (which page of light, which place it mirrors) are kept in the scene.

const SHIFT := "lm_shift"
const SHARE := "share"
const CUT := "cut"
## What every single mesh was told when it was baked.
const BAKED := [SHIFT, "lamps", "mirror_at", "mirror_size"]
## What the scene of the maze carries: every corridor's and crossing's place in the plan (Rect2) and the names of those one
## can see from there. Its meshes bear the same names.
const PLACES := "places"
const SIGHT := "sight"

var _parts: Array[MeshInstance3D] = []
var _level := 1.0
## Corridors and crossings that are not as bright as the rest, by name.
var _own := {}
var _stands_in := ""
var _seen := 0
## Whether its materials end where a look does (`wear`).
var _ends := false


## Every mesh of the piece.
func parts() -> Array[MeshInstance3D]:
	if _parts.is_empty():
		for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			_parts.append(part)
	return _parts


func set_light(level: float) -> void:
	if is_equal_approx(level, _level):
		return
	_level = level
	for part in parts():
		_shine(part)


func set_light_of(cell: String, level: float) -> void:
	if is_equal_approx(level, _own.get(cell, 1.0)):
		return
	_own[cell] = level
	for part in parts():
		if part.name == cell:
			_shine(part)


func _shine(part: MeshInstance3D) -> void:
	var shift: Vector4 = part.get_instance_shader_parameter(SHIFT)
	shift.w = _level * float(_own.get(String(part.name), 1.0))
	part.set_instance_shader_parameter(SHIFT, shift)


func set_share(share: float) -> void:
	for part in parts():
		part.set_instance_shader_parameter(SHARE, share)


func be_seen(looks: int) -> void:
	if looks == _seen:
		return
	if not _ends:
		push_error("%s is in every look: its materials do not know where one ends (FloorTwoPieces.let_be_left_out)" % scene_file_path.get_file())
	_seen = looks
	for part in parts():
		part.set_instance_shader_parameter(CUT, float(looks))


func look_from(place: Vector2) -> void:
	if not has_meta(PLACES):
		return
	var places: Dictionary = get_meta(PLACES)
	var stands_in := ""
	if _stands_in != "" and (places[_stands_in] as Rect2).has_point(place):
		return
	for cell: String in places:
		if (places[cell] as Rect2).has_point(place):
			stands_in = cell
			break
	# Between two of them, or somewhere the plan does not know: what was seen last, or everything.
	if stands_in == "" and not _stands_in.is_empty():
		return
	_stands_in = stands_in
	var sight: Dictionary = get_meta(SIGHT)
	for part in parts():
		part.visible = stands_in == "" or (sight[stands_in] as PackedStringArray).has(part.name)


## Wears materials that end where a look does instead of its own; the meshes, which pieces share, keep theirs. Of a piece that is to lose a part
## (`keep_only`) that has to go first.
func wear(instead: Callable) -> void:
	_ends = true
	for part in parts():
		for index in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(index) as ShaderMaterial
			if material != null:
				part.set_surface_override_material(index, instead.call(material))


## Leaves only what lies in a part of the plan: a piece may hold two things of which only one is wanted. `cut` keeps the
## meshes that have been cut like that, for the next piece of the same name.
func keep_only(place: Rect2, cut: Dictionary) -> void:
	for part in parts():
		var key := [part.mesh, place]
		if not cut.has(key):
			cut[key] = _within(part.mesh, part.transform, place)
		part.mesh = cut[key]


## Takes what lies in a part of the plan out of the mesh of this name and hangs it on that as one of its own. Lit and seen
## like the rest, it can be left out by itself (`layers`). Null if there is no such mesh.
func set_apart(cell: String, place: Rect2) -> MeshInstance3D:
	for part in parts():
		if part.name == cell:
			var apart := MeshInstance3D.new()
			for told: String in BAKED:
				apart.set_instance_shader_parameter(told, part.get_instance_shader_parameter(told))
			apart.mesh = _within(part.mesh, part.transform, place)
			part.mesh = _within(part.mesh, part.transform, place, false)
			part.add_child(apart)
			apart.name = cell
			_parts.append(apart)
			return apart
	return null


## Leaves what is made of this material out of the mesh of this name.
func leave_out(cell: String, material: String) -> void:
	for part in parts():
		if part.name != cell:
			continue
		var whole := part.mesh as ArrayMesh
		for surface in whole.get_surface_count():
			if whole.surface_get_name(surface) == material:
				part.mesh = whole.duplicate()
				(part.mesh as ArrayMesh).surface_remove(surface)
				return


## What of a mesh lies in this part of the plan, or, `inside` being false, what does not.
static func _within(mesh: Mesh, stands: Transform3D, place: Rect2, inside := true) -> ArrayMesh:
	const TRIANGLE := 3
	const OWN_NUMBERS := [
		Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT,
	]
	var made := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for first in range(0, all.size(), TRIANGLE):
			var middle := stands * ((points[all[first]] + points[all[first + 1]] + points[all[first + 2]]) / TRIANGLE)
			if place.has_point(Vector2(middle.x, middle.y)) == inside:
				kept.append_array(all.slice(first, first + TRIANGLE))
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		var kinds := 0
		for shift: int in OWN_NUMBERS:
			kinds |= (mesh as ArrayMesh).surface_get_format(surface) & Mesh.ARRAY_FORMAT_CUSTOM_MASK << shift
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, kinds)
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface))
	return made


## The materials it is made of; pieces share them.
func materials() -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for part in parts():
		for index in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(index) as ShaderMaterial
			if material != null and not found.has(material):
				found.append(material)
	return found
