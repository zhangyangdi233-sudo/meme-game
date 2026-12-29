class_name FloorTwoMirror
extends SubViewport
## A mirror on the maze's wall that shows what stands before it. The player has no body here, so it shows the corridor
## without them.
##
## It is drawn from behind its glass by an eye of its own, and only while the player is near, before it, and has it in
## sight; from further off it keeps the picture that every shiny thing around mirrors (`hotel_mirror.gdshader`).

const SHADER := "hotel_mirror.gdshader"
## So far off (metres) it begins to show what is there, and shows it all.
const SHOWS := Vector2(6.5, 5.0)
const LINES := 960
const SEES := 24.0

var _eye := Camera3D.new()
var _glass: ShaderMaterial
var _stands := Transform3D.IDENTITY
## The piece the glass is in, and where that stood when the glass was looked at last: the maze may be moved.
var _part: MeshInstance3D
var _stood := Transform3D.IDENTITY
var _size := Vector2.ONE


## Looks for the glass among the parts of a piece that stands in the world; without one there is no mirror.
static func of(parts: Array[MeshInstance3D], environment: Environment) -> SubViewport:
	for part in parts:
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as ShaderMaterial
			if material != null and material.shader.resource_path.get_file() == SHADER:
				var mirror := new()
				mirror._hang(part, surface, material, environment)
				return mirror
	return null


func _hang(part: MeshInstance3D, surface: int, material: ShaderMaterial, environment: Environment) -> void:
	name = "Mirror"
	_glass = material
	_part = part
	_stood = part.global_transform
	var arrays := part.mesh.surface_get_arrays(surface)
	var out := (part.global_basis * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[0]).normalized()
	_stands.basis = Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var box := AABB()
	for corner: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var at := _stands.basis.inverse() * (part.global_transform * corner)
		box = box.expand(at) if box.size != Vector3.ZERO else AABB(at, Vector3.ONE * 1e-5)
	_stands.origin = _stands.basis * box.get_center()
	# the glass is measured in metres, like everything here: what it shows has to know where it begins and ends
	var laid := PackedVector2Array(arrays[Mesh.ARRAY_TEX_UV])
	var glass := Rect2(laid[0], Vector2.ZERO)
	for corner in laid:
		glass = glass.expand(corner)
	_glass.set_shader_parameter("glass", Vector4(glass.position.x, glass.position.y, glass.size.x, glass.size.y))
	_size = Vector2(box.size.x, box.size.y)
	size = Vector2i(maxi(roundi(LINES * _size.x / _size.y), 1), LINES)
	use_hdr_2d = true
	msaa_3d = Viewport.MSAA_2X
	handle_input_locally = false
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye.environment = environment
	_eye.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_eye)
	_eye.current = true
	_glass.set_shader_parameter("view", get_texture())
	_glass.set_shader_parameter("viewed", 0.0)


## The player's eye is `eye` now.
func look(eye: Camera3D) -> void:
	if _part.global_transform != _stood:
		_stands = _part.global_transform * _stood.affine_inverse() * _stands
		_stood = _part.global_transform
	var from := _stands.affine_inverse() * eye.global_position
	var shows := 1.0 - smoothstep(SHOWS.y, SHOWS.x, from.length())
	var sees := from.z > 0.06 and shows > 0.0 and _is_in_sight(eye)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if sees else SubViewport.UPDATE_DISABLED
	if not sees:
		return
	_glass.set_shader_parameter("viewed", shows)
	# From behind the glass, as far as the player is before it, looking straight out through its frame.
	var basis := _stands.basis * Basis.from_scale(Vector3(-1.0, 1.0, -1.0))
	_eye.global_transform = Transform3D(basis, _stands * Vector3(from.x, from.y, -from.z))
	_eye.set_frustum(_size.y, Vector2(from.x, -from.y), from.z, from.z + SEES)
	_eye.cull_mask = eye.cull_mask


func _is_in_sight(eye: Camera3D) -> bool:
	for x: float in [-0.5, 0.0, 0.5]:
		for y: float in [-0.5, 0.0, 0.5]:
			if eye.is_position_in_frustum(_stands * Vector3(_size.x * x, _size.y * y, 0.0)):
				return true
	return false
