extends SceneTree
## The hotel's sounds by themselves, as a floor with other rooms uses them (the maze): told what kind of place it is they sound as the hotel does at such a
## place, a pane rains no louder than the hotel's own window, and the one who films holds their breath, is startled now and then, and breathes more
## often when they are uneasy, never louder.

const Sounds = preload("res://scripts/world/hotel_sounds.gd")
const Body = preload("res://scripts/world/body_sound.gd")

## A spot of each kind in the hotel itself: x, and how far along the way ahead (metres).
const SPOTS := {&"corridor": Vector2(20.4, 2.55), &"hall": Vector2(-6.4, 1.2), &"well": Vector2(0.0, 3.4), &"room": Vector2(12.0, -0.9)}

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var house := Sounds.new()
	var body := Body.new()
	root.add_child(house)
	root.add_child(body)
	house.let_in(1.0)
	_test_a_place_sounds_like_the_hotel(house)
	_test_a_pane_rains_like_the_hotels_window(house)
	_test_an_uneasy_breath_comes_more_often(body)
	_test_they_hold_their_breath(body)
	_test_they_are_not_startled_all_the_time(body)
	for node: Node in [house, body]:
		node.free()
	await process_frame
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("hotel sounds tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_a_place_sounds_like_the_hotel(house: Sounds) -> void:
	for kind: StringName in SPOTS:
		var spot: Vector2 = SPOTS[kind]
		house.hear(Vector3(spot.x, 0.0, -spot.y), 60.0)
		var there := _levels(house)
		house.hear_in(kind, kind == &"room", Vector3.ZERO, 0.0, 60.0)
		var here := _levels(house)
		for key: String in there:
			_assert(absf(maxf(there[key], -45.0) - maxf(here[key], -45.0)) < 0.6, "in a %s %s should be as loud as in the hotel: %.1f, not %.1f dB" % [kind, key, there[key], here[key]])
	_assert(Sounds.PLACES.has(&"crossing"), "a place where corridors meet should be known")


func _test_a_pane_rains_like_the_hotels_window(house: Sounds) -> void:
	house.hear(Sounds.WINDOW + Vector3(0.0, -1.45, -Sounds.AT_THE_PANE), 60.0)
	var hotels: float = house._rain.volume_db + linear_to_db(house._rain.unit_size / Sounds.AT_THE_PANE)
	house.hear_in(&"corridor", false, Vector3(-26.3, 1.48, -43.35), 1.0, 60.0)
	_assert(absf(house._rain.volume_db - hotels) < 0.3, "right in front of a pane it should rain as in front of the hotel's window: %.1f, not %.1f dB" % [house._rain.volume_db, hotels])
	_assert(house._rain.position.x < -26.0, "and the rain should come from that pane")
	var near := house._rain.volume_db
	house.hear_in(&"corridor", false, Vector3(-26.3, 1.48, -43.35), 0.25, 60.0)
	_assert(house._rain.volume_db < near - 10.0, "further off it should be softer")
	house.hear_in(&"corridor", false, Vector3.ZERO, 0.0, 60.0)
	_assert(house._rain.volume_db <= Sounds.SILENT_DB, "and where there is no pane there should be no rain")


func _test_an_uneasy_breath_comes_more_often(body: Body) -> void:
	body.breathe(0.9, 0.0)
	var calm := _heard(body, 60)
	var soft := body._breath.volume_db
	body.unease = 1.0
	var uneasy := _heard(body, 60)
	_assert(calm >= 9 and calm <= 13 and uneasy > calm + 3 and uneasy <= 21, "of 60 breaths some should be heard, and more when uneasy: %d, then %d" % [calm, uneasy])
	_assert(absf(body._breath.volume_db - soft) < 0.01, "but no louder")
	body.unease = 0.0


func _test_they_hold_their_breath(body: Body) -> void:
	body.hold(true)
	_assert(body.holds_breath() and _heard(body, 30) == 0, "nobody breathes while they hold the camera still")
	body._breath.stop()
	body._holds_since -= Body.HOLDS.x + 0.1
	body.hold(false)
	_assert(body._breath.playing and body._breath.stream.resource_path.contains("breath_out_calm"), "a breath held for a while should be let out softly")
	body.hold(true)
	body._breath.stop()
	body.hold(false)
	_assert(not body._breath.playing, "one that was hardly held should not be heard")
	body.hold(true)
	body._holds_since -= Body.HOLDS.y + 0.1
	_assert(not body.holds_breath(), "nobody holds it for ever")
	body.hold(false)


func _test_they_are_not_startled_all_the_time(body: Body) -> void:
	body._breath.stop()
	body.fright(0.2)
	_assert(not body._breath.playing, "something small should not take their breath away")
	body.fright(0.75)
	_assert(body._breath.playing and body._breath.stream.resource_path.contains("breath_caught"), "a slamming door should")
	body._breath.stop()
	body.fright(0.75)
	_assert(not body._breath.playing, "but not twice within %.0f seconds" % Body.STARTLED_AGAIN)


## How many of so many breaths can be heard, one after the other.
func _heard(body: Body, count: int) -> int:
	var heard := 0
	for index in count:
		for phase: float in [0.02, 0.30, 0.45, 0.90]:
			body.breathe(phase, 0.0)
		heard += int(body._heard)
	return heard


func _levels(house: Sounds) -> Dictionary:
	var levels := {}
	for key: String in house._beds:
		levels[key] = (house._beds[key] as AudioStreamPlayer).volume_db
	return levels


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
