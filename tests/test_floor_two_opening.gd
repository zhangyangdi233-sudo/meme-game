extends SceneTree
## The first moments of floor two (`floor_two_opening.gd`) and the fall through the gap (`floor_two_fall.gd`): both play by themselves, in one order,
## without a jump of the picture, and end whatever the voice and the storeys do.

const Opening = preload("res://scripts/world/floor_two/floor_two_opening.gd")
const Fall = preload("res://scripts/world/floor_two/floor_two_fall.gd")

const TICK := 1.0 / 60.0
## The lift's doorway is at 0; the player comes out of it.
const COMES_OUT := Vector2(0.0, 0.5)
const WALKING := Vector2(0.0, 1.2)
const ORDER := [Opening.Part.WAITS, Opening.Part.LISTENS, Opening.Part.LOOKS_UP, Opening.Part.WATCHES, Opening.Part.COMES_BACK, Opening.Part.OVER]
const FALLS_IN := [Fall.Part.TIPS, Fall.Part.FALLS, Fall.Part.DARK, Fall.Part.LIES, Fall.Part.RISES, Fall.Part.OVER]

var _failures: Array[String] = []
var _spoke: Array[PackedStringArray] = []
var _looked := 0
var _ended := 0


func _init() -> void:
	_test_nothing_begins_inside_the_lift()
	_test_it_plays_in_order(9.0, 6.0)
	_test_it_plays_in_order(0.5, 0.5)
	_test_it_ends_without_voice_and_storeys()
	_test_whoever_skips_is_free()
	for seed_ in 6:
		_test_the_fall(seed_)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two opening tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_nothing_begins_inside_the_lift() -> void:
	var opening := _opening()
	opening.come(Vector2(0.0, 0.1), Vector2.ZERO, WALKING)
	_check(opening.part == Opening.Part.WAITS and _spoke.is_empty(), "in the lift nothing begins")
	_check(not opening.is_running(), "in the lift the player is free")


## The words take `talks` seconds, the storeys `darkens` from the moment they are looked at.
func _test_it_plays_in_order(talks: float, darkens: float) -> void:
	var name_ := "words %.1f s, storeys %.1f s: " % [talks, darkens]
	var opening := _opening()
	var here := COMES_OUT
	opening.come(here, Vector2(12.0, -5.0), WALKING)
	_check(_spoke.size() == 1 and _spoke[0] == Opening.LINES, name_ + "he says his three lines, once")
	var parts: Array[int] = [Opening.Part.WAITS]
	var time := 0.0
	var watched := -1.0
	var gaze := opening.gaze
	var highest := gaze.y
	while opening.part != Opening.Part.OVER and time < 60.0:
		if opening.part != parts[-1]:
			parts.append(opening.part)
		if time >= talks:
			opening.has_spoken()
		if _looked > 0 and watched < 0.0:
			watched = time
		if watched >= 0.0 and time - watched >= darkens:
			opening.well_is_done()
		_check(opening.is_running(), name_ + "nobody steers while it plays")
		opening.advance(here, TICK)
		here += opening.steps * TICK
		_check((opening.gaze - gaze).length() < 160.0 * TICK, name_ + "the head jumps by %.1f degrees at %.2f s" % [(opening.gaze - gaze).length(), time])
		gaze = opening.gaze
		highest = maxf(highest, gaze.y)
		time += TICK
	parts.append(opening.part)
	_check(parts == ORDER, name_ + "the parts come in order: %s" % [parts])
	_check(_looked == 1 and _ended == 1, name_ + "it looks up once and ends once")
	_check(highest > 40.0, name_ + "it looks up into the well (%.0f degrees)" % highest)
	_check(absf(opening.gaze.x) < 3.0 and absf(opening.gaze.y - Opening.AHEAD.y) < 6.5, name_ + "it looks ahead again: %s" % opening.gaze)
	_check(here.distance_to(Opening.STANDS) < 0.4, name_ + "it stands before the well: %s" % here)
	_check(opening.steps == Vector2.ZERO and not opening.is_running(), name_ + "the player is free afterwards")


func _test_it_ends_without_voice_and_storeys() -> void:
	var opening := _opening()
	opening.come(COMES_OUT, Vector2.ZERO, WALKING)
	var time := 0.0
	while opening.is_running() and time < 90.0:
		opening.advance(Opening.STANDS, TICK)
		time += TICK
	_check(not opening.is_running() and time < Opening.WAITS_FOR_WORDS + Opening.WAITS_FOR_WELL + 8.0, "nobody is held for ever: %.0f s" % time)


func _test_whoever_skips_is_free() -> void:
	var opening := _opening()
	opening.skip()
	opening.come(COMES_OUT, Vector2.ZERO, WALKING)
	_check(not opening.is_running() and _spoke.is_empty(), "after skipping it does not begin any more")


func _test_the_fall(seed_: int) -> void:
	var fall := Fall.new()
	fall._random.seed = seed_
	var heard: Array[StringName] = []
	fall.sounded.connect(func(what: StringName) -> void: heard.append(what))
	var from := Transform3D(Basis(Vector3.UP, 0.7), Vector3(5.1, 1.56, -20.7))
	var back := Transform3D(Basis(Vector3.UP, -0.4), Vector3(5.1, 1.56, -17.9))
	fall.begin(from)
	var parts: Array[int] = [Fall.Part.TIPS]
	var time := 0.0
	var landed := 0
	var last := fall.camera
	while not fall.is_over() and time < 20.0:
		if fall.advance(TICK):
			landed += 1
			fall.stand(back)
			_check(fall.darkness == 1.0, "fall %d: it is dark when it lands" % seed_)
		if fall.part != parts[-1]:
			parts.append(fall.part)
		_check(fall.camera.is_finite() and fall.camera.basis.determinant() > 0.99, "fall %d: the camera stays a camera" % seed_)
		# What cannot be seen yet does not count: it comes out of the dark.
		if fall.part in [Fall.Part.LIES, Fall.Part.RISES] and fall.darkness < 1.0:
			_check(fall.camera.origin.y > 0.05, "fall %d: it does not go through the floor (%.2f m)" % [seed_, fall.camera.origin.y])
		if fall.part == Fall.Part.RISES and parts[-1] == Fall.Part.RISES and last.origin.y < 3.0:
			_check(last.origin.distance_to(fall.camera.origin) < 0.12, "fall %d: hands lift it without a jump" % seed_)
		last = fall.camera
		time += TICK
	_check(parts == FALLS_IN, "fall %d: the parts come in order: %s" % [seed_, parts])
	_check(landed == 1 and heard == ([&"falls", &"lands", &"taken"] as Array[StringName]), "fall %d: it is heard once each: %s" % [seed_, heard])
	_check(fall.camera.origin.distance_to(back.origin) < 0.02 and fall.camera.basis.get_rotation_quaternion().angle_to(back.basis.get_rotation_quaternion()) < 0.02, "fall %d: it ends in the player's own eye" % seed_)
	_check(fall.darkness == 0.0 and time < 8.0, "fall %d: it is over soon (%.1f s) and light" % [seed_, time])


func _opening() -> Opening:
	_spoke.clear()
	_looked = 0
	_ended = 0
	var opening := Opening.new()
	opening.speaks.connect(func(lines: PackedStringArray) -> void: _spoke.append(lines))
	opening.looks_up.connect(func() -> void: _looked += 1)
	opening.over.connect(func() -> void: _ended += 1)
	return opening


func _check(right: bool, what: String) -> void:
	if not right and not _failures.has(what):
		_failures.append(what)
