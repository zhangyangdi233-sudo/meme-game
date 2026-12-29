class_name FloorTwoSlips
extends RefCounted
## What is something else for a moment on floor two, as the main character sees it. The first drinks machine they come to sells
## medicine all at once, chokes on it, and sells drinks again; the next time they come near one, red water runs out of it and at a
## stroke never has; the linen cart is a hospital's. All of it takes its time: whoever stands before it sees what it is. Nothing of it stands in anyone's way and nothing of it can be put right: the rules
## know nothing of it, and through the X-ray's frame there is only a drinks machine and a cart.
## This says how it stands; `FloorTwoSide` shows it, and whoever is responsible for the sounds listens.

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")

## Something is heard: what, where in the plan (height last), how strongly (0 to 1).
signal sounded(what: StringName, place: Vector3, how: float)

## The crossings with a machine, and the side of them it stands at (an index of Plan.HEADINGS); the same for the cart.
const MACHINES := [[Vector2i(2, 2), 0], [Vector2i(-5, 6), 0]]
const CART := [Vector2i(-4, 7), 0]
## From the middle of its crossing to a machine's front; and where the things in it are, from there: the mouth, the tubes.
const FRONT := 0.18
const MOUTH := 0.30
const TUBES := 1.55
## The player has to come this near for it to begin, and to have it before their eyes (metres; the cosine of the angle beside
## the look). The water waits until they stand almost before it.
const MEDICINE_FROM := 4.4
const WATER_FROM := 2.8
const CART_FROM := 5.0
const BEFORE_THE_EYES := 0.80
## What the player has turned their back on for so long is as it was, once they are so far away (seconds, metres).
const FORGOTTEN_AFTER := 4.0
const FORGOTTEN_FROM := 5.5

## The tubes as the drinks go: seconds, and how bright. At SWAPS they are out, and it is medicine that lights up again.
const FLICKER := [[0.0, 0.35], [0.14, 1.0], [0.72, 0.20], [0.86, 0.75], [1.15, 0.0], [1.80, 0.55], [2.0, 0.25], [2.2, 1.0]]
const SWAPS := 1.45
## Then it stands there and sells medicine, long enough to read the shelves, and the first bottle falls. When its mouth is full it
## stands there again for so long; the tubes go out once more, and it is drinks that light up.
const FALLS_FROM := 5.2
const CHOKED_FOR := 4.5
const BACK := [[0.0, 0.40], [0.16, 0.95], [0.60, 0.0], [1.25, 0.60], [1.42, 0.30], [1.60, 1.0]]
const BACK_SWAPS := 0.9
## The water: the tubes sink, it runs until all of the front is wet, it stands on the carpet, and is gone.
const WATER_FLICKER := [[0.0, 0.60], [0.16, 0.95], [0.50, 0.64], [1.4, 0.74], [1.6, 0.62], [4.0, 0.68], [4.12, 0.52]]
const WATER_FROM_TIME := 1.3
const RUNS_FOR := 7.5
const POOL_FROM := 3.4
const POOL_FOR := 8.5
const WATER_OVER := 13.5
## Whoever looks away for so long turns back to a machine that never had any.
const LOOKED_AWAY := 1.2
## The lamp over the cart: it goes out twice, and the second time the cart is the hospital's.
const CART_BLINK := [[0.0, 0.25], [0.14, 0.9], [0.55, 0.10], [0.72, 0.6], [0.95, 0.0], [1.60, 0.5], [1.78, 0.15], [1.95, 1.0]]
const CART_SWAPS := 1.25


## One of the drinks machines, as it stands now.
class Machine:
	## The middle of its crossing, and where its front looks.
	var at := Vector2.ZERO
	var looks := Vector2.ZERO
	## The name of its crossing among the maze's cells.
	var cell := ""
	## There is medicine where the drinks were.
	var medicine := false
	## So long ago the first bottle fell, in seconds; below zero none has.
	var fall := -1.0
	## How far the water has run down the front and how far it stands on the carpet, 0 to 1; below zero there is none.
	var water := -1.0
	var pool := -1.0
	## How bright its tubes are.
	var light := 1.0

	## A place in the machine's own frame (x to the right of who stands before it, y to the wall, z up), in the plan.
	func place(own: Vector3) -> Vector3:
		var right := Vector2(-looks.y, looks.x)
		var on_plan := at + right * own.x - looks * own.y
		return Vector3(on_plan.x, on_plan.y, own.z)


var machines: Array[Machine] = []
## The linen cart is a hospital trolley; and how bright its crossing is.
var trolley := false
var cart_light := 1.0
var cart_cell := ""
## When a bottle hits something, from the first one's fall on: [seconds, how hard, what], in order. Whoever has the fall
## says so here (`FloorTwoSide`).
var hits: Array = []

var _plan: Plan
var _cart := Vector2.ZERO
var _cart_looks := Vector2.ZERO
## Which of the two has been seen, and what goes on now: the machine, and how long already.
var _medicine_seen := false
var _water_seen := false
var _cart_seen := false
var _going: Machine
## The machine that sold medicine, until the player has gone away from it: only then can they see one for the second time.
var _still_there: Machine
var _time := 0.0
var _cart_time := -1.0
## Unseen for so long.
var _machine_unseen := 0.0
var _cart_unseen := 0.0
var _next_hit := 0


func _init(plan: Plan) -> void:
	_plan = plan
	for row: Array in MACHINES:
		var machine := Machine.new()
		machine.at = Plan.at(row[0])
		machine.looks = -Plan.HEADINGS[row[1]]
		machine.cell = _cell(row[0])
		machines.append(machine)
	_cart = Plan.at(CART[0])
	_cart_looks = -Plan.HEADINGS[CART[1]]
	cart_cell = _cell(CART[0])


## Everything as it was made, for a new beginning. `behind`: the player begins past all of it and has seen it.
func begin(behind := false) -> void:
	for machine in machines:
		_calm(machine)
	trolley = false
	cart_light = 1.0
	_medicine_seen = behind
	_water_seen = behind
	_cart_seen = behind
	_going = null
	_still_there = null
	_cart_time = -1.0


## Whether something is going on with a machine or the cart at this moment.
func is_busy() -> bool:
	return _going != null or _cart_time >= 0.0


func advance(delta: float, rules: Rules) -> void:
	if _going != null:
		_go_on(delta, rules)
	elif _still_there != null:
		_machine_unseen = 0.0 if _before_the_eyes(_still_there.at, 12.0, rules) else _machine_unseen + delta
		if _machine_unseen > FORGOTTEN_AFTER and Vector2(rules.x, rules.y).distance_to(_still_there.at) > FORGOTTEN_FROM:
			_still_there = null
	elif rules.room.is_empty() and not rules.in_lobby:
		for machine in machines:
			if not _medicine_seen and _before_the_eyes(machine.at, MEDICINE_FROM, rules):
				_medicine_seen = true
				_begin_with(machine)
				break
			if _medicine_seen and not _water_seen and _before_the_eyes(machine.at, WATER_FROM, rules):
				_water_seen = true
				_begin_with(machine)
				break
	_advance_cart(delta, rules)


func _begin_with(machine: Machine) -> void:
	_going = machine
	_time = 0.0
	_machine_unseen = 0.0
	_next_hit = 0


func _go_on(delta: float, rules: Rules) -> void:
	var before := _time
	_time += delta
	_machine_unseen = 0.0 if _before_the_eyes(_going.at, 12.0, rules) else _machine_unseen + delta
	var tubes := _going.place(Vector3(0.0, FRONT, TUBES))
	if _water_seen:
		_run(before, tubes)
	else:
		_fill(before, tubes)


## Drinks become medicine, and it falls out until the mouth is full; and after a while they are drinks.
func _fill(before: float, tubes: Vector3) -> void:
	var over := FALLS_FROM + fall_lasts() + CHOKED_FOR
	if _time >= over:
		_sell_drinks(before - over, _time - over, tubes)
		return
	_going.light = _stepped(FLICKER, _time)
	_tell_steps(FLICKER, before, &"tubes", tubes)
	if _crossed(before, SWAPS):
		_going.medicine = true
	if _crossed(before, FALLS_FROM):
		sounded.emit(&"relay", _going.place(Vector3(0.0, FRONT, 0.6)), 1.0)
	_going.fall = _time - FALLS_FROM if _time >= FALLS_FROM else -1.0
	while _next_hit < hits.size() and _going.fall >= float(hits[_next_hit][0]):
		var hit: Array = hits[_next_hit]
		_next_hit += 1
		sounded.emit(StringName("bottle_on_%s" % hit[2]), _going.place(Vector3(0.0, FRONT, MOUTH)), hit[1])
	if _machine_unseen > FORGOTTEN_AFTER and _time > FALLS_FROM:
		_calm(_going)
		_still_there = _going
		_going = null


func _sell_drinks(before: float, after: float, tubes: Vector3) -> void:
	if before < BACK_SWAPS and after >= BACK_SWAPS:
		_calm(_going)
		sounded.emit(&"relay", _going.place(Vector3(0.0, FRONT, 0.6)), 0.8)
	_going.light = _stepped(BACK, after)
	for step: Array in BACK:
		if before < step[0] and after >= step[0]:
			sounded.emit(&"tubes", tubes, 0.4 + 0.6 * float(step[1]))
	if after >= float(BACK.back()[0]):
		_calm(_going)
		_still_there = _going
		_machine_unseen = 0.0
		_going = null


## Red water, and at a stroke there never was any: after its time, or as soon as the player looks away for good.
func _run(before: float, tubes: Vector3) -> void:
	_going.light = _stepped(WATER_FLICKER, _time)
	_tell_steps(WATER_FLICKER, before, &"tubes", tubes)
	if _crossed(before, WATER_FROM_TIME):
		sounded.emit(&"water", _going.place(Vector3(0.0, FRONT, MOUTH)), 1.0)
	_going.water = clampf((_time - WATER_FROM_TIME) / RUNS_FOR, 0.0, 1.0) if _time >= WATER_FROM_TIME else -1.0
	_going.pool = clampf((_time - POOL_FROM) / POOL_FOR, 0.0, 1.0) if _time >= POOL_FROM else -1.0
	if _time >= WATER_OVER or (_machine_unseen > LOOKED_AWAY and _time > WATER_FROM_TIME):
		sounded.emit(&"never_was", tubes, 1.0)
		_calm(_going)
		_going = null


func _advance_cart(delta: float, rules: Rules) -> void:
	if not _cart_seen and _before_the_eyes(_cart, CART_FROM, rules):
		_cart_seen = true
		_cart_time = 0.0
		cart_light = _stepped(CART_BLINK, 0.0)
		sounded.emit(&"lamp", Vector3(_cart.x, _cart.y, 2.1), 1.0)
		return
	if _cart_time < 0.0:
		return
	var before := _cart_time
	_cart_time += delta
	cart_light = _stepped(CART_BLINK, _cart_time)
	for step: Array in CART_BLINK:
		if before < step[0] and _cart_time >= step[0]:
			sounded.emit(&"lamp", Vector3(_cart.x, _cart.y, 2.1), 0.5 + 0.5 * float(step[1]))
	if before < CART_SWAPS and _cart_time >= CART_SWAPS:
		trolley = true
	if before < CART_SWAPS + 0.2 and _cart_time >= CART_SWAPS + 0.2:
		var stands := _cart - _cart_looks * 0.5
		sounded.emit(&"glass", Vector3(stands.x, stands.y, 1.0), 1.0)
	_cart_unseen = 0.0 if _before_the_eyes(_cart, 12.0, rules) else _cart_unseen + delta
	if _cart_unseen > FORGOTTEN_AFTER and Vector2(rules.x, rules.y).distance_to(_cart) > FORGOTTEN_FROM:
		trolley = false
		cart_light = 1.0
		_cart_time = -1.0


## How long the fall takes until the last hit.
func fall_lasts() -> float:
	return float(hits.back()[0]) if not hits.is_empty() else 0.0


func _calm(machine: Machine) -> void:
	machine.medicine = false
	machine.fall = -1.0
	machine.water = -1.0
	machine.pool = -1.0
	machine.light = 1.0


## The player is this near to the middle of that crossing, looks at it, and nothing stands between.
func _before_the_eyes(place: Vector2, within: float, rules: Rules) -> bool:
	var eye := Vector2(rules.x, rules.y)
	var way := place - eye
	var off := way.length()
	if off > within or not rules.room.is_empty() or rules.in_lobby:
		return false
	if off < 0.6:
		return true
	return way.dot(Vector2(-sin(rules.yaw), cos(rules.yaw))) > off * BEFORE_THE_EYES and _plan.in_sight(eye, place, _clear())


static func _clear() -> int:
	return 1 << Plan.Ground.ROAD | 1 << Plan.Ground.DOORS | 1 << Plan.Ground.UPSIDE | 1 << Plan.Ground.NARROWING


func _crossed(before: float, at: float) -> bool:
	return before < at and _time >= at


func _tell_steps(steps: Array, before: float, what: StringName, place: Vector3) -> void:
	for step: Array in steps:
		if _crossed(before, step[0]) or (before == 0.0 and step[0] == 0.0):
			sounded.emit(what, place, 0.4 + 0.6 * float(step[1]))


## The last step's value whose time has come.
static func _stepped(steps: Array, time: float) -> float:
	var value: float = steps[0][1]
	for step: Array in steps:
		if time >= step[0]:
			value = step[1]
	return value


## The name the maze's pieces give a crossing (`FloorTwoRealPiece`).
static func _cell(cell: Vector2i) -> String:
	return "n%d_%d" % [cell.x, cell.y]
