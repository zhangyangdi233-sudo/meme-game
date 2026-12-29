extends RefCounted
## The elevator's security camera has come off its wall and is in the player's hand from now on (planner, 2026-12-26: 「乙 她把監視器拔下來拿著」): nothing is
## cut and nothing goes dark. It drops out of its corner, swings round with the hand that holds it, the palm goes from the glass, and it comes up before the
## player, who turns to the open doors and walks on. Meanwhile its poor picture clears up into what the player sees through it for the rest of the way, the
## black beside it opens, and the keys and the mouse become the player's.
## It reckons and shows nothing: `ElevatorRideCrossing` moves it on in every tick and lays it over the player's camera in every frame. Places are the
## crossing's own: the origin in the middle of floor two's doorway, the car at z > 0, floor two at z < 0.

const RideScript := preload("res://scripts/world/elevator_ride.gd")
const Lens := preload("res://scripts/world/body_lens.gd")

## How long it takes until the camera is wholly the player's, and until it is in their hands (seconds).
const SECONDS := 3.1
const IN_HAND := 1.45
## What the hand does with it on the way (degrees): it swings round to the side of the car it came from, down and up again, and rolls over; and how it still
## shakes from the pull, and how fast that dies down (1/s).
const SWINGS := Vector3(84.0, -20.0, 36.0)
const SHAKES := Vector3(5.0, 6.0, 6.0)
const SHAKES_FADE := 3.2
## The way there: straight down from the corner first, then up to the player from below (metres).
const DROPS := 0.42
const COMES_UP := 0.24
## From when to when the palm goes from the glass: a little back the way it came, and down out of the picture (metres, in the camera's own axes).
const LETS_GO := Vector2(0.24, 0.62)
const LETS_GO_TO := Vector3(0.07, -0.46, -0.05)
const LETS_GO_BACK := 0.42
## From when to when (seconds) the security camera's picture gives way to the clear one, which shows the same from the same place; the black beside it opens; and
## its wide lens goes over into the one the player sees through.
const CLEARS := Vector2(1.20, 2.00)
const OPENS := Vector2(1.40, 2.40)
const NARROWS := Vector2(1.60, 3.05)
## The hand's print stays as the security camera had it until its picture is nearly gone; then it dries.
const PRINT_WAITS := 1.85
## When the player walks on by themselves, how fast (m/s), and from when to when their own keys and mouse come to count; no faster than HURRY until then.
const SETS_OFF := Vector2(1.05, 1.70)
const HANDS := Vector2(1.75, 2.75)
const PACE := 0.92
const HURRY := 1.4
## The picture tears once more when the wire comes off, and a little when it holds again [when, how long, how hard].
const TEARS := [[0.0, 0.22, 0.9], [0.62, 0.12, 0.5], [1.30, 0.10, 0.35]]
## The security camera's lens in the measures of `BodyLens`: its focal length in half heights of its picture, and how it bows.
## Fitted to `through_lens` in shaders/elevator_ride.gdshaderinc: off by 0.6 % of half the picture's height at most.
const FOCAL := 1.268
const BOW := 0.750
const PICTURE_WIDE := 4.0 / 3.0

var time := 0.0

var _before := 0.0
var _from := Transform3D.IDENTITY
## Where the security camera looked, and which way the player looks, counted on past half a turn (radians).
var _hung := Vector3.ZERO
var _looks := 0.0
## How long the palm had lain on the glass when the camera came off.
var _palm := 0.0


## `from` is where the security camera hung, `faces` which way the player goes on (radians), `ride` the ride that has just ended.
func _init(from: Transform3D, faces: float, ride: ElevatorRide) -> void:
	_from = from
	_looks = faces
	_hung = from.basis.get_euler()
	_hung.y = faces + wrapf(_hung.y - faces, -PI, PI)
	_palm = ride.palm


## One tick.
func advance(delta: float) -> void:
	_before = time
	time += delta


## The moment of a frame that comes `share` of a tick after the last one.
func moment(share: float) -> float:
	return lerpf(_before, time, share)


func over() -> bool:
	return time >= SECONDS


## How fast the player goes on (m/s), who wants to go at `wanted`; `ahead` leads out of the car.
func steer(wanted: Vector3, ahead: Vector3) -> Vector3:
	return (ahead * PACE * smoothstep(SETS_OFF.x, SETS_OFF.y, time)).lerp(wanted.limit_length(HURRY), hands(time))


## Where the camera is at `now`, for a player whose view is at `own` once they hold it before them.
func view(now: float, own: Transform3D) -> Transform3D:
	var gone := _glide(now / IN_HAND)
	var down := _from.origin + Vector3(0.0, -DROPS, 0.0)
	var below := own.origin + Vector3(0.0, -COMES_UP, 0.0)
	var at := _from.origin.bezier_interpolate(down, below, own.origin, gone)
	var turned := _hung.lerp(_looking(own), gone)
	# The first number each swings by is how long it takes, the other lets it come to rest.
	var swings := Vector3(sin(PI * clampf(now / 0.95, 0.0, 1.0)), sin(PI * clampf(now / 1.3, 0.0, 1.0)) * (1.0 - gone), sin(PI * clampf(now / 1.2, 0.0, 1.0)) * cos(2.2 * now))
	var jolt := exp(-SHAKES_FADE * now) * sin(38.0 * now)
	turned += Vector3(deg_to_rad(SWINGS.y * swings.x + SHAKES.y * jolt), deg_to_rad(SWINGS.x * swings.y + SHAKES.x * jolt), deg_to_rad(SWINGS.z * swings.z + SHAKES.z * jolt))
	return Transform3D(Basis.from_euler(turned), at)


## Where the player looks (pitch, yaw, roll in radians). Whoever spins round is followed all the way: a turn by more than half
## would otherwise go on by the other side, in one frame.
func _looking(own: Transform3D) -> Vector3:
	var look := own.basis.get_euler()
	_looks += wrapf(look.y - _looks, -PI, PI)
	look.y = _looks
	return look


## The palm on the glass, as `ElevatorRide.palm` has it: 0 once it is gone.
func palm(now: float) -> float:
	var gone := smoothstep(LETS_GO.x, LETS_GO.y, now)
	if gone <= 0.0:
		return _palm
	return RideScript.HIT * (1.0 - LETS_GO_BACK * gone) if gone < 1.0 else 0.0


## How far the hand has sunk out of the picture.
static func palm_sinks(now: float) -> Vector3:
	return LETS_GO_TO * pow(smoothstep(LETS_GO.x, LETS_GO.y, now), 1.6)


## How torn the picture is.
static func glitch(now: float) -> float:
	for tear: Array in TEARS:
		if now >= float(tear[0]) and now < float(tear[0]) + float(tear[1]):
			return tear[2]
	return 0.0


## How much of the security camera's picture is gone.
static func cleared(now: float) -> float:
	return smoothstep(CLEARS.x, CLEARS.y, now)


## How far the black beside its picture has opened.
static func opened(now: float) -> float:
	return smoothstep(OPENS.x, OPENS.y, now)


## How much the player's keys and mouse count.
static func hands(now: float) -> float:
	return smoothstep(HANDS.x, HANDS.y, now)


## The lens in a view `aspect` times as wide as high: its focal length in half heights of the view, how it bows, and the
## vertical field of view (degrees) of the flat picture that it needs.
static func lens(now: float, aspect: float) -> Vector3:
	var share := _glide((now - NARROWS.x) / (NARROWS.y - NARROWS.x))
	# In a view narrower than 4:3 the security camera's picture is not as high as the view.
	var focal := lerpf(FOCAL * minf(1.0, aspect / PICTURE_WIDE), Lens.LENS_F, share)
	var bow := lerpf(BOW, Lens.LENS_BOW, share)
	return Vector3(focal, bow, Lens.flat_fov(aspect, focal, bow))


## Starts and stops as a hand does.
static func _glide(share: float) -> float:
	var at := clampf(share, 0.0, 1.0)
	return at * at * at * (at * (at * 6.0 - 15.0) + 10.0)
