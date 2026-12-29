extends RefCounted
## Walks floor two's rules along the shortest way as a player would: looks where it is going, and where something wrong is
## before it stands still and holds X, again and again, until a portal hangs there behind which it is right; then it goes
## through that. Keeps every hint, line and phone word it was shown.

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")

const STEP := 1.0 / 60.0
const HOLD_LONGEST := 6.0
const NEAR := 0.3

var rules: Rules
var uses_xray := true
## After so many seconds on one leg of the way, holding X among them, it gives up.
var patience := 60.0
var hints := {}
var lines := {}
var phone_words := {}
## The places it put right, in turn.
var righted: Array[String] = []


func _init(floor_rules: Rules) -> void:
	rules = floor_rules
	rules.put_right.connect(func(place: String) -> void: righted.append(place))


func step(wish: Vector2 = Vector2.ZERO, running: bool = false) -> void:
	rules.advance(STEP, wish, running)
	hints[rules.hint()] = true
	lines[rules.line()] = true
	phone_words[rules.phone_says] = true


func wait(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		step()


func face(to: Vector2) -> void:
	rules.yaw = atan2(rules.x - to.x, to.y - rules.y)
	rules.pitch = 0.0


## Stands and holds X. True once a place has been put right.
func hold() -> bool:
	wait(0.4)
	if rules.aimed.is_empty():
		return true
	var before := rules.fixed_count
	rules.holding = true
	for i in roundi(HOLD_LONGEST / STEP):
		step()
		if not rules.holding:
			break
	rules.holding = false
	return rules.fixed_count > before


## Walks to a place on the plan; false if it does not get there.
func go(to: Vector2) -> bool:
	var gives_up := rules.time + patience
	while rules.time < gives_up:
		var target := _in_room(to)
		if target.distance_to(Vector2(rules.x, rules.y)) < NEAR or rules.done:
			return true
		face(target)
		if uses_xray and not rules.aimed.is_empty() and not rules.aimed.begins_with("sign") and not leads_on(rules):
			hold()
		else:
			step(Vector2(0.0, 1.0), true)
	return false


## Whether a portal hangs before the player already behind which what is wrong there is right.
static func leads_on(rules_now: Rules) -> bool:
	var ahead := Vector2(-sin(rules_now.yaw), cos(rules_now.yaw))
	for portal in rules_now.portals:
		var off := Vector2(portal.middle.x - rules_now.x, portal.middle.y - rules_now.y)
		if off.length() < 2.8 and off.dot(ahead) > -0.1 and portal.other(rules_now.look) != rules_now.look and rules_now.is_right_in(rules_now.aimed, portal.other(rules_now.look)):
			return true
	return false


## Along Plan.WAY from one of its corners to another.
func walk(from: int, to: int) -> bool:
	for corner in range(from, to + 1):
		if not go(Plan.at(Plan.WAY[corner])):
			return false
	return true


func finish() -> bool:
	return go(Vector2(0.0, 9.1)) and go(Vector2(0.0, 5.8)) and rules.done


## A place in a hotel room lies where the room has grown to.
func _in_room(at: Vector2) -> Vector2:
	if rules.room.is_empty():
		return at
	var state := rules.places.room(rules.room)
	return Vector2(
		state.shift_x + state.size * at.x if rules.room == "giant" else at.x, state.shift_y + state.size * at.y
	)
