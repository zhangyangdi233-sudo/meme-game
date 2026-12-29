class_name FloorTwoLesson
extends RefCounted
## How the X-ray is taught, once, at the first place that needs it: five steps, and each waits until the player has really
## done it. Which one is due is read from what the player does, so whoever does it right unasked is only shown what is
## left, and whoever slips is told how and tries again; a slip costs nothing.
## The rules tell it everything once a frame (`Sight`) and write down when it is over. It knows nothing of the floor and
## draws nothing: `scripts/ui/floor_two_lesson_panel.gd` shows it.

## Stop and look; raise the frame; bring it onto what is wrong; hold it there; walk into the frame, which stays.
const STEPS: Array[StringName] = [&"look", &"raise", &"aim", &"hold", &"go"]
## X was only tapped; it was let go before the frame was full; the player moved; the frame left the place.
const SLIPS: Array[StringName] = [&"tapped", &"early", &"moved", &"off"]

## The first sentence stays for as long as it takes to read it, and the player has to stand for a moment (seconds).
const READ := 2.0
const STANDS := 0.6
## X let go sooner than this was a tap.
const TAP := 0.35
## So long unsteady before it is said, and so much longer it is said at most; so long off the place before it is said.
const UNSTEADY := 0.3
const UNSTEADY_SAID := 0.7
const ASTRAY := 0.2
## The hold has begun once it has got this far: less may be a frame that only swept over the place.
const BEGUN := 0.04


## What the rules tell about the place and how the player stands to it.
class Sight:
	var place := ""
	## Near enough to go on, and before the player's eyes.
	var near := false
	var seen := false
	## The feet are still; the feet and the look are.
	var stands := false
	var still := false
	## X is held; with the place in its frame; and how far that has got.
	var holding := false
	var framed := false
	var held := 0.0
	## The X-ray has put the place right: a frame lies there, the player has walked into it, or is in the place already.
	var right := false
	var lies := false
	var through := false
	var inside := false


## Where it is taught, "" as long as nothing wrong has been met.
var place := ""
## The step that is due, one of STEPS, and what has just gone wrong with it, one of SLIPS or none.
var step: StringName = &""
var slip: StringName = &""
## The player is at it: the step's sentence is on the screen, and nothing else is said.
var shown := false
## The most steps that ever lay behind the player here, and whether all of them do.
var steps_done := 0
var done := false

var _looked := false
var _looked_for := 0.0
var _stood_for := 0.0
var _pressed_for := 0.0
var _counted := false
var _unsteady := 0.0
var _astray := 0.0


func advance(delta: float, sight: Sight) -> void:
	if done:
		return
	if sight.place != place:
		_move_to(sight.place)
	if sight.right:
		_after_the_hold(sight)
	elif sight.holding:
		_while_holding(delta, sight)
	else:
		_before_the_hold(delta, sight)
	steps_done = maxi(steps_done, STEPS.size() if done else STEPS.find(step))
	shown = not done and (sight.near and (sight.seen or sight.lies) or sight.holding and (sight.near or sight.framed))


## Enough of it.
func skip() -> void:
	done = true
	shown = false


## It is taught somewhere else from now on, or nowhere yet.
func leave() -> void:
	_move_to("")


func _move_to(where: String) -> void:
	place = where
	step = &""
	slip = &""
	shown = false
	steps_done = 0
	_looked = false
	_looked_for = 0.0
	_stood_for = 0.0
	_let_go()


func _let_go() -> void:
	_pressed_for = 0.0
	_counted = false
	_unsteady = 0.0
	_astray = 0.0


func _before_the_hold(delta: float, sight: Sight) -> void:
	if _pressed_for > 0.0:
		slip = &"tapped" if _pressed_for < TAP else (&"early" if _counted else &"")
		_let_go()
	if not _looked:
		step = &"look"
		if sight.near and sight.seen:
			_looked_for += delta
			_stood_for = _stood_for + delta if sight.stands else 0.0
		_looked = _looked_for >= READ and _stood_for >= STANDS
	if _looked:
		step = &"raise"


func _while_holding(delta: float, sight: Sight) -> void:
	_looked = true
	_pressed_for += delta
	if sight.framed:
		step = &"hold"
		_astray = 0.0
		_counted = _counted or sight.held > BEGUN
		_unsteady = clampf(_unsteady + (-delta if sight.still else delta), 0.0, UNSTEADY + UNSTEADY_SAID)
		slip = &"moved" if _unsteady > UNSTEADY else &""
		return
	_astray += delta
	_unsteady = 0.0
	if step != &"hold" or _astray > ASTRAY:
		step = &"aim"
		slip = &"off" if _counted else &""


func _after_the_hold(sight: Sight) -> void:
	_looked = true
	_let_go()
	step = &"go"
	done = sight.through or (sight.inside and not sight.lies)
	slip = &""
