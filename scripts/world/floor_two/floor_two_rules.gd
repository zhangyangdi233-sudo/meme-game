class_name FloorTwoRules
extends RefCounted
## What happens on floor two, without anything drawn: where the player can walk, what is wrong where, what the X-ray holds up
## and hangs, and which hint is due. Whoever shows the floor calls `advance` once a frame, sets `yaw`, `pitch` and
## `holding`, and draws what `places`, `look` and `portals` say.
##
## The floor has one rule: it has six looks (`FloorTwoLooks`), all in the same place, and what is wrong in some of them is as it
## should be in the others. The X-ray holds up a portal into another look; let stand, it hangs there for good, and whoever goes
## through it is in that look until they go through another one or back. Only the last corridor and the lift are the hotel's own:
## there the X-ray puts right what is wrong, and the floor stays as it is from then on (`settled`).
##
## Metres on FloorTwoPlan's plan, angles in radians; yaw 0 looks along +y and grows to the left.
## Ported from the settled web version (`research_notes/第二層迷宮設計/src/walk3.js`), its numbers unchanged.

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Map = preload("res://scripts/world/floor_two/floor_two_map.gd")
const Lesson = preload("res://scripts/world/floor_two/floor_two_lesson.gd")
const Frame = preload("res://scripts/world/floor_two/floor_two_frame.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Portal = preload("res://scripts/world/floor_two/floor_two_portal.gd")

## A sound is due: what, and how strongly or how far off.
signal sounded(what: StringName, how: float)
## The phone shook.
signal buzzed()
## The player stands in the exit.
signal reached_exit()
## A place has turned wrong before the player's eyes (one of `STARTS`' places; the ones wrong from the start never say so).
signal turned_wrong(place: String)
## A place has been put right by the X-ray: a portal hangs before it into a look in which nothing is the matter there. Or words
## have done it.
signal put_right(place: String)
## The X-ray's portal hangs in the way from now on. The player has gone from one look into another.
signal portal_hung(portal: Portal)
signal look_changed(from: int, to: int)
## From now on the floor stays as it is: whoever goes to the lift is in the hotel, whatever they came through.
signal came_to_rest()
## The player has walked into where a corridor has no floor. Until `land` they fall, and nothing else goes on.
signal fell()
## The wall of a passage has given way to the X-ray (`passages`).
signal wall_opened(place: String)
## The player has taken one of the monkeys or slips along (their names in `FloorTwoPlan.STATUES` and `SLIPS`).
signal took(id: StringName)
signal phone_taken()
## The player has done something for the first time (one of LEARNT). A save keeps `learnt.keys()` and gives it to `recall`.
signal learned(what: String)

## The game's own speeds, view and X-ray frame (`reality_scene_adapter.gd`, `babel_meme_game.gd`).
const WALK_SPEED := 3.3
const RUN := 1.85
const KEY_FRAME := Rect2(0.30, 0.22, 0.40, 0.52)
const HOLD_SECONDS := 3.0
## Whoever has been taught needs only this long to hang a portal.
const HOLD_AGAIN := 1.5
## What the X-ray turns (`TURNS_ROUND`) comes round while it is held up to it, and has come round after this long. Let go
## before that, it goes back, so much of the way a second.
const TURN_HOLD := 2.4
const GOES_BACK := 0.6
## Walking is this much slower with X held, and the hold only counts below these speeds (m/s, rad/s): a shaking hand
## stops it, only looking away takes it back, and that at BACK a second.
const HOLD_SPEED := 0.45
const STILL_FEET := 0.36
const STILL_LOOK := 0.72
const BACK := 0.8
## How far a sign can be read, and how far with X held.
const SIGN_FAR := 6.5
const SIGN_FAR_HELD := 9.0

## The stretched room is built at most this much longer, and feels this long; the giant's room is this much bigger.
const LONGEST := 6.0
const FEELS := 30.0
## The giant's doors, and the room with them, get higher and higher once the player has walked in: so much a second, faster for
## whoever walks at them, at most so many times as high. Beyond the second number nobody reaches the handle.
const GROWS := Vector2(0.30, 0.95)
const TALLEST := 6.0
const REACHED := 1.32
## The corridor with a piece missing: from here to there (y) there is nothing, not even a floor, and so far in nobody stands any
## more. Whoever falls comes to lie where they went in.
const GAP := Vector2(20.6, 25.3)
const GAP_EDGE := 0.12
const FELL_FROM := "upside"
## The exit's lift: seconds it takes to turn round by itself, and degrees the shut lifts of the other storeys stand turned away.
const EXIT_TURN := 2.4
const EXIT_AWAY := 118.0
## Until then it keeps its back to the player: it stirs once it is so many degrees off, gathers so much speed a second and
## turns at most so fast, which is enough for whoever walks. Someone who runs leaves it behind: from the first of
## EXIT_HURRIES on, in degrees, it turns faster, and by the second EXIT_HURRY times as fast. Nobody gets round to its door.
const EXIT_STIRS := 12.0
const EXIT_GATHERS := 120.0
const EXIT_TURNS := 70.0
const EXIT_HURRIES := Vector2(48.0, 80.0)
const EXIT_HURRY := 3.0
## The words that send whoever stands on the wrong side of the well round it come after so many seconds, or once X is held.
const BEHIND_SAID := Vector2(4.0, 11.0)
## That what the hands hold up was too small is said for so long after it was.
const SMALL_SAID := 2.8
## The narrowing corridor lifts the eye as it shrinks.
const NARROW_RISE := 0.1823
const NARROW_FROM := 8.45

## Where one can walk in a hotel room, clear of its furniture, as the stretched room lies: x0, y0, x1, y1.
const ROOM_WAYS := [
	[14.74, 8.6, 16.24, 16.9], [13.6, 8.6, 16.24, 11.46], [14.74, 8.6, 17.0, 10.1], [14.74, 11.7, 16.88, 16.9],
]
## The luggage cart in the hall; once the stretched room has been left behind it stands one storey up.
const CART := Vector2(-2.75, 2.35)
const CART_REACH := 0.80
const COLUMN_REACH := 0.52
const CHAIR_REACH := 0.55
## From so far off whoever walks along a wall is led round a thing that stands out from it, with so much room to spare.
const ROUND_FROM := 1.2
const ROUND_BY := 0.12
## A corner that is in the way by no more than this is slid round.
const SHOULDER := 0.12
## So far inside a way somebody is put who stood outside of all of them.
const INTO_THE_WAY := 0.004
## No farther than this is anybody brought out of a wall: what is farther away lies behind it.
const LET_OUT := 0.6
## Unless they have been in there for so many seconds, and would never get away.
const WALLED_IN := 1.0
## Where the phone rings: on the cabinet in the lobby, and further on for whoever walked past it. x, y, height.
const CALLS := [Vector3(8.35, 3.37, 0.95), Vector3(17.85, 7.35, 0.0), Vector3(15.02, 18.35, 0.0)]
const CALL_REACH := 1.7
## The lobby is small: its walls keep off by this only, so that whoever is handed over to these rules in it, from a body of
## its own, stands free. The cabinet's corners keep off as much again.
const LOBBY_BODY := 0.20
## The lobby's door gives way to whoever faces it and walks at it from this close, opens and falls shut in so many seconds,
## and a body fits through from this share on.
const PUSH_FROM := 0.80
const PUSHED_OPEN_IN := 0.95
const FALLS_SHUT_IN := 1.7
const FITS := 0.55
## Then it stays open until the player is past this x in the first corridor, or so far from where that begins, and does not
## look back. While it falls, whoever comes this near to its hinge again catches it.
const LEFT_BEHIND_X := 13.0
const LEFT_BEHIND := 5.0
const CATCHES := 1.28

## The road that vanishes: when each third of it goes dark, from this end on, when all is black, and when it is gone. By
## ROAD_FARTHEST it is black even for a runner; one who walks never gets that far.
const ROAD_DARK := [1.45, 0.9, 0.35]
const ROAD_BLACK := 1.62
const ROAD_GONE := 2.0
const ROAD_FARTHEST := 9.2
## Where a portal hangs: so far before a wall, no nearer to the eye than the first and no farther than the second number. Looking this
## straight along a corridor (a cosine) it stands square in it, and in its middle if that is no farther aside than SNAPS.
const BEFORE_WALL := 0.12
const HANGS := Vector2(0.22, 2.1)
## The way ahead is measured in steps of this.
const PACE := 0.1
## Seen from the lobby it hangs so far past the lobby's end (metres).
const BEYOND_LOBBY := 0.8
## So far before a portal and past it the body gets, whatever stands behind it in this look (metres). Past it by more than the longest
## step: on the other side it is in the other look.
const COMES_THROUGH := Vector2(0.5, 0.2)
## Whoever stands nearer than this to one that hangs there opens the next within it, so far behind it at least. From farther off, or
## without that much room behind it, the next takes its place.
const NESTS_FROM := 1.28
const APART := 0.82
## Another side to a portal is where a body can stand so far past it, and from there get on to a side or ahead by so much. If there is
## none it hangs before a wall: whoever walks at that is over as soon as it is this near, and fills their picture.
const STANDS_BEHIND := [0.1, 0.22, 0.34]
const GETS_ON := Vector2(1.0, 0.6)
const GOES_OVER := 0.28
const SQUARE_FROM := 0.92
const SNAPS := 0.5
## What the hands frame is a portal as large as that, if one can go through: at least so wide and so high, with an eye's height in it
## that a body gets to by ducking or stretching. If not it is as large as the key's.
const FITS_PORTAL := Vector2(0.62, 0.95)
const EYE_GETS := Vector2(0.80, 1.80)
## Of the portals the oldest goes when there are more than these.
const MOST_PORTALS := 10
## Walking at a portal from beside it, by no more than this and from no farther before it than this, one is led in.
const LED_IN_FROM := Vector2(0.55, 3.0)
## Whoever goes through an opening of a passage keeps off its edges by so much.
const THROUGH := 0.25
## An opening in a wall is as large as the frame was on it, and the player's eye ducks or reaches to get through (`stooping`). An eye
## needs so much of it to each side and up and down, and feet get by with so much to each side of its middle.
const LETS_EYE := 0.17
const GETS_THROUGH := 0.42
## So near to such a wall the eye is where it goes through; how far off it begins to go there, and how much further for every metre it has to go.
const STOOPS_BY := 0.7
const STOOPS_FROM := 1.5
const STOOPS_SOONER := 1.2
const STOOPS := 13.0
## The X-ray is taught at the first wrong place the player comes this near to, or looks at for so many seconds from
## further off, and goes on being taught while they stay within the second distance.
const LESSON_FROM := 6.0
const LESSON_WAITS := 6.0
const LESSON_KEEPS := 10.0
## Whoever is closer than this to a corridor's mouth stands before it, wherever its middle lies.
const AT_THE_MOUTH := 0.6
## What can be learnt here. "lesson": the X-ray has been taught, or skipped; "another": the hands were opened a second time
## before a wall that gives way, for another film.
const LEARNT := ["walk", "phone", "x", "hold", "go", "sign", "map", "lesson", "another"]
## What stands in the way of whoever has come up by a passage, whichever film it was.
const COMES_FIRST := {"road": ["upside"], "sunk": ["giant"]}
## What the X-ray puts right for good, in whatever look it is held up.
const TURNS_ROUND := ["turning", "exit"]
## The ground of the places that are not rooms; whoever stands on it is in the place.
const OWN_GROUND := {
	"crooked": Plan.Ground.CROOKED, "narrow": Plan.Ground.NARROWING, "road": Plan.Ground.VANISHING,
	"upside": Plan.Ground.UPSIDE, "doors": Plan.Ground.DOORS, "turning": Plan.Ground.TURNING,
	"first_wall": Plan.Ground.FIRST_WALL, "second_wall": Plan.Ground.SECOND_WALL, "third_wall": Plan.Ground.THIRD_WALL,
}
## The tower seen across its corners is that much wider than its front. Nothing of it reaches this far from its middle.
const TOWER_WIDER := 1.2
const TOWER_ROUND := 1.6
## Where the body's middle can be in the lobby's doorway, and where its open leaf keeps it off. The doorway and the leaf are
## in sight if one of these is, less than so far (a cosine) from where the player looks: more than any lens shows.
const LOBBY_WAY := Rect2(8.81, 2.42, 1.03, 0.34)
const LOBBY_LEAF_KEEPS := Rect2(9.10, 1.60, 1.35, 0.82)
const LOBBY_DOOR_SHOWS := [Vector2(9.55, 2.20), Vector2(9.55, 2.90), Vector2(10.20, 1.95)]
const LOOKS_BACK := 0.5
## Whoever stands before an open wall for so long is told to go in.
const OPEN_SAID := 4.0
## A portal farther off than this shows nothing that counts.
const SEEN_FROM := Looks.FAR
## How long the words after the lesson stay, and until when the goal is said once more.
const TAUGHT_SAID := 4.2
## What a new beginning leaves as it is: how the floor is drawn, not how it stands.
const KEPT := ["plan", "frame", "aspect", "fov", "calm", "by_hand", "sway", "passages"]
## Where a run can begin, in order: x, y, yaw, and how many corners of the way lie behind.
const STARTS := {
	"crooked": [10.2, 2.55, -PI / 2.0, 0],
	"narrow": [10.2, 7.6, 0.0, 3],
	"stretched": [15.3, 7.55, 0.0, 3],
	"road": [15.3, 17.75, 0.25, 4],
	"upside": [5.1, 17.9, 0.0, 5],
	"maze": [5.1, 28.2, 0.0, 6],
	"first_wall": [5.1, 30.9, 0.0, 6],
	"sunk": [5.1, 33.2, 0.0, 7],
	"giant": [-20.4, 38.35, PI, 15],
	"second_wall": [-21.6, 28.05, -PI / 2.0, 16],
	"doors": [-10.2, 33.1, PI, 19],
	"turning": [0.0, 23.0, PI, 23],
	"exit": [-2.6, 9.3, PI + 0.75, 24],
}


var plan: Plan
var map: Map
## How the floor stands round the frames.
var places := Places.new()
## The look of the floor the player is in (`FloorTwoLooks`), the portals that hang in it, the oldest first, and the one the X-ray
## holds up at this moment, or null.
var look := Looks.NOW
## What the player has taken along (`took`). It stays taken, wherever they begin again.
var taken: Array[StringName] = []
var portals: Array[Portal] = []
var held_up: Portal
## The floor stays as it is, whatever the X-ray shows.
var settled := false
## In which looks each place is wrong (`FloorTwoLooks.WRONG_IN`), as this run has it.
var wrong_in := Looks.WRONG_IN.duplicate()
## Seconds since the player began to fall, below zero they stand.
var falling := -1.0
## A hotel room that has grown is its own size in the looks in which it is right: this is how it still stands in the others.
var shell: Places.RoomState

## The places (`Plan.PASSAGES`) that the X-ray does not put right: it opens the wall at their end, and behind it lies the
## way up to the next storey. Whoever knows that way says so here (`FloorTwoFilms`); without one they are places like all
## others. The one whose wall is open now, and the one whose door the player can come out of or go back into.
var passages: Array[String] = []
var opened := ""
## The shape of the opening in it, corner by corner (`Plan.gap`); and whether the hands had framed one that nobody gets through.
var opening := PackedVector2Array()
var gap_was_too_small := false
var _small_for := 0.0
var door_open := ""

var x := 7.9
var y := Plan.RIGHT_WAY_Y
var yaw := -PI / 2.0
var pitch := 0.0
## X is held. The hold lets go of it by itself once the place is right.
var holding := false
## The X-ray's frame on the screen (0 to 1, from the top left), and the screen's width over its height.
var frame := KEY_FRAME
var aspect := 16.0 / 9.0
## The view's height in degrees; whoever draws with another one says so here.
var fov := 58.0
## Less motion: no blinks, no rests.
var calm := false
## The frame is made by the player's hands before a camera, not by the key: whoever hands it over says so here.
var by_hand := false
## What a body camera adds to the eye (`FloorTwo` says it). Nothing here goes by it but `on_screen`.
var sway := Transform3D.IDENTITY

## How far the hold has got, 0 to 1, on which place, and the place the frame looks at now ("" none, "sign3" a sign).
var held := 0.0
var goal := ""
var aimed := ""
## How far each of `TURNS_ROUND` has come round under the X-ray, 0 to 1, until it is put right.
var pulled: Dictionary[String, float] = {"turning": 0.0, "exit": 0.0}

var time := 0.0
var walked := 0.0
var idle := 0.0
var velocity_x := 0.0
var velocity_y := 0.0
## Added to the eye's height.
var raised := 0.0
## How far their eye is from there on the way through an opening that is not as high as they are.
var stooping := Vector3.ZERO
## The floor's light: a blink puts it out for a moment.
var lit := 1.0
## Which hotel room the player is in, or none.
var room := ""
## The player is in the lobby they come in by, whose floor lies partly where the hall's is; and how far its door into the
## maze stands open, 0 to 1. Once it has fallen shut behind them it stays shut.
var in_lobby := true
var lobby_door := 0.0
## The doors of the lift in the hall's near wall, 1 open. Nothing here opens them.
var gate := 0.0
## Where the exit's doorway looks until it is put right, in degrees from 0 to 360: 180 is to the parapet's gate.
var exit_back := 62.0
## The luggage cart stands one storey up.
var cart_upstairs := false
## The player has come into the hall. Seconds since the exit was put right, and with it the hall's other storeys (`rise`).
var across := false
var rise := -1.0
var has_phone := false
var call_place := 0
var ring := 0.0
## What the phone says for a moment: "" or a key of FloorTwoWords.PHONE.
var phone_says := ""
var signs_right := {}
var fixed_count := 0
## The picture is a little bright for a moment: the grown room is gone.
var glow := 0.0
## The exit's light flashes with its chime.
var flash := 0.0
var done := false
var end_time := 0.0
## What the player has done at least once (LEARNT). The hints and the lesson go by this, never by where the player is, so
## whoever begins anywhere is still taught.
var learnt := {}
## How the X-ray is being taught; over once "lesson" is learnt.
var lesson := Lesson.new()
## So long ago the player has done all of it here, in seconds; below zero they have not, or skipped it. For TAUGHT_SAID it
## is told, and nothing else; then the goal is said once more.
var taught_for := -1.0

var _fixed_ways := PackedFloat64Array()
var _walled_in := 0.0
## The corridors a wall can stand in: how far one gets in them changes.
var _walled_lanes: Array[Plan.Corridor] = []
var _columns: Array[Vector3] = []
## What stands out from a wall, with the player's own room round it, and the way out from that wall.
var _blocks: Dictionary[Rect2, Vector2] = {}
var _last_yaw := 0.0
var _last_pitch := 0.0
var _blink := 0.0
var _behind_blink := Callable()
var _settle := 0.0
var _says_time := 0.0
var _bell := 0.0
var _left_behind := false
## How fast the exit is turning, degrees a second, and whether it is.
var _exit_speed := 0.0
var _exit_turns := false
var _across_time := 0.0
var _behind_time := 0.0
var _grille_time := 0.0
var _look_tick := 0.0
var _slip := 0.0
var _off := 0.0
var _asked := 0.0
var _aimed_for := 0.0
var _visits := {}
var _junction := Vector2i(999, 999)
var _sign := -1
var _sign_time := 0.0
var _read_time := 0.0
## The last place the X-ray put right, the portal that hangs before it, and whether the player has gone through one since.
var _righted := ""
var _portal: Portal
var _through := false
## Where the body can be at this moment; and the look the X-ray showed last.
var _shown := Looks.NOW
## X was held the last time, and how often it has been raised before a wall that gives way.
var _was_holding := false
var _raised := 0
## The wrong places the player has had before their eyes: words can only speak of those.
var _come_upon := {}


func _init(shared_plan: Plan = null) -> void:
	plan = shared_plan if shared_plan != null else Plan.new()
	map = Map.new(plan)
	_lay_ways()


func take(id: StringName) -> void:
	if not taken.has(id):
		taken.append(id)
		took.emit(id)


## Whoever has all three of them finds something in the church.
func has_all_monkeys() -> bool:
	return Plan.STATUES.all(func(row: Array) -> bool: return taken.has(StringName(row[0])))


## The floor anew, in this same object, so that whoever listens or asks need not look for another. Puts the player at one
## of STARTS, everything before it already put right, the phone in hand and the way so far on its map, but nothing
## learnt; or, without a name, into the lobby with everything still to come.
func begin(from: String = "") -> void:
	var carried := taken
	_forget()
	if STARTS.has(from):
		# Whoever skips to a place keeps what they have taken along.
		taken = carried
		_skip_to(from)
	_last_yaw = yaw
	exit_back = _back_to_player()


func _skip_to(from: String) -> void:
	var start: Array = STARTS[from]
	in_lobby = false
	for id: String in STARTS:
		if id == from:
			break
		_pass(id)
	for state: Places.RoomState in places.rooms.values():
		state.near_door = 1.0
	for corner in range(int(start[3]) + 1):
		var from_here := Plan.at(Plan.WAY[corner - 1]) if corner > 0 else Plan.LOBBY.get_center()
		var to_here := Plan.at(Plan.WAY[corner])
		if passages.has("sunk"):
			if corner in Plan.LEFT_OUT:
				continue
			if Plan.LEFT_OUT.has(corner - 1):
				var came_out := Plan.passage("sunk", true) * Vector3(0.0, 0.3, 0.0)
				from_here = Vector2(came_out.x, came_out.y)
		var steps := maxi(1, ceili(from_here.distance_to(to_here) / 2.4))
		for step in range(1, steps + 1):
			var on_way := from_here.lerp(to_here, float(step) / steps)
			_look(on_way.x, on_way.y)
	for state: Places.RoomState in places.rooms.values():
		state.near_door = 0.0
	x = start[0]
	y = start[1]
	yaw = start[2]
	has_phone = true
	across = _in_hall()


## Everything as it was made, but for what the one who draws has set.
func _forget() -> void:
	var made: RefCounted = (get_script() as GDScript).new(plan)
	for own: Dictionary in get_property_list():
		if int(own["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not own["name"] in KEPT:
			set(own["name"], made.get(own["name"]))


func _pass(id: String) -> void:
	match id:
		"crooked", "turning":
			places.twist_times[id] = 99.0
		"stretched":
			places.room(id).stage = Places.Stage.RIGHT
			cart_upstairs = true
		"giant":
			places.room(id).stage = Places.Stage.RIGHT
		"road":
			places.road = Places.Road.PASSED if passages.has(id) else Places.Road.BACK
			places.sunk = Places.Side.WRONG if passages.has("sunk") else Places.Side.UNTOUCHED
		"sunk":
			places.sunk = Places.Side.PASSED if passages.has(id) else Places.Side.UNTOUCHED
		"upside":
			places.upside = Places.Side.RIGHT
		"first_wall":
			places.walls[id] = Places.Side.RIGHT
		"second_wall":
			places.walls[id] = Places.Side.RIGHT
			places.walls["third_wall"] = Places.Side.RIGHT
		"doors":
			places.doors = Places.Side.PASSED if passages.has(id) else Places.Side.RIGHT


## Whoever has been taken to one of the places by a word is there in the look they were in, and finds it wrong in that.
func stay_in(own_look: int, place: String) -> void:
	if settled:
		return
	_go_over(own_look)
	_let_be_met(place)


## The wall has shut behind whoever goes up by a passage, and from now on they see the maze from its door, one storey
## higher, and in the look of the film they come out of. What that storey is like is so before there is light in the doorway:
## what they come upon first is wrong in the look they have brought.
func stand_above(id: String, film_look := Looks.NOW) -> void:
	shut_wall()
	door_open = id
	portals.clear()
	if not settled:
		_go_over(film_look)
	for place: String in COMES_FIRST.get(id, []):
		_let_be_met(place)
	var stands := Plan.passage(id, true) * Vector3(0.0, 0.7, 0.0)
	x = stands.x
	y = stands.y
	if id == "road" and passages.has("sunk"):
		places.sunk = Places.Side.WRONG


## The player has gone up by a passage and come out one storey higher: its wall and its doors stay as they are.
func pass_on(id: String) -> void:
	_pass(id)
	opened = ""
	goal = ""
	aimed = ""
	fixed_count += 1
	_visits.clear()
	_tell("map_changed")
	put_right.emit(id)


## What a save knows of the player, after `begin`: whoever has been taught is not taught again. Names nobody knows are
## left out.
func recall(learnt_before: Array) -> void:
	for what: Variant in learnt_before:
		if what is String and what in LEARNT:
			learnt[what] = true


## The player has had enough of being taught: it counts as done, and nothing of it is said again.
func skip_lesson() -> void:
	if lesson.place.is_empty() or learnt.has("lesson"):
		return
	lesson.skip()
	for what: String in ["x", "hold", "go", "lesson"]:
		_learn(what)
	taught_for = TAUGHT_SAID


## The eye, where the view is drawn from: x, y and the height.
func eye() -> Vector3:
	return Vector3(x, y, Plan.EYE + raised) + stooping


## Picks up the ringing phone, if it is in reach.
func take_phone() -> bool:
	if not phone_in_reach():
		return false
	has_phone = true
	_learn("phone")
	phone_taken.emit()
	sounded.emit(&"stick", 0.0)
	_tell("find_exit")
	return true


## The ringing phone lies so near that F picks it up.
func phone_in_reach() -> bool:
	var here: Vector3 = CALLS[call_place]
	return not has_phone and in_lobby == (call_place == 0) and Vector2(x - here.x, y - here.y).length() <= CALL_REACH


func twist_straight(id: String) -> bool:
	return float(places.twist_times[id]) >= plan.twist(id).seconds


## Whether one of the floor's places (`STARTS`, without "maze") is as it should be now, in the look the player is in: never turned
## wrong, or put right, or wrong in other looks only.
func is_right(place: String) -> bool:
	return is_right_in(place, look)


## The same for any look.
func is_right_in(place: String, in_look: int) -> bool:
	if not is_wrong_in(place, in_look):
		return true
	if places.walls.has(place):
		return places.walls[place] != Places.Side.WRONG
	match place:
		"crooked", "turning":
			return twist_straight(place)
		"stretched", "giant":
			return shell == null and places.room(place).stage in [Places.Stage.OPEN, Places.Stage.RIGHT]
		"road":
			return places.road != Places.Road.GONE and places.road != Places.Road.GOING_DARK
		"upside":
			return places.upside != Places.Side.WRONG
		"doors":
			return places.doors != Places.Side.WRONG
		"sunk":
			return places.sunk != Places.Side.WRONG
		"narrow":
			return places.narrow != Places.Side.WRONG
		"exit":
			return places.exit_time >= EXIT_TURN
	return true


func is_wrong_in(place: String, in_look: int) -> bool:
	return (int(wrong_in.get(place, Looks.EVERY)) >> in_look) & 1 == 1


## Sees to it that whoever comes to a place in the look they are in now finds it wrong. One of the looks it was wrong in is right
## instead, so that the number of ways through stays the same.
func _let_be_met(place: String) -> void:
	if not wrong_in.has(place) or is_wrong_in(place, look):
		return
	var looks: int = wrong_in[place]
	var gives := look
	while not (looks >> gives) & 1:
		gives = posmod(gives + 1, Looks.NAMES.size())
	wrong_in[place] = looks & ~(1 << gives) | 1 << look


## Where the phone believes the player is, and which way they face: while a room has grown it only knows how many steps
## were taken, so the mark walks out through the room's wall.
func place_on_map() -> Vector3:
	var state := places.room(room) if not room.is_empty() else null
	if state == null or state.plain():
		return Vector3(x, y, yaw)
	var here := plan.room(room)
	var seen_x := here.x + x - (state.shift_x + state.size * here.x) if room == "giant" else x
	if state.entered_far:
		return Vector3(seen_x, here.far + y - (state.shift_y + here.far * state.size), yaw)
	return Vector3(seen_x, here.near + y - (state.shift_y + here.near * state.size), yaw)


# ---- one frame ---------------------------------------------------------------------------------------------------------

## `wish` is where the player wants to go: x to the right, y ahead, each -1 to 1.
func advance(delta: float, wish: Vector2 = Vector2.ZERO, running: bool = false) -> void:
	if delta <= 0.0:
		return
	time += delta
	if falling >= 0.0:
		falling += delta
		return
	_says_time -= delta
	if _says_time <= 0.0:
		phone_says = ""
	flash = maxf(0.0, flash - delta * 1.4)
	var ways := _ways()
	var from_x := x
	var from_y := y
	_walk(delta, wish, running, ways)
	_go_through(Vector2(from_x, from_y))
	if _has_no_floor():
		_fall()
		return
	var moved := Vector2(x - from_x, y - from_y).length()
	var turned := absf(yaw - _last_yaw) + absf(pitch - _last_pitch)
	_last_yaw = yaw
	_last_pitch = pitch
	walked += moved
	if walked > 0.4:
		_learn("walk")
	idle = 0.0 if moved > 0.002 else idle + delta
	if _settle > 0.0:
		_settle -= delta
		_nudge(1.0 - exp(-delta * 9.0))
	glow = maxf(0.0, glow - delta / 0.4)
	_advance_portals(delta, wish.y > 0.0, ways)
	_small_for = SMALL_SAID if held_up != null and held_up.was_too_small or gap_was_too_small else maxf(0.0, _small_for - delta)
	var narrow_x := plan.corridor("narrow").from.x
	var lift := 0.0
	if not is_right("narrow") and room.is_empty() and absf(x - narrow_x) < 0.8 and y > NARROW_FROM and y < 12.0:
		lift = (y - NARROW_FROM) * NARROW_RISE
	raised += (lift - raised) * (1.0 - exp(-delta * 14.0))
	_advance_lobby(delta)
	_advance_calls(delta)
	_advance_exit(delta)
	for id: String in places.rooms:
		_advance_room(id, delta)
	_advance_blink(delta)
	_advance_road(delta)
	across = across or _in_hall()
	if across:
		_across_time += delta
	_behind_time = _behind_time + delta if _in_hall() and not at_gate() and places.exit_time < 0.0 else 0.0
	var at_grille := x > -11.2 and x < -9.0 and y < 8.6 and y > 6.7 and sin(yaw) < -0.6
	_grille_time = _grille_time + delta if at_grille or (_grille_time > 0.6 and _grille_time < 6.0) else 0.0
	_count_junction()
	_look_around(delta)
	var stands := moved / delta < STILL_FEET
	var still := stands and turned / delta < STILL_LOOK
	_advance_hold(delta, still)
	for id: String in TURNS_ROUND:
		pulled[id] = held if goal == id else maxf(0.0, pulled[id] - delta * GOES_BACK)
	_advance_lesson(delta, stands, still)
	# The other storeys come straight along with the lift.
	if places.exit_time < 0.0:
		rise = pulled["exit"] * TURN_HOLD if pulled["exit"] > 0.0 else -1.0
	elif rise >= 0.0:
		rise += delta
	if places.exit_time >= 0.0:
		places.exit_time += delta
	for id: String in places.twist_times:
		if places.twist_times[id] >= 0.0:
			places.twist_times[id] += delta
	if not aimed.is_empty() and not holding:
		_aimed_for += delta
	elif not holding:
		_aimed_for = maxf(0.0, _aimed_for - delta)
	if _exit_is_open() and not done and y < Plan.TOWER_Y + Plan.TOWER_HALF - 0.62 and y > Plan.TOWER_Y - Plan.TOWER_HALF and absf(x) < 0.6:
		done = true
		places.exit_time = maxf(places.exit_time, EXIT_TURN)
		sounded.emit(&"chime", 0.0)
		reached_exit.emit()
	if done:
		var before := end_time
		end_time += delta
		if before < 3.4 and end_time >= 3.4:
			sounded.emit(&"doors", 0.0)


func _walk(delta: float, wish: Vector2, running: bool, ways: PackedFloat64Array) -> void:
	var length := wish.length() if wish.length() > 0.0 else 1.0
	var speed := WALK_SPEED * (RUN if running else 1.0) * (HOLD_SPEED if holding else 1.0)
	var to_x := (-sin(yaw) * wish.y + cos(yaw) * wish.x) / length * speed
	var to_y := (cos(yaw) * wish.y + sin(yaw) * wish.x) / length * speed
	var follow := 1.0 - exp(-delta * 11.0)
	velocity_x += (to_x - velocity_x) * follow
	velocity_y += (to_y - velocity_y) * follow
	if done:
		# In the exit the look comes round to its doors by itself.
		velocity_x = 0.0
		velocity_y = 0.0
		var facing := roundf(yaw / TAU) * TAU
		var turn := 1.0 if calm else 1.0 - exp(-delta * 2.4)
		yaw += (facing - yaw) * turn
		pitch += (0.04 - pitch) * turn
	if _free(x, y, ways):
		_walled_in = 0.0
	else:
		_walled_in += delta
		_let_out(speed * delta, ways)
	_step(Vector2(velocity_x * delta, 0.0), ways)
	_step(Vector2(0.0, velocity_y * delta), ways)
	if wish.y <= 0.0:
		return
	# Near a doorway whoever walks at it is led gently to its middle.
	if absf(cos(yaw)) > 0.7 and shell == null:
		for here in plan.rooms:
			var state := places.room(here.id)
			if not (room.is_empty() or room == here.id) or absf(x - here.x) >= 0.9:
				continue
			for doorway: float in [here.near, here.far]:
				if absf(y - (doorway if room.is_empty() else state.shift_y + doorway * state.size)) < 1.3:
					_lead_x(here.x, delta, ways)
					break
		if _exit_is_open() and absf(x) < 0.8 and y < Plan.WELL_FAR + 1.0 and y > Plan.TOWER_Y - Plan.TOWER_HALF:
			_lead_x(0.0, delta, ways)
	if absf(sin(yaw)) > 0.7:
		if (not places.doors_are_shut() or door_open == "doors") and absf(y - Plan.DOOR_Y) < 0.6 and absf(x - Plan.DOOR_X) < 1.3:
			_lead_y(Plan.DOOR_Y, delta, ways)
		elif lobby_door > 0.0 and absf(x - Plan.LOBBY.end.x) < 1.0 and absf(y - LOBBY_WAY.get_center().y) < 1.0:
			_lead_y(LOBBY_WAY.get_center().y, delta, ways)
	if room.is_empty():
		_lead_round(delta, ways)
	for id: String in [opened, door_open]:
		if not id.is_empty():
			_lead_through(Plan.passage(id, id == door_open), delta, ways)


## Whoever walks at an opening of a passage from close by is led to its middle.
func _lead_through(way: Transform3D, delta: float, ways: PackedFloat64Array) -> void:
	var off := way.affine_inverse() * Vector3(x, y, 0.0)
	var along := absf(sin(way.basis.get_euler().z)) > 0.5
	if absf(off.y) > 1.3 or absf(off.x) > 0.8 or absf(sin(yaw) if along else cos(yaw)) < 0.7:
		return
	if along:
		_lead_y(way.origin.y, delta, ways)
	else:
		_lead_x(way.origin.x, delta, ways)


## A step along x or along y. Where only a corner's edge is in the way, the body slides round it.
func _step(by: Vector2, ways: PackedFloat64Array) -> void:
	if _free(x + by.x, y + by.y, ways):
		x += by.x
		y += by.y
		return
	var beside := Vector2(signf(by.y), signf(by.x))
	for side: Vector2 in [beside, -beside]:
		if _free(x + by.x + side.x * SHOULDER, y + by.y + side.y * SHOULDER, ways):
			var slid := side * minf(by.length(), SHOULDER)
			# What a portal before a wall lets one stand on may end a finger's breadth beside the corridor: over that in one step.
			while slid.length() < SHOULDER and not _free(x + slid.x, y + slid.y, ways):
				slid += side * INTO_THE_WAY
			if _free(x + slid.x, y + slid.y, ways):
				x += slid.x
				y += slid.y
			return


## Whoever stands where nobody can stand in this look, because they came through a portal close before a wall, would never get away
## from there: they are brought to the nearest place that is free, no faster than they walk.
func _let_out(by: float, ways: PackedFloat64Array) -> void:
	var here := Vector2(x, y)
	var beside: Array[Vector2] = []
	for way in range(0, ways.size(), 4):
		beside.append(Vector2(clampf(x, ways[way] + INTO_THE_WAY, ways[way + 2] - INTO_THE_WAY), clampf(y, ways[way + 1] + INTO_THE_WAY, ways[way + 3] - INTO_THE_WAY)))
	for block: Rect2 in _blocks:
		if block.has_point(here):
			var round_it := block.grow(INTO_THE_WAY)
			beside.append_array([Vector2(round_it.position.x, y), Vector2(round_it.end.x, y), Vector2(x, round_it.position.y), Vector2(x, round_it.end.y)])
	var most := LET_OUT if _walled_in < WALLED_IN else INF
	var nearest := here
	for place in beside:
		if here.distance_to(place) < most and _free(place.x, place.y, ways):
			nearest = place
			most = here.distance_to(place)
	here = here.move_toward(nearest, by)
	x = here.x
	y = here.y


func _lead_x(to: float, delta: float, ways: PackedFloat64Array) -> void:
	var led := x + (to - x) * (1.0 - exp(-delta * 6.0))
	if _free(led, y, ways):
		x = led


func _lead_y(to: float, delta: float, ways: PackedFloat64Array) -> void:
	var led := y + (to - y) * (1.0 - exp(-delta * 6.0))
	if _free(x, led, ways):
		y = led


## Whoever walks along a wall at the side of a thing that stands out from it is led to where they pass its front.
func _lead_round(delta: float, ways: PackedFloat64Array) -> void:
	var looks := Vector2(-sin(yaw), cos(yaw))
	for block in _blocks:
		var out := _blocks[block]
		var along := Vector2(absf(out.y), absf(out.x))
		var off := block.get_center() - Vector2(x, y)
		var deep := block.size.dot(out.abs())
		var missing := off.dot(out) + deep * 0.5 + ROUND_BY
		var ahead := off.dot(along) * signf(looks.dot(along))
		if absf(looks.dot(along)) < 0.7 or ahead <= 0.0 or ahead > block.size.dot(along) * 0.5 + ROUND_FROM \
				or missing <= 0.0 or missing > deep + ROUND_BY:
			continue
		var by := missing * (1.0 - exp(-delta * 6.0))
		if _free(x + out.x * by, y + out.y * by, ways):
			x += out.x * by
			y += out.y * by


## The lobby's door: walked at from inside it gives way and stays open, so that one can still go back for the phone. It falls
## shut once the player is well away and does not see it, and from the maze it cannot be opened again.
func _advance_lobby(delta: float) -> void:
	if not in_lobby and lobby_door <= 0.0:
		return
	in_lobby = x < Plan.SIDE_WAY_X and y > Plan.LOBBY.position.y and y < Plan.LOBBY.end.y
	var here := Vector2(x, y)
	if in_lobby or here.distance_to(Plan.LOBBY_HINGE) < CATCHES:
		_left_behind = false
	elif x > LEFT_BEHIND_X or here.distance_to(Plan.at(Plan.WAY[0])) > LEFT_BEHIND:
		_left_behind = _left_behind or not _sees_lobby_door()
	var before := lobby_door
	if _left_behind:
		lobby_door = maxf(0.0, lobby_door - delta / FALLS_SHUT_IN)
		if lobby_door <= 0.0:
			sounded.emit(&"lobby_shuts", here.distance_to(Plan.LOBBY_HINGE))
	elif before > 0.0 or (in_lobby and Plan.LOBBY.end.x - x < PUSH_FROM and velocity_x > 0.1 and sin(yaw) < -0.7):
		lobby_door = minf(1.0, lobby_door + delta / PUSHED_OPEN_IN * lerpf(0.55, 1.25, smoothstep(0.0, 0.35, lobby_door)))
		if before <= 0.0:
			sounded.emit(&"lobby_opens", 0.0)


func _sees_lobby_door() -> bool:
	var here := Vector2(x, y)
	var looks := Vector2(-sin(yaw), cos(yaw))
	for part: Vector2 in LOBBY_DOOR_SHOWS:
		if looks.dot(here.direction_to(part)) > LOOKS_BACK and plan.in_sight(here, part, _clear_ground()):
			return true
	return false


## The phone rings until it is picked up, and further on once the lobby where it was left is shut. The exit chimes now and
## then, so it can be heard where it is.
func _advance_calls(delta: float) -> void:
	if not has_phone:
		if not in_lobby and lobby_door <= 0.0 and call_place < 1:
			call_place = 1
		if y > 17.0 and x > 0.0:
			call_place = 2
		var before_ring := fmod(ring, 1.6)
		ring += delta
		if fmod(ring, 1.6) < before_ring:
			var here: Vector3 = CALLS[call_place]
			sounded.emit(&"buzz", Vector2(x - here.x, y - here.y).length())
	_bell += delta
	if _bell > 14.0 and not done:
		_ding()


## The exit keeps its back to the player wherever they go.
func _advance_exit(delta: float) -> void:
	if places.exit_time >= 0.0 or not room.is_empty():
		return
	var off := wrapf(_back_to_player() - exit_back, -180.0, 180.0)
	if not _exit_turns:
		if absf(off) < EXIT_STIRS:
			return
		_exit_turns = true
		_sound_from_exit(&"haul")
	var hurry := lerpf(1.0, EXIT_HURRY, clampf(inverse_lerp(EXIT_HURRIES.x, EXIT_HURRIES.y, absf(off)), 0.0, 1.0))
	var gathers := EXIT_GATHERS * hurry * hurry
	var wanted := minf(minf(EXIT_TURNS * hurry, sqrt(2.0 * gathers * absf(off)) * 0.9), absf(off) * 6.0)
	_exit_speed = move_toward(_exit_speed, wanted * signf(off), gathers * delta)
	exit_back += _exit_speed * delta
	# The X-ray turns it from here to 180, and for that 0 and 360 are not the same.
	if pulled["exit"] <= 0.0 and goal != "exit":
		exit_back = fposmod(exit_back, 360.0)
	if absf(off) < 0.4 and absf(_exit_speed) < 4.0:
		_exit_speed = 0.0
		_exit_turns = false
		_sound_from_exit(&"lock")


## Where the exit's doorway would look to have its back to the player: straight on from them through the well's middle.
func _back_to_player() -> float:
	return fposmod(rad_to_deg(atan2(-x, y - Plan.TOWER_Y)), 360.0)


## The tower's own noise, told with how far off it is. Out of sight nobody hears it.
func _sound_from_exit(what: StringName) -> void:
	var here := Vector2(x, y)
	var way := Vector2(0.0, Plan.TOWER_Y) - here
	if not in_lobby and plan.in_sight(here, here + way * (1.0 - TOWER_ROUND / way.length()), _clear_ground()):
		sounded.emit(what, way.length())


func _ding() -> void:
	flash = 1.0
	_bell = 0.0
	sounded.emit(&"ding", Vector2(x, y - Plan.TOWER_Y).length())


## A hotel room: its doors open to whoever comes near. In the looks in which it is wrong, its doors shut two steps into the
## stretched one and it begins to grow longer; in the giant's everything gets higher and higher, the door with its handle too.
func _advance_room(id: String, delta: float) -> void:
	var here := plan.room(id)
	var state := places.room(id)
	var giant := id == "giant"
	var inside := room == id
	var wrong := is_wrong_in(id, look)
	var low := state.shift_y + here.near * state.size
	var high := state.shift_y + here.far * state.size
	var beside := absf(x - here.x) < 1.5 and (inside or room.is_empty())
	var at_near := beside and absf(y - (low if inside else here.near)) < 1.6
	var at_far := beside and absf(y - (high if inside else here.far)) < 1.6
	var resting := state.stage == Places.Stage.OPEN or state.stage == Places.Stage.RIGHT
	var near_was := state.near_door
	var far_was := state.far_door
	if inside and shell != null:
		# The grown room's doors are shut. Whoever comes to one of the right one's has left it behind.
		if wrong or not (at_near or at_far):
			return
		shell = null
		glow = 1.0
		_settle = 0.6
	var in_reach := not wrong or state.tall < REACHED
	state.near_door = _swing(near_was, at_near and (resting and in_reach or giant and not wrong), delta)
	state.far_door = _swing(far_was, at_far and ((resting or not giant and state.stage == Places.Stage.SHUT) and in_reach or giant and not wrong), delta)
	if inside and ((near_was > 0.02 and state.near_door <= 0.02) or (far_was > 0.02 and state.far_door <= 0.02)):
		sounded.emit(&"slam", 0.0)
	if room.is_empty() and absf(x - here.x) < 0.6:
		if y > here.near and y < here.near + 0.7 and state.near_door > 0.5:
			room = id
			state.entered_far = false
		elif y < here.far and y > here.far - 0.7 and state.far_door > 0.5:
			room = id
			state.entered_far = true
	elif inside and (y < low or y > high):
		# Out through a door: the room is its own size again behind the player.
		var out_far := y > high
		y -= high - here.far if out_far else low - here.near
		room = ""
		state.size = 1.0
		state.shift_x = 0.0
		state.shift_y = 0.0
		state.tall = 1.0
		if not giant and out_far:
			cart_upstairs = true
		if giant or state.stage == Places.Stage.SHUT:
			if state.stage != Places.Stage.OPEN and not giant:
				_tell("locating", false)
			state.stage = Places.Stage.RIGHT if out_far != state.entered_far or state.stage == Places.Stage.SHUT else state.stage
	if room != id:
		return
	var deep := absf(y - (high if state.entered_far else low))
	if state.stage == Places.Stage.OPEN and wrong and (deep > 1.1 if giant else not state.entered_far and deep > 0.85):
		state.stage = Places.Stage.SHUT
		state.time = 0.0
		sounded.emit(&"grow" if giant else &"stretch", 0.0)
		turned_wrong.emit(id)
	if state.stage != Places.Stage.SHUT or not wrong:
		return
	state.time += delta
	if giant:
		var walks_at := absf(velocity_y) / WALK_SPEED
		state.tall = minf(TALLEST, state.tall * exp(lerpf(GROWS.x, GROWS.y, clampf(walks_at, 0.0, 1.0)) * smoothstep(0.0, 0.8, state.time) * delta))
		return
	var left := here.far - (y - state.shift_y) / state.size
	var backs_off := 8.0 * minf(1.0, state.time / 0.6) + maxf(0.0, velocity_y)
	if state.size < LONGEST and left * state.size < FEELS and not state.full:
		_resize(id, minf(LONGEST, state.size + backs_off * delta / maxf(0.6, left)))
	else:
		state.full = true


func _swing(open: float, wanted: bool, delta: float) -> float:
	return open + clampf((1.0 if wanted else 0.0) - open, -delta * 4.0, delta * 2.4)


## Grows a room round the player's feet.
func _resize(id: String, size: float) -> void:
	var state := places.room(id)
	var plan_y := (y - state.shift_y) / state.size
	state.size = size
	state.shift_y = y - plan_y * size


## A blink: the lamps are out for a moment, and behind it something may have changed.
func _advance_blink(delta: float) -> void:
	if _blink > 0.0:
		_blink -= delta
		if _behind_blink.is_valid() and _blink < 0.16:
			var change := _behind_blink
			_behind_blink = Callable()
			change.call()
	lit = 0.02 if _blink > 0.0 else 1.0


## Nobody stands where a corridor has no floor.
func _has_no_floor() -> bool:
	return room.is_empty() and not in_lobby and y > GAP.x + GAP_EDGE and y < GAP.y - GAP_EDGE and not is_right("upside") \
			and plan.ground(x, y) == Plan.Ground.UPSIDE


func _fall() -> void:
	falling = 0.0
	holding = false
	held = 0.0
	held_up = null
	velocity_x = 0.0
	velocity_y = 0.0
	fell.emit()


## The fall is over: the player lies where they went in, and everything is as they had it.
func land() -> void:
	var start: Array = STARTS[FELL_FROM]
	falling = -1.0
	x = start[0]
	y = start[1]
	yaw = start[2]
	pitch = 0.0
	_last_yaw = yaw
	_last_pitch = pitch
	stooping = Vector3.ZERO


func _change_in_a_blink(change: Callable) -> void:
	_blink = 0.02 if calm else 0.32
	_behind_blink = change
	sounded.emit(&"clack", 0.0)


## The road that vanishes: looked along, its lamps go out from the far end; then there is a wall, on the phone too.
func _advance_road(delta: float) -> void:
	if room.is_empty() and places.road == Places.Road.WHOLE and absf(y - 17.85) < 0.85 and x < 16.2 and x > 12.5 and sin(yaw) > (-1.0 if x < 14.6 else 0.6):
		places.road = Places.Road.GOING_DARK
		places.road_time = 0.0
	if places.road == Places.Road.GOING_DARK:
		var out_before := _road_lamps_out(places.road_time)
		places.road_time += delta
		# Nobody outruns it: so far in, the lamps that still burn go out together.
		if x < ROAD_FARTHEST:
			places.road_time = maxf(places.road_time, ROAD_BLACK)
		if _road_lamps_out(places.road_time) > out_before:
			sounded.emit(&"clack", 0.0)
		if places.road_time >= ROAD_BLACK:
			lit = 0.02
		if places.road_time > ROAD_GONE:
			places.road = Places.Road.GONE
			lit = 1.0
			if x < 14.9:
				x = 15.3
				velocity_x = 0.0
			_tell("map_changed")
			turned_wrong.emit("road")
	elif places.road == Places.Road.GONE:
		places.road_time += delta


func _road_lamps_out(since: float) -> int:
	var out := 0
	for at_time: float in ROAD_DARK:
		if since > at_time:
			out += 1
	return out


func _count_junction() -> void:
	var cell := Vector2i(roundi(x / Plan.CELL), roundi((y - 2.55) / Plan.CELL))
	if not room.is_empty() or cell == _junction or not plan.junctions.has(cell):
		return
	if Vector2(x - Plan.cell_x(cell.x), y - Plan.cell_y(cell.y)).length() >= 0.75:
		return
	_junction = cell
	if (plan.junctions[cell] as Array).size() > 2:
		_visits[cell] = int(_visits.get(cell, 0)) + 1


## A dozen times a second: what the frame looks at, what the phone's map gains, which sign is being read.
func _look_around(delta: float) -> void:
	_look_tick += delta
	if _look_tick <= 0.09:
		return
	var since := _look_tick
	_look_tick = 0.0
	aimed = "" if done else aim()
	if not aimed.is_empty():
		_come_upon[aimed] = true
	if not done and (room.is_empty() or places.room(room).plain()):
		_look(x, y)
	var before := _sign
	_sign = -1 if done else sign_ahead()
	if _sign >= 0 and _sign == before:
		_sign_time = _sign_time if holding else _sign_time + since
	else:
		_sign_time = 0.0
	var reads := holding and held_up != null and sign_lies(_sign) and not is_wrong_in("signs", held_up.behind) and _in_view(sign_place(_sign)) == 2
	_read_time = _read_time + since if reads else 0.0
	if _read_time > 0.25:
		_learn("x")
		_learn("sign")
		_visits.clear()


## Holding X. A portal into another look stands in the way as long as there is room for one, and hangs there once it has been
## held for so long by whoever stands still; an unsteady hand only stops that. Before the walls that give way, the last corridor
## and the lift it is these that are held in the frame, and looking away takes it back.
func _advance_hold(delta: float, still: bool) -> void:
	if holding and not _was_holding:
		_raise()
	_was_holding = holding
	if not holding:
		held = 0.0
		goal = ""
		held_up = null
		gap_was_too_small = false
		_slip = 0.0
		_off = 0.0
		return
	var place := aimed if passages.has(aimed) or aimed in TURNS_ROUND else ""
	if place != goal:
		if not place.is_empty() or held < 0.02 or _off > 0.3:
			held = pulled.get(place, 0.0)
			goal = place
	held_up = _portal_ahead(held_up) if goal.is_empty() else null
	# Whoever is still being taught holds it before what is wrong.
	var teaches := not learnt.has("lesson") and not lesson.place.is_empty() and not passages.has(lesson.place)
	var there := place == goal and (not goal.is_empty() or held_up != null and (not teaches or aimed == lesson.place))
	_slip = _slip + delta if there and not still else 0.0
	_off = 0.0 if there or _read_time > 0.0 else _off + delta
	if there:
		var seconds := TURN_HOLD if goal in TURNS_ROUND else HOLD_AGAIN if goal.is_empty() and learnt.has("lesson") else HOLD_SECONDS
		held = minf(1.0, held + delta / seconds) if still else held
	else:
		held = maxf(0.0, held - delta * (GOES_BACK if goal in TURNS_ROUND else BACK))
	if held > 0.15:
		_learn("x")
	if places.road == Places.Road.GONE and has_phone:
		_asked += delta
		if _asked > 0.7:
			_learn("map")
	if held < 1.0:
		return
	held = 0.0
	holding = false
	_aimed_for = 0.0
	if passages.has(goal):
		_open_wall(goal, true)
	elif not goal.is_empty():
		_put_right_for_good(goal)
	else:
		_hang(held_up)
	held_up = null


# ---- the portals -------------------------------------------------------------------------------------------------------

## The X-ray goes up: it shows another look every time.
func _raise() -> void:
	_shown = _next_look(look)
	if not before_wall().is_empty():
		_raised += 1
		if _raised > 1:
			_learn("another")
	if not room.is_empty() and is_wrong_in(room, look) and (shell != null or places.room(room).size > 1.0):
		_line_up_room(room)


## The look that comes after the one last shown, for a place that is in `there` itself. Whoever is still being taught is not shown one
## in which that is as wrong as here.
func _next_look(there: int) -> int:
	var next := Looks.after(_shown, there)
	if learnt.has("lesson") or not wrong_in.has(lesson.place):
		return next
	for turn in Looks.IN_TURN.size():
		if is_right_in(lesson.place, next):
			break
		next = Looks.after(next, there)
	return next


## The portal the X-ray holds up now, `last` being the one of a moment ago. Null where there is no room for one: where the floor
## has only its own look, or a wall is too near. Seen through portals that hang there already it hangs behind them.
func _portal_ahead(last: Portal) -> Portal:
	if settled or done:
		return null
	var way := Vector2(-sin(yaw), cos(yaw))
	for heading in Plan.HEADINGS:
		if way.dot(heading) > SQUARE_FROM:
			way = heading
	var there := look
	var at := Vector2.INF
	if in_lobby:
		# The lobby is the same in every look: from there it hangs beyond the open door, where the maze begins.
		if way != Plan.HEADINGS[1] or lobby_door < FITS:
			return null
		at = Vector2(Plan.LOBBY.end.x + BEYOND_LOBBY, y)
	else:
		var from := 0.0
		var next := _next_on(way, from, there)
		while next != null and _far_to(next, way) < NESTS_FROM:
			var on := _far_to(next, way)
			var beyond := next.other(there)
			if _next_on(way, on, beyond) == null and _short_of_wall(way, _room_ahead(way, on, beyond)) < on + APART:
				break
			from = on
			there = beyond
			next = _next_on(way, from, there)
		# In some looks a corridor is shut that is open in others, or a room is shorter: it shows none in which there is no place for it.
		var far := -1.0
		for turn in Looks.IN_TURN.size():
			far = _hangs_at(way, from, there, _shown) if _shown != there else -1.0
			if far >= 0.0:
				break
			_shown = _next_look(there)
		if far < 0.0:
			return null
		if next != null and far > _far_to(next, way) - 0.1:
			at = Vector2(next.middle.x, next.middle.y)
			way = next.way() * signf(next.way().dot(way))
		else:
			at = Vector2(x, y) + way * far
	if _shown == there:
		_shown = _next_look(there)
	at = _middle_of_way(at, way)
	var made: Portal = _in_hand(at, way) if by_hand else null
	var fits := made != null
	if not fits:
		made = Portal.across(Vector3(at.x, at.y, Portal.SIZE.y * 0.5 + 0.003), way, Portal.SIZE)
		made.was_too_small = by_hand
	made.before = there
	made.behind = _shown
	made.age = last.age if last != null else 0.0
	return made


## The portals as they are to be seen now: what is held up stands for the ones whose place it will take.
func portals_shown() -> Array[Portal]:
	var shown := portals.duplicate() if held_up == null else portals.filter(func(other: Portal) -> bool: return not held_up.is_on(other))
	if held_up != null:
		shown.append(held_up)
	return shown


## The nearest portal farther ahead than `from`, as far as another may hang, for whoever comes there in that look.
func _next_on(way: Vector2, from: float, in_look: int) -> Portal:
	var nearest: Portal = null
	for portal in portals:
		var far := _far_to(portal, way)
		if portal.other(in_look) != in_look and far > from + 0.001 and far <= (HANGS.y if nearest == null else _far_to(nearest, way)):
			nearest = portal
	return nearest


## How far ahead on a straight way a portal is gone through, or INF.
func _far_to(portal: Portal, way: Vector2) -> float:
	var from := Vector3(x, y, portal.middle.z)
	return portal.met_at(from, from + Vector3(way.x, way.y, 0.0) * SEEN_FROM) * SEEN_FROM


## How far ahead a portal hangs on a straight way that goes on from `from`: as far as one gets in the look that is there, or not quite, if
## one cannot stand there in the look beyond it. Below zero if there is no such place.
func _hangs_at(way: Vector2, from: float, there: int, beyond: int) -> float:
	var far := _room_ahead(way, from, there)
	var ways := _own_ways(beyond)
	while far >= from - 0.001:
		if _stands_ahead(way * far, ways, beyond):
			return _short_of_wall(way, far)
		far -= PACE
	return -1.0


## Where a portal hangs if the body gets so far: so far before a wall there may be, and as far as one may hang.
func _short_of_wall(way: Vector2, far: float) -> float:
	var square := maxf(absf(way.x), absf(way.y)) > 0.9999
	return clampf(far + (Plan.BODY - BEFORE_WALL if square else -0.05), HANGS.x, HANGS.y)


## How far off on a straight way the body gets, up to where a portal may hang, if it goes on from `from` in one of the looks. Below
## zero if it cannot stand there at all; on the last hand's breadth before a portal it is only let through.
func _room_ahead(way: Vector2, from: float, in_look: int) -> float:
	var ways := _own_ways(in_look)
	var far := -1.0
	var goes := from
	while goes <= HANGS.y + 0.001:
		if _stands_ahead(way * goes, ways, in_look):
			far = goes
		elif far >= 0.0 or goes > from + Plan.BODY:
			break
		goes += PACE
	return far


## Whether the body can stand so far from where it is now, in a look with those ways, and does not fall.
func _stands_ahead(off: Vector2, ways: PackedFloat64Array, in_look: int) -> bool:
	var at := Vector2(x, y) + off
	return _free(at.x, at.y, ways) and not (plan.ground(at.x, at.y) == Plan.Ground.UPSIDE and at.y > GAP.x - 0.3 and at.y < GAP.y + 0.3 \
			and not is_right_in("upside", in_look))


## Whether there is another side to a portal that way, in the look that is there: a place to stand on right behind it, from where one gets on.
## If not it hangs before a wall.
func _leads_on(portal: Portal, way: Vector2, in_look: int) -> bool:
	var ways := _own_ways(in_look)
	var aside := Vector2(way.y, -way.x) * GETS_ON.x
	for behind: float in STANDS_BEHIND:
		var stands := Vector2(portal.middle.x, portal.middle.y) + way * behind
		if not _free(stands.x, stands.y, ways):
			continue
		for on: Vector2 in [way * GETS_ON.y, aside, -aside]:
			if _free(stands.x + on.x, stands.y + on.y, ways):
				return true
	return false


## The middle of the corridor one looks along, if that is nearly where one looks.
func _middle_of_way(at: Vector2, way: Vector2) -> Vector2:
	if not room.is_empty() or maxf(absf(way.x), absf(way.y)) < 0.9999:
		return at
	var line := Vector2(roundf(at.x / Plan.CELL) * Plan.CELL, Plan.cell_y(0) + roundf((at.y - Plan.cell_y(0)) / Plan.CELL) * Plan.CELL)
	if absf(way.y) > 0.5:
		return Vector2(line.x, at.y) if absf(line.x - at.x) < SNAPS else at
	return Vector2(at.x, line.y) if absf(line.y - at.y) < SNAPS else at


## What the hands frame, as large as that is where a portal would hang; null if nobody gets through one like that.
func _in_hand(at: Vector2, way: Vector2) -> Portal:
	var seen := view()
	var on_it := frame.get_center() * 2.0 - Vector2.ONE
	var reach := tan(deg_to_rad(fov * 0.5))
	var goes := seen.z + seen.x * on_it.x * reach * aspect - seen.y * on_it.y * reach
	var towards := goes.x * way.x + goes.y * way.y
	var far := (at - Vector2(x, y)).dot(way)
	if towards < 0.2:
		return null
	var large := frame.size * Vector2(aspect, 1.0) * 2.0 * reach * far / towards
	var middle := eye() + goes * far / towards
	var to_right := Vector2(way.y, -way.x)
	large = large.min(Vector2(Plan.WIDTH - 0.1, Plan.CEILING - 0.06))
	var aside := (Vector2(middle.x, middle.y) - at).dot(to_right)
	if room.is_empty():
		aside = clampf(aside, large.x * 0.5 + 0.05 - Plan.HALF, Plan.HALF - large.x * 0.5 - 0.05)
	middle.z = clampf(middle.z, large.y * 0.5 + 0.01, Plan.CEILING - 0.05 - large.y * 0.5)
	var lets := Vector2(middle.z - large.y * 0.5 + LETS_EYE, middle.z + large.y * 0.5 - LETS_EYE)
	if large.x < FITS_PORTAL.x or large.y < FITS_PORTAL.y or lets.x > EYE_GETS.y or lets.y < EYE_GETS.x:
		return null
	return Portal.across(Vector3(at.x + to_right.x * aside, at.y + to_right.y * aside, middle.z), way, large)


## It stays: a portal hangs there from now on, in the place of one that hung there before.
func _hang(portal: Portal) -> void:
	sounded.emit(&"stick", 0.0)
	_learn("x")
	_learn("hold")
	portals = portals.filter(func(other: Portal) -> bool: return not portal.is_on(other))
	if portals.size() >= MOST_PORTALS:
		portals.remove_at(0)
	portal.hung = 0.0
	portals.append(portal)
	var place := aimed
	if not place.is_empty() and is_right_in(place, portal.behind) and not is_right_in(place, portal.before):
		portal.place = place
		_righted = place
		_portal = portal
		_through = false
		fixed_count += 1
		_visits.clear()
		put_right.emit(place)
	portal_hung.emit(portal)


## The last corridor has turned straight, or the lift has come round: these are the hotel's own. So whoever has held the X-ray up
## to them is in the hotel as it is from now on, whatever look they came in, and no other one is to be had any more.
func _put_right_for_good(place: String) -> void:
	sounded.emit(&"stick", 0.0)
	_learn("x")
	_learn("hold")
	come_to_rest()
	fixed_count += 1
	_visits.clear()
	_righted = place
	_portal = null
	_through = false
	if place == "exit":
		_sound_from_exit(&"lock")
		places.exit_time = EXIT_TURN
		rise = TURN_HOLD
	else:
		places.twist_times[place] = plan.twist(place).seconds
	put_right.emit(place)


## The floor is as it is from now on. Whoever is in another look is back behind a blink.
func come_to_rest() -> void:
	if settled and look == Looks.NOW:
		return
	settled = true
	portals.clear()
	if look != Looks.NOW:
		_change_in_a_blink(func() -> void: _go_over(Looks.NOW))
	came_to_rest.emit()


## The player's feet have moved from there to where they are: maybe through a portal.
func _go_through(from: Vector2) -> void:
	if portals.is_empty():
		return
	var was := Vector3(from.x, from.y, eye().z)
	var here := Vector3(x, y, was.z)
	var now := Portal.look_after(look, portals, was, here)
	if now == look:
		return
	# Backwards or sideways one gets through one that hangs before a wall, too: it is gone then as well.
	portals = portals.filter(func(portal: Portal) -> bool:
		return portal.met_at(was, here) == INF or _leads_on(portal, portal.way() * signf(portal.seen_from(here).y), now))
	_go_through_to(now)


func _go_through_to(to_look: int) -> void:
	_go_over(to_look)
	_through = true
	if not _righted.is_empty():
		_learn("go")


func _go_over(to_look: int) -> void:
	if to_look == look:
		return
	var from := look
	look = to_look
	# What the player had before them in the other look is not what is before them now.
	aimed = aim()
	_shown = to_look
	look_changed.emit(from, to_look)


## The looks there are to be seen from here: 2 to each, added up.
func looks_in_sight() -> int:
	var seen := 1 << look
	for portal in portals_shown():
		if Vector2(portal.middle.x - x, portal.middle.y - y).length() < SEEN_FROM:
			seen |= 1 << portal.before | 1 << portal.behind
	return seen


## What the words in the notebook do, for a place as `is_right` names it: it is right altogether, in all looks. If the
## player has it before their eyes, the lamps blink. False, and nothing is changed, if the place is not wrong now or the
## player has not come upon it yet, and for the first corridor until the X-ray has been taught there. Words teach nothing
## of the X-ray, so its hints and its lesson are still to come.
func put_right_by_words(place: String) -> bool:
	if not can_be_put_right_by_words(place):
		return false
	var seen := aim() == place
	holding = false
	held = 0.0
	held_up = null
	if passages.has(place):
		_open_wall(place, false)
		return true
	sounded.emit(&"stick", 0.0)
	if seen and not calm:
		_blink = maxf(_blink, 0.16)
		lit = 0.02
	_make_right(place)
	return true


## Whether words can put a place right as things are: it is wrong now, and they have come upon it or have it before their
## eyes. The first place waits for the lesson of the X-ray. Only asks, changes nothing.
func can_be_put_right_by_words(place: String) -> bool:
	if done or not _wrong_now(place) or place == "crooked" and not learnt.has("lesson"):
		return false
	return aim() == place or _come_upon.has(place)


## Whether a place is wrong in the look the player is in, and can be put right as things are: a hotel room only while the player is
## in it, the exit only from the side of the well that has the gate.
func _wrong_now(place: String) -> bool:
	if not is_wrong_in(place, look):
		return false
	if places.walls.has(place):
		return places.walls[place] == Places.Side.WRONG and is_come_to(place)
	match place:
		"crooked", "turning":
			return places.twist_times[place] < 0.0
		"stretched":
			return room == place and (shell != null or places.room(place).stage == Places.Stage.SHUT and places.room(place).time > 1.0)
		"giant":
			return room == place and places.room(place).stage == Places.Stage.SHUT and places.room(place).tall > REACHED
		"road":
			return places.road == Places.Road.GONE and opened != place
		"upside":
			return places.upside == Places.Side.WRONG
		"doors":
			return places.doors == Places.Side.WRONG and opened != place
		"sunk":
			return places.sunk == Places.Side.WRONG and opened != place
		"narrow":
			return places.narrow == Places.Side.WRONG
		"exit":
			return across and at_gate() and places.exit_time < 0.0
	return false


## Nothing stands before a wall that an X-ray would have to go through first.
func is_come_to(place: String) -> bool:
	return not Plan.BEHIND_WALL.has(place) or is_right(Plan.BEHIND_WALL[place])


func _in_hall() -> bool:
	return room.is_empty() and not in_lobby and absf(x) < Plan.HALL_X and y > 0.0 and y < Plan.HALL_Y


## Whether the player is on the far side of the well, where the parapet has its gate: only there the exit can be entered.
func at_gate() -> bool:
	return room.is_empty() and not in_lobby and absf(x) < Plan.HALL_X and y > Plan.TOWER_Y


## The player is somewhere else for a while, in a film: nothing of this floor goes on.
func leave_alone() -> void:
	holding = false
	held = 0.0
	held_up = null
	glow = 0.0
	# Whoever has walked through the wall they were taught at has done all of it.
	if not opened.is_empty() and lesson.place == opened and not learnt.has("lesson"):
		lesson.skip()
		_learn("go")
		_learn("lesson")
		taught_for = 0.0
		sounded.emit(&"taught", 0.0)


## The wall of a passage gives way: what the X-ray showed behind it stays open until somebody has gone through and on.
func _open_wall(place: String, by_x_ray: bool) -> void:
	sounded.emit(&"stick", 0.0)
	_learn("x")
	_learn("hold")
	opened = place
	opening = gap_held_up(place) if by_x_ray else Plan.gap(Plan.WALL_GAP)
	aimed = ""
	wall_opened.emit(place)


## The wall is whole again.
func shut_wall() -> void:
	opened = ""
	opening = PackedVector2Array()


## The opening the X-ray holds up to the wall of a passage: a portal as large as the key's, or what the hands frame there if one gets
## through that. Corner by corner, x across the wall and y up.
func gap_held_up(place: String) -> PackedVector2Array:
	var found := PackedVector2Array()
	if by_hand:
		for corner in held_frame().on_wall(Plan.passage(place), 0.0):
			found.append(corner.clamp(Vector2(-Plan.HALF, 0.0), Vector2(Plan.HALF, Plan.CEILING)))
	gap_was_too_small = false
	if not found.is_empty():
		var within := _within_opening(found)
		if within.size.x >= FITS_PORTAL.x and within.size.y >= FITS_PORTAL.y and within.position.y + LETS_EYE < EYE_GETS.y and within.end.y - LETS_EYE > EYE_GETS.x:
			return PackedVector2Array([Vector2(within.position.x, within.end.y), within.end, Vector2(within.end.x, within.position.y), within.position])
		gap_was_too_small = true
	return Plan.gap(Portal.SIZE)


## What lies well within an opening whose edges may slant: x across the wall, y up.
static func _within_opening(corners: PackedVector2Array) -> Rect2:
	var from := Vector2(maxf(corners[0].x, corners[3].x), maxf(corners[2].y, corners[3].y))
	var to := Vector2(minf(corners[1].x, corners[2].x), minf(corners[0].y, corners[1].y))
	return Rect2((from + to) * 0.5 - (to - from).maxf(0.0) * 0.5, (to - from).maxf(0.0))


## How far to the left and to the right one gets through the opening behind which a film lies.
func opening_reach() -> Vector2:
	return _gets_through(opening)


static func _gets_through(corners: PackedVector2Array) -> Vector2:
	var within := _within_opening(corners)
	var middle := clampf(within.get_center().x, GETS_THROUGH - Plan.HALF, Plan.HALF - GETS_THROUGH)
	return Vector2(minf(within.position.x, middle - GETS_THROUGH), maxf(within.end.x, middle + GETS_THROUGH))


## Lets the player's eye go where an opening is, the nearer they come to it: the one that gives way to a film, or a portal that is
## not as high as they are. `feet` may be in the film behind it.
func stoop(delta: float, feet: Vector3) -> void:
	var goes := Vector3.ZERO
	if not opened.is_empty():
		goes = _stoops_to(Plan.passage(opened), opening, feet)
	for portal in portals:
		if goes == Vector3.ZERO and portal.size().y < Portal.SIZE.y and portal.other(look) != look:
			var large := portal.size()
			var ahead := portal.way()
			var stands := Transform3D(Basis(Vector3(ahead.y, -ahead.x, 0.0), Vector3(ahead.x, ahead.y, 0.0), Vector3.BACK), Vector3(portal.middle.x, portal.middle.y, 0.0))
			var low := portal.middle.z - large.y * 0.5
			goes = _stoops_to(stands, PackedVector2Array([
				Vector2(-large.x * 0.5, low + large.y), Vector2(large.x * 0.5, low + large.y), Vector2(large.x * 0.5, low), Vector2(-large.x * 0.5, low),
			]), feet)
	stooping = stooping.lerp(goes, 1.0 - exp(-STOOPS * delta))
	if goes == Vector3.ZERO and stooping.length() < 0.0005:
		stooping = Vector3.ZERO


## How far the eye goes from where it is to get through an opening in an upright plane.
static func _stoops_to(wall: Transform3D, corners: PackedVector2Array, feet: Vector3) -> Vector3:
	var off := wall.affine_inverse() * feet
	if absf(off.x) > Plan.HALF:
		return Vector3.ZERO
	var within := _within_opening(corners)
	within = within.grow(-minf(LETS_EYE, minf(within.size.x, within.size.y) * 0.5))
	var to := Vector2(off.x, Plan.EYE).clamp(within.position, within.end) - Vector2(off.x, Plan.EYE)
	return wall.basis * Vector3(to.x, 0.0, to.y) * smoothstep(STOOPS_FROM + STOOPS_SOONER * to.length(), STOOPS_BY, absf(off.y))


## A passage's place has turned wrong, and nobody has gone up by it yet.
func is_wrong(place: String) -> bool:
	match place:
		"road":
			return places.road == Places.Road.GONE
		"sunk":
			return places.sunk == Places.Side.WRONG
	return places.doors == Places.Side.WRONG


## The passage whose wall the player stands before in its straight corridor, if it is not behind them yet, or "".
func before_wall() -> String:
	if done or not room.is_empty() or in_lobby:
		return ""
	for place in passages:
		if not is_wrong(place):
			continue
		var wall := Plan.passage(place)
		var off := wall.affine_inverse() * Vector3(x, y, 0.0)
		if not Plan.BEFORE_WALL.has_point(Vector2(off.x, off.y)):
			continue
		var before := wall * Vector3(0.0, -0.4, 0.0)
		if off.y > -0.8 or has_sight_of(Vector2(before.x, before.y)):
			return place
	return ""


## Whether the middle of the frame looks at the wall of a passage.
func _meets_wall(place: String) -> bool:
	var seen := view()
	var middle := frame.get_center() * 2.0 - Vector2.ONE
	var reach := tan(deg_to_rad(fov * 0.5))
	var to_wall := Plan.passage(place).affine_inverse()
	var from := to_wall * eye()
	var way := to_wall.basis * (seen.z + seen.x * middle.x * reach * aspect - seen.y * middle.y * reach)
	if way.y < 0.05 * way.length() or from.y > -0.2:
		return false
	var met := from + way * (-from.y / way.y)
	return absf(met.x) < 0.95 and met.z > -0.1 and met.z < 2.3


## What the hands frame in the picture, as it goes on ahead of the eye.
func held_frame() -> Frame:
	var looks := view()
	return Frame.seen_from(Transform3D(Basis(looks.x, looks.y, -looks.z), eye()) * sway, frame, fov, aspect)


func _exit_is_open() -> bool:
	return places.exit_time >= EXIT_TURN


static func _is_place(id: String) -> bool:
	return STARTS.has(id) and id != "maze" or Plan.WALLED.has(id)


## Turns a place right altogether, at once, in every look: words do that.
func _make_right(place: String) -> void:
	fixed_count += 1
	_visits.clear()
	if place in TURNS_ROUND:
		come_to_rest()
	match place:
		"stretched":
			_line_up_room(place)
			shell = null
			_settle = 0.6
		"giant":
			places.room(place).stage = Places.Stage.RIGHT
			places.room(place).tall = 1.0
		"road":
			places.road = Places.Road.BACK
			_tell("map_changed")
		"crooked", "turning":
			places.twist_times[place] = 99.0
		"upside":
			places.upside = Places.Side.RIGHT
		"doors":
			places.doors = Places.Side.RIGHT
		"narrow":
			places.narrow = Places.Side.RIGHT
		"first_wall", "second_wall", "third_wall":
			places.walls[place] = Places.Side.RIGHT
			_tell("map_changed")
		"exit":
			# From where the X-ray has left it.
			places.exit_time = maxf(places.exit_time, pulled["exit"] * EXIT_TURN)
			rise = maxf(rise, 0.0)
	put_right.emit(place)


## A room that has grown is its own size in other looks, and the player stands in that as they stand in the grown one, which goes on
## standing round them (`shell`). Whoever has gone farther in it than the right one reaches takes the right one along when they
## raise the X-ray again; the portals that hung in it are gone then.
func _line_up_room(id: String) -> void:
	var state := places.room(id)
	var here := plan.room(id)
	if shell == null:
		shell = state.copy()
		shell.near_door = 0.0
		shell.far_door = 0.0
		if state.full:
			_tell("locating", false)
		state.size = 1.0
		state.shift_x = 0.0
		state.shift_y = 0.0
		state.stage = Places.Stage.RIGHT
	elif absf(x - here.x) < here.half_width and y > here.front and y < here.back:
		return
	portals = portals.filter(func(portal: Portal) -> bool:
		return absf(portal.middle.x - here.x) > here.half_width or portal.middle.y < here.near or portal.middle.y > here.far)
	var to_y := (y - shell.shift_y) / shell.size
	shell.shift_y += to_y - y
	y = to_y


## The portals: they open, and whoever walks at one from a little beside it is led into it. One that hangs before a wall has nothing behind
## it to go to: whoever walks up to that is in what it shows where they stand, and it is gone.
func _advance_portals(delta: float, walks_on: bool, ways: PackedFloat64Array) -> void:
	if held_up != null:
		held_up.age += delta
	for portal in portals:
		portal.age += delta
		portal.hung += delta
	if not walks_on or holding or portals.is_empty():
		return
	var looks := Vector2(-sin(yaw), cos(yaw))
	for index in range(portals.size() - 1, -1, -1):
		var portal := portals[index]
		if portal.other(look) == look:
			continue
		var off := portal.seen_from(Vector3(x, y, portal.middle.z))
		var ahead := -off.y * signf(looks.dot(portal.way()))
		if ahead < 0.0 or ahead > LED_IN_FROM.y or absf(looks.dot(portal.way())) < 0.7:
			continue
		if ahead < GOES_OVER and absf(off.x) < portal.right.length() and not _leads_on(portal, portal.way() * -signf(off.y), portal.other(look)) \
				and _free(x, y, _own_ways(portal.other(look))):
			portals.erase(portal)
			_go_through_to(portal.other(look))
			return
		var most := maxf(portal.right.length() - THROUGH, 0.05)
		var by := clampf(off.x, -most, most) - off.x
		if by == 0.0 or absf(by) > LED_IN_FROM.x:
			continue
		var to_right := portal.right.normalized()
		var led := Vector2(x, y) + Vector2(to_right.x, to_right.y) * by * (1.0 - exp(-delta * 5.0))
		if _free(led.x, led.y, ways):
			x = led.x
			y = led.y
		return


# ---- the lesson --------------------------------------------------------------------------------------------------------

## Tells the lesson how the player stands to the place it is taught at: the first wrong one they come to, or another one
## if they have turned their back on that.
func _advance_lesson(delta: float, stands: bool, still: bool) -> void:
	if taught_for >= 0.0:
		taught_for += delta
	if learnt.has("lesson"):
		return
	var place := lesson.place
	if not lesson.shown and _is_place(aimed) and aimed != place \
			and (holding or _aimed_for > LESSON_WAITS or _way_to(aimed).length() < LESSON_FROM):
		place = aimed
	if place.is_empty():
		return
	# A wall that has given way is not put right, but whoever is taught there has only to walk on.
	var gives_way := opened == place
	var hangs := _righted == place and _portal != null and portals.has(_portal)
	var right := is_right(place) or gives_way or hangs
	if right and _righted != place and not gives_way:
		# Walked out of, not put right: it has nothing to teach any more.
		lesson.leave()
		return
	var way := _way_to(place)
	var sight := Lesson.Sight.new()
	sight.place = place
	sight.near = way.length() < LESSON_KEEPS and (place != "exit" or at_gate())
	sight.seen = _before_eyes(place, way)
	sight.stands = stands
	sight.still = still
	sight.holding = holding
	sight.framed = holding and aimed == place and (held_up != null or not goal.is_empty())
	sight.held = held
	sight.right = right
	sight.lies = gives_way or hangs and not _through
	sight.through = right and _through and not gives_way
	sight.inside = _stands_in(place)
	var before := lesson.steps_done
	lesson.advance(delta, sight)
	if lesson.done:
		_learn("lesson")
		taught_for = 0.0
		sounded.emit(&"taught", 0.0)
	elif lesson.steps_done > before:
		sounded.emit(&"step", lesson.steps_done)


## The outline of what the lesson is about as the player sees it, upper left, upper right, lower right, lower left: the
## corridor's mouth, the exit, or what the frame that lies there shows of it. None while they are in the middle of it.
func lesson_outline() -> PackedVector3Array:
	if lesson.place.is_empty():
		return PackedVector3Array()
	if opened == lesson.place or lesson.place == "sunk":
		var wall := Plan.passage(lesson.place)
		var outline := PackedVector3Array()
		for corner in opening if opened == lesson.place else Plan.gap(Plan.WALL_GAP):
			outline.append(wall * Vector3(corner.x, 0.0, corner.y))
		return outline
	if _portal != null and _portal.place == lesson.place and portals.has(_portal):
		return _portal.corners() if not _through else PackedVector3Array()
	if _stands_in(lesson.place):
		return PackedVector3Array()
	if lesson.place == "exit":
		# The tower turns: its outline is taken as a pillar's, square to whoever looks at it.
		var tower := Vector2(0.0, Plan.TOWER_Y)
		var towards := Vector2(x, y).direction_to(tower)
		var side := Vector2(towards.y, -towards.x) * Plan.TOWER_HALF * TOWER_WIDER
		var before := tower - towards * Plan.TOWER_HALF
		return _upright(before - side, before + side, Plan.HALL_CEILING)
	if not OWN_GROUND.has(lesson.place):
		return PackedVector3Array()
	var middle := _nearest_mouth(lesson.place)
	var inwards := _into(lesson.place, middle)
	var to_right := Vector2(inwards.y, -inwards.x)
	to_right *= Plan.HALF
	return _upright(middle - to_right, middle + to_right, Plan.CEILING)


static func _upright(left: Vector2, right: Vector2, high: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(left.x, left.y, high), Vector3(right.x, right.y, high), Vector3(right.x, right.y, 0.0), Vector3(left.x, left.y, 0.0),
	])


## Where a place lies in the picture as the swaying eye has it, 0 to 1 from the upper left corner; z is how far ahead,
## below zero behind the eye.
func on_screen(place: Vector3) -> Vector3:
	var looks := view()
	var here := (Transform3D(Basis(looks.x, looks.y, -looks.z), eye()) * sway).affine_inverse() * place
	var ahead := -here.z
	var reach := maxf(absf(ahead), 0.001) * tan(deg_to_rad(fov * 0.5))
	return Vector3(0.5 + here.x / (reach * aspect) * 0.5, 0.5 - here.y / reach * 0.5, ahead)


func _stands_in(place: String) -> bool:
	if place == "exit":
		return absf(x) < 0.6 and y < Plan.WELL_FAR
	return room == place if not OWN_GROUND.has(place) else plan.ground(x, y) == OWN_GROUND[place]


func _nearest_mouth(place: String) -> Vector2:
	var mouths := plan.ends(place)
	var me := Vector2(x, y)
	return mouths[0] if mouths[0].distance_to(me) <= mouths[1].distance_to(me) else mouths[1]


## The way into a corridor from one of its mouths.
func _into(place: String, mouth: Vector2) -> Vector2:
	var mouths := plan.ends(place)
	return mouth.direction_to(mouths[1] if mouth == mouths[0] else mouths[0])


## From the player to where a wrong place begins; nothing for whoever is in it.
func _way_to(place: String) -> Vector2:
	if _stands_in(place):
		return Vector2.ZERO
	if place == "exit":
		return Vector2(-x, Plan.WELL_FAR + Plan.PARAPET * 0.5 - y)
	if place == "sunk":
		var wall := Plan.passage(place).origin
		return Vector2(wall.x - x, wall.y - y)
	return _nearest_mouth(place) - Vector2(x, y) if OWN_GROUND.has(place) else Vector2(INF, INF)


## Whether a wrong place is before the player's eyes, with nothing in between.
func _before_eyes(place: String, way: Vector2) -> bool:
	if way == Vector2.ZERO:
		return true
	var far := way.length()
	if not is_finite(far):
		return false
	var looks := Vector2(-sin(yaw), cos(yaw))
	if far < AT_THE_MOUTH and OWN_GROUND.has(place):
		return looks.dot(_into(place, _nearest_mouth(place))) > 0.5
	if looks.dot(way) < 0.6 * far:
		return false
	var me := Vector2(x, y)
	return plan.in_sight(me, me + way * maxf(0.0, 1.0 - 0.2 / far), _clear_ground())


# ---- walking -----------------------------------------------------------------------------------------------------------

## The parts of the floor that never change, as rectangles the body's middle can be in: x0, y0, x1, y1, one after another.
func _lay_ways() -> void:
	var body := Plan.BODY
	var side := Plan.HALF - body
	var well := Plan.WELL_X + Plan.PARAPET + body
	var hall := Plan.HALL_X - body
	var first := Plan.at(Plan.WAY[0])
	_fixed_ways.append_array([
		-hall, body, hall, Plan.WELL_NEAR - Plan.PARAPET - body,
		-hall, Plan.WELL_FAR + Plan.PARAPET + body, hall, Plan.HALL_Y - body,
		well, body, hall, Plan.HALL_Y - body,
		-hall, body, -well, Plan.HALL_Y - body,
		-Plan.HALL_X - 0.62 + body, Plan.LEFT_WAY_Y - side, -hall + 0.1, Plan.LEFT_WAY_Y + side,
		-10.2 - side, Plan.LEFT_WAY_Y - side, -Plan.HALL_X - 0.65 - body, Plan.LEFT_WAY_Y + side,
		first.x - side, first.y - side, first.x + side, first.y + side,
	])
	for off_map: Array in Plan.OFF_THE_MAP:
		var inside: Rect2 = (off_map[0] as Rect2).grow(-body)
		var opens: Rect2 = off_map[1]
		_fixed_ways.append_array([
			inside.position.x, inside.position.y, inside.end.x, inside.end.y,
			opens.position.x - body - 0.1, opens.position.y + body, opens.end.x + body + 0.1, opens.end.y - body,
		])
	for lane in plan.corridors:
		if lane.kind in ["plain", "upside", "doors"]:
			var box := _lane_box(lane)
			if lane.id == "beside_door":
				box[0] = Plan.DOOR_X + body
			if not lane.walls.is_empty():
				_walled_lanes.append(lane)
			elif lane.id != Plan.AFTER_SUNK:
				_fixed_ways.append_array(box)
	for side_x: float in [-1.0, 1.0]:
		for column_y: float in [Plan.WELL_NEAR - 0.13, Plan.WELL_FAR + 0.13]:
			_columns.append(Vector3(side_x * (Plan.WELL_X + 0.08), column_y, COLUMN_REACH))
	for row: Array in Plan.LANDMARKS:
		var stands_out: float = row[4]
		if stands_out <= 0.0:
			continue
		var at := Plan.at(Vector2i(row[1], row[2]))
		var near := placed(at, row[3], -0.5, Plan.HALF - stands_out)
		var far := placed(at, row[3], 0.5, 0.9)
		_blocks[Rect2(near, Vector2.ZERO).expand(far).grow(0.18)] = -Plan.HEADINGS[row[3]]
	# Round what stands in a corner nobody is led, nor round what is a wall itself. A statue has no corner where a corridor
	# goes on to its right.
	for row: Array in Plan.STATUES:
		var goes_on := plan.leaving(Vector2i(row[1], row[2]), 1) != null
		_blocks[Rect2(Plan.statue(row), Vector2.ZERO).grow(0.13 + 0.18)] = -Plan.HEADINGS[2 * int(row[3])] if goes_on else Vector2.ZERO
	for off_map: Array in Plan.OFF_THE_MAP:
		for wall: Rect2 in off_map[2]:
			_blocks[wall.grow(body)] = Vector2.ZERO
	_blocks[Rect2(Plan.PILLAR_CHAIR, Vector2.ZERO).grow(CHAIR_REACH)] = Vector2.ZERO
	_blocks[Plan.LOBBY_BOX.grow(LOBBY_BODY - 0.01)] = Vector2.ZERO


func _lane_box(lane: Plan.Corridor) -> PackedFloat64Array:
	var side := Plan.HALF - Plan.BODY
	return PackedFloat64Array([
		Plan.cell_x(mini(lane.from_cell.x, lane.to_cell.x)) - side, Plan.cell_y(mini(lane.from_cell.y, lane.to_cell.y)) - side,
		Plan.cell_x(maxi(lane.from_cell.x, lane.to_cell.x)) + side, Plan.cell_y(maxi(lane.from_cell.y, lane.to_cell.y)) + side,
	])


## A corridor piece by piece, as far as the walls that stand in it now let one go.
func _between_walls(lane: Plan.Corridor) -> PackedFloat64Array:
	var box := _lane_box(lane)
	var axis := 1 if lane.along_y else 0
	var stands: Array[Vector2] = []
	for id in lane.walls:
		if _wall_stands(id):
			var wall := plan.extents(id)
			stands.append(Vector2(wall.position[axis] - Plan.BODY, wall.end[axis] + Plan.BODY))
	stands.sort()
	stands.append(Vector2(box[axis + 2], INF))
	var found := PackedFloat64Array()
	var from := box[axis]
	for wall in stands:
		if wall.x > from:
			var part := box.duplicate()
			part[axis] = from
			part[axis + 2] = wall.x
			found.append_array(part)
		from = wall.y
	return found


## Whether one of the walls across a corridor is there, in the look the player is in.
func _wall_stands(id: String) -> bool:
	return not is_right(id) if places.walls.has(id) else places.sunk != Places.Side.UNTOUCHED


## A place seen from another one that faces `heading` (an index of Plan.HEADINGS): so far to its right, so far ahead.
static func placed(at: Vector2, heading: int, to_right: float, ahead: float) -> Vector2:
	var way: Vector2 = Plan.HEADINGS[heading]
	return at + Vector2(way.y, -way.x) * to_right + way * ahead


## Where the body can be now, wherever it is, in the look it is in.
func _ways() -> PackedFloat64Array:
	return _own_ways(look) + _portal_ways()


## The same without what portals let through, for any look.
func _own_ways(in_look: int) -> PackedFloat64Array:
	var now := look
	look = in_look
	var ways := _lie_open()
	look = now
	return ways


func _lie_open() -> PackedFloat64Array:
	var body := Plan.BODY
	var ways := PackedFloat64Array()
	if not room.is_empty():
		ways.append_array(_room_ways(plan.room(room), shell if shell != null and is_wrong_in(room, look) else places.room(room)))
		return ways
	if lobby_door > FITS:
		ways.append_array([LOBBY_WAY.position.x, LOBBY_WAY.position.y, LOBBY_WAY.end.x, LOBBY_WAY.end.y])
	if in_lobby:
		var inside := Plan.LOBBY.grow(-LOBBY_BODY)
		ways.append_array([inside.position.x, inside.position.y, inside.end.x, inside.end.y])
		return ways
	ways.append_array(_fixed_ways)
	for here in plan.rooms:
		var state := places.room(here.id)
		if state.near_door > 0.6:
			ways.append_array([here.x - 0.26, here.near - 0.5, here.x + 0.26, here.near + 0.3])
		if state.far_door > 0.6:
			ways.append_array([here.x - 0.26, here.far - 0.3, here.x + 0.26, here.far + 0.5])
	if not is_right("narrow"):
		var narrow_x := Plan.cell_x(plan.corridor("narrow").from_cell.x)
		ways.append_array([narrow_x - 0.3, 7.65, narrow_x + 0.3, 10.55])
	else:
		ways.append_array(_right_ways("narrow"))
	if not places.road_is_gone():
		ways.append_array(_right_ways("road"))
	for id: String in ["crooked", "turning"]:
		if is_right(id):
			ways.append_array(_right_ways(id))
	for lane in _walled_lanes:
		ways.append_array(_between_walls(lane))
	var after_sunk := _lane_box(plan.corridor(Plan.AFTER_SUNK))
	if places.sunk == Places.Side.PASSED:
		after_sunk[1] = Plan.passage("sunk", true).origin.y + body
	ways.append_array(after_sunk)
	if not places.doors_are_shut():
		ways.append_array(_right_ways("doors"))
	if not opened.is_empty():
		var reach := opening_reach()
		ways.append_array(_through_wall(Plan.passage(opened), reach.x + THROUGH, reach.y - THROUGH, -1.0, 0.5))
	if not door_open.is_empty():
		var half := Plan.DOOR_GAP.x * 0.5 - THROUGH
		ways.append_array(_through_wall(Plan.passage(door_open, true), -half, half, -0.5, 1.0))
	if places.exit_time >= EXIT_TURN:
		ways.append_array(_right_ways("exit"))
	return ways


## What stops the player in this look may stand close behind a portal and not be there in the other one: as far as through it the body
## gets anyway, if it can stand there.
func _portal_ways() -> PackedFloat64Array:
	var ways := PackedFloat64Array()
	for portal in portals:
		var at := Vector2(portal.middle.x, portal.middle.y)
		var way := portal.way()
		if portal.other(look) == look or at.distance_to(Vector2(x, y)) > 2.0 or maxf(absf(way.x), absf(way.y)) < 0.9999:
			continue
		if not _leads_on(portal, way * (1.0 if way.dot(at - Vector2(x, y)) > 0.0 else -1.0), portal.other(look)):
			continue
		var aside := Vector2(way.y, -way.x) * maxf(portal.size().x * 0.5 - Plan.BODY, 0.05)
		var corners := Rect2(at - way * COMES_THROUGH.x - aside, Vector2.ZERO).expand(at + way * COMES_THROUGH.y + aside)
		ways.append_array([corners.position.x, corners.position.y, corners.end.x, corners.end.y])
	return ways


## Where the body can be once a place is as it should be.
func _right_ways(place: String) -> PackedFloat64Array:
	var body := Plan.BODY
	match place:
		"narrow":
			var middle := Plan.cell_x(plan.corridor(place).from_cell.x)
			return PackedFloat64Array([middle - Plan.HALF + body, 7.65, middle + Plan.HALF - body, 13.55 - body])
		"road", "crooked":
			return _lane_box(plan.corridor(place))
		"turning":
			var box := _lane_box(plan.corridor(place))
			box[1] = Plan.HALL_Y - body - 0.1
			return box
		"doors":
			return PackedFloat64Array([Plan.DOOR_X - 0.6, Plan.DOOR_Y - 0.26, Plan.DOOR_X + body + 0.3, Plan.DOOR_Y + 0.26])
		"exit":
			var tower_near := Plan.TOWER_Y - Plan.TOWER_HALF
			var tower_far := Plan.TOWER_Y + Plan.TOWER_HALF
			return PackedFloat64Array([
				-0.38, tower_far - 0.1, 0.38, Plan.WELL_FAR + Plan.PARAPET + body + 0.1,
				-0.24, tower_far - 0.6, 0.24, tower_far + 0.1,
				-0.45, tower_near + 0.55, 0.45, tower_far - 0.5,
			])
	return PackedFloat64Array()


static func _in_ways(at: Vector2, ways: PackedFloat64Array) -> bool:
	for i in range(0, ways.size(), 4):
		if at.x >= ways[i] and at.x <= ways[i + 2] and at.y >= ways[i + 1] and at.y <= ways[i + 3]:
			return true
	return false


## The free way through an opening: to each side of its middle, and from so far before it to so far behind it.
func _through_wall(way: Transform3D, left: float, right: float, from: float, to: float) -> PackedFloat64Array:
	var a := way * Vector3(left, from, 0.0)
	var b := way * Vector3(right, to, 0.0)
	return PackedFloat64Array([minf(a.x, b.x), minf(a.y, b.y), maxf(a.x, b.x), maxf(a.y, b.y)])


func _room_ways(here: Plan.Room, state: Places.RoomState) -> PackedFloat64Array:
	var ways := PackedFloat64Array()
	var body := Plan.BODY
	var giant := here.id == "giant"
	var across_size := state.size if giant else 1.0
	var across_shift := state.shift_x if giant else 0.0
	var as_drawn := plan.rooms[0]
	var to_x := here.x - as_drawn.x
	var to_y := here.near - as_drawn.near
	for way: Array in ROOM_WAYS:
		ways.append_array([
			across_shift + across_size * (float(way[0]) + to_x) + body, state.shift_y + state.size * (float(way[1]) + to_y) + body,
			across_shift + across_size * (float(way[2]) + to_x) - body, state.shift_y + state.size * (float(way[3]) + to_y) - body,
		])
	if state.near_door > 0.6:
		ways.append_array([
			here.x - 0.26, state.shift_y + state.size * here.near - 0.5,
			here.x + 0.26, state.shift_y + state.size * (here.near + 0.15) + body + 0.1,
		])
	if state.far_door > 0.6:
		ways.append_array([
			here.x - 0.26, state.shift_y + state.size * (here.far - 0.15) - body - 0.1,
			here.x + 0.26, state.shift_y + state.size * here.far + 0.5,
		])
	return ways


func _free(at_x: float, at_y: float, ways: PackedFloat64Array) -> bool:
	var at := Vector2(at_x, at_y)
	if room.is_empty():
		for column in _columns:
			if at.distance_squared_to(Vector2(column.x, column.y)) < column.z * column.z:
				return false
		if not cart_upstairs and at.distance_squared_to(CART) < CART_REACH * CART_REACH:
			return false
		if lobby_door > 0.0 and LOBBY_LEAF_KEEPS.has_point(at):
			return false
		for block in _blocks:
			if block.has_point(at):
				return false
	return _in_ways(at, ways)


## The room is its own size again and its furniture closer: whoever stands in it now steps aside.
func _nudge(share: float) -> void:
	var ways := _ways()
	if _free(x, y, ways):
		return
	var nearest := INF
	var to_x := x
	var to_y := y
	for i in range(0, ways.size(), 4):
		if ways[i + 2] < ways[i] or ways[i + 3] < ways[i + 1]:
			continue
		var at_x := clampf(x, ways[i], ways[i + 2])
		var at_y := clampf(y, ways[i + 1], ways[i + 3])
		var off := Vector2(at_x - x, at_y - y).length()
		if off < nearest:
			nearest = off
			to_x = at_x
			to_y = at_y
	x += (to_x - x) * share
	y += (to_y - y) * share


# ---- what is seen ------------------------------------------------------------------------------------------------------

## What is wrong in the frame: five looks go out from it over the plan, and whichever wrong place they meet it is. A passage
## is only met in its own corridor, by looking at the wall itself.
func aim() -> String:
	var wall := before_wall()
	if not wall.is_empty():
		return wall if opened != wall and _meets_wall(wall) else ""
	var met := _aim_round()
	return "" if passages.has(met) else met


func _aim_round() -> String:
	if not room.is_empty():
		return room if _wrong_now(room) else ""
	var here := plan.ground(x, y)
	if here == Plan.Ground.UPSIDE and _wrong_now("upside"):
		return "upside"
	if here == Plan.Ground.DOORS and _wrong_now("doors"):
		return "doors"
	if absf(pitch) > 0.62:
		return ""
	var met := {}
	var middle := ""
	var reach := tan(deg_to_rad(fov * 0.5))
	for ray in range(-2, 3):
		var angle := yaw - atan(ray * 0.17 * aspect * reach)
		var found := _met(-sin(angle), cos(angle))
		if found.is_empty():
			continue
		met[found] = int(met.get(found, 0)) + 1
		if ray == 0:
			middle = found
	if not middle.is_empty():
		return middle
	for found: String in met:
		if met[found] > 1:
			return found
	return ""


func _met(way_x: float, way_y: float) -> String:
	var far := 0.2
	while far < 13.0:
		var at_x := x + way_x * far
		var at_y := y + way_y * far
		if Vector2(at_x, at_y - Plan.TOWER_Y).length() < 1.5 and _wrong_now("exit"):
			return "exit"
		match plan.ground(at_x, at_y):
			Plan.Ground.WALL:
				return ""
			Plan.Ground.VANISHING:
				if _wrong_now("road"):
					return "road" if far < 7.0 else ""
			Plan.Ground.CROOKED:
				if _wrong_now("crooked"):
					return "crooked"
			Plan.Ground.TURNING:
				if _wrong_now("turning"):
					return "turning"
			Plan.Ground.NARROWING:
				if _wrong_now("narrow") and far < 8.0:
					return "narrow"
			Plan.Ground.UPSIDE:
				if _wrong_now("upside") and far < 8.0:
					return "upside"
			Plan.Ground.DOORS:
				if _wrong_now("doors") and far < 8.0:
					return "doors"
			Plan.Ground.FIRST_WALL, Plan.Ground.SECOND_WALL, Plan.Ground.THIRD_WALL:
				var wall: String = OWN_GROUND.find_key(plan.ground(at_x, at_y))
				if _wrong_now(wall):
					return wall if far < 8.0 else ""
				if _wall_stands(wall):
					return ""
			Plan.Ground.BESIDE_SUNK:
				if places.sunk != Places.Side.UNTOUCHED:
					return ""
			Plan.Ground.WELL:
				if not across:
					return ""
			Plan.Ground.LOBBY_DOOR:
				if lobby_door < FITS:
					return ""
		far += 0.15
	return ""


## The sign in front of the player that they can read, or -1.
func sign_ahead() -> int:
	if not room.is_empty() and not (places.room(room).plain() and places.room(room).ajar()):
		return -1
	var best := -1
	var nearest := SIGN_FAR_HELD if holding else SIGN_FAR
	for index in Plan.SIGNS.size():
		var at := sign_place(index)
		var way := Vector2(at.x - x, at.y - y)
		var off := way.length()
		if off > nearest or off < 0.5 or way.dot(Plan.HEADINGS[Plan.SIGNS[index][2]]) < 0.4 * off:
			continue
		if _in_view(at) == 0 or not _sees(at):
			continue
		nearest = off
		best = index
	return best


func sign_lies(index: int) -> bool:
	return index >= 0 and Plan.SIGNS[index][3] != Plan.SIGNS[index][4] and not signs_right.has(index) and is_wrong_in("signs", look)


## Where a sign points now, where it lies or (`truly`) in the looks in which it does not: "left", "right" or "ahead". The one
## before the sunken door knows that the way goes on through its wall.
func sign_points(index: int, truly: bool) -> String:
	if places.sunk == Places.Side.WRONG and Plan.is_before_sunk(index):
		return "ahead"
	return Plan.SIGNS[index][3 if truly or signs_right.has(index) else 4]


## Where the lamp of a sign is in the look that the maze has now: just before its wall.
func sign_place(index: int) -> Vector3:
	return Plan.sign_at(index, sign_points(index, not is_wrong_in("signs", look))) * Vector3(0.0, -0.05, 0.0)


func _sees(at: Vector3) -> bool:
	return has_sight_of(Vector2(at.x, at.y))


## Whether nothing of the maze stands between the player and a place, wherever they look.
func has_sight_of(at: Vector2) -> bool:
	return plan.in_sight(Vector2(x, y), at, _clear_ground())


## The kinds of ground a look goes through now, a bit for each.
func _clear_ground() -> int:
	if not room.is_empty():
		var own := 1 << (Plan.Ground.STRETCHED if room == "stretched" else Plan.Ground.GIANT)
		return own | (1 << Plan.Ground.ROAD) if places.room(room).plain() and shell == null else own
	var clear := 1 << Plan.Ground.ROAD | 1 << Plan.Ground.WELL | 1 << Plan.Ground.GRILLE | 1 << Plan.Ground.NARROWING \
			| 1 << Plan.Ground.UPSIDE | 1 << Plan.Ground.DOORS | 1 << Plan.Ground.UNMAPPED
	if lobby_door > FITS:
		clear |= 1 << Plan.Ground.LOBBY_DOOR
	if not places.doors_are_shut():
		clear |= 1 << Plan.Ground.THE_DOOR
	if not places.road_is_gone():
		clear |= 1 << Plan.Ground.VANISHING
	if places.sunk == Places.Side.UNTOUCHED:
		clear |= 1 << Plan.Ground.BESIDE_SUNK
	for wall: String in places.walls:
		if is_right(wall):
			clear |= 1 << (OWN_GROUND[wall] as int)
	if places.sunk != Places.Side.PASSED:
		clear |= 1 << Plan.Ground.BEHIND_SUNK
	if is_right("crooked"):
		clear |= 1 << Plan.Ground.CROOKED
	if is_right("turning"):
		clear |= 1 << Plan.Ground.TURNING
	if places.room("stretched").ajar():
		clear |= 1 << Plan.Ground.STRETCHED
	if places.room("giant").ajar():
		clear |= 1 << Plan.Ground.GIANT
	return clear


## What the phone's map gains from a place. It knows nothing of the empty room, and of the lobby only what is not the hall.
func _look(from_x: float, from_y: float) -> void:
	if plan.ground(from_x, from_y) != Plan.Ground.UNMAPPED:
		map.look(maxf(from_x, Plan.LOBBY_GROUND + 0.1) if in_lobby else from_x, from_y, _clear_ground() & ~(1 << Plan.Ground.UNMAPPED))


## The view's axes on the plan: x to the right, y up, z ahead.
func view() -> Basis:
	return Basis(
		Vector3(cos(yaw), sin(yaw), 0.0),
		Vector3(sin(yaw) * sin(pitch), -cos(yaw) * sin(pitch), cos(pitch)),
		Vector3(-sin(yaw) * cos(pitch), cos(yaw) * cos(pitch), sin(pitch)),
	)


## 0 out of view, 1 in view, 2 inside the frame.
func _in_view(place: Vector3) -> int:
	var view := view()
	var way := place - eye()
	var off := way.dot(view.z)
	if off <= 0.0:
		return 0
	var reach := tan(deg_to_rad(fov * 0.5))
	var on_screen := Vector2(way.dot(view.x) / (off * reach * aspect), way.dot(view.y) / (off * reach))
	if absf(on_screen.x) > 1.0 or absf(on_screen.y) > 1.0:
		return 0
	return 2 if frame.has_point(Vector2(on_screen.x + 1.0, 1.0 - on_screen.y) * 0.5) else 1


func _learn(what: String) -> void:
	if not learnt.has(what):
		learnt[what] = true
		learned.emit(what)


func _tell(what: String, shakes: bool = true) -> void:
	if not has_phone:
		return
	phone_says = what
	_says_time = 3.2
	if shakes:
		sounded.emit(&"buzz", 0.0)
		buzzed.emit()


static func ease_in_out(at: float) -> float:
	at = clampf(at, 0.0, 1.0)
	return 4.0 * at * at * at if at < 0.5 else 1.0 - pow(-2.0 * at + 2.0, 3.0) * 0.5


## A motor's way: it moves at once, runs evenly and comes to rest gently.
static func comes_round(at: float) -> float:
	const GATHERS := 0.16
	const SLOWS := 0.28
	const RUNS := 1.0 / (1.0 - (GATHERS + SLOWS) * 0.5)
	at = clampf(at, 0.0, 1.0)
	if at < GATHERS:
		return RUNS * at * at * 0.5 / GATHERS
	if at > 1.0 - SLOWS:
		return 1.0 - RUNS * (1.0 - at) * (1.0 - at) * 0.5 / SLOWS
	return RUNS * (at - GATHERS * 0.5)


# ---- hints -------------------------------------------------------------------------------------------------------------

## Which key to show, or "": move, take, x, over (one more X-ray), sign, phone, keep (still), aim (at something), go (in). What has never been
## done is taught at once, what has been done is only recalled after a long time stuck. The X-ray itself is taught by the
## lesson, and while that is on the screen nothing else is said.
func hint() -> StringName:
	if done or lesson.shown:
		return &""
	if not learnt.has("walk") and time > 1.0:
		return &"move"
	if not holding and _aimed_for < 9.0 and phone_in_reach():
		return &"take"
	if not holding and not _through and not learnt.has("go") and _lies_before_eyes():
		return &"go"
	if holding:
		return _hint_while_holding()
	if not opened.is_empty() and idle > OPEN_SAID:
		return &"go"
	if learnt.has("lesson") and not aimed.is_empty() and aimed != "narrow" and aimed != _righted and _aimed_for > _patience():
		return &"over" if Plan.BEHIND_WALL.has(aimed) else &"x"
	if sign_lies(_sign):
		var been := int(_visits.get(Vector2i(Plan.SIGNS[_sign][0], Plan.SIGNS[_sign][1]), 0))
		if (been > 2 and _sign_time > 1.5) if learnt.has("sign") else _sign_time > (0.4 if been > 1 else 4.0):
			return &"sign"
	if places.road == Places.Road.GONE and has_phone and not learnt.has("map") and places.road_time > 7.0:
		return &"phone"
	return &""


func _hint_while_holding() -> StringName:
	if not aimed.is_empty():
		if _slip > 0.5:
			return &"keep"
		if held_up != null and held_up.age > 0.8 and not is_right_in(aimed, held_up.behind):
			return &"another"
		return &"wall" if passages.has(aimed) and not learnt.has("another") else &""
	# From here the exit cannot be put right: the line says where to go.
	if _behind_time > 0.0:
		return &""
	if places.road == Places.Road.GONE and has_phone and _asked < 4.0:
		return &""
	return &"aim" if _off > (3.0 if learnt.has("hold") else 1.2) else &""


## The portal that hangs before what is wrong does so for a moment already, near enough, and nobody has gone through.
func _lies_before_eyes() -> bool:
	return _portal != null and _portal.hung > 1.2 and Vector2(_portal.middle.x - x, _portal.middle.y - y).length() < LESSON_FROM


## How long something wrong is in front of the player before X is recalled.
func _patience() -> float:
	return {"giant": 6.0, "sunk": 6.0, "exit": 5.0, "third_wall": 1.5}.get(aimed, 10.0)


## Which line to show, a key of FloorTwoWords.LINES, or "": that what the hands hold up was too small to go through; and where to go, when somebody
## stands before the lift's back and does not know any more. He himself keeps silent now unless he is asked.
func line() -> StringName:
	if done or falling >= 0.0:
		return &""
	if _small_for > 0.0:
		return &"small"
	# Up there the X-ray does nothing any more but at the gate: whoever holds it is told where that is.
	return &"behind" if not lesson.shown and _behind_time > 0.0 and (holding or _behind_time > BEHIND_SAID.y and _behind_time < BEHIND_SAID.y + 7.0) else &""
