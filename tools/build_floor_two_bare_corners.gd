extends SceneTree
## What takes the shadows of the monkeys off the walls once they have been taken along (`shaders/floor_two_bare_corner.gdshader`). To be made
## again whenever floor two's light has been baked again, in three steps; `<dir>` is a folder outside the project:
##   godot --path . --script res://tools/build_floor_two_bare_corners.gd -- photograph <dir>		(it draws: not headless)
##   python3 source_assets/floor_two_models/bare_corners.py <dir>
##   godot --headless --path . --script res://tools/build_floor_two_bare_corners.gd -- build <dir>	-> assets/floor_two/bare_corners.res

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Film = preload("res://scripts/world/floor_two/floor_two_film.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Side = preload("res://scripts/world/floor_two/floor_two_side.gd")
const TO := "res://assets/floor_two/bare_corners.res"
const FINE := 128
## Each of the 36 walls is 64 pixels wide in the finished picture, and raised by up to 1 + MOST, as the shader has it.
const WIDE := 384
const MOST := 8.0
const STEP := 1.0 / 60.0


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var told := OS.get_cmdline_user_args()
	if told.size() == 2 and told[0] == "photograph":
		await _photograph(told[1])
	elif told.size() == 2 and told[0] == "build":
		_build(told[1])
	else:
		push_error("photograph <dir> or build <dir>")
	quit()


## Each wall straight on, from a hand's breadth before it, so that nothing stands in between.
func _photograph(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var view := SubViewport.new()
	view.size = Vector2i.ONE * FINE
	view.own_world_3d = true
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var floor_two := Floor.new()
	var film := Film.new()
	view.add_child(floor_two)
	view.add_child(film)
	film.build(floor_two)
	var eye := Camera3D.new()
	eye.set_orthogonal(Side.BARE_WIDE, 0.004, 0.2)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	eye.environment = air
	view.add_child(eye)
	eye.make_current()
	var rules := floor_two.rules
	floor_two.begin("crooked")
	for look in Looks.NAMES.size():
		rules.look = look
		for index in Plan.STATUES.size():
			var row: Array = Plan.STATUES[index]
			var stands := Plan.statue(row)
			var place := Transform3D(Basis(Vector3.BACK, Plan.statue_turn(row)), Vector3(stands.x, stands.y, 0.0))
			var beside := stands - Vector2.ONE.normalized().rotated(Plan.statue_turn(row))
			rules.x = beside.x
			rules.y = beside.y
			for i in 8:
				floor_two.advance(STEP)
			for wall in 2:
				eye.transform = floor_two.outside.transform * place * Side.bare_wall(wall).translated_local(Vector3(0.0, 0.0, 0.028))
				floor_two.show_now()
				for i in 3:
					await process_frame
					await RenderingServer.frame_post_draw
				var seen := view.get_texture().get_image()
				seen.convert(Image.FORMAT_RGBF)
				var file := FileAccess.open(dir.path_join("wall_%s_%d_%d.raw" % [Looks.NAMES[look], index, wall]), FileAccess.WRITE)
				file.store_buffer(seen.get_data())
	print("photographed")


func _build(dir: String) -> void:
	var told := FileAccess.get_file_as_bytes(dir.path_join("raised.raw")).to_float32_array()
	var picture := Image.create_empty(WIDE, WIDE, false, Image.FORMAT_RGB8)
	for y in WIDE:
		for x in WIDE:
			var at := (y * WIDE + x) * 3
			var code := func(value: float) -> float: return sqrt(clampf((value - 1.0) / MOST, 0.0, 1.0))
			picture.set_pixel(x, y, Color(code.call(told[at]), code.call(told[at + 1]), code.call(told[at + 2])))
	print("saved ", ResourceSaver.save(ImageTexture.create_from_image(picture), TO, ResourceSaver.FLAG_COMPRESS))
