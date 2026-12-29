extends Node
## Keeps the walk through the church even when the computer is busy or its graphics card small: if the frames come too slowly for a while, the picture
## is drawn with fewer lines (the mirror in the water follows it), one step at a time, and goes back up when they come in time again. The player's lens
## is soft and grainy: what goes missing is hard to see, a stumble is not.
## Add it to the tree with `watch(viewport)`. It respects whoever else sets `scaling_3d_scale`: that is then the new whole. (No class_name: preload it.)

const STEPS: Array[float] = [1.0, 0.88, 0.76, 0.66]
## Slower than this (milliseconds a frame, on average) for so long (seconds): one step down.
const SLOW := 21.0
const SLOW_SECONDS := 0.25
## In time for so long: a step up is tried. Each time that fails, the next try waits twice as long.
const GOOD := 17.6
const GOOD_SECONDS := 5.0
const LONGEST_WAIT := 80.0
## One long frame (a window moved, a level loaded) says nothing about the pace.
const HITCH := 150.0

var step := 0

var _view: Viewport
var _whole := 1.0
var _mine := -1.0
var _last := 0
var _mean := 16.7
var _slow := 0.0
var _good := 0.0
var _wait := GOOD_SECONDS
var _since_up := INF


func watch(view: Viewport) -> void:
	_view = view
	_last = 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()										# not `delta`: the engine smooths and limits that
	if _last > 0:
		frame_took((now - _last) / 1000.0)
	_last = now


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_UNPAUSED]:
		_last = 0


## One frame took so many milliseconds.
func frame_took(milliseconds: float) -> void:
	if milliseconds > HITCH:
		return
	var seconds := milliseconds / 1000.0
	_mean += (milliseconds - _mean) * (1.0 - exp(-seconds / 0.25))
	_since_up += seconds
	_slow = _slow + seconds if _mean > SLOW else 0.0
	_good = _good + seconds if _mean < GOOD else 0.0
	if _slow > SLOW_SECONDS and step < STEPS.size() - 1:
		if _since_up < GOOD_SECONDS:
			_wait = minf(_wait * 2.0, LONGEST_WAIT)
		_go(step + 1)
	elif _good > _wait and step > 0:
		_since_up = 0.0
		_go(step - 1)


func _go(to: int) -> void:
	step = to
	_slow = 0.0
	_good = 0.0
	_mean = GOOD
	if _view == null:
		return
	if not is_equal_approx(_view.scaling_3d_scale, _mine):
		_whole = _view.scaling_3d_scale
	_mine = _whole * STEPS[step]
	_view.scaling_3d_scale = _mine
