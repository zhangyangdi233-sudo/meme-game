extends RefCounted
## The way up from one storey of the maze to the next: through a film. At three places on the only way (`Plan.PASSAGES`) the
## corridor ends at a wall, and the X-ray does not put them right: held up to that wall it shows the same corridor in
## another film, going on behind it. Every time the hands open it is another one. Held as long as anywhere else, the wall
## gives way where the frame was; behind it the film climbs to a doorway, and that doorway is one of the maze's own, one
## storey higher.
##
## In the maze its own rules move the player and this only follows (`attend`); in a film this moves them (`advance`). All
## places are in the axes of the maze's plan. There is one maze, not three: once the wall has shut behind the player it comes
## to stand where the film ends (`moved_up`), and for the player nothing moves. So there is never more than one opening.
## Nothing here draws or sounds. (No class_name: whoever wants it preloads it.)

const Looks = preload("res://scripts/world/film_floors/film_looks.gd")
const Worlds = preload("res://scripts/world/film_floors/film_plan.gd")
const LooksOfMaze = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")

## The frame opens, on this film or in its colours.
signal showed(film: StringName)
## The player has stepped into a film; back out of it into the storey they came from; out of its upper end into the next.
signal entered(film: StringName)
signal turned_back
signal came_out(place: String)
## The wall has shut behind them, and the maze has come to the film's upper end: what this turns is where the film, the
## player and all they hold are in its plan from now on. The doorway has shut behind them.
signal moved_up(by: Transform3D)
signal shut_behind(at: Vector3)

const EXIT := &"exit"
## The passage above which there is only the way to the lift.
const LAST := "doors"
const GIRTH := 0.25
const GAINS := 11.0
## Seconds the frame takes to open and to close, and for how long the picture in it is torn then.
const OPENS := 0.26
const CLOSES := 0.16
const GLITCH := 0.17
## Hands that were lost while they stood wide apart are the same hands when they are found again so soon. Hands that came as
## near as this before they were lost, in parts of the screen, or to so much of the widest they stood, had been brought
## together.
const SAME_HANDS := 1.2
const TOGETHER := Vector2(0.17, 0.15)
const CLOSES_TO := 0.5
## The opening behind the player goes once they are this far from it and do not see it; from so far off they may see it go.
const LEFT_BEHIND := 2.2
const LEFT_FAR := 9.0
## Seconds an opening takes to come in the wall and to go; and the maze's light behind the doorway at a film's end.
const COMES := 0.45
const COMES_UP := 1.3

var maze: Rules
var films: Worlds
## The films there are, in their order.
var there: Array[StringName] = []
## The film in the frame, or the last that was; and those the player has walked through.
var film := &""
var been: Array[StringName] = []
## How far the frame is open (0 to 1), and how much the picture in it is torn (1 to 0).
var open := 0.0
var torn := 0.0
var holding := false
var frame := Rules.KEY_FRAME

## The passage that has an opening now, the film behind it, and how far it has opened (0 to 1).
var place := ""
var behind := &""
var gap := 0.0
## The opening is the doorway at the film's upper end, and no longer the wall.
var up := false
## The player is in the film.
var inside := false
var feet := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var velocity := Vector2.ZERO
## How many storeys the player has climbed.
var storey := 0

var _goes := false
var _lowered := INF
var _was_together := true
var _spent := false
var _widest := Vector2.ZERO


func _init(rules: Rules, worlds: Worlds, are_there: Array[StringName]) -> void:
	maze = rules
	films = worlds
	there = are_there
	maze.passages.assign(Plan.PASSAGES.keys())
	maze.wall_opened.connect(_on_wall_opened)


## The floor begins anew at one of its places: so many storeys up, with nothing open.
func begin(from: String) -> void:
	_close()
	inside = false
	been.clear()
	film = &""
	storey = 0
	var later := Rules.STARTS.keys()
	for id: String in Plan.PASSAGES:
		if not from.is_empty() and later.find(from) > later.find(id):
			storey += 1
			been.append(_after(film))
			film = been.back()
	film = &""
	attend(0.0)


## The X-ray shows a film: only before the wall it lies behind. Elsewhere it holds up another look of the maze itself.
func shows_film() -> bool:
	return film != &"" and not inside and not maze.before_wall().is_empty()


## The opening, seen the way one goes up through it, and its width and height.
func opening() -> Transform3D:
	return Plan.passage(place, up)


## Its shape, corner by corner: as large as the frame was on the wall, or a doorway (`Plan.gap`).
func shape() -> PackedVector2Array:
	return Plan.gap(Plan.DOOR_GAP) if up else maze.opening


## A place in it: across from its left edge and up from its lower one, 0 to 1.
func spot(across: float, high: float) -> Vector3:
	var corners := shape()
	var at := corners[3].lerp(corners[2], across).lerp(corners[0].lerp(corners[1], across), high)
	return opening() * Vector3(at.x, 0.0, at.y)


## Whether somebody who is so far to the right of its middle may go through it: `more` is how far beside it still counts.
func _lets_through(across: float, more: float) -> bool:
	var reach := Vector2(-0.5, 0.5) * Plan.DOOR_GAP.x if up else maze.opening_reach()
	return across > reach.x - more and across < reach.y + more


func eye() -> Vector3:
	return feet + Vector3(0.0, 0.0, Plan.EYE) + maze.stooping


func ahead() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), cos(yaw) * cos(pitch), sin(pitch))


## Whether an eye there is in the film, which may be a hand's breadth ahead of the feet or behind them.
func is_in_film(from: Vector3) -> bool:
	const HANDS := 0.5
	if place.is_empty() or gap <= 0.0:
		return inside
	var to := opening().affine_inverse()
	var off := to * from
	if absf(off.y) > HANDS or absf((to * feet).y) > HANDS or not _lets_through(off.x, 0.1):
		return inside
	return (off.y >= 0.0) != up


## The X-ray is held up, by its key (an empty frame) or in the hands.
func hold_xray(held: bool, where: Rect2) -> void:
	if held:
		frame = where if where.has_area() else Rules.KEY_FRAME
	else:
		_spent = false
	var now := held and not _spent and not maze.done
	if now and not holding:
		_raise()
	elif holding and not now:
		_lowered = 0.0
	holding = now
	if held:
		_widest = _widest.max(frame.size)
		# A key that is let go is a pair of hands brought together.
		_was_together = not where.has_area() or frame.size.x < maxf(TOGETHER.x, _widest.x * CLOSES_TO) \
				or frame.size.y < maxf(TOGETHER.y, _widest.y * CLOSES_TO)


## Up it goes, and shows another film every time, unless the same hands were only lost for a moment.
func _raise() -> void:
	var same := film != &"" and not _was_together and _lowered < SAME_HANDS and film != behind
	if not same:
		film = _next_film()
	var wall := maze.before_wall() if not inside else ""
	if not wall.is_empty():
		if not place.is_empty():
			_close()
		films.world(film).place = Plan.passage(wall)
	torn = 1.0
	_widest = Vector2.ZERO
	showed.emit(film)


## The film after the last one that the player has not walked through yet, nor stands in.
func _next_film() -> StringName:
	return _after(film)


func _after(last: StringName) -> StringName:
	var start := there.find(last)
	for passes: int in [2, 1]:
		for step in range(1, there.size() + 1):
			var next := there[posmod(start + step, there.size())]
			# Once all of them have been walked through any will do, but for the one round the player.
			if not (inside and next == behind) and (passes == 1 or not been.has(next)):
				return next
	return there[0]


## The hands have done what they were held up for.
func _spend() -> void:
	if holding:
		_spent = true
		holding = false
		_lowered = 0.0


func _on_wall_opened(wall: String) -> void:
	if film == &"" or been.has(film):											# words did it, and no film has been looked for yet
		film = _next_film()
	if up:
		_close()
	films.world(film).place = Plan.passage(wall)
	place = wall
	behind = film
	up = false
	# What the X-ray held up stays as it was seen there; for words it has to come first.
	gap = 1.0 if holding and open > 0.9 else 0.0
	_goes = false
	torn = 1.0
	_spend()


func _close() -> void:
	if place.is_empty():
		return
	if up:
		maze.door_open = ""
	else:
		maze.shut_wall()
	place = ""
	behind = &""
	up = false
	gap = 0.0
	_goes = false


## One frame in the maze: its own rules have moved the player.
func attend(delta: float) -> void:
	var before := feet
	feet = Vector3(maze.x, maze.y, 0.0)
	yaw = maze.yaw
	pitch = maze.pitch
	velocity = Vector2(maze.velocity_x, maze.velocity_y)
	if holding and not maze.holding:
		_spend()
	maze.stoop(delta, feet)
	_advance_picture(delta)
	if place.is_empty() or delta <= 0.0:
		return
	if _crosses(before, feet) and (_side(feet) >= 0.0) != up:
		_go_in()
	elif up and not inside:
		_let_go(delta)


## One frame in a film: `wish` is where the player wants to go, x to the right, y ahead, each -1 to 1.
func advance(delta: float, wish: Vector2, runs: bool) -> void:
	_advance_picture(delta)
	if delta <= 0.0:
		return
	var before := feet
	_walk(delta, wish, runs)
	maze.stoop(delta, feet)
	if not place.is_empty() and _crosses(before, feet) and (_side(feet) >= 0.0) == up:
		_go_out()
		return
	if not up:
		_let_go(delta)


func _advance_picture(delta: float) -> void:
	open = move_toward(open, 1.0 if holding else 0.0, delta / (OPENS if holding else CLOSES))
	torn = maxf(0.0, torn - delta / GLITCH)
	if not holding:
		_lowered += delta
	if not place.is_empty() and not _goes:
		gap = minf(1.0, gap + delta / (COMES_UP if up else COMES))


func _walk(delta: float, wish: Vector2, runs: bool) -> void:
	var speed := Rules.WALK_SPEED * (Rules.RUN if runs and not holding else 1.0) * (Rules.HOLD_SPEED if holding else 1.0)
	var way := wish.limit_length(1.0).rotated(yaw) * speed
	velocity = velocity.lerp(way, 1.0 - exp(-GAINS * delta))
	if velocity.length() < 0.01 and way == Vector2.ZERO:
		velocity = Vector2.ZERO
		return
	var before := feet
	var to := feet + Vector3(velocity.x, velocity.y, 0.0) * delta
	feet = films.walk(feet, to, GIRTH, [behind if not place.is_empty() else film], _shut())
	var went := Vector2(feet.x - before.x, feet.y - before.y) / delta
	if went.length() < velocity.length():
		velocity = velocity.lerp(went, 0.5)


## What the film's own walls do not say: the edges of the opening in the wall, and the doorway while there is nothing behind.
func _shut() -> Array[PackedVector3Array]:
	const WIDE := 1.2
	var found: Array[PackedVector3Array] = []
	if up:
		return found
	var way_out := films.world(behind).gate(EXIT)
	found.append(PackedVector3Array([way_out * Vector3(-WIDE, 0.0, 0.0), way_out * Vector3(WIDE, 0.0, 0.0)]))
	var wall := opening()
	var reach := maze.opening_reach()
	found.append(PackedVector3Array([wall * Vector3(reach.x, 0.0, 0.0), wall * Vector3(-WIDE, 0.0, 0.0)]))
	found.append(PackedVector3Array([wall * Vector3(reach.y, 0.0, 0.0), wall * Vector3(WIDE, 0.0, 0.0)]))
	return found


func _side(at: Vector3) -> float:
	return (opening().affine_inverse() * at).y


func _crosses(from: Vector3, to: Vector3) -> bool:
	return (_side(from) >= 0.0) != (_side(to) >= 0.0) and _lets_through((opening().affine_inverse() * to).x, 0.1)


func _go_in() -> void:
	inside = true
	maze.leave_alone()
	if not been.has(behind):
		been.append(behind)
	_spend()
	entered.emit(behind)


func _go_out() -> void:
	inside = false
	maze.x = feet.x
	maze.y = feet.y
	maze.yaw = yaw
	maze.pitch = pitch
	maze.velocity_x = velocity.x
	maze.velocity_y = velocity.y
	feet.z = 0.0
	_spend()
	if not up:
		turned_back.emit()
	elif maze.is_wrong(place):
		storey += 1
		maze.pass_on(place)
		came_out.emit(place)


## What lies behind the player and is not seen goes: the wall shuts, and the maze is one storey higher; or its doorway does.
func _let_go(delta: float) -> void:
	var off := Vector2(opening().origin.x - feet.x, opening().origin.y - feet.y).length()
	if not _goes and off > LEFT_BEHIND and not sees_opening(eye(), ahead(), 0.2):
		gap = 0.0
		_goes = true
	elif off > LEFT_FAR:
		_goes = true
	if not _goes:
		return
	gap = maxf(0.0, gap - delta / COMES)
	if gap > 0.0:
		return
	shut_behind.emit(opening() * Vector3(0.0, 0.0, 1.0))
	if inside:
		_move_up()
	else:
		_close()


func _move_up() -> void:
	var by := Plan.passage(place, true) * films.world(behind).gate(EXIT).affine_inverse()
	var turn := atan2(by.basis.x.y, by.basis.x.x)
	films.world(behind).place = by * films.world(behind).place
	feet = by * feet
	yaw += turn
	velocity = velocity.rotated(turn)
	up = true
	gap = 0.0
	_goes = false
	# From here on the maze is in the look of the film one comes out of, and above the last one it is the hotel.
	maze.stand_above(place, LooksOfMaze.NAMES.find(behind) if place != LAST else LooksOfMaze.NOW)
	moved_up.emit(by)


## Whether the opening is in the picture of an eye that looks along `way`: `least` is the cosine to the edge of what it sees.
func sees_opening(from: Vector3, way: Vector3, least: float) -> bool:
	const NEAR := 1.2
	if place.is_empty():
		return false
	for across: float in [0.5, 0.05, 0.95]:
		for high: float in [0.5, 0.95]:
			var at := spot(across, high)
			var to := at - from
			if to.length() < NEAR:
				return true
			if to.normalized().dot(way) > least and (films.sees(from, at, behind) if inside else maze.has_sight_of(Vector2(at.x, at.y) + _clear_of_wall())):
				return true
	return false


## The maze's plan is made of squares: a look at an opening in a wall ends a little before it.
func _clear_of_wall() -> Vector2:
	var out := opening().basis.y * (0.3 if up else -0.3)
	return Vector2(out.x, out.y)
