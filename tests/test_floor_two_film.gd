extends SceneTree
## Floor two filmed by the one who walks through it: the hands move the picture and never the player, they are calm while
## the X-ray is held, the frame lies where the player sees it, and what brightens the picture does so before the lens.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Film = preload("res://scripts/world/floor_two/floor_two_film.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Picture = preload("res://scripts/world/floor_two/floor_two_picture.gd")
const Xray = preload("res://scripts/world/floor_two/floor_two_xray.gd")
const Lens = preload("res://scripts/world/body_lens.gd")
const Hud = preload("res://scripts/ui/floor_two_hud.gd")

const STEP := 1.0 / 60.0

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_the_hands_never_move_the_player()
	_test_the_frame_is_where_it_is_seen()
	_test_the_glow_is_told_to_the_lens()
	_test_the_marks_follow_the_lens()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two film tests passed")
	quit(0 if _failures.is_empty() else 1)


func _turned(floor_two: Floor) -> float:
	return rad_to_deg(floor_two.sway.basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY))


func _test_the_hands_never_move_the_player() -> void:
	var filmed := Floor.new()
	var plain := Floor.new()
	var film := Film.new()
	for floor_two: Floor in [filmed, plain]:
		root.add_child(floor_two)
	root.add_child(film)
	film.build(filmed)
	plain.build()
	var steps := [0]
	film.body.stepped.connect(func(_weight: float, _running: float) -> void: steps[0] += 1)
	for floor_two: Floor in [filmed, plain]:
		floor_two.begin("maze")
	var most := 0.0
	for index in 180:
		for floor_two: Floor in [filmed, plain]:
			floor_two.look_by(0.004 * sin(index * 0.1), 0.0)
			floor_two.advance(STEP, Vector2.DOWN if index < 120 else Vector2.ZERO)
		most = maxf(most, _turned(filmed))
	_assert(is_equal_approx(filmed.rules.x, plain.rules.x) and is_equal_approx(filmed.rules.y, plain.rules.y), "the shake should not move the player")
	_assert(is_equal_approx(filmed.rules.yaw, plain.rules.yaw), "the shake should not turn the player")
	_assert(most > 0.5 and most < 8.0, "a walk should shake the picture by some degrees, not %.2f" % most)
	_assert(steps[0] >= 2, "the feet should be heard of")
	_assert(plain.sway == Transform3D.IDENTITY, "without a camera nothing should sway")
	# While the frame is held the hands are still: here where there is nothing to find in it.
	filmed.rules.yaw = PI
	filmed.hold_xray(true)
	var held := 0.0
	var loose := 0.0
	for index in 240:
		filmed.advance(STEP)
		if index > 120:
			held = maxf(held, _turned(filmed))
	filmed.hold_xray(false)
	for index in 240:
		filmed.advance(STEP)
		if index > 120:
			loose = maxf(loose, _turned(filmed))
	_assert(held < loose * 0.6, "the X-ray should be held more still (%.2f) than the camera (%.2f)" % [held, loose])
	for made: Node in [film, filmed, plain]:
		made.free()


func _test_the_frame_is_where_it_is_seen() -> void:
	for aspect: float in [16.0 / 9.0, 16.0 / 10.0]:
		var frame := Film.flat_frame(aspect, 1.0)
		_assert(Lens.flat_to_picture(frame.position, aspect).distance_to(Rules.KEY_FRAME.position) < 0.001, "the frame's upper corner should be seen where the rules want it")
		_assert(Lens.flat_to_picture(frame.end, aspect).distance_to(Rules.KEY_FRAME.end) < 0.001, "the frame's lower corner should be seen where the rules want it")
	_assert(Film.flat_frame(16.0 / 9.0, 0.0).is_equal_approx(Rules.KEY_FRAME), "a flat lens leaves the frame as it is")


## What a grown room leaves behind it is laid in before the lens, never on the screen; what the frame shows stands in the world and needs no colours.
func _test_the_glow_is_told_to_the_lens() -> void:
	var rules := Rules.new()
	rules.begin("crooked")
	var picture := Picture.new()
	picture.film = Xray.new()
	rules.holding = true
	picture.show_rules(rules)
	_assert(not picture.film.shown and not picture.visible, "a frame that is held should not colour the picture")
	rules.glow = 1.0
	picture.show_rules(rules)
	_assert(picture.film.shown and not picture.visible, "the glow should come before the lens, not on the screen")
	_assert(picture.film.tint_outside.y > 1.0, "the glow should make the picture brighter, not %s" % picture.film.tint_outside)
	rules.glow = 0.0
	picture.show_rules(rules)
	_assert(not picture.film.shown, "the glow should go again")
	picture.free()


func _test_the_marks_follow_the_lens() -> void:
	var hud := Hud.new()
	hud.size = Vector2(1600.0, 900.0)
	var line := PackedVector2Array([Vector2(480.0, 200.0), Vector2(1120.0, 200.0)])
	_assert(hud._on_glass(line) == line, "without a lens a line stays as it is")
	hud.bend = func(at: Vector2) -> Vector2: return Lens.flat_to_picture(at, 16.0 / 9.0)
	var bent := hud._on_glass(line)
	_assert(bent.size() > 10 and bent[bent.size() / 2].y < bent[0].y - 1.0, "a line above the middle should bow upwards")
	hud.free()


func _assert(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
