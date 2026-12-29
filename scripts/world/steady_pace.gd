extends RefCounted
## Keeps a walk smooth on a computer that is busy or slow: as long as pictures take too long, the 3D picture is drawn smaller, and larger again once there
## is time to spare. Meant for a picture that goes through BodyLens, whose glass and grain hide the difference. (No class_name: preload it.)
##
##     pace.keep(viewport, full_scale, delta)      # every frame; full_scale is what the viewport's scaling_3d_scale is when all is well

## The sizes it chooses from, as shares of the full one.
const SIZES := [1.0, 0.86, 0.74, 0.62, 0.52]
## Pictures slower than this (s) for so long (s) make it draw smaller; quicker than that for so long, larger.
const SLOW := 1.0 / 48.0
const SLOW_FOR := 0.7
const QUICK := 1.0 / 57.0
const QUICK_FOR := 5.0
## A single picture never counts for more than this: loading is not slowness.
const HICCUP := 0.1
## A size that turned out to be too large is not tried again for this long (s), and each time it fails twice as long.
const SHY := 12.0

## A film is being recorded: each of its pictures counts the same few hundredths of a second, and takes as long as it likes.
static var is_recorded := OS.has_feature("movie")

var size := 0
var _mean := 1.0 / 60.0
var _slow := 0.0
var _quick := 0.0
var _shy_until := 0.0
var _shy := SHY
var _time := 0.0
var _grew_at := -1000.0


## How large a viewport's picture is on the screen, in pixels: where the interface is laid out at one size and the window drawn at another, its texture tells
## a wrong one.
static func picture_of(view: Viewport) -> Vector2:
	return (view.get_visible_rect().size * view.get_stretch_transform().get_scale()).round()


func keep(view: Viewport, full_scale: float, delta: float) -> void:
	if not is_recorded:
		tick(delta)
	var wanted: float = full_scale * SIZES[size]
	if not is_equal_approx(view.scaling_3d_scale, wanted):
		view.scaling_3d_scale = wanted


## One picture took `delta` seconds.
func tick(delta: float) -> void:
	delta = minf(delta, HICCUP)
	_time += delta
	_mean = lerpf(_mean, delta, 1.0 - exp(-delta / 0.25))
	_slow = _slow + delta if _mean > SLOW else 0.0
	_quick = _quick + delta if _mean < QUICK else 0.0
	if _slow > SLOW_FOR and size < SIZES.size() - 1:
		if _time - _grew_at < SHY:
			_shy_until = _time + _shy
			_shy *= 2.0
		_change(size + 1)
	elif _quick > QUICK_FOR and size > 0 and _time > _shy_until:
		_grew_at = _time
		_change(size - 1)


func _change(to: int) -> void:
	size = to
	_slow = 0.0
	_quick = 0.0
