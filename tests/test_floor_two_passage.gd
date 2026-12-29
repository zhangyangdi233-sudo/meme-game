extends SceneTree
## The ways up from one storey of the maze to the next, through a film (`FloorTwoPassage`), without a picture: walls that
## give way instead of being put right, another film every time the hands open, and a maze that comes to stand at the film's
## end without anything moving for the player.

const Climber = preload("res://tests/harness/floor_two_climber.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Looks = preload("res://scripts/world/film_floors/film_looks.gd")

const TICK := 1.0 / 60.0
## Which way it goes on in the maze beyond each passage's upper door.
const ON := {"road": 0.0, "sunk": 0.0, "doors": -PI / 2.0}

var failures := 0


func _init() -> void:
	for place: String in Plan.PASSAGES:
		_test_place(place)
	_test_turning_back()
	_test_beginning_later()
	_test_without_films()
	quit(failures)
	if failures == 0:
		print("floor two passage tests passed")


## Up to the wall, through every film that can be chosen, and out of the door one storey higher.
func _test_place(place: String) -> void:
	for film in Looks.FILMS:
		var climber := _made(place)
		var passage := climber.passage
		var rules := climber.rules
		var what := "%s by %s" % [place, film]
		climber.stand_before(place)
		check(rules.before_wall() == place, what + ": the player stands before the wall")
		# Raised again and again, until the film is the wished one.
		var tries := 0
		while tries < 12:
			tries += 1
			climber.hold(true, 0.3)
			if passage.film == film:
				break
			climber.hold(false, 0.3)
		check(passage.film == film and tries <= Looks.FILMS.size(), what + ": every film comes round (%d)" % tries)
		check(passage.shows_film() and rules.aimed == place, what + ": the frame looks at the wall")
		climber.hold(true, 3.2)
		check(rules.opened == place and passage.place == place and passage.behind == film, what + ": the wall gives way")
		check(not passage.holding and rules.is_wrong(place), what + ": the hands are done and the place is not put right")
		check(rules.places.road != Places.Road.BACK and rules.places.doors != Places.Side.RIGHT, what + ": nothing is put right")
		climber.hold(false, 0.6)
		check(is_equal_approx(passage.gap, 1.0), what + ": it is open")
		var seen_from := climber.in_world()
		check(climber.walk_through(), what + ": out by the door at its end")
		check(passage.storey == 1 and not passage.inside, what + ": one storey up")
		check(_is_passed(rules, place), what + ": passed")
		check(absf(climber.world().origin.z - 3.0) < 0.01, what + ": the maze stands three metres higher")
		check((climber.in_world() - seen_from).length() > 3.0, what + ": and the player with it")
		# On into the maze, and the door shuts.
		var on := Plan.passage(place, true) * Vector3(0.0, 0.8, 0.0)
		rules.yaw = Plan.PASSAGES[place][3]
		climber.walk(1.2)
		check(rules.x != 0.0 and Vector2(rules.x - on.x, rules.y - on.y).length() < 4.0, what + ": the player walks on in the maze")
		for step in 240:
			if passage.place.is_empty():
				break
			rules.yaw = ON[place]
			climber.tick(Vector2(0.0, 1.0))
		check(passage.place.is_empty() and rules.door_open.is_empty(), what + ": the door has shut behind them")
		check(climber.happened.has("came_out " + place), what + ": it was told")
		_check_all(climber, what)


## Back out of the film into the storey the player came from, and up again by another one.
func _test_turning_back() -> void:
	var climber := _made("road")
	var passage := climber.passage
	var rules := climber.rules
	climber.stand_before("road")
	climber.hold(true, 3.4)
	var film := passage.behind
	climber.hold(false, 0.6)
	climber.walk(1.4)
	check(passage.inside and passage.behind == film, "the player is in the film")
	check(not passage.up, "the wall is still open right behind them")
	passage.yaw += PI
	climber.walk(1.6)
	check(not passage.inside and climber.happened.has("turned_back"), "back in the maze")
	check(rules.x > 14.5 and absf(rules.y - 17.85) < 0.5, "and where they came from")
	# The hands before the open wall lay another film behind it.
	rules.yaw = Plan.PASSAGES["road"][1]
	climber.hold(true, 0.3)
	check(passage.place.is_empty() and rules.opened.is_empty(), "raising the hands again shuts the wall")
	check(passage.film != film, "and shows another film")
	climber.hold(false, 0.2)
	# Hands that are lost for a moment are the same hands; brought together they are not.
	var wide := Rect2(0.2, 0.2, 0.6, 0.6)
	climber.hold(true, 0.3, wide)
	var now := passage.film
	climber.hold(false, 0.4)
	climber.hold(true, 0.3, wide)
	check(passage.film == now, "hands lost for a moment go on where they were")
	climber.hold(true, 0.2, Rect2(0.45, 0.45, 0.10, 0.10))
	climber.hold(false, 0.2)
	climber.hold(true, 0.3, wide)
	check(passage.film != now, "brought together and opened again they show another film")
	_check_all(climber, "turning back")


## Whoever begins further on has gone up by then, through films that do not come again.
func _test_beginning_later() -> void:
	var climber := Climber.new("upside")
	var passage := climber.passage
	var rules := climber.rules
	check(passage.storey == 1 and passage.been.size() == 1, "past the road: one storey up")
	check(rules.places.road == Places.Road.PASSED, "the road is a wall that was passed")
	check(rules.places.sunk == Places.Side.WRONG, "and the next one waits")
	climber = Climber.new("sunk")
	check(climber.passage.storey == 1 and climber.rules.before_wall() == "sunk", "before the sunken door: still there")
	climber = Climber.new("giant")
	check(climber.passage.storey == 2 and climber.rules.places.sunk == Places.Side.PASSED, "past it: two storeys up")
	check(not climber.rules.map.shows(0.0, 40.0) and climber.rules.map.shows(-5.1, 40.0), "and the phone knows the way they came")
	climber = Climber.new("exit")
	var been := climber.passage.been
	check(climber.passage.storey == 3 and been.size() == 3 and been[0] != been[1] and been[1] != been[2] and been[2] != been[0], "at the exit: three")


## Without films the X-ray puts these places right, as it does all others.
func _test_without_films() -> void:
	var rules := Rules.new(Plan.new())
	rules.begin("road")
	check(rules.passages.is_empty() and rules.before_wall().is_empty(), "no passages")
	rules.places.road = Places.Road.GONE
	rules.x = 16.5
	rules.y = 17.85
	rules.yaw = PI / 2.0
	check(not rules.is_right("road"), "the road is gone")
	rules.recall(["lesson"])
	for step in 20:
		rules.advance(TICK, Vector2.ZERO, false)
	check(rules.put_right_by_words("road") and rules.is_right("road") and rules.opened.is_empty(), "words bring it back")
	for step in 240:
		rules.advance(TICK, Vector2(0.0, 1.0), true)
	check(rules.x < 6.0, "and one walks through it to its other end, not only to %.1f" % rules.x)
	rules.begin("sunk")
	check(rules.is_right("sunk") and rules.before_wall().is_empty(), "the sunken door is a door")
	for id: String in Plan.BESIDE_SUNK:
		var mouth := Plan.side_way(id).origin
		check(rules.plan.in_sight(Plan.at(Plan.BESIDE_SUNK[id][0]), Vector2(mouth.x, mouth.y) + Plan.HEADINGS[Plan.BESIDE_SUNK[id][1]], rules._clear_ground()), id + ": and beside it, it goes on")


## One storey up nobody has been anywhere yet: what `begin` took for granted is left out.
func _made(place: String) -> Climber:
	var climber := Climber.new(place)
	climber.passage.storey = 0
	climber.passage.been.clear()
	return climber


func _is_passed(rules: Rules, place: String) -> bool:
	match place:
		"road":
			return rules.places.road == Places.Road.PASSED
		"sunk":
			return rules.places.sunk == Places.Side.PASSED
	return rules.places.doors == Places.Side.PASSED


func _check_all(climber: Climber, what: String) -> void:
	for failed in climber.failed:
		check(false, "%s: %s" % [what, failed])


func check(right: bool, what: String) -> void:
	if not right:
		failures += 1
		push_error(what)
		print("FAILED: ", what)
