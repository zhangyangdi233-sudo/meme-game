extends Node3D
## What lies on the altar for whoever has brought the three monkeys: a blue fountain pen, its cap on its end, on the white cloth. It is not in the light that
## was made for the church, so its shader works out what falls on it (`church_item.gdshader`), and a dark patch under it stands for the light it keeps from the
## cloth. (No class_name: whoever wants it preloads it.)

const HOME := "res://assets/special_items/"
const SHADERS := "res://shaders/church/"
const PARTS := {"mesh": "logos", "base": "logos_base", "relief": "logos_normal", "orm": "logos_orm"}
## Where it lies on the altar, in the church's axes, and how far it is turned: between two folds of the cloth, and the nib points at whoever comes up.
const LIES := Vector3(-0.11, 0.9475, -18.14)
const TURNED := 65.0
## So much more than itself the patch under it covers (metres), and so far over the cloth it lies.
const ROUND := 0.05
const OVER := 0.0004

## What of it hangs on the church's light.
var materials: Array[ShaderMaterial] = []

var _read := {}


static func is_here() -> bool:
	return ResourceLoader.exists("%s%s.res" % [HOME, PARTS["mesh"]])


## The files, each by the name `take` knows it by.
static func files() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for part: String in PARTS:
		found[part] = "%s%s.res" % [HOME, PARTS[part]]
	return found


func take(part: String, resource: Resource) -> void:
	_read[part] = resource


func place() -> void:
	name = "Item"
	position = LIES
	rotation_degrees.y = TURNED
	var mesh := _read["mesh"] as Mesh
	var look := _material("church_item")
	for picture: String in ["base", "relief", "orm"]:
		look.set_shader_parameter(picture, _read[picture])
	_stand("Thing", mesh, look)
	var box := mesh.get_aabb()
	var under := PlaneMesh.new()
	under.size = Vector2(box.size.x, box.size.z) + Vector2.ONE * ROUND * 2.0
	under.center_offset = Vector3(box.get_center().x, OVER, box.get_center().z)
	var shade := _material("church_item_shade")
	shade.set_shader_parameter("lies", Vector4(box.position.x + 0.012, 0.0, box.end.x - 0.007, 0.0))
	shade.render_priority = 2															# after the light of the candles on the same cloth
	_stand("Shade", under, shade)


func _material(shader: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("%s%s.gdshader" % [SHADERS, shader])
	materials.append(made)
	return made


func _stand(called: String, mesh: Mesh, look: ShaderMaterial) -> void:
	var node := MeshInstance3D.new()
	node.name = called
	node.mesh = mesh
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
