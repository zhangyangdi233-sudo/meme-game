extends RefCounted
## The looks of the film floors: the hotel itself and the five films behind the X-ray. Here is what the camera does to each of them; how they are built
## and lit is in their models (`source_assets/film_floors`). A picture is graded where it was filmed (`FilmMix`), so that what is seen through a gate or in
## the frame already has the colours of its own film; what the camera itself does (bars, shake, grain) goes over from one film to the next as the player
## steps through. (No class_name: whoever wants it preloads it.)

const HOTEL := &"hotel"
## In the order the X-ray goes through them. What the player has walked through is left out.
const FILMS: Array[StringName] = [&"wes", &"ret", &"sub", &"ds", &"pt"]
## Each film is drawn on a layer of its own, the hotel on the usual one. (Bits of `VisualInstance3D.layers`; the elevator car has 23.)
const LAYERS := {&"hotel": 1, &"wes": 1 << 10, &"ret": 1 << 11, &"sub": 1 << 12, &"ds": 1 << 13, &"pt": 1 << 14}


## One film, as the camera takes it.
class Look extends RefCounted:
	## All of it is judged as the lens will show it, on its white. The light, by colour, and how much of it (stops: the films are lit as they were built, and
	## all of them have to come out about as bright as the hotel's walls, 0.02); how strong the colours are, how hard the picture, the light over the dark.
	var balance := Vector3.ONE
	var stops := 0.0
	var colour := 1.0
	var contrast := 1.0
	var haze := Vector3.ZERO
	## How wide the picture is for its height (0: as the screen), how much wider it sees than the lens alone.
	var shape := 0.0
	var wide := 1.0
	## The hands: how much they shake, and whether the camera finds the level and the middle of the room by itself.
	var shakes := 1.0
	var levels := 0.0
	var grain := 1.0
	## How much of the light is left in the corners.
	var vignette := 0.60
	var bow := 1.0
	var glow := 1.35
	## The lamps: how much they flicker; and whether they run ahead: their way through the map (x, y), waves a metre, how strongly.
	var flickers := 0.0
	var chases := Vector4.ZERO
	## The air: the light it sends to the eye that looks through a great deal of it, and how much of it there is in a metre; where it is brightest, and how
	## far that reaches (metres).
	var air := Vector4.ZERO
	var air_glow := Vector4(0.0, 0.0, 0.0, 1.0)
	## What the feet walk on.
	var ground := &"carpet"


static func of(film: StringName) -> Look:
	var look := Look.new()
	match film:
		&"wes":											# sugar pink and dead straight: nothing shakes, the camera finds the middle by itself
			look.balance = Vector3(0.91, 1.0, 1.04)
			look.stops = -1.1
			look.colour = 1.06
			look.contrast = 0.95
			look.shape = 4.0 / 3.0
			look.shakes = 0.10
			look.levels = 1.0
			look.grain = 0.55
			look.vignette = 0.88
			look.bow = 0.35
			look.glow = 0.8
		&"ret":											# the future as the seventies drew it: amber, soft, lamps running ahead
			look.stops = -1.6
			look.balance = Vector3(1.0, 1.0, 1.02)
			look.colour = 1.06
			look.contrast = 1.22
			look.shape = 1.85
			look.shakes = 0.55
			look.grain = 1.45
			look.vignette = 0.50
			look.glow = 2.1
			look.chases = Vector4(0.0, 1.0, 0.11, 0.30)
		&"sub":											# nobody, white tiles, light behind every opening
			look.stops = 0.5
			look.balance = Vector3(1.08, 1.03, 0.92)
			look.colour = 0.55
			look.contrast = 0.95
			look.wide = 1.07
			look.shakes = 0.75
			look.grain = 0.85
			look.vignette = 0.78
			look.glow = 1.8
			look.ground = &"tile"
		&"ds":											# very wide, cold, one great light far away
			look.stops = 0.35
			look.balance = Vector3(1.0, 0.99, 0.96)
			look.colour = 0.76
			look.contrast = 1.12
			look.shape = 2.39
			look.wide = 1.04
			look.shakes = 0.70
			look.grain = 0.9
			look.vignette = 0.60
			look.glow = 1.6
			look.air = Vector4(0.036, 0.042, 0.049, 0.045)
			look.air_glow = Vector4(0.0, 22.0, 4.0, 2.4)
			look.ground = &"concrete"
		&"pt":											# one tired lamp behind the corner
			look.balance = Vector3(1.0, 1.0, 0.72)
			look.colour = 0.90
			look.contrast = 1.15
			look.shakes = 1.15
			look.grain = 1.7
			look.vignette = 0.42
			look.glow = 1.2
			look.flickers = 1.0
			look.ground = &"wood"
	return look


## The film after `now` that the player has not walked through yet. With none chosen, the first.
static func next(now: StringName, been: Array[StringName]) -> StringName:
	var start := FILMS.find(now)
	for step in range(1, FILMS.size() + 1):
		var film := FILMS[posmod(start + step, FILMS.size())]
		if not been.has(film):
			return film
	return FILMS[posmod(start + 1, FILMS.size())]
