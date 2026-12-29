extends SceneTree
## `one_file.gd`: what is read behind the running game comes in while the game goes on, and just as well while the main thread stands still, as it does
## when the program is being closed. A material with a shader of its own is what a thread of the game's would wait for the main thread with.

const OneFileScript = preload("res://scripts/world/one_file.gd")

const SHADER_PATH := "user://one_file_test.gdshader"
const MATERIAL_PATH := "user://one_file_test.tres"
## Milliseconds after which something must have gone wrong.
const PATIENCE := 20000

var _failures: Array[String] = []
var _read: Array[Resource] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_write_files()
	await _test_it_comes_in_while_the_game_goes_on()
	await _test_it_comes_in_while_the_main_thread_stands_still()
	_test_waiting_for_it()
	await _test_two_at_a_time()
	for path: String in [SHADER_PATH, MATERIAL_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if _failures.is_empty():
		print("one file tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _write_files() -> void:
	var file := FileAccess.open(SHADER_PATH, FileAccess.WRITE)
	file.store_string("shader_type spatial;\nuniform float how = 0.5;\nvoid fragment() { ALBEDO = vec3(how); }\n")
	file.close()
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH)
	ResourceSaver.save(material, MATERIAL_PATH)


## On the thread.
func _bring() -> void:
	for time in 3:
		_read.append(ResourceLoader.load(MATERIAL_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP))


func _test_it_comes_in_while_the_game_goes_on() -> void:
	_read.clear()
	var file := OneFileScript.new(_bring)
	var until := Time.get_ticks_msec() + PATIENCE
	while not file.is_over() and Time.get_ticks_msec() < until:
		await process_frame
	_assert_true(file.is_over() and file.is_over(), "it should come in, and stay in")
	_assert_all_is_there()


func _test_it_comes_in_while_the_main_thread_stands_still() -> void:
	_read.clear()
	var file := OneFileScript.new(_bring)
	var until := Time.get_ticks_msec() + PATIENCE
	while not file.is_over() and Time.get_ticks_msec() < until:
		RenderingServer.force_sync()
		OS.delay_msec(1)
	_assert_true(file.is_over(), "its thread should not wait for the main thread")
	while not file.is_over():
		await process_frame
	_assert_all_is_there()


func _test_waiting_for_it() -> void:
	_read.clear()
	OneFileScript.new(_bring).wait()
	_assert_all_is_there()


## Somebody goes back and comes again while the first is still being read: the second must not take the first's end for its own.
func _test_two_at_a_time() -> void:
	# Each notes itself in a place of its own: of two threads that append to one list at the same moment one is lost now and then.
	var begun := [false, false]
	var goes_on := [false, false]
	var hold := func(index: int) -> void:
		begun[index] = true
		while not goes_on[index]:
			OS.delay_msec(1)
	var first := OneFileScript.new(hold.bind(0))
	var second := OneFileScript.new(hold.bind(1))
	goes_on[0] = true
	var until := Time.get_ticks_msec() + PATIENCE
	while not first.is_over() and Time.get_ticks_msec() < until:
		await process_frame
	_assert_true(first.is_over() and not second.is_over(), "the second should still be read when the first is over")
	goes_on[1] = true
	while not second.is_over() and Time.get_ticks_msec() < until:
		await process_frame
	_assert_true(second.is_over() and begun == [true, true], "both should be read: %s" % str(begun))


func _assert_all_is_there() -> void:
	_assert_true(_read.size() == 3 and _read.all(func(material: ShaderMaterial) -> bool: return material != null and material.shader != null), "every material should be there with its shader: %s" % str(_read))


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)
