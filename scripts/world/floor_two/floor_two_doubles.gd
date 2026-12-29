class_name FloorTwoDoubles
extends Node3D
## The corridor in which a picture has got stuck: a chair, the linen cart and the door that is there stand in it over and over, a step further each time, as if
## whoever draws them had not kept up. Whoever comes near sees them catch up, in jerks, until there is one of each; behind their back they fall behind again.
## Only in some looks (`FloorTwoLooks.WRONG_IN`): in the others there is one of each from the start.
## It lies in the maze and has the plan's axes.

## A thing has jerked a step on, at this place of the plan.
signal jerked(at: Vector3)

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Piece = preload("res://scripts/world/floor_two/floor_two_piece.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")

const PLACE := "doubles"
## They are drawn from no farther than this, along the corridor (metres).
const SEEN := Rect2(-12.0, 20.0, 5.0, 16.0)
## So near they catch up, so far away they fall behind again.
const CATCHES_UP := 2.5
const FALLS_BEHIND := 4.2
## Seconds between two jerks: the shortest and the longest.
const JERKS := Vector2(0.045, 0.24)
## Once in a while one that stands still jumps a step for so long.
const JUMPS := Vector2(1.6, 5.0)
const JUMPS_FOR := 0.09
## The leaf hangs here: its hinge, and how far it has opened in the last one (degrees, into the corridor).
const HINGE := Vector3(Plan.DOOR_X + 0.02, Plan.DOOR_Y - 0.495, 0.0)
const OPENS := 84.0
## The one that is really there shows the corridor the side with its number, which is lit in every look (`tools/build_floor_two_leaves.gd`). That light is
## from before the guest room, where the white look (`Looks.SUB`) is four times as bright as here: in there hangs a leaf of its own, so much darker.
const LEAF := "room_door_left"
const DARKER := 0.27


## One thing and its doubles.
class Trail:
	var copies: Array[Piece] = []
	## What it stands on or hangs by, in its own frame.
	var feet := Vector3.ZERO
	var shown := 1
	var next := 0.0
	var jumps := 3.0
	var places: Array[Transform3D] = []


var _trails: Array[Trail] = []
var _clock := 0.0
## The leaf of the white look, or null if there is no model.
var _white: Piece


func build(pieces: Pieces) -> void:
	name = "Doubles"
	if pieces.modelled("room_door") and pieces.modelled(LEAF):
		_trail(pieces, "room_door", Vector3.ZERO, 13, func(step: int) -> Transform3D:
			# It stuck twice on its way.
			var share := pow(step / 12.0, 1.15)
			return Transform3D(Basis(Vector3.BACK, PI * 0.5 + deg_to_rad(OPENS * share + 2.4 * sin(step * 2.7))), HINGE),
			LEAF)
		_white = pieces.piece(LEAF, true)
		_white.transform = _trails[0].places[0]
		_white.set_light(DARKER)
		add_child(_white)
	if pieces.modelled("chair"):
		_trail(pieces, "chair", Vector3(25.50, 17.85, 0.0), 15, func(step: int) -> Transform3D:
			var up := maxf(0.0, step - 8.0)
			return Transform3D(Basis(Vector3.BACK, 2.14 + step * 0.045) * Basis(Vector3.RIGHT, up * 0.020), Vector3(-10.66 + step * 0.008, 31.7 - step * 0.128, up * up * 0.0085)))
	if pieces.modelled("cart_linen"):
		_trail(pieces, "cart_linen", Vector3(0.0, 0.50, 0.0), 11, func(step: int) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.02 * sin(step * 1.9)), Vector3(-9.69, 24.9 + step * 0.105 + 0.03 * sin(step * 3.1), 0.0)))


## `first`: what the one that is really there is made of, if it is not the same as its doubles.
func _trail(pieces: Pieces, piece_name: String, feet: Vector3, many: int, stands: Callable, first := "") -> Trail:
	var trail := Trail.new()
	trail.feet = feet
	for step in many:
		var copy := pieces.piece(first if step == 0 and first != "" else piece_name, true)
		var place: Transform3D = stands.call(step) * Transform3D(Basis.IDENTITY, -feet)
		copy.transform = place
		add_child(copy)
		trail.copies.append(copy)
		trail.places.append(place)
	trail.shown = many
	_trails.append(trail)
	return trail


## `seen`: the looks there are to be seen, 2 to each, added up.
func show_now(rules: Rules, seen: int) -> void:
	var delta := clampf(rules.time - _clock, 0.0, 0.1)
	_clock = rules.time
	visible = SEEN.has_point(Vector2(rules.x, rules.y)) and rules.door_open != "doors"
	if not visible:
		return
	var wrong: int = rules.wrong_in[PLACE]
	for trail in _trails:
		var first := trail.places[0] * trail.feet
		var far := Vector2(first.x - rules.x, first.y - rules.y).length()
		trail.next -= delta
		trail.jumps -= delta
		var wants := trail.shown
		if far < CATCHES_UP and (wrong >> rules.look) & 1 == 1:
			wants = 1
		elif far > FALLS_BEHIND:
			wants = trail.copies.size()
		if wants != trail.shown and trail.next <= 0.0:
			var most := maxi(1, absi(wants - trail.shown) / 3)
			trail.shown = clampi(trail.shown + signi(wants - trail.shown) * randi_range(1, most), 1, trail.copies.size())
			trail.next = randf_range(JERKS.x, JERKS.y) if randf() > 0.25 else JERKS.y * 2.0
			jerked.emit(first)
		if trail.jumps < -JUMPS_FOR:
			trail.jumps = randf_range(JUMPS.x, JUMPS.y)
		var skips := 1 if trail.jumps < 0.0 and trail.shown > 2 else 0
		var white := 1 << Looks.SUB if _white != null and trail == _trails[0] else 0
		if white != 0:
			_white.visible = white & seen != 0
			if _white.visible:
				_white.be_seen(0 if white == seen else white)
		for step in trail.copies.size():
			var hangs_in := Looks.EVERY & ~white if step == 0 else wrong if step < trail.shown else 0
			var there := hangs_in & seen
			trail.copies[step].visible = there != 0
			if there != 0:
				trail.copies[step].be_seen(0 if there == seen else hangs_in)
				trail.copies[step].transform = trail.places[mini(step + skips, trail.places.size() - 1)]

