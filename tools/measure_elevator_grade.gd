extends SceneTree
## Measures what the opening's and the basement's environments make of 64,000 colours, so that the elevator can look the
## same when the level changes round it. Run it with a window (not headless) after changing either environment, then fit
## the car's grading to what it wrote and paste the result into `ElevatorCar`:
##   Godot --path . --script res://tools/measure_elevator_grade.gd -- <folder>
##   python tools/fit_elevator_grade.py <folder>

const ChapterOneStageScript = preload("res://scripts/world/chapter_one_stage.gd")
const SIDE := 256
## Each pixel draws one colour: 40 steps a channel, close together in the dark (8 n^3).
const PALETTE := """shader_type spatial;
render_mode unshaded, fog_disabled;
void fragment() {
	int at = int(FRAGCOORD.y) * 256 + int(FRAGCOORD.x);
	vec3 n = vec3(float(at % 40), float((at / 40) % 40), float((at / 1600) % 40)) / 39.0;
	ALBEDO = 8.0 * n * n * n;
}"""


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.unfocusable = true
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.own_world_3d = true
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.0
	view.add_child(camera)
	var shader := Shader.new()
	shader.code = PALETTE
	var material := ShaderMaterial.new()
	material.shader = shader
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	(quad.mesh as QuadMesh).size = Vector2(4.0, 4.0)
	quad.position.z = -1.0
	quad.material_override = material
	view.add_child(quad)
	var stage := ChapterOneStageScript.new()
	stage._build_environment(Color.BLACK, 0.0)
	var opening: Environment = stage._environment
	stage._build_environment(Color.BLACK, 0.0)
	stage._dress_basement_environment()
	var basement: Environment = stage._environment
	for environment: Environment in [opening, basement]:
		environment.glow_enabled = false
		environment.volumetric_fog_enabled = false
		environment.ssao_enabled = false
		environment.ssil_enabled = false
	var folder: String = OS.get_cmdline_user_args()[0]
	for level: Array in [["opening", opening], ["basement", basement]]:
		camera.environment = level[1]
		for frame in 4:
			await process_frame
			RenderingServer.force_draw(false)
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBAF)
		var file := FileAccess.open("%s/%s.bin" % [folder, level[0]], FileAccess.WRITE)
		file.store_buffer(image.get_data())
		file.close()
	stage.free()
	quit(0)
