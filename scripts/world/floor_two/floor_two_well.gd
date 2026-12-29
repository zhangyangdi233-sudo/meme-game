class_name FloorTwoWell
extends Node
## What the hotel's well does. It holds the storeys above and below the player's and says to whoever built them how far each
## is turned about the well's axis and how bright its lamps are (`moves`).
##
## Coming in (`fall`): when the player stands at the parapet and looks up (`FloorTwoOpening`), the storeys above turn one after
## another from the top down, and each goes dark while it turns; those below go at once; the player's own blinks, is dark for a
## breath and strikes again. Above and below it stays as it is then: dark and wrung.
## Coming back to the lift (`straighten`): from the nearest to the farthest they turn back, and are lit again as they stand.

## A storey more than one away from the player's turns this much further than the last.
const TWIST := deg_to_rad(15.0)
## The first storey to go is followed by the next after the first of these, the last one after the second (seconds).
const GAPS := Vector2(0.44, 0.17)
const TURNS_FOR := 1.7
## So far into its turn a storey's lamps go out, and so long they stutter (share of the turn).
const DARK_AT := 0.5
const STUTTERS := 0.13
## What is left on the storeys next to the player's: the light that falls out of their own hall.
const LEFT_OVER := {1: 0.055, -1: 0.05, 2: 0.012, -2: 0.012}
## Before anything moves something heavy lets go far above (seconds before).
const WARNS := 1.15
## The player's own storey: seconds after the last one above has gone dark, and how bright.
const OWN := [[0.0, 0.35], [0.05, 0.9], [0.13, 0.2], [0.17, 0.75], [0.27, 0.03], [1.02, 0.5], [1.07, 0.06], [1.31, 0.7], [1.36, 0.25], [1.44, 1.0]]
enum Does {WAITS, WARNS_FIRST, FALLS, RESTS, STRAIGHTENS}

## Something is heard: what, from which storey.
signal sounded(what: StringName, storey: int)
## The house shakes under the player's feet: how hard, 0 to 1.
signal trembled(strength: float)
## The player's own storey is this bright now.
signal own_light(level: float)
signal over()

var does := Does.WAITS

var _moves := Callable()
var _above: Array[int] = []
var _below: Array[int] = []
var _time := 0.0
var _last := {}
var _own_step := 0
var _paused := false


## `storeys` are the storeys there are, the player's own is 0. `moves` takes a storey, its turn (radians) and its light (0 to 1).
func hold(storeys: PackedInt32Array, moves: Callable) -> void:
	_moves = moves
	_above.clear()
	_below.clear()
	for storey in storeys:
		if storey > 0:
			_above.append(storey)
		elif storey < 0:
			_below.append(storey)
	_above.sort()
	_above.reverse()
	_below.sort()
	_below.reverse()


func fall() -> void:
	does = Does.WARNS_FIRST
	_time = -WARNS
	sounded.emit(&"lets_go", _above[0] if not _above.is_empty() else 0)


## All of it at once, for somebody who has seen it: dark and wrung.
func be_wrung() -> void:
	for storey: int in _above + _below:
		_move(storey, TWIST * storey, left_over(storey))
	does = Does.RESTS


func straighten() -> void:
	does = Does.STRAIGHTENS
	_time = 0.0


## Whether it is going on at this moment, for whoever else wants the player's eyes.
func is_moving() -> bool:
	return does in [Does.WARNS_FIRST, Does.FALLS, Does.STRAIGHTENS]


func set_paused(paused: bool) -> void:
	_paused = paused


func _process(delta: float) -> void:
	if _paused:
		return
	match does:
		Does.WARNS_FIRST:
			_time += delta
			if _time >= 0.0:
				does = Does.FALLS
		Does.FALLS:
			_time += delta
			_fall()
		Does.STRAIGHTENS:
			_time += delta
			_straighten()


## When the storey that is the `index`th to go starts to turn: ever quicker one after another.
func _starts(index: int) -> float:
	var last := maxi(_above.size() - 1, 1)
	var share := float(index) / last
	return index * lerpf(GAPS.x, lerpf(GAPS.x, GAPS.y, 0.5), share)


func _fall() -> void:
	var all_dark := 0.0
	for index in _above.size():
		var storey := _above[index]
		var began := _starts(index)
		var share := clampf((_time - began) / TURNS_FOR, 0.0, 1.0)
		all_dark = began + TURNS_FOR * (DARK_AT + STUTTERS)
		if share <= 0.0:
			continue
		if _once(storey, &"turns"):
			sounded.emit(&"turns", storey)
			trembled.emit(0.10 + 0.32 / storey)
		_move(storey, TWIST * storey * _swing(share), maxf(_stutter(share), left_over(storey)))
		if share > DARK_AT and _once(storey, &"dark"):
			sounded.emit(&"goes_out", storey)
		if share >= 1.0 and _once(storey, &"stands"):
			sounded.emit(&"stands", storey)
			trembled.emit(0.06 + 0.22 / storey)
	var since := _time - all_dark
	if since < 0.0:
		return
	if _once(0, &"below"):
		sounded.emit(&"below", -1)
		for storey in _below:
			_move(storey, TWIST * storey, left_over(storey))
	while _own_step < OWN.size() and since >= float(OWN[_own_step][0]):
		var level: float = OWN[_own_step][1]
		own_light.emit(level)
		sounded.emit(&"strikes" if level > 0.4 else &"cuts", 0)
		_own_step += 1
	if _own_step == OWN.size() and _time > _starts(_above.size() - 1) + TURNS_FOR + 0.1:
		does = Does.RESTS
		over.emit()


func _straighten() -> void:
	var ups := _above.duplicate()
	ups.reverse()
	var done := true
	for side: Array in [ups, _below]:
		for index in side.size():
			var storey: int = side[index]
			var began := index * 0.20
			var share := clampf((_time - began) / TURNS_FOR, 0.0, 1.0)
			done = done and share >= 1.0
			if share > 0.0 and _once(storey, &"turns_back"):
				sounded.emit(&"turns", storey)
				trembled.emit(0.08 + 0.25 / absf(storey))
			var lit := smoothstep(0.93, 1.0, share)
			if lit > 0.0 and _once(storey, &"lit"):
				sounded.emit(&"strikes", storey)
			_move(storey, TWIST * storey * (1.0 - _swing(share)), maxf(lit, left_over(storey)))
	if done:
		does = Does.RESTS
		over.emit()


func _move(storey: int, turn: float, light: float) -> void:
	var asked := Vector2(turn, light)
	if asked.is_equal_approx(_last.get(storey, Vector2(0.0, 1.0))):
		return
	_last[storey] = asked
	_moves.call(storey, turn, light)


func _once(storey: int, what: StringName) -> bool:
	var key := "%d %s" % [storey, what]
	if _last.has(key):
		return false
	_last[key] = true
	return true


static func left_over(storey: int) -> float:
	return LEFT_OVER.get(storey, 0.0)


## Something this heavy starts slowly, and stops with a jolt back of a degree.
static func _swing(share: float) -> float:
	if share < 0.5:
		return 4.0 * share * share * share
	var rest := 2.0 - 2.0 * share
	return 1.0 - rest * rest * rest * 0.5 + 0.018 * sin(share * PI) * smoothstep(0.8, 0.95, share)


## A storey's light through its turn: two blinks, and out.
static func _stutter(share: float) -> float:
	if share < DARK_AT:
		return 1.0
	var into := (share - DARK_AT) / STUTTERS
	if into > 1.0:
		return 0.0
	return 0.12 if into < 0.18 else (0.85 if into < 0.36 else (0.05 if into < 0.62 else (0.45 if into < 0.80 else 0.0)))
