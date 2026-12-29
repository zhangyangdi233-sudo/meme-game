extends SceneTree
## The storeys above and below the hotel's hall can be turned about the well and put out (`HotelFloor.set_storey`).
## - Each was cut out of the building, so nothing of it may reach into its neighbour, and both cut ends are closed with concrete that shows as soon as the
##   neighbour stands otherwise.
## - With its lamps out a storey keeps what falls on it from our hall; our hall loses what fell on it from the others and keeps what its exit signs and the
##   fire box shed.
## - It may be called for every storey in every frame, so it makes nothing. The hall's mirrors take new pictures of the well once all is still.

const HotelFloorScript = preload("res://scripts/world/hotel_floor.gd")
const LAST := 13
const STOREY := 3.0
## From its slab's underside to the top of its ceiling's void, and how far the two halves of a cut overlap.
const LOW := -0.24
const HIGH := 2.76
const SEAM := 0.0025
const AXIS := Vector3(0.0, 0.0, -6.05)

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var hotel: HotelFloor = HotelFloorScript.new()
	hotel.load_level()
	root.add_child(hotel)
	hotel.place()
	_test_every_storey_is_there(hotel)
	_test_nothing_reaches_into_a_neighbour(hotel)
	_test_a_storey_turns_as_one(hotel)
	_test_cut_ends_show_when_storeys_part(hotel)
	_test_every_piece_knows_its_lamps(hotel)
	_test_lamps_go_out_storey_by_storey(hotel)
	_test_our_hall_loses_the_light_of_the_others(hotel)
	_test_our_hall_never_turns(hotel)
	_test_it_makes_nothing(hotel)
	await _test_the_mirrors_look_again(hotel)
	hotel.free()
	if _failures.is_empty():
		print("hotel storeys tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_every_storey_is_there(hotel: HotelFloor) -> void:
	_assert_true(hotel.storeys() == range(-LAST, LAST + 1), "thirteen storeys above, ours, thirteen below: %s" % [hotel.storeys()])


func _test_nothing_reaches_into_a_neighbour(hotel: HotelFloor) -> void:
	for part in _parts(hotel):
		var number: int = part.get_meta("storey")
		if absi(number) == LAST:																# the ends of the tower have no neighbour
			continue
		var box := part.transform * part.mesh.get_aabb()
		_assert_true(box.position.y > STOREY * number + LOW - SEAM and box.end.y < STOREY * number + HIGH + SEAM,
				"%s reaches from %.3f to %.3f" % [part.name, box.position.y - STOREY * number, box.end.y - STOREY * number])


func _test_a_storey_turns_as_one(hotel: HotelFloor) -> void:
	var built := {}
	for part in _parts(hotel):
		built[part] = part.transform
	var lamps := _lamps_of(hotel, 1)
	_assert_true(lamps.size() > 4, "setup: the lamps of the storey above us make highlights, %d do" % lamps.size())
	var places := lamps.map(func(lamp: SpotLight3D) -> Vector3: return lamp.position)
	hotel.set_storey(1, 0.5, 1.0)
	var about := Basis(Vector3.UP, 0.5)
	for part: MeshInstance3D in built:
		var stood: Transform3D = built[part]
		if part.get_meta("storey") == 1:
			_assert_true(part.position.is_equal_approx(AXIS + about * (stood.origin - AXIS)) and part.basis.is_equal_approx(about * stood.basis), "%s should turn about the well" % part.name)
		else:
			_assert_true(part.transform == stood, "%s should stay" % part.name)
	for index in lamps.size():
		_assert_true((lamps[index] as SpotLight3D).position.is_equal_approx(AXIS + about * (places[index] - AXIS)), "its lamps should turn with it")
	hotel.set_storey(1, 0.0, 1.0)
	for part: MeshInstance3D in built:
		_assert_true(part.transform.is_equal_approx(built[part]), "%s should be back where it was built" % part.name)


func _test_cut_ends_show_when_storeys_part(hotel: HotelFloor) -> void:
	var ends := _parts(hotel).filter(func(part: MeshInstance3D) -> bool: return part.has_meta("over"))
	_assert_true(ends.size() == LAST * 2 * 2, "two ends at every cut, %d are there" % ends.size())
	_assert_true(ends.all(func(end: MeshInstance3D) -> bool: return not end.visible), "nothing of them should show as the hotel was built")
	hotel.set_storey(2, 0.25, 1.0)
	for end: MeshInstance3D in ends:
		var at_the_cut := [end.get_meta("storey"), end.get_meta("over")].has(2)
		_assert_true(end.visible == at_the_cut, "%s should %s" % [end.name, "show" if at_the_cut else "stay hidden"])
		if at_the_cut:
			var apart := 0.25 if end.get_meta("storey") == 2 else -0.25
			_assert_true(is_equal_approx(end.get_instance_shader_parameter("turned"), apart), "%s should know how far it is turned" % end.name)
	hotel.set_storey(3, 0.25, 1.0)
	for end: MeshInstance3D in ends:
		if [end.get_meta("storey"), end.get_meta("over")] in [[2, 3], [3, 2]]:
			_assert_true(not end.visible, "storeys that turned alike lie on one another again")
	hotel.set_storey(2, 0.0, 1.0)
	hotel.set_storey(3, 0.0, 1.0)


## A sheet of light holds what one storey's lamps shed. Whoever takes it for that of another's shines when all is dark.
func _test_every_piece_knows_its_lamps(hotel: HotelFloor) -> void:
	for part in _parts(hotel):
		var by := _lit_by(part)
		var closes: bool = part.has_meta("over")
		var page: float = (part.get_meta("light_at") as Vector4).x
		_assert_true(closes or (page == 0.0) == (by == 0), "%s: its light was baked with %s, but it goes with storey %d" % [part.name, "our hall" if page == 0.0 else "another storey", by])
		_assert_true(by != 0 or part.has_meta("rest_at") and part.has_meta("lack_at"), "%s: nobody knows what it looks like in the dark" % part.name)


func _test_lamps_go_out_storey_by_storey(hotel: HotelFloor) -> void:
	hotel.set_storey(1, 0.0, 0.0)
	var kept := 0
	for part in _parts(hotel):
		var by := _lit_by(part)
		_assert_true(_burns(part) == (0.0 if by == 1 else 1.0), "%s is lit by storey %d and should shine %s" % [part.name, by, "no more" if by == 1 else "as before"])
		if by == 1 and part.has_meta("rest_at"):
			kept += 1
			_assert_true(_sheet(part, "lm_rest") == 1.0, "%s should keep what our hall sheds on it" % part.name)
	_assert_true(kept >= 5, "setup: walls, floor, lift and cut ends of the storey above us were baked in the dark, %d were" % kept)
	_assert_true(_lamps_of(hotel, 1).all(func(lamp: SpotLight3D) -> bool: return not lamp.visible), "no highlights of lamps that are out")
	# all the others go out too, then ours: nothing shines any more but the exit signs in our hall
	for number: int in hotel.storeys():
		if number != 0:
			hotel.set_storey(number, 0.0, 0.0)
	hotel.set_storey(0, 0.0, 0.0)
	for part in _parts(hotel):
		_assert_true(_burns(part) == 0.0, "%s should be dark" % part.name)
		if part.has_meta("rest_at"):
			_assert_true(_sheet(part, "lm_rest") == (1.0 if _lit_by(part) == 0 else 0.0), "%s is lit by storey %d, %.2f is left" % [part.name, _lit_by(part), _sheet(part, "lm_rest")])
	for mirror: ReflectionProbe in hotel.find_children("*", "ReflectionProbe", true, false):
		_assert_true(mirror.intensity == 0.0, "the mirrors were taken with the lamps burning")
	for number: int in hotel.storeys():
		hotel.set_storey(number, 0.0, 1.0)
	for part in _parts(hotel):
		_assert_true(_burns(part) == 1.0, "%s should shine again" % part.name)
		_assert_true(not part.has_meta("rest_at") or _sheet(part, "lm_rest") == 0.0, "%s has its own light again" % part.name)


func _test_our_hall_loses_the_light_of_the_others(hotel: HotelFloor) -> void:
	var ours := _parts(hotel).filter(func(part: MeshInstance3D) -> bool: return _lit_by(part) == 0)
	_assert_true(ours.all(func(part: MeshInstance3D) -> bool: return _sheet(part, "lm_lack") == 0.0), "nothing is missing while all burn")
	var gone := 0.0
	for number: int in [3, 2, 1, -1, -2, -3]:
		hotel.set_storey(number, 0.0, 0.0)
		for part: MeshInstance3D in ours:
			_assert_true(_sheet(part, "lm_lack") > gone, "%s should lose what storey %d shed on it" % [part.name, number])
		gone = _sheet(ours[0], "lm_lack")
	_assert_true(is_equal_approx(gone, 1.0), "with all of them out all of it is missing, not %.2f" % gone)
	hotel.set_storey(0, 0.0, 0.0)
	_assert_true(ours.all(func(part: MeshInstance3D) -> bool: return _sheet(part, "lm_lack") == 0.0), "in the dark nothing can be missing")
	for number: int in hotel.storeys():
		hotel.set_storey(number, 0.0, 1.0)


func _test_our_hall_never_turns(hotel: HotelFloor) -> void:
	hotel.set_storey(0, 1.0, 1.0)
	for part in _parts(hotel):
		if part.get_meta("storey") == 0:
			_assert_true(part.basis.is_equal_approx(Basis.IDENTITY), "%s should not turn: one stands on it" % part.name)


func _test_it_makes_nothing(hotel: HotelFloor) -> void:
	var before := hotel.find_children("*", "", true, false).size()
	var started := Time.get_ticks_usec()
	var many := 0
	for step in 40:
		for number: int in hotel.storeys():
			hotel.set_storey(number, 0.01 * step * number, 0.5 + 0.01 * step)
			many += 1
	var each := float(Time.get_ticks_usec() - started) / many
	print("one call takes %.0f microseconds" % each)
	_assert_true(hotel.find_children("*", "", true, false).size() == before, "nothing new should stand in the hotel")
	hotel.set_storey(LAST + 1, 1.0, 0.0)														# a storey that is not there


func _test_the_mirrors_look_again(hotel: HotelFloor) -> void:
	var mirrors := hotel.find_children("*", "ReflectionProbe", true, false).slice(0, HotelFloor.ROOMS["hall"].size())
	var heights := func() -> Array: return mirrors.map(func(mirror: ReflectionProbe) -> float: return mirror.position.y)
	var moved := func(before: Array, after: Array) -> int: return range(before.size()).filter(func(n: int) -> bool: return before[n] != after[n]).size()
	for number: int in hotel.storeys():
		hotel.set_storey(number, 0.0, 1.0)
	for frame in 3:																			# the tests before this one were one long frame
		await process_frame
	hotel.set_storey(1, 0.3, 0.0)
	var built: Array = heights.call()
	var since := Time.get_ticks_msec()
	for frame in 3:
		await process_frame
	if Time.get_ticks_msec() - since < HotelFloor.LOOK_AGAIN * 500.0:
		_assert_true(moved.call(built, heights.call()) == 0, "not while something may still be turning")
	var until := Time.get_ticks_msec() + 5000
	while moved.call(built, heights.call()) < mirrors.size() and Time.get_ticks_msec() < until:
		await process_frame
	var last: Array = heights.call()
	_assert_true(moved.call(built, last) == mirrors.size(), "all %d mirrors of the hall should take a new picture, %d did" % [mirrors.size(), moved.call(built, last)])
	await process_frame
	_assert_true(not hotel.is_processing(), "and then nothing is left to do")
	hotel.set_storey(0, 0.0, 0.0)
	last = heights.call()
	until = Time.get_ticks_msec() + int((HotelFloor.LOOK_AGAIN + 0.3) * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
	_assert_true(moved.call(last, heights.call()) == 0, "in the dark there is nothing to be seen: they wait until our hall is lit")


func _parts(hotel: HotelFloor) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = []
	parts.assign(hotel.level.get_children())
	return parts


func _lit_by(part: MeshInstance3D) -> int:
	return part.get_meta("lit_by", part.get_meta("storey"))


func _burns(part: MeshInstance3D) -> float:
	return _sheet(part, "lm_shift")


## How much of a sheet of light a piece shows.
func _sheet(part: MeshInstance3D, sheet: String) -> float:
	var at: Variant = part.get_instance_shader_parameter(sheet)
	return at.w if at is Vector4 else 0.0


func _lamps_of(hotel: HotelFloor, number: int) -> Array:
	return hotel.find_children("*", "SpotLight3D", true, false).filter(func(lamp: SpotLight3D) -> bool:
		return lamp.position.y > STOREY * number and lamp.position.y < STOREY * (number + 1))


func _assert_true(value: bool, message: String) -> void:
	if not value and _failures.size() < 30:
		_failures.append(message)
