extends SceneTree
## The ride to floor two by itself (planner, 2026-12-25: 「他遮住了鏡頭」). It goes as the approved page did, left alone and
## with keys held, until the doors have opened on floor two; its blacks are scares and never a wait, few and short; it travels on
## until floor two stands, in a clean picture; skipped, it goes to just before the doors open; in the end he comes back and takes
## the camera off its wall (planner, 2026-12-26: 「乙 她把監視器拔下來拿著」), wherever he stood;
## the crimson eyes hang right before the car's own walls and all end looking at the camera; the hand's clip, the shaders
## and the scripts agree on their numbers; every sound it asks for is there. The crossing loads behind the running game, shuts the
## doors before the player's own eyes and tears their sight over into the camera's picture, puts the given level before the doors
## once they are shut, however late it comes, hands the player over when the camera comes off its wall,
## never shuts them in the car again, and leaves nothing behind when it is never taken. A ride that was broken off goes on in
## a car of its own, behind shut doors, and is over as soon as floor two stands.
##
## A ride that is told (planner, 2026-12-27: 「文字恐怖谷效应做在……每次切屏的黑屏画面中」) has five blacks in which somebody writes: each waits until it is read,
## is clean at first and falls apart from page to page; floor two may come as late as before the last of them; the diary's first day ends broken
## under the eyes' stare, on a page of its own that is all there well before they are gone, and its second is over before the player can walk.

const Page := preload("res://scripts/world/elevator_ride_page.gd")
const Diary := preload("res://scripts/world/elevator_ride_diary.gd")
const Text := preload("res://scripts/world/elevator_ride_text.gd")
const Broken := preload("res://scripts/world/elevator_ride_broken.gd")
const FIXTURE := "res://tests/fixtures/elevator_ride.json"
const TICK := 1.0 / 60.0
## The page's numbers are rounded to four places.
const SAME := 0.0006
const LONGEST_RIDE := 40.0
const LONGEST_TOLD := 150.0
const PAGES_IN_ORDER: Array[StringName] = [&"institution", &"others", &"medicine", &"dangerous", &"needed"]
const AHEAD := Vector2(0.0, 1.0)
## The page began before the doors had shut; the ride begins behind them, that much later (ticks), and it is the page's until he comes back.
const PAGE_BEFORE := 133
const COMES_BACK: Array[StringName] = [&"comes_back", &"takes"]
## Something of a level's that nothing of the ride's own loads.
const FILE_OF_A_LEVEL := "res://assets/chapter1/Basement_Loop_v3b_V4_Prop_Cup_orm.png"
## The eyes hang this near the surface behind them (metres).
const ON_SURFACE := 0.05
## What a skipped ride sounds, and what a crossing tells, in this order.
const QUIETLY: Array[StringName] = [&"cut", &"hum"]
const SCARES: Array[StringName] = [&"swell", &"slap", &"slide", &"tick"]
const IN_ORDER: Array[StringName] = [&"taken_over", &"sealed", &"stands", &"crossed", &"seen"]
## Sounds that the crossing makes, not the ride.
const OF_THE_CROSSING: Array[StringName] = [&"torn", &"comes_off", &"grip"]
const ASIDE := Vector2(-1.0, 0.0)
## Once round in the car: right, back, left, and out.
const ROUND: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]

var _failures: Array[String] = []


## A level that does not film the player: it is only told when it is seen.
class Told extends ElevatorRideLevel:
	var happened: Array[StringName] = []
	var unseen := 0

	func build() -> void:
		pass

	func nobody_sees() -> void:
		unseen += 1

	func camera_has_come() -> void:
		happened.append(&"seen")


func _init() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred("_main")


func _main() -> void:
	_test_it_goes_as_the_approved_page()
	_test_blacks_are_few_and_short()
	_test_it_travels_until_floor_two_stands()
	_test_a_skipped_ride_stops_before_the_doors_open()
	_test_a_told_ride_waits_for_its_reader()
	_test_what_is_written_falls_apart()
	_test_the_diary_goes_with_the_ride()
	_test_the_page_under_the_stare_is_whole()
	_test_a_told_ride_waits_for_floor_two_as_late_as_it_can()
	_test_he_comes_back_and_takes_the_camera()
	_test_he_bows_head_and_neck_before_the_camera()
	_test_the_keys_are_shown_until_he_is_moved()
	_test_eyes_lie_on_the_car_and_end_on_the_camera()
	_test_numbers_said_twice_agree()
	_test_the_hand_slips_when_the_ride_says()
	_test_every_sound_is_there()
	await _test_the_doors_shut_before_the_players_own_eyes()
	await _test_the_crossing_hands_the_player_over()
	await _test_a_click_turns_the_page()
	await _test_a_walk_in_a_circle_does_not_turn_the_view()
	await _test_the_picture_fits_the_window()
	await _test_the_doors_let_the_player_back_in()
	await _test_a_floor_that_comes_late_is_waited_for()
	await _test_only_a_key_pressed_during_the_ride_skips_it()
	await _test_a_ride_broken_off_goes_on()
	await _test_whoever_has_not_arrived_takes_the_whole_ride()
	await _test_a_hurried_page_can_still_be_read()
	await _test_a_skip_holds_the_picture_before_the_floor_is_seen()
	await _test_a_held_crossing_stands_still()
	await _test_a_crossing_never_taken_leaves_nothing()
	if _failures.is_empty():
		print("elevator ride tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_it_goes_as_the_approved_page() -> void:
	var page: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	for run: String in page["runs"]:
		var held: Array = page["keys"] if run == "keys" else []
		var ride := ElevatorRide.new()
		# The camera's pictures come at the page's moments.
		ride.time = PAGE_BEFORE * TICK
		var row := 0
		var rows: Array = page["runs"][run]
		while int(rows[row][0]) <= PAGE_BEFORE:
			row += 1
		var step := PAGE_BEFORE
		var same := 0
		while step < LONGEST_RIDE / TICK:
			step += 1
			ride.advance(TICK, _wish_at(held, step * TICK))
			if ride.part() in COMES_BACK:
				break
			if int(rows[row][0]) == step:
				_assert_same_as_page(run, ride, page["values"], rows[row])
				row += 1
				same += 1
		_assert_true(same >= 80 and ride.part() == &"comes_back", "%s: only %d of the page's %d moments were reached" % [run, same, rows.size()])


func _test_blacks_are_few_and_short() -> void:
	var ride := ElevatorRide.new()
	var began := PackedFloat64Array()
	var was_black := false
	var longest := 0.0
	while not ride.finished and ride.time < LONGEST_RIDE:
		ride.advance(TICK, Vector2.ZERO)
		if ride.black and not was_black:
			began.append(ride.time)
		if ride.black:
			longest = maxf(longest, ride.time - began[-1])
		was_black = ride.black
	_assert_true(began.size() == 3, "three blacks, each bringing him nearer: %s" % str(began))
	_assert_true(longest <= 1.25, "a black is a scare and no wait: %.2f s" % longest)
	for i in range(1, began.size()):
		_assert_true(began[i] - began[i - 1] > 1.0, "the picture must not flicker: %s" % str(began))


func _test_it_travels_until_floor_two_stands() -> void:
	var ride := ElevatorRide.new()
	ride.floor_ready = false
	while ride.time < 25.0:
		ride.advance(TICK, Vector2.ZERO)
		_assert_true(ride.glitch == 0.0, "nothing should tear while it only travels, at %.2f s" % ride.time)
	_assert_true(ride.part() == &"stroll" and ride.awaits_floor(), "it should still travel, not %s" % ride.part())
	_assert_true(ride.sealed() and not ride.black, "behind shut doors, in the camera's picture and not in a black")
	ride.skip()
	_assert_true(ride.part() == &"stroll", "it cannot be skipped to a floor that is not there")
	ride.floor_ready = true
	ride.advance(TICK, Vector2.ZERO)
	ride.advance(TICK, Vector2.ZERO)
	_assert_true(ride.glitch > 0.0, "then the signal is lost as ever")
	_let(ride, 0.15)
	_assert_true(ride.part() == &"first_black", "it should go on once the floor stands, not %s" % ride.part())


func _test_a_skipped_ride_stops_before_the_doors_open() -> void:
	var ride := ElevatorRide.new()
	_let(ride, 4.0)
	var heard: Array[StringName] = []
	ride.sounded.connect(func(sound: StringName, _strength: float) -> void: heard.append(sound))
	ride.skip()
	_assert_true(ride.part() == &"arrival" and ride.sealed(), "the doors open before the player's eyes, not %s" % ride.part())
	_assert_true(heard == QUIETLY, "nothing of what was skipped sounds: %s" % str(heard))
	_assert_true(ride.palm == 0.0 and ride.eyes == 0.0 and ride.night == 0.0, "hand, eyes and night are over")
	_assert_true(ride.smudge > 0.0, "his print stays on the lens all the same")
	var at := ride.time
	ride.skip()
	_assert_true(ride.time == at, "a second skip does nothing")
	_let(ride, 8.0)
	_assert_true(ride.finished, "he takes the camera as ever")


## Nothing goes on before a page is turned; the first click only writes the rest of it.
func _test_a_told_ride_waits_for_its_reader() -> void:
	var ride := ElevatorRide.new()
	ride.tell()
	var read: Array[StringName] = []
	var seen_for := 0.0
	var blacks := 0
	var was_black := false
	while not ride.finished and ride.time < LONGEST_TOLD:
		ride.advance(TICK, Vector2.ZERO)
		if ride.black != was_black:
			_assert_true(ride.black or blacks > 0, "it begins with a picture")
			_assert_true(not ride.black or seen_for > 1.4, "between two texts there is something to see: %.2f s before %s" % [seen_for, ride.part()])
			blacks += int(ride.black)
			seen_for = 0.0
		was_black = ride.black
		if not ride.black:
			seen_for += TICK
		if ride.page == null:
			continue
		var page := ride.page
		if not read.has(page.name):
			read.append(page.name)
			_assert_true(ride.black and "".join(page.lines[0]).is_empty(), "%s is written into the black, not there at once" % page.name)
			_let(ride, 1.0)
			_assert_true(not page.complete, "%s is not written in a second" % page.name)
			ride.turn_page()
			_assert_true(page.complete and ride.page == page and page.lines == page.whole, "the first click writes the rest of %s" % page.name)
			var part := ride.part()
			_let(ride, 20.0)
			_assert_true(ride.page == page and ride.part() == part and page.waits(), "%s stands there until it has been read" % page.name)
			ride.turn_page()
			for tick in 300:
				if ride.page != page:
					break
				ride.advance(TICK, Vector2.ZERO)
			_assert_true(ride.page == null and ride.black, "then %s goes, and the black after it" % page.name)
	_assert_true(ride.finished, "it comes to its end, not %s" % ride.part())
	_assert_true(read == PAGES_IN_ORDER, "every text comes once, in its order: %s" % str(read))
	_assert_true(blacks == PAGES_IN_ORDER.size() + 1, "a black for each and the hand's own: %d" % blacks)


## The first page is as clean as any text; every one after it is further from what was typed, and of the last only 「凝视」 is left. Everything that is ever
## written can be drawn.
func _test_what_is_written_falls_apart() -> void:
	var font := load(Text.FONT_PATH) as Font
	var wrong: Array[float] = []
	var drawn := {}
	for page_name: StringName in PAGES_IN_ORDER:
		var page := Page.new(page_name)
		var clean := 0.0
		while not page.complete and clean < 30.0:
			page.advance(TICK)
			clean += TICK
			_assert_true(page.letters == page.letters.to_ascii_buffer().get_string_from_ascii(), "what is typed are letters: %s" % page.letters)
		_assert_true(clean > 2.5 and clean < 12.0, "%s is written in %.1f s" % [page_name, clean])
		_assert_true(page.lines == page.whole, "%s is written as it was meant to be" % page_name)
		page.turn()
		while not page.over() and page.since_complete < 10.0:
			page.advance(TICK)
		_assert_true(page.over(), "%s goes once it has been read" % page_name)
		var all := 0
		var bad := 0
		for line in page.lines.size():
			var came_by_itself := String(Page.PAGES[page_name]["lines"][line][0][0]).is_empty()
			for cell in page.lines[line].size():
				all += 1
				bad += int(came_by_itself or page.changed.has([line, cell]))
				for character in page.whole[line][cell] + page.lines[line][cell]:
					drawn[character] = true
		wrong.append(float(bad) / all)
		if page_name == PAGES_IN_ORDER[-1]:
			_assert_true("".join(page.lines.map(func(line: PackedStringArray) -> String: return "".join(line))) == "凝视", "what is left in the end: %s" % str(page.lines))
	_assert_true(wrong[0] == 0.0, "nothing is wrong with the first page: %s" % str(wrong))
	for index in range(1, wrong.size()):
		_assert_true(wrong[index] > wrong[index - 1], "it gets worse from page to page: %s" % str(wrong))
	for day: StringName in Diary.SAID:
		for row: Array in Diary.SAID[day]:
			for character in String(row[1]).replace("\n", ""):
				drawn[character] = true
	for character: String in drawn:
		_assert_true(font.has_char(character.unicode_at(0)), "the type has no %s" % character)


## 「我不是！」 is said before the eyes lock, and broken letters are all there is from then on; the second day begins behind shut doors and is over before the
## player can walk, skipped or not.
func _test_the_diary_goes_with_the_ride() -> void:
	for skipped: bool in [false, true]:
		var ride := ElevatorRide.new()
		ride.tell()
		if skipped:
			_let(ride, 1.0)
			ride.skip()
			_assert_true(ride.part() == &"arrival" and ride.page == null and ride.day == Diary.SECOND, "skipped to the doors, with the second day: %s, %s" % [ride.part(), ride.day])
		var said: Array[String] = []
		var stares := 0.0
		while not ride.finished and ride.time < LONGEST_TOLD:
			ride.advance(TICK, Vector2.ZERO)
			ride.turn_page()
			var now := Diary.at(ride.day, ride.told_for)
			if not now.is_empty() and (said.is_empty() or said[-1] != now[0]):
				said.append(now[0])
			if ride.day == Diary.BROKEN:
				stares += TICK
				_assert_true(ride.part() == &"hand" and ride.eyes > 0.0, "the broken letters belong to the stare, not to %s" % ride.part())
			elif ride.day == Diary.FIRST:
				_assert_true(ride.palm > 0.0, "the first day is told under his hand")
			elif ride.day == Diary.SECOND:
				_assert_true(not ride.black and ride.eyes == 0.0, "the second day is quiet")
		if not skipped:
			_assert_true(absf(stares - ElevatorRide.STARES_TOLD) < 0.1, "they stand there as long as the eyes stare: %.2f s" % stares)
			var expected: Array[String] = []
			for day: StringName in [Diary.FIRST, Diary.BROKEN]:
				for row: Array in Diary.SAID[day]:
					expected.append(row[0 + 1])
			_assert_true(said.slice(0, expected.size()) == expected, "all of it is said, in its order: %s" % str(said))
		var until := ride.told_for + ElevatorRideCrossing.TakingScript.HANDS.x
		_assert_true(Diary.at(ride.day, until).is_empty(), "the second day is over when the player gets their hands back: %.2f s" % until)


## Every character of the page that falls apart is in its type, the page is all there more than a second before the stare is over, what is drawn of it
## leaves the two large eyes alone, and the tone under it ends with the stare.
func _test_the_page_under_the_stare_is_whole() -> void:
	var broken := Broken.new()
	broken.build()
	_assert_true(broken._all.size() > 300, "it is a whole page: %d characters" % broken._all.size())
	var last := 0.0
	for one: Array in broken._all:
		_assert_true(broken._cells.has(one[1]), "its type has no %s: print it again (broken_type.py)" % one[1])
		last = maxf(last, one[0])
	_assert_true(last < ElevatorRide.STARES_TOLD - 1.0, "it is all there after %.2f s, and they stare for %.2f s" % [last, ElevatorRide.STARES_TOLD])
	broken.show_now(-1.0)
	_assert_true(not broken.visible, "nothing before they lock")
	broken.show_now(0.0)
	_assert_true(broken.visible, "it is there with their stare")
	broken.free()
	var tone := load(ElevatorRideSound._takes_of(&"swell_told")[0]) as AudioStream
	var needed := ElevatorRide.SWELLS_BEFORE + ElevatorRide.STARES_TOLD
	_assert_true(absf(tone.get_length() - needed) < 0.05, "the tone lasts %.2f s, from before they lock until the black %.2f s" % [tone.get_length(), needed])


## Its texts are read while floor two is being loaded: only the last picture before the last text waits for it.
func _test_a_told_ride_waits_for_floor_two_as_late_as_it_can() -> void:
	var ride := ElevatorRide.new()
	ride.tell()
	ride.floor_ready = false
	var pages: Array[StringName] = []
	while ride.time < LONGEST_TOLD:
		ride.advance(TICK, Vector2.ZERO)
		if ride.page != null and not pages.has(ride.page.name):
			pages.append(ride.page.name)
		ride.turn_page()
	_assert_true(ride.awaits_floor() and not ride.black and ride.glitch == 0.0, "it waits in a clean picture, not in %s" % ride.part())
	_assert_true(pages == PAGES_IN_ORDER.slice(0, -1), "with all but the last text read: %s" % str(pages))
	ride.floor_ready = true
	_let(ride, 1.2)
	_assert_true(ride.page != null and ride.page.name == PAGES_IN_ORDER[-1], "and goes on once the floor stands, not in %s" % ride.part())


## Wherever the player has left him when the doors stand open: he comes under the camera by himself, by the shorter way round and without a jump, his palm
## lies on its glass when it comes off, and it hangs loose by then.
func _test_he_comes_back_and_takes_the_camera() -> void:
	for wish: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, -1.0)]:
		var ride := ElevatorRide.new()
		var heard: Array[StringName] = []
		ride.skip()
		while ride.part() == &"arrival":
			ride.advance(TICK, wish)
		ride.sounded.connect(func(sound: StringName, _strength: float) -> void: heard.append(sound))
		var turned := 0.0
		var took := 0.0
		var hung := ride.askew
		while not ride.finished and took < 5.0:
			var before := Vector3(ride.x, ride.z, ride.heading)
			ride.advance(TICK, wish)
			took += TICK
			turned += absf(ride.heading - before.z)
			_assert_true(Vector2(ride.x - before.x, ride.z - before.y).length() < 1.3 * TICK, "from %s he should walk, not jump, at %.2f s" % [wish, took])
			_assert_true(not ride.black, "nothing goes black any more")
		_assert_true(ride.finished and took < 3.2, "from %s he should have it soon: %.2f s" % [wish, took])
		_assert_true(turned < 215.0, "from %s he turns round once: %.0f degrees" % [wish, turned])
		_assert_true(Vector2(ride.x, ride.z).distance_to(ElevatorRide.TAKES_FROM) < 0.12, "from %s he stands under the camera: %.2f %.2f" % [wish, ride.x, ride.z])
		_assert_true(ride.palm > ElevatorRide.HIT and ride.smudge == 1.0, "with his palm on its glass")
		_assert_true(ride.askew.distance_to(hung) > 4.0, "and it hangs loose: %s from %s" % [ride.askew, hung])
		_assert_true(heard.has(&"slap") and heard.count(&"wrench") == ElevatorRide.WRENCHES.size(), "heard at the camera: %s" % str(heard))


## The more he faces the camera, the lower he holds his head, and his neck goes along: that is what hides his face under the
## beret when the player walks him towards it.
func _test_he_bows_head_and_neck_before_the_camera() -> void:
	var view := ElevatorRideView.new()
	root.add_child(view)
	_assert_true(view.build(), "the camera's picture should build")
	var skeleton := view._skeleton
	var head := skeleton.find_bone("head")
	var neck := skeleton.get_bone_parent(head)
	var turned: Array[Quaternion] = []
	for bow: float in [0.0, ElevatorRideView.BOW]:
		view.pose(0.0, 0.0, 0.0, 0.0, bow)
		turned.append(skeleton.get_bone_pose_rotation(neck))
		turned.append(skeleton.get_bone_pose_rotation(head))
	var by_neck := rad_to_deg(turned[0].angle_to(turned[2]))
	var by_head := rad_to_deg(turned[1].angle_to(turned[3]))
	_assert_true(absf(by_neck - ElevatorRideView.BOW * 0.5) < 0.1, "his neck goes down by half of it, not by %.1f degrees" % by_neck)
	_assert_true(absf(by_head - ElevatorRideView.BOW) < 0.1, "and his head by all of it on top of that, not by %.1f degrees" % by_head)
	view.leave()
	view.free()


## How far his face is past the way to the camera, in degrees; below 0 it is on the other side of it.
func _past_the_lens(ride: ElevatorRide) -> float:
	return wrapf(ride.heading - rad_to_deg(atan2(ElevatorRide.LENS.x - ride.x, ElevatorRide.LENS.z - ride.z)), -180.0, 180.0)


func _test_the_keys_are_shown_until_he_is_moved() -> void:
	var ride := ElevatorRide.new()
	var shown := 0.0
	while not ride.finished and ride.time < LONGEST_RIDE:
		ride.advance(TICK, Vector2.ZERO)
		if ride.asks_for_keys():
			shown += TICK
			_assert_true(not ride.black and ride.part() == &"stroll", "the keys belong to the first picture, not to %s" % ride.part())
	_assert_true(shown > 2.5, "long enough to be read: %.2f s" % shown)
	ride = ElevatorRide.new()
	while not ride.asks_for_keys() and ride.time < LONGEST_RIDE:
		ride.advance(TICK, Vector2.ZERO)
	var from := Vector2(ride.x, ride.z)
	for tick in 12:
		ride.advance(TICK, ASIDE)
	_assert_true(ride.x < from.x - 0.03, "as soon as they are shown they move him: %.3f m" % (ride.x - from.x))
	ride.advance(TICK, Vector2.ZERO)
	_assert_true(not ride.asks_for_keys(), "whoever has moved him knows the keys")


func _test_eyes_lie_on_the_car_and_end_on_the_camera() -> void:
	var car := ElevatorCar.new()
	root.add_child(car)
	_assert_true(car.build(false), "the elevator should build")
	var triangles := _seen_from_the_lens(car)
	_assert_true(triangles.size() > 3000, "the car has its walls: %d corners" % triangles.size())
	var eyes := ElevatorRideEyes.laid()
	_assert_true(eyes.size() == 16, "eight pairs of eyes, the largest and one more split over two rows: %d" % eyes.size())
	var sizes: Dictionary = {}
	for eye: Dictionary in eyes:
		sizes[eye["size"]] = true
		var way: Vector3 = (eye["centre"] as Vector3) - ElevatorRide.LENS
		var behind := _nearest(triangles, ElevatorRide.LENS, way.normalized()) - way.length()
		_assert_true(behind > 0.0 and behind < ON_SURFACE, "eye %d hangs %.3f m before the car's own surface" % [eye["seed"], behind])
		_assert_true(ElevatorRideEyes.seen(eye, ElevatorRide.OPEN - 0.2, 0).is_empty(), "eye %d is open too early" % eye["seed"])
		var last := ElevatorRide.LOCK + ElevatorRide.STARE - 0.2
		var seen := ElevatorRideEyes.seen(eye, last, roundi(last * ElevatorRide.PICTURES_PER_SECOND))
		_assert_true(not seen.is_empty() and seen["strength"] > 0.9, "eye %d should be open in the end" % eye["seed"])
		_assert_true((seen["look"] as Vector2).length() < 0.03, "eye %d looks past the camera: %s" % [eye["seed"], seen["look"]])
	_assert_true(sizes.size() >= 6, "big and small ones: %s" % str(sizes.keys()))
	car.queue_free()


## The shader's curve of the camera's lens is the one the eyes are laid by, and the print stands still under the game's own
## filter because it goes by that filter's numbers.
func _test_numbers_said_twice_agree() -> void:
	var shared := FileAccess.get_file_as_string("res://shaders/elevator_ride.gdshaderinc")
	var barrel := _number(shared, "BARREL")
	var unbent := _number(shared, "UNBENT")
	for at: Vector2 in [Vector2.ZERO, Vector2(1.0, 1.0), Vector2(0.4, -0.9), Vector2(-0.8, 0.3)]:
		var from_middle := at * Vector2(0.80, 0.60)
		var bent := (1.0 + barrel * from_middle.length_squared()) / (1.0 + barrel * unbent)
		_assert_true(absf(bent - ElevatorRideEyes._bend(at)) < 0.00001, "the lens bends %s by %f in the shader, by %f for the eyes" % [at, bent, ElevatorRideEyes._bend(at)])
	var filter := FileAccess.get_file_as_string("res://shaders/vhs_screen.gdshader")
	var glass := FileAccess.get_file_as_string("res://shaders/elevator_ride_print.gdshader")
	for number: String in ["lens_barrel", "lens_edge"]:
		_assert_true(_number(filter, number) > 0.0 and _number(filter, number) == _number(glass, number), "%s is %f in the filter and %f for the print" % [number, _number(filter, number), _number(glass, number)])
	_assert_true(_number(filter, "camcorder") == 1.0, "the filter's lens is on")
	_assert_true(shared.contains("at * vec2(0.80, 0.60)"), "the lens bends about the numbers used here and in test_elevator_ride_taking.gd")
	var surface := FileAccess.get_file_as_string("res://shaders/elevator_surface.gdshader")
	_assert_true(surface.contains("const uint OWN_LAYER = 0x%Xu;" % ElevatorCar.OWN_LAYER), "the car knows its security camera by the layer that camera alone sees")
	var car := ElevatorCar.new()
	root.add_child(car)
	car.build()
	car.light_floor(1)
	for number: int in car._digits:
		for material: ShaderMaterial in car._digits[number]:
			_assert_true(material.get_shader_parameter("is_number") == true, "that camera can tell a lit floor from an unlit one")
	for part: MeshInstance3D in car.find_children("Arrow_Down", "MeshInstance3D", true, false):
		_assert_true((part.material_override as ShaderMaterial).get_shader_parameter("is_number") != true, "and sees the arrow as bright as the approved picture has it")
	car.queue_free()


## What a shader sets `number_name` to where it declares it.
func _number(code: String, number_name: String) -> float:
	var found := RegEx.create_from_string("float %s\\b[^=;]*= ([0-9.]+);" % number_name).search(code)
	return found.get_string(1).to_float() if found != null else -1.0


## The clip in the hand's model was made from the ride's own moments: it lands with HIT and goes down with each of SLIPS.
func _test_the_hand_slips_when_the_ride_says() -> void:
	var hand := (load(ElevatorRideView.HAND_PATH) as PackedScene).instantiate()
	var skeleton := hand.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := hand.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var clip := ElevatorRideView.Clip.new(player.get_animation("slap"), skeleton)
	var picture := 1.0 / ElevatorRide.PICTURES_PER_SECOND
	var on_glass := clip.move(0, ElevatorRide.HIT, Vector3.ZERO)
	_assert_true(on_glass.z < 0.004 and clip.move(0, ElevatorRide.HIT - picture, Vector3.ZERO).z < -0.05, "it lands on the glass with HIT: %s" % str(on_glass))
	for slip: Array in ElevatorRide.SLIPS:
		var before := clip.move(0, float(slip[0]) - picture, Vector3.ZERO).y
		var after := clip.move(0, float(slip[0]) + float(slip[1]), Vector3.ZERO).y
		_assert_true(before - after > 0.0025, "it slips at %.2f s: %.4f m" % [slip[0], before - after])
		var slid: float = ElevatorRide.SLIDE * float(ElevatorRide.reach(float(slip[0]) + float(slip[1]))["slid"])
		_assert_true(absf(on_glass.y - after - slid) < 0.0006, "after the slip at %.2f s it is %.4f m down, not %.4f" % [slip[0], on_glass.y - after, slid])
	var end := clip.move(0, clip.animation.length, Vector3.ZERO)
	_assert_true(Vector2(end.x, end.y).distance_to(ElevatorRide.REST_PLACE) < 0.0005, "it rests where its print will be: %s" % str(end))
	_assert_true(clip.animation.length >= ElevatorRide.LOCK + ElevatorRide.STARE - picture, "it lasts as long as the eyes stare: %.2f s" % clip.animation.length)
	hand.free()


## The corners of all the triangles the camera sees of the shut car, in the car's space, three by three. Its own housing,
## which it does not see, is left out.
func _seen_from_the_lens(car: ElevatorCar) -> PackedVector3Array:
	car.set_doors_open(0.0)
	var corners := PackedVector3Array()
	var housing := AABB(Vector3(-0.499, 2.10, -1.479), Vector3(0.259, 0.266, 0.239)).grow(0.002)
	for node: Node in car.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.is_visible_in_tree():
			continue
		var to_car := car.global_transform.affine_inverse() * part.global_transform
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := to_car * faces[i]
			var b := to_car * faces[i + 1]
			var c := to_car * faces[i + 2]
			if housing.has_point(a) and housing.has_point(b) and housing.has_point(c):
				continue
			corners.append_array([a, b, c])
	return corners


## How far the first of the triangles lies that a line from `from` along `way` meets.
func _nearest(triangles: PackedVector3Array, from: Vector3, way: Vector3) -> float:
	var near := INF
	for i in range(0, triangles.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, way, triangles[i], triangles[i + 1], triangles[i + 2])
		if hit != null:
			near = minf(near, from.distance_to(hit))
	return near


func _test_every_sound_is_there() -> void:
	var asked: Dictionary = {}
	var ride := ElevatorRide.new()
	ride.sounded.connect(func(sound: StringName, _strength: float) -> void: asked[sound] = true)
	_let(ride, LONGEST_RIDE)
	var told := ElevatorRide.new()
	told.sounded.connect(func(sound: StringName, _strength: float) -> void: asked[sound] = true)
	told.tell()
	while not told.finished and told.time < LONGEST_TOLD:
		told.advance(TICK, Vector2.ZERO)
		told.turn_page()
	var page := Page.new(PAGES_IN_ORDER[0])
	while not page.complete:
		page.advance(TICK)
		for key in page.struck:
			asked[key] = true
	for sound: StringName in asked:
		_assert_true(ElevatorRideSound.SOUNDS.has(sound) or sound in [&"hum", &"cut", &"ding"], "no sound is named %s" % sound)
	for sound: StringName in ElevatorRideSound.SOUNDS:
		_assert_true(asked.has(sound) != (sound in OF_THE_CROSSING), "%s is never heard, or by two" % sound)
	for paths: PackedStringArray in [ElevatorRideSound.files(), ElevatorRideView.files(), ElevatorRideGlass.files(), ElevatorRideKeys.files(), Text.files(), ElevatorRideStandIn.files()]:
		_assert_true(not paths.is_empty(), "what is loaded ahead should be named")
		for path in paths:
			_assert_true(ResourceLoader.exists(path), "missing: %s" % path)


## Before the camera's picture there is the player's own sight: they turn round to the doors, these shut before them, and only then it tears over.
func _test_the_doors_shut_before_the_players_own_eyes() -> void:
	for looking: Vector2 in [Vector2.ZERO, Vector2(150.0, 20.0), Vector2(-70.0, -30.0)]:
		var stage := await _stage()
		var crossing: ElevatorRideCrossing = stage["crossing"]
		var car: ElevatorCar = stage["car"]
		var told := [0]
		crossing.taken_over.connect(func() -> void: told[0] += 1)
		var at := car.to_global(Vector3(0.3, 0.0, -0.7))
		crossing.begin(car, looking)
		_assert_true(crossing.before_own_eyes() and not crossing.riding() and not root.disable_3d, "at first they see for themselves")
		_assert_true(crossing.own_look().is_equal_approx(looking), "where they looked: %s, not %s" % [crossing.own_look(), looking])
		_assert_true(crossing.hands() == 0.0, "but the look is not theirs")
		var took := 0.0
		var before := crossing.own_look()
		var tore := 0.0
		while crossing.before_own_eyes() and took < 8.0:
			crossing.track(at)
			crossing.advance(TICK, AHEAD, true)
			took += TICK
			if not crossing.before_own_eyes():
				break
			at += crossing.steps(at) * TICK
			var look := crossing.own_look()
			_assert_true(absf(look.x - before.x) < 420.0 * TICK, "they turn and do not snap round: %.0f degrees a second" % (absf(look.x - before.x) / TICK))
			before = look
			if crossing._picture_layer.visible:
				tore += TICK
				_assert_true(car.doors_open <= 0.0 and not root.disable_3d and not crossing._view.screen.visible, "it tears only when the doors have met, out of their own sight")
				_assert_true(crossing._tear.visible and crossing.ride.part() == &"stroll", "into a picture in which he stands behind shut doors")
		_assert_true(took > 3.0 and took < 4.5 and tore > 0.3 and tore < 0.6, "it takes %.2f s, and tears for %.2f" % [took, tore])
		_assert_true(absf(wrapf(before.x - 180.0, -180.0, 180.0)) < 0.5 and absf(before.x - looking.x) <= 180.5, "round to the doors by the shorter way: %.0f from %.0f" % [before.x, looking.x])
		_assert_true(told[0] == 1 and crossing.riding() and root.disable_3d and crossing._view.screen.visible and not crossing._tear.visible, "then the camera's picture is all there is")
		_assert_true(crossing.ride.part() == &"stroll" and crossing._skip_held == 0.0, "from its beginning: a key held before does not count")
		var stands := car.to_local(at)
		_assert_true(absf(stands.x) < 0.05 and absf(stands.z + ElevatorRideCrossing.STANDS_BACK) < 0.05, "where both doors are in sight: %s" % str(stands))
		await _strike(stage)


func _test_the_crossing_hands_the_player_over() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var from: ElevatorCar = stage["car"]
	var level := Told.new()
	var happened: Array[StringName] = level.happened
	var handed: Array = []
	crossing.taken_over.connect(func() -> void: happened.append(&"taken_over"))
	crossing.sealed.connect(func() -> void: happened.append(&"sealed"))
	crossing.crossed.connect(func(place: Transform3D, velocity: Vector3, wish: Vector2) -> void:
		happened.append(&"crossed")
		handed.assign([place, velocity, wish]))
	_assert_true(not crossing.riding() and not crossing.over(), "nothing is ridden yet")
	var layers := _layers_of(from)
	var blacks := {}
	crossing.arrive_at(level)
	_shut_doors(crossing, from)
	_assert_true(crossing.riding() and root.disable_3d, "the camera's picture is what is seen now")
	_assert_true(level.get_parent() == null and from.get_parent() != crossing, "the last level is still seen through the doors")
	var ticks := 0
	while crossing.riding() and ticks < LONGEST_RIDE / TICK:
		ticks += 1
		var sealed_before := happened.has(&"sealed")
		var unseen_before := level.unseen
		crossing.advance(TICK, AHEAD if crossing.ride.part() in COMES_BACK else Vector2.ZERO)
		if level.unseen > unseen_before:
			_assert_true(level.get_parent() == crossing and crossing.ride.black_for() > ElevatorRideCrossing.STANDS_AFTER, "only a black that is already seen is one in which nobody sees, not %s" % crossing.ride.part())
			blacks[crossing.ride.part()] = true
		if not sealed_before and happened.has(&"sealed"):
			_assert_true(crossing.ride.sealed() and from.get_parent() == crossing, "the level may go only behind shut doors, and the car stays")
		if level.get_parent() == null:
			_assert_true(root.disable_3d, "nothing is drawn under the picture before floor two stands")
		elif not happened.has(&"stands"):
			happened.append(&"stands")
			_assert_true(level.get_parent() == crossing and crossing.outside == level, "floor two stands before the doors")
			_assert_true(crossing.ride.part() == &"first_black" and crossing.ride.black_for() > ElevatorRideCrossing.STANDS_AFTER, "put there in a black that is already seen, not in %s" % crossing.ride.part())
			_assert_true(not root.disable_3d, "and drawn there for the first time")
		if crossing.riding() and crossing.ride.fresh and not crossing.ride.black:
			_assert_true((crossing._view._raw_camera.cull_mask & 1 != 0) == (crossing.ride.doors > 0.0), "the camera sees out of its doors only when they are open: %s" % crossing.ride.part())
		_assert_true(_layers_of(from) == layers, "what is drawn must not change its layers: Godot 4.6 crashes over it")
		if ticks % 30 == 0:
			await process_frame
	_assert_true(happened == IN_ORDER, "over to the camera, sealed, then floor two, then crossed, and at once it is told that it is seen: %s" % str(happened))
	_assert_true(blacks.keys() == [&"first_black", &"second_black", &"last_black"], "floor two is told of every black, for what holds the picture up: %s" % str(blacks.keys()))
	_assert_true(not root.disable_3d and crossing.seen_by_player(), "the player sees for themselves again")
	_assert_true(not crossing._picture_layer.visible and not from.find_child("ElevatorRideStage", true, false).visible, "nobody sees the camera's picture any more, nor him")
	crossing.set_paused(true)
	crossing.set_paused(false)
	if handed.is_empty():
		_failures.append("the player was never handed over")
	else:
		var place: Transform3D = handed[0]
		_assert_true(absf(place.origin.x + ElevatorRide.TAKES_FROM.x) < 0.12 and absf(place.origin.z + ElevatorRide.TAKES_FROM.y) < 0.12, "where he stands in the car: %s" % str(place.origin))
		_assert_true(-place.basis.z.z < -0.999, "looking straight out of the doors: %s" % str(-place.basis.z))
		_assert_true(handed[1] == Vector3.ZERO, "and standing: %s" % str(handed[1]))
		_assert_true(handed[2] == AHEAD, "with the key that is held: %s" % str(handed[2]))
	_assert_true(not crossing.over(), "the print is still before the player's eyes")
	_stand(crossing, -0.6, 6.0)
	_assert_true(not crossing._glass.visible and not crossing.over(), "the print dries, but the doors still stand open behind the player")
	_stand(crossing, -2.0, 4.0)
	_assert_true(crossing.over(), "and then nothing of the ride is left")
	_assert_true(from.doors_open <= 0.0, "the doors shut behind the player")
	await process_frame
	await process_frame
	_assert_true(crossing.find_children("*", "SubViewport", true, false).is_empty() and from.find_child("ElevatorRideStage", true, false) == null, "what the camera's picture was drawn in is given back behind them")
	await _strike(stage)


## A click anywhere, F or Enter turns the page, and nothing else of the game hears of it; the text lies over the picture and goes with it. Whoever only watches
## has the pages turned.
func _test_a_click_turns_the_page() -> void:
	for by_itself: bool in [false, true]:
		var stage := await _stage(true)
		var crossing: ElevatorRideCrossing = stage["crossing"]
		crossing.reads_by_itself = by_itself
		crossing.arrive_at(Told.new())
		_shut_doors(crossing, stage["car"])
		_assert_true(crossing.ride.is_told() and not crossing._text.visible, "in the first picture nothing is to be read")
		for tick in 60 * 20:
			crossing.advance(TICK)
		var first := crossing.ride.page == null or crossing.ride.page.name != PAGES_IN_ORDER[0]
		_assert_true(first == by_itself, "after twenty seconds the first page should %s: %s" % ["have gone by itself" if by_itself else "stand there", crossing.ride.part()])
		if by_itself:
			await _strike(stage)
			continue
		_assert_true(crossing._text.visible and crossing._text.get_parent() == crossing._picture_layer, "and is seen over the black")
		_assert_true(crossing.outside is Told, "floor two is put before the doors behind it")
		crossing.set_paused(true)
		_click()
		crossing.set_paused(false)
		_assert_true(crossing.ride.page != null, "a click into the settings turns no page")
		_click()
		for tick in 60:
			crossing.advance(TICK)
		_assert_true(crossing.ride.page == null, "a click does")
		for tick in 60 * 6:
			crossing.advance(TICK)
			if crossing.ride.page != null:
				break
		_assert_true(crossing.ride.page != null and crossing.ride.page.name == PAGES_IN_ORDER[1], "the next comes after a picture: %s" % crossing.ride.part())
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F
		key.pressed = true
		root.push_input(key)
		_assert_true(crossing.ride.page.complete, "F writes the rest of it")
		_skip_to_floor_two(crossing)
		_assert_true(not crossing.riding(), "and holding the skip key goes past them all")
		_stand(crossing, -2.0, 9.0)
		_assert_true(crossing.over(), "until nothing of the ride is left")
		await _strike(stage)


func _click() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click)


## Whoever has walked round in the car while it travelled still looks straight out of its doors in the end.
func _test_a_walk_in_a_circle_does_not_turn_the_view() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var turned: Array[float] = []
	crossing.crossed.connect(func(place: Transform3D, _velocity: Vector3, _wish: Vector2) -> void: turned.append(rad_to_deg(place.basis.get_euler().y)))
	_shut_doors(crossing, stage["car"])
	for tick in 60 * 2:
		crossing.advance(TICK, ROUND[mini(tick / 30, ROUND.size() - 1)])
	_assert_true(absf(crossing.ride.heading) > 300.0, "setup should have him walk round once: %.0f degrees" % crossing.ride.heading)
	crossing.arrive_at(Node3D.new())
	_skip_to_floor_two(crossing)
	_assert_true(turned.size() == 1 and absf(turned[0]) < 2.0, "straight out is straight ahead: %s degrees" % str(turned))
	await _strike(stage)


## The camera's picture has as many lines as the window shows it with, and is there from the first moment.
func _test_the_picture_fits_the_window() -> void:
	var before := root.size
	for lines: int in [540, 900, 1080, 2160]:
		root.size = Vector2i(roundi(lines * 16.0 / 9.0), lines)
		await process_frame
		var stage := await _stage()
		var crossing: ElevatorRideCrossing = stage["crossing"]
		var raw: SubViewport = crossing._view._raw
		_assert_true(raw.render_target_update_mode == SubViewport.UPDATE_DISABLED, "nothing is drawn before the ride")
		_shut_doors(crossing, stage["car"], true)
		_assert_true(raw.render_target_update_mode == SubViewport.UPDATE_ONCE, "its first picture is taken when it tears, at %d lines" % lines)
		_assert_true(absi(raw.size.y - mini(lines, ElevatorRideView.LINES_MAX)) <= 8, "a window of %d lines shows a picture of %d" % [lines, raw.size.y])
		await _strike(stage)
	root.size = before
	await process_frame


## On floor two the doors shut behind whoever goes, and never on whoever comes back before they have met.
func _test_the_doors_let_the_player_back_in() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var car: ElevatorCar = stage["car"]
	crossing.arrive_at(Node3D.new())
	_shut_doors(crossing, car)
	_skip_to_floor_two(crossing)
	_assert_true(not crossing.riding() and car.doors_open >= 1.0, "setup should stand on floor two before open doors")
	_stand(crossing, -1.2, 8.0)
	_assert_true(car.doors_open >= 1.0, "they wait for whoever lingers before them")
	_stand(crossing, -2.0, 1.2)
	_assert_true(car.doors_open < 0.8 and car.doors_open > 0.0, "they shut behind whoever goes: %.2f" % car.doors_open)
	_stand(crossing, -1.0, 1.5)
	_assert_true(car.doors_open >= 1.0, "and open again for whoever comes back: %.2f" % car.doors_open)
	_stand(crossing, 0.8, 8.0)
	_assert_true(car.holds_player() and car.doors_open >= 1.0 and car._shut.collision_layer == 0, "nobody is shut in the car: %.2f" % car.doors_open)
	_stand(crossing, -1.0, 0.5)
	_assert_true(not car.holds_player(), "and out they go again")
	_stand(crossing, -3.0, 3.0)
	_assert_true(car.doors_open <= 0.0, "once left behind they shut")
	_stand(crossing, -0.6, 3.0)
	_assert_true(car.doors_open <= 0.0 and crossing.over(), "and stay shut")
	crossing.track(crossing.to_global(Vector3(1.6, 0.0, -2.9)))
	_assert_true(car._shut.collision_layer == 1, "and solid, wherever the player was when their owner stopped telling")
	await _strike(stage)


## The player may step in before floor two is made: the car travels, everything of the last level goes, and the ride goes on
## when the floor comes.
func _test_a_floor_that_comes_late_is_waited_for() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var car := ElevatorCar.new()
	world.add_child(car)
	car.build(true)
	car.set_doors_open(1.0)
	var crossing := ElevatorRideCrossing.new()
	crossing.tells = false
	world.add_child(crossing)
	var others := PackedStringArray([FILE_OF_A_LEVEL])
	_assert_true(not ResourceLoader.has_cached(FILE_OF_A_LEVEL), "setup: something else has loaded the level's file already")
	_assert_true(not crossing.make_ready(others) and crossing.build(), "the ride can be taken before its files came in by themselves")
	var sealed := [0]
	crossing.sealed.connect(func() -> void:
		sealed[0] += 1
		_assert_true(car.doors_open <= 0.0, "the last level goes, but the doors stand open: %.2f" % car.doors_open))
	crossing.begin(car, Vector2.ZERO)
	for tick in 100:
		crossing.advance(TICK, Vector2.ZERO, tick > 1)
	_assert_true(sealed[0] == 0 and car.get_parent() == world and car.doors_open > 0.3, "whoever skips to a floor that is not there keeps the last level until the doors are shut")
	for tick in 60 * 12:
		crossing.advance(TICK)
	_assert_true(sealed[0] == 1 and crossing.riding() and crossing.ride.awaits_floor(), "it should travel, not %s" % crossing.ride.part())
	var ticks := 0
	while not crossing.make_ready(others) and ticks < 1800:
		ticks += 1
		await process_frame
	_assert_true(crossing.make_ready(others) and ResourceLoader.has_cached(FILE_OF_A_LEVEL), "floor two's own files come in meanwhile, and are kept for it")
	var level := Node3D.new()
	crossing.arrive_at(level)
	_assert_true(level.get_parent() == null and not crossing.ride.awaits_floor(), "a floor that comes in the middle of a picture waits for the next black, and nothing waits for it any more")
	_skip_to_floor_two(crossing)
	_assert_true(not crossing.riding(), "and the ride ends there")
	_assert_true(level.get_parent() == crossing and crossing.outside == level, "on that floor")
	world.queue_free()
	await process_frame
	await process_frame


## A key that was already down when the player stepped in does not skip the ride: it has to be let go and held again.
func _test_only_a_key_pressed_during_the_ride_skips_it() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	crossing.arrive_at(Node3D.new())
	crossing.begin(stage["car"], Vector2.ZERO)
	for tick in 60 * 6:
		crossing.advance(TICK, Vector2.ZERO, true)
	_assert_true(crossing.ride.part() == &"stroll", "a key held from before skips nothing, but it is %s" % crossing.ride.part())
	crossing.advance(TICK)
	for tick in 60:
		crossing.advance(TICK, Vector2.ZERO, true)
	_assert_true(crossing.ride.part() == &"arrival", "held again it does, but it is %s" % crossing.ride.part())
	await _strike(stage)


## Whoever comes back to a run that was left on floor two, or on the way there: the car is on its way with them in it, and
## arrives without its scares as soon as floor two is there, late or not.
func _test_a_ride_broken_off_goes_on() -> void:
	for late: bool in [true, false]:
		var stage := await _stage()
		(stage["car"] as ElevatorCar).queue_free()
		var crossing: ElevatorRideCrossing = stage["crossing"]
		var sounds: Array[StringName] = []
		var handed := [0]
		crossing.crossed.connect(func(_place: Transform3D, _velocity: Vector3, _wish: Vector2) -> void: handed[0] += 1)
		var level := Node3D.new()
		if not late:
			crossing.arrive_at(level)
		crossing.go_on()
		crossing.ride.sounded.connect(func(sound: StringName, _strength: float) -> void: sounds.append(sound))
		_assert_true(crossing.riding() and root.disable_3d and crossing.car.get_parent() == crossing, "the security camera sees the player in a car of the ride's own")
		_assert_true(crossing.car.doors_open <= 0.0 and crossing.ride.part() == &"stroll", "on its way behind shut doors, not in %s" % crossing.ride.part())
		_assert_true(crossing.ride._hum == ElevatorRide.HUMS, "and heard on its way")
		_assert_true(crossing._sound._hum.playing, "with its hum sounding")
		_assert_true(_lit_floor(crossing.car) == 1, "with the floor it left lit over the doors, as in the dream's elevator, not %d" % _lit_floor(crossing.car))
		_assert_true(crossing.ride.smudge == 1.0, "and the print of his hand on the lens from before")
		var done := ElevatorRide.new()
		done.skip()
		_assert_true(done.askew != Vector3.ZERO and crossing.ride.askew == done.askew, "and the camera askew from it: %s, not %s" % [crossing.ride.askew, done.askew])
		if late:
			var from := crossing.ride.x
			for tick in 60 * 8:
				crossing.advance(TICK, ASIDE if tick < 20 else Vector2.ZERO)
			_assert_true(crossing.ride.awaits_floor() and crossing.car.doors_open <= 0.0, "it travels until floor two is there, not in %s" % crossing.ride.part())
			_assert_true(crossing.ride.x > from + 0.05, "and he walks about in it when he is told to: %.2f from %.2f" % [crossing.ride.x, from])
			crossing.arrive_at(level)
		var before := sounds.size()
		var picture := _picture_of(crossing.ride)
		for tick in 20:
			crossing.advance(TICK)
			var next := _picture_of(crossing.ride)
			_assert_true(next.distance_to(picture) < 0.03, "nothing in its picture jumps when it arrives, he least of all: %s after %s" % [next, picture])
			picture = next
		_assert_true(crossing.ride.gain == 1.0 and crossing.ride.smudge == 1.0, "nor does it flash as after a black")
		var stood := crossing.ride.x
		for tick in 20:
			crossing.advance(TICK, ASIDE)
		_assert_true(crossing.ride.x > stood + 0.05, "and he goes on heeding the keys: %.2f from %.2f" % [crossing.ride.x, stood])
		_assert_true(crossing.ride.part() == &"arrival" and crossing.outside == level and level.get_parent() == crossing, "then it arrives, not in %s" % crossing.ride.part())
		_assert_true(crossing.ride.smudge > 0.0, "with the print on the lens")
		_assert_true(_lit_floor(crossing.car) == 2, "and floor two lit over the doors, not %d" % _lit_floor(crossing.car))
		_assert_true(not SCARES.any(func(scare: StringName) -> bool: return scare in sounds.slice(before)) and not crossing.ride.black, "and none of the ride's scares: %s" % str(sounds.slice(before)))
		_skip_to_floor_two(crossing)
		_assert_true(handed[0] == 1 and not crossing.riding() and not root.disable_3d, "and the camera is the player's as ever")
		await _strike(stage)


## Whoever left before the doors opened on floor two finds the whole ride again, clean lens and all, and need not touch a key: each page goes by itself, once
## all of it has stood there long enough to be read, and nothing asks for a click.
func _test_whoever_has_not_arrived_takes_the_whole_ride() -> void:
	var stage := await _stage(true)
	(stage["car"] as ElevatorCar).queue_free()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var handed := [0]
	crossing.crossed.connect(func(_place: Transform3D, _velocity: Vector3, _wish: Vector2) -> void: handed[0] += 1)
	crossing.arrive_at(Node3D.new())
	crossing.go_on(false)
	_assert_true(crossing.riding() and crossing.ride.is_told() and crossing.ride.part() == &"stroll" and crossing.ride.smudge == 0.0, "all of it begins, with nothing on the lens")
	var read: Array[StringName] = []
	var page: Page = null
	var stood := 0.0
	var took := 0.0
	while crossing.riding() and took < 180.0:
		crossing.advance(TICK)
		took += TICK
		if crossing.ride.page != page:
			if page != null:
				read.append(page.name)
				_assert_true(stood >= ElevatorRideCrossing.READS_FOR, "%s goes only when it has been read, not after %.2f s" % [page.name, stood])
			page = crossing.ride.page
		stood = page.still_for() if page != null else 0.0
		_assert_true(not crossing._text.asks_to_turn, "no page asks for a click")
	_assert_true(read == PAGES_IN_ORDER, "every page comes: %s" % str(read))
	_assert_true(handed[0] == 1 and took < 110.0, "and in the end the camera is the player's, after %.1f s" % took)
	print("the whole ride takes %.1f s by itself" % took)
	await _strike(stage)


## A click hurries the writing, not the reading: the page is there for as long as its typing would have taken, and then the moment every page has, unless a
## second click turns it. And what may hold the picture for a moment happens while nobody types and the last word is on the screen.
func _test_a_hurried_page_can_still_be_read() -> void:
	var stage := await _stage(true)
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var level := Told.new()
	crossing.arrive_at(level)
	_shut_doors(crossing, stage["car"])
	var page: Page = null
	var gone: Array[StringName] = []
	var stood := 0.0
	var took := 0.0
	while crossing.riding() and gone.size() < PAGES_IN_ORDER.size() and took < 180.0:
		var unseen := level.unseen
		var typing := page != null and not page.complete
		crossing.advance(TICK)
		took += TICK
		if crossing.ride.page != page:
			if page != null:
				gone.append(page.name)
				var enough := _typed_after(page.name) + ElevatorRideCrossing.READS_FOR
				_assert_true(stood > enough - 0.05, "%s is there for %.1f s though it was hurried, not only %.1f" % [page.name, enough, stood])
			page = crossing.ride.page
		if page == null:
			continue
		stood = page.time
		if level.unseen > unseen:
			_assert_true(page.time < Page.BEGINS or not typing and page.since_complete > ElevatorRideCrossing.STANDS_AFTER, "the picture is held while somebody types %s, at %.2f s" % [page.name, page.time])
		if typing and page.time > 1.0:
			_click()
			_assert_true(page.complete, "a click has the rest of %s written" % page.name)
	_assert_true(gone == PAGES_IN_ORDER, "every page has gone by itself: %s" % str(gone))
	_assert_true(level.unseen > 0, "the level should have been told that nobody sees it")
	await _strike(stage)


## Whoever skips while somebody types has what may hold the picture behind them before the doors open, not on the floor.
func _test_a_skip_holds_the_picture_before_the_floor_is_seen() -> void:
	var stage := await _stage(true)
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var level := Told.new()
	crossing.arrive_at(level)
	_shut_doors(crossing, stage["car"])
	for tick in 60 * 60:
		crossing.advance(TICK)
		if crossing.ride.page != null and crossing.ride.page.name == PAGES_IN_ORDER[1] and crossing.ride.page.time > 1.5:
			break
	_assert_true(crossing.outside == level and not crossing.ride.page.complete, "setup should be in the middle of the second page")
	var unseen := level.unseen
	for tick in 60 * 2:
		crossing.advance(TICK, Vector2.ZERO, true)
		if crossing.ride.part() == &"arrival":
			break
	_assert_true(crossing.ride.part() == &"arrival" and level.unseen > unseen, "the level should be told on the way there")
	await _strike(stage)


## When the last word of a page is typed if nobody touches anything (seconds).
func _typed_after(name: StringName) -> float:
	var page := Page.new(name)
	while not page.complete and page.time < 60.0:
		page.advance(TICK)
	return page.time


func _test_a_held_crossing_stands_still() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	crossing.arrive_at(Node3D.new())
	crossing.begin(stage["car"], Vector2.ZERO)
	for tick in 60:
		crossing.advance(TICK)
	var doors: float = crossing.car.doors_open
	crossing.set_paused(true)
	for tick in 60:
		crossing.advance(TICK)
	_assert_true(crossing.before_own_eyes() and crossing.car.doors_open == doors, "held, the doors stand still before the player's eyes")
	crossing.set_paused(false)
	while not crossing.riding():
		crossing.advance(TICK)
	var at := crossing.ride.time
	crossing.set_paused(true)
	for tick in 60:
		crossing.advance(TICK)
	_assert_true(crossing.ride.time == at, "a held ride stands still")
	crossing.set_paused(false)
	crossing.advance(TICK)
	_assert_true(crossing.ride.time > at, "and goes on afterwards")
	await _strike(stage)
	_assert_true(not root.disable_3d, "a ride broken off gives the view back")


func _test_a_crossing_never_taken_leaves_nothing() -> void:
	var stage := await _stage()
	var crossing: ElevatorRideCrossing = stage["crossing"]
	var level := Node3D.new()
	crossing.arrive_at(level)
	_assert_true(level.get_parent() == null, "the level waits outside the tree")
	await _strike(stage)
	_assert_true(not is_instance_valid(level), "the level that waited goes with the crossing")


## The player steps into the car and its doors shut before their eyes, until the camera has the picture, or only until it begins to tear.
func _shut_doors(crossing: ElevatorRideCrossing, car: ElevatorCar, until_it_tears: bool = false) -> void:
	crossing.begin(car, Vector2.ZERO)
	crossing.track(car.to_global(Vector3(0.1, 0.0, -0.9)))
	for tick in 60 * 8:
		if crossing.riding() or (until_it_tears and crossing._picture_layer.visible):
			return
		crossing.advance(TICK)


## Holds the skip key until the doors open on floor two, and waits until he has taken the camera.
func _skip_to_floor_two(crossing: ElevatorRideCrossing) -> void:
	for tick in 60 * 30:
		if not crossing.riding():
			return
		crossing.advance(TICK, Vector2.ZERO, tick > 0 and not crossing.ride.part() in ElevatorRideCrossing.ARRIVED)


## The player stands on floor two, or in the car at z > 0, for so long.
func _stand(crossing: ElevatorRideCrossing, z: float, seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		crossing.track(crossing.to_global(Vector3(0.0, 0.0, z)))
		crossing.advance(TICK)


## The number that shines over the car's doors.
func _lit_floor(car: ElevatorCar) -> int:
	for number: int in car._digits:
		if (car._digits[number] as Array).any(func(material: ShaderMaterial) -> bool: return float(material.get_shader_parameter("glow_energy")) > 0.0):
			return number
	return 0


## What would be seen to jump in the camera's picture: where he stands and faces, and how the camera hangs.
func _picture_of(ride: ElevatorRide) -> Vector4:
	return Vector4(ride.x, ride.z, deg_to_rad(ride.heading) * 0.2, deg_to_rad(ride.askew.length()))


## The render layers of everything the car is made of.
func _layers_of(car: ElevatorCar) -> Dictionary:
	var layers: Dictionary = {}
	for node: Node in car._model.find_children("*", "VisualInstance3D", true, false):
		layers[node] = (node as VisualInstance3D).layers
	return layers


## The page's keys at a moment: x to the car's left, y to its doors.
func _wish_at(held: Array, at: float) -> Vector2:
	var wish := Vector2.ZERO
	for key: Array in held:
		if at >= float(key[0]) and at < float(key[1]):
			wish += Vector2(key[2], key[3])
	return wish


func _assert_same_as_page(run: String, ride: ElevatorRide, values: Array, row: Array) -> void:
	for i in values.size():
		var here := _value(ride, values[i])
		_assert_true(absf(here - float(row[i + 1])) < SAME,
			"%s at %.2f s: %s is %.4f, the page has %.4f" % [run, float(row[0]) * TICK, values[i], here, row[i + 1]])


func _value(ride: ElevatorRide, value: String) -> float:
	match value:
		"black":
			return 1.0 if ride.black else 0.0
		"lean.y":
			return ride.lean.y
		"askew.x":
			return ride.askew.x
		"askew.y":
			return ride.askew.y
		"askew.z":
			return ride.askew.z
	return float(ride.get(value))


func _let(ride: ElevatorRide, seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		if ride.finished:
			return
		ride.advance(TICK, Vector2.ZERO)


## An elevator with open doors, and a crossing that has loaded itself behind the running tree.
func _stage(tells := false) -> Dictionary:
	var world := Node3D.new()
	root.add_child(world)
	var car := ElevatorCar.new()
	world.add_child(car)
	_assert_true(car.build(true), "the elevator should build")
	car.set_doors_open(1.0)
	var crossing := ElevatorRideCrossing.new()
	crossing.tells = tells
	world.add_child(crossing)
	var ticks := 0
	while not crossing.make_ready() and ticks < 1800:
		ticks += 1
		await process_frame
	_assert_true(crossing.built, "the ride should have loaded itself, it had %d ticks" % ticks)
	_assert_true(crossing.make_ready(), "asked again it is still ready")
	return {"world": world, "car": car, "crossing": crossing}


func _strike(stage: Dictionary) -> void:
	(stage["world"] as Node3D).queue_free()
	await process_frame
	await process_frame


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)
