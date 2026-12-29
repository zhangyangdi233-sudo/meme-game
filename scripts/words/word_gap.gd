extends MeshInstance3D
## What is to be seen where a word was broken out of the lighted panel of a sign that is part of a model (`words_tray.gdshader`): one flat sheet just
## before the panel, as large as the piece that is gone. This node's own axes: x to the right of whoever reads the sign, y up, z out of it.

const Changer = preload("res://scripts/words/thing_changer.gd")
const TRAY := preload("res://shaders/words_tray.gdshader")
## A mesh's own number: 1 while the panel round it is lit.
const BURNS := "gap_burns"
## How far before the panel it lies (metres).
const BEFORE := 0.0006


func _init(size: Vector2, skin: ShaderMaterial) -> void:
	name = "Gap"
	var sheet := QuadMesh.new()
	sheet.size = size
	mesh = sheet
	material_override = skin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta(Changer.BARE, true)
	visible = false


## For all gaps of one size: `rest` says on which side of them the panel is still whole, -1 left, 1 right; how bright the panel is (linear).
static func skin(size: Vector2, rest: float, panel: Color) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = TRAY
	made.set_shader_parameter(&"gap_size", size)
	made.set_shader_parameter(&"gap_side", rest)
	made.set_shader_parameter(&"gap_panel", Vector3(panel.r, panel.g, panel.b))
	return made
