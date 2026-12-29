extends SceneTree
## The maze as it is with its films: three short storeys, one after another. Somebody walks from the lobby to the exit, up
## through three films, and it does not take long. Walls part the second storey from the third, and whoever has come up by
## the sunken door has one at their back.

const Climber = preload("res://tests/harness/floor_two_climber.gd")
const Words = preload("res://scripts/ui/floor_two_words.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")

## The corners between two passages (`Plan.WAY`), storey by storey; the third begins past the two that are left out.
## All of it at a walk, without a look to the side, in seconds: with a look here and there it is twice that.
const LONGEST := 160.0

var failures := 0


func _init() -> void:
	_test_before_the_sunken_door()
	_test_behind_the_sunken_door()
	_test_the_whole_way()
	_test_the_look_stays()
	quit(failures)
	if failures == 0:
		print("floor two storeys tests passed")


## The ways to the next storey are walls, on the phone too, the way to the door is only one in the X-ray, and the sign before
## the door points at it.
func _test_before_the_sunken_door() -> void:
	var climber := Climber.new("road")
	var rules := climber.rules
	check(rules.is_right("sunk") and not rules.is_wrong("sunk"), "below, nobody knows of it")
	climber.stand_before("road")
	climber.hold(true, 3.4)
	climber.hold(false, 0.6)
	check(climber.walk_through() and rules.is_wrong("sunk"), "above, it is the way on")
	for id: String in Plan.BESIDE_SUNK:
		var mouth := Plan.side_way(id)
		climber.stand(Climber.flat(mouth * Vector3(0.0, -0.8, 0.0)), atan2(-mouth.basis.y.x, mouth.basis.y.y))
		check(not rules.has_sight_of(Climber.flat(mouth * Vector3(0.0, 1.2, 0.0))), id + ": nobody looks into it")
		climber.walk(1.5)
		check((mouth.affine_inverse() * Vector3(rules.x, rules.y, 0.0)).y < -Plan.BODY + 0.01, id + ": and nobody walks into it")
		var beyond := mouth * Vector3(0.0, 1.5, 0.0)
		check(not rules.map.shows(beyond.x, beyond.y), id + ": the phone knows of nothing behind it")
	var signs := range(Plan.SIGNS.size()).filter(func(index: int) -> bool: return Plan.is_before_sunk(index))
	check(signs.size() == 1 and rules.sign_points(signs[0], false) == "ahead" and rules.sign_points(signs[0], true) == "ahead", "the sign points at the wall")
	# In the looks in which it stands.
	rules.look = Looks.NOW
	climber.stand(Vector2(5.1, 32.0), 0.0)
	check(rules.before_wall() == "" and not rules.has_sight_of(Vector2(5.1, 36.0)), "another wall stands before it")
	check(climber.go(Vector2(5.1, 36.0)) and rules.is_right_in("first_wall", rules.look), "which is not there in another look")
	climber.stand(Vector2(5.1, 32.0), 0.0)
	check(rules.before_wall() == "sunk", "and then the way to it is straight")
	_check_all(climber, "before the sunken door")


## From both sides the wall is there for good, and so are those that part the two storeys.
func _test_behind_the_sunken_door() -> void:
	var climber := Climber.new("sunk")
	var rules := climber.rules
	check(climber.climb("sunk"), "one should come up by it")
	check(climber.go(Plan.at(Vector2i(-1, 7))) and rules.door_open == "", "it shuts behind them")
	rules.yaw = 0.0
	climber.tick()
	var seen := rules.sign_ahead()
	check(seen >= 0 and Plan.SIGNS[seen][0] == -1 and rules.sign_points(seen, false) == "left", "a sign says which way to go at the drinks machine")
	climber.stand(Vector2(rules.x, rules.y), PI)
	climber.walk(3.0)
	check(rules.y > 33.95 + Plan.BODY - 0.01 and rules.y < 34.6, "from above one comes as far as the wall: %.2f" % rules.y)
	check(not rules.has_sight_of(Plan.at(Vector2i(-1, 6))), "and does not see through it")
	climber.stand(Plan.at(Vector2i(0, 6)), 0.0)
	check(climber.go(Plan.at(Vector2i(-1, 6))), "from the other side one comes to it too")
	rules.yaw = 0.0
	climber.walk(1.5)
	check(rules.y < 33.95 and not rules.has_sight_of(Plan.at(Vector2i(-1, 7))), "and no further: %.2f" % rules.y)
	for id: String in Plan.BESIDE_SUNK:
		var mouth := Plan.side_way(id)
		climber.stand(Climber.flat(mouth * Vector3(0.0, 1.5, 0.0)), atan2(mouth.basis.y.x, -mouth.basis.y.y))
		check(not rules.has_sight_of(Climber.flat(mouth * Vector3(0.0, -0.8, 0.0))), id + ": from behind it is a wall too")
		climber.walk(1.5)
		check((mouth.affine_inverse() * Vector3(rules.x, rules.y, 0.0)).y > Plan.SHUTTER, id + ": and nobody walks through")
	check(rules.sign_points(3, false) == "left", "the sign points along the corridor")
	climber.stand(Vector2(5.1, 36.0), 0.0)
	check(rules.before_wall() == "", "and the sunken door is a door again")
	_check_all(climber, "behind the sunken door")


func _test_the_whole_way() -> void:
	var climber := Climber.new("")
	var rules := climber.rules
	var from := 0.0
	climber.hold(false, 2.0)
	check(rules.in_lobby and rules.take_phone(), "the phone should be in reach in the lobby")
	for storey: Array in Climber.STOREYS:
		for corner in range(storey[0], int(storey[1]) + 1):
			check(climber.go(Plan.at(Plan.WAY[corner])), "corner %d should be reached, not (%.1f, %.1f)" % [corner, rules.x, rules.y])
		var place: String = storey[2]
		if place.is_empty():
			break
		rules.yaw = Plan.PASSAGES[place][1]
		for step in 400:
			if rules.before_wall() == place:
				break
			# The road goes while it is looked along; the corridor of doors turns wrong a few steps in.
			climber.tick(Vector2(0.0, 1.0 if place == "doors" else 0.0))
		check(climber.climb(place), "%s: one should get up there, not stand at (%.1f, %.1f)" % [place, rules.x, rules.y])
		print("  storey %d: %.0f s" % [climber.passage.storey, climber.clock - from])
		from = climber.clock
	check(climber.go(Vector2(0.0, 9.1)) and climber.go(Vector2(0.0, 5.8)) and rules.done, "the exit should be reached, not (%.1f, %.1f)" % [rules.x, rules.y])
	print("  the last one: %.0f s, altogether %.0f s" % [climber.clock - from, climber.clock])
	var films := {}
	for film in climber.entered:
		films[film] = true
	check(climber.passage.storey == 3 and films.size() == 3, "through three films, three storeys up: %s" % [climber.entered])
	check(climber.clock < LONGEST, "it should not be long: %.0f s" % climber.clock)
	check(not rules.in_lobby and rules.lobby_door == 0.0, "the lobby should lie shut behind them")
	for shown: StringName in climber.hints:
		check(shown.is_empty() or Words.HINTS.has(shown), "the hint %s has no words" % shown)
	for shown: StringName in climber.lines:
		check(shown.is_empty(), "he should keep silent on the way, not say %s" % shown)
	for shown: String in climber.phone_words:
		check(shown.is_empty() or Words.PHONE.has(shown), "the phone's %s has no words" % shown)
	_check_all(climber, "the whole way")


## Whatever look the film below has left the player in, it is that one they walk through, up to the next film: nothing but a
## portal takes them out of it, not a corner, not a wall that is not there, not standing about.
func _test_the_look_stays() -> void:
	for look in Looks.NAMES.size():
		var climber := Climber.new("sunk")
		var rules := climber.rules
		rules.stand_above("sunk", look)
		climber.stand(Vector2(rules.x, rules.y), rules.yaw)
		climber.tick()
		var first := climber.looks.size() - 1
		for corner in range(Climber.STOREYS[2][0], int(Climber.STOREYS[2][1]) + 1):
			var at := Plan.at(Plan.WAY[corner])
			check(climber.go(at), "in look %d corner %d should be reached, not (%.1f, %.1f)" % [look, corner, rules.x, rules.y])
			climber.hold(false, 0.5)
		var through: Array[int] = climber.looks.slice(first)
		check(through[0] == look and rules.look == through.back(), "in look %d they were in %s" % [look, through])
		check(through.size() == rules.portals.size() + 1, "in look %d every change should be a portal's: %s, %d portals" % [look, through, rules.portals.size()])
		_check_all(climber, "in look %d" % look)


func _check_all(climber: Climber, what: String) -> void:
	for failed in climber.failed:
		check(false, "%s: %s" % [what, failed])


func check(right: bool, what: String) -> void:
	if not right:
		failures += 1
		push_error(what)
		print("FAILED: ", what)
