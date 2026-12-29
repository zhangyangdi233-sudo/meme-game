extends SceneTree
## The basement made to look real (`scripts/world/basement_real.gd`) changes looks only: the parts the stage works with
## are still there under their names, the CRT's glass still places a click, the baked light goes with the lamps, and the
## terminal's display has nothing lying over it. The moving camera's blur (`scripts/world/motion_blur.gd`) is only for a
## camera that moves as one does. The prologue's water (`scripts/world/prologue_water.gd`) leaves its world as it was.

const StageScript = preload("res://scripts/world/chapter_one_stage.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const MotionBlurScript = preload("res://scripts/world/motion_blur.gd")
const GameScript = preload("res://scripts/babel_meme_game.gd")
const BasementRealScript = preload("res://scripts/world/basement_real.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	await _test_the_finer_parts_stand_where_the_old_ones_did()
	await _test_the_glass_still_answers_as_the_models_does()
	await _test_nothing_lies_over_the_terminals_display()
	await _test_the_baked_light_goes_with_the_lamps()
	_test_only_a_moving_camera_blurs()
	await _test_the_water_lies_on_the_openings_ground()
	_test_a_fine_display_does_not_draw_more_of_the_world()
	if _failures.is_empty():
		print("basement real tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_the_finer_parts_stand_where_the_old_ones_did() -> void:
	var old := (load(StageScript.BASEMENT_MODEL_PATH) as PackedScene).instantiate() as Node3D
	root.add_child(old)
	var new := (load(StageScript.BASEMENT_MODEL_PATH) as PackedScene).instantiate() as Node3D
	root.add_child(new)
	BasementRealScript.refine(new)
	for part: String in ["StairCloset_Door", "StairCloset_Knob", "StairCloset_Tape", "Prop_CRT_TV", "Prop_ChildTable", "Prop_Windsor_A", "Prop_Windsor_B", "Prop_MediaConsole", "Prop_RearSideTable"]:
		var before := old.find_child(part, true, false) as Node3D
		var after := new.find_child(part, true, false) as Node3D
		_assert_true(after != null and before.global_transform.is_equal_approx(after.global_transform), "%s should stand where it stood" % part)
		if after == null:
			continue
		var was := _bounds(before)
		var now := _bounds(after)
		# The old television's plug lay loose behind it; everything else keeps its measure.
		var slack := 0.08 if part == "Prop_CRT_TV" else 0.05
		_assert_true(was.position.distance_to(now.position) < slack * 1.8 and was.end.distance_to(now.end) < slack * 1.8, "%s should keep its size and place: %s, was %s" % [part, now, was])
	for collider: Node in old.find_children("PropCollision_*", "CollisionObject3D", true, false):
		_assert_true(new.find_child(collider.name, true, false) != null, "%s should still stop the player" % collider.name)
	old.free()
	new.free()
	await process_frame


func _test_the_glass_still_answers_as_the_models_does() -> void:
	var source := (load(StageScript.BASEMENT_MODEL_PATH) as PackedScene).instantiate() as Node3D
	root.add_child(source)
	var plain := CrtScreen.new()
	_assert_true(plain.bind(source.find_child(BasementRealScript.TV_GLASS, true, false) as MeshInstance3D), "the model should have its glass")
	var stage := await _basement(1)
	var screen := stage.crt_screen()
	_assert_true(screen.center().is_equal_approx(plain.center()) and is_equal_approx(screen.height(), plain.height()), "the glass should be where the model has it")
	for place: Vector2 in [Vector2(0.0, 0.0), Vector2(0.12, 0.08), Vector2(-0.15, -0.1)]:
		var eye := plain.center() + plain.forward() * 0.7
		var side := plain.forward().cross(Vector3.UP)
		var toward := (plain.center() + side * place.x + Vector3.UP * place.y - eye).normalized()
		_assert_true(screen.uv_at(eye, toward).is_equal_approx(plain.uv_at(eye, toward)) and plain.uv_at(eye, toward) != CrtScreen.MISS, "a look at the glass should meet the display at the same place: %s" % place)
	source.free()
	await _free(stage)


func _test_nothing_lies_over_the_terminals_display() -> void:
	var stage := await _basement(1)
	var glass := stage.find_child(BasementRealScript.TV_GLASS, true, false) as MeshInstance3D
	_assert_true(glass.material_overlay != null, "the glass at rest should show the lamps' reflections")
	stage.crt_screen().show_display(ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8)), false)
	_assert_true(glass.material_overlay == null, "nothing should lie over the terminal's display")
	stage.crt_screen().clear_display()
	_assert_true(glass.material_overlay != null, "the reflections should come back once the terminal lets the glass go")
	await _free(stage)


func _test_the_baked_light_goes_with_the_lamps() -> void:
	var stage := await _basement(1)
	var floor_part := stage.find_child("Room_Floor", true, false) as MeshInstance3D
	var material := floor_part.get_active_material(0) as ShaderMaterial
	var lamp := stage.get_node("BasementMainLight") as Light3D
	var real := stage.get_node("BasementReal") as BasementReal
	real._process(0.0)
	_assert_true(is_equal_approx((material.get_shader_parameter("lamps") as Vector4).x, lamp.light_energy if lamp.visible else 0.0), "the lamp's bounced light should burn as the lamp does")
	lamp.visible = false
	real._process(0.0)
	_assert_true(is_zero_approx((material.get_shader_parameter("lamps") as Vector4).x), "a lamp that goes out should take its bounced light with it")
	await _free(stage)


func _test_only_a_moving_camera_blurs() -> void:
	var rest := Transform3D(Basis.IDENTITY, Vector3(1.0, 1.6, 2.0))
	_assert_true(not MotionBlurScript.is_carried(rest, rest), "a resting camera should stay sharp")
	_assert_true(MotionBlurScript.is_carried(rest, rest.translated(Vector3(0.05, 0.0, 0.0))), "a step should blur")
	_assert_true(MotionBlurScript.is_carried(rest, rest.rotated_local(Vector3.UP, 0.05)), "a turn should blur")
	_assert_true(not MotionBlurScript.is_carried(rest, rest.translated(Vector3(0.0, 0.0, 8.0))), "a camera put somewhere else should not smear")
	_assert_true(not MotionBlurScript.is_carried(rest, rest.rotated_local(Vector3.UP, PI)), "a camera turned about at once should not smear")
	_assert_true(is_equal_approx(MotionBlurScript.shutter_share(1.0 / 30.0) * 2.0, MotionBlurScript.shutter_share(1.0 / 60.0)), "the streak should be as long at any frame rate")


func _test_the_water_lies_on_the_openings_ground() -> void:
	for phase: String in [ProgressScript.PHASE_OPENING, ProgressScript.PHASE_PASSAGE]:
		var stage := StageScript.new()
		root.add_child(stage)
		_assert_true(stage.build(phase), "%s should build" % phase)
		var ground := stage.find_child("Opening_Ground_Visual", true, false) as MeshInstance3D
		var water := ground.material_override as ShaderMaterial
		_assert_true(water != null and water.shader == PrologueWater.WATER_SHADER, "%s's ground should be the water" % phase)
		_assert_true(stage.get_node("PrologueWater").find_children("*", "CollisionObject3D", true, false).is_empty(), "nothing of the water's should stand in the way")
		var full: Vector3 = water.get_shader_parameter("doorway_light")
		stage.set_door_open_ratio(1.0)
		var open: Vector3 = water.get_shader_parameter("doorway_light")
		_assert_true(open.x < full.x * 0.5 if phase == ProgressScript.PHASE_OPENING else open == full, "the water should mirror the door as it stands in %s: %s, shut %s" % [phase, open, full])
		await _free(stage)


func _test_a_fine_display_does_not_draw_more_of_the_world() -> void:
	_assert_true(is_equal_approx(GameScript.world_scale(900), 1.0), "a small window should draw every line it shows")
	_assert_true(is_equal_approx(GameScript.world_scale(1964) * 1964.0, GameScript.WORLD_LINES), "a full-screen window should draw the world with the lines the lens shows")
	_assert_true(GameScript.world_scale(0) == 1.0, "a window without a size should not stop the world")


func _basement(round_number: int) -> ChapterOneStage:
	var stage := StageScript.new()
	root.add_child(stage)
	_assert_true(stage.build(ProgressScript.PHASE_BASEMENT, round_number, true, false), "round %d should build" % round_number)
	await process_frame
	return stage


func _bounds(part: Node3D) -> AABB:
	var found := AABB()
	var first := true
	var meshes := part.find_children("*", "MeshInstance3D", true, false)
	if part is MeshInstance3D:
		meshes.append(part)
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		found = box if first else found.merge(box)
		first = false
	return found


func _free(stage: Node) -> void:
	stage.queue_free()
	await process_frame


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)
