extends RefCounted
## One thing of a level that words can change: a lamp, a door, a corridor, a whole room. The level lists its things
## (`word_level.gd`), the narrator speaks about them, a sentence names them and `state` is what has been said about each.
##
## A state is a dictionary of axes. An axis nobody has spoken about is missing, and the thing is as the level made it:
##   there   1 it is here, -1 it is gone            light   1 lit, -1 dark
##   open    1 open, -1 shut                        size    1 big, -1 small (2, -2: very)
##   tall    1 high or long, -1 low or short        up      1 it floats, -1 it has fallen
##   turned  1 upside down                          sound   1 it is heard, -1 it is silent
##   moves   1 it moves when nobody looks           near    1 it comes closer, -1 it goes away
##   right   1 straight, as it should be, -1 askew  alive   1 it breathes and turns to whoever looks
##   many    how many of it there are, 2 and up     colour  "red", "white", "black", "green", "blue", "yellow"
##   roles   what it has been made into: the ids of other kinds ("exit": it is a way out)

## Axes with two sides and nothing between: what is no longer lit is dark, what is no longer shut is open.
const TWO_SIDED := [&"light", &"open", &"sound", &"moves", &"alive"]

## Its name in the level and in the save. It never changes.
var id := &""
## What it is called: ids of `things` in `content/words/lexicon.json`. The first is what it is; it answers to all of them.
var kinds: Array[StringName] = []
## Where the eye goes, in the world. A thing that moves gives `place_now` instead.
var place := Vector3.ZERO
var place_now := Callable()
## From how far its line is heard, and how wide it is to whoever aims at it (metres).
var near := 2.6
var wide := 0.5
## Everything that changes with it. What stands twice (outside and inside the X-ray's frame) is listed twice.
var nodes: Array[Node3D] = []
## Its nodes are all the same thing, in several places of which the level shows one at a time: each is changed about its own middle.
var by_turns := false
## What the player bumps into, where that is not under `nodes`: it is in nobody's way once the thing is gone, floats or fell.
var bodies: Array[CollisionObject3D] = []
## How it is fixed: "floor" it stands, "wall" it hangs with its back to the wall, "ceiling" it hangs from above.
## Empty: seen from how high it is.
var fixed := ""
## Where the others stand when there are many of it, if not as it is fixed itself: a door stands on the floor, and more
## doors come along its "wall".
var spreads := ""
## How far it is let into its wall (metres): the others have no hole to stand in.
var sunk := 0.0
## It is let into its wall: where it was there is no wall behind it.
var fills_a_hole := false
## In a level whose light is baked: how far round it its shadow lies on the wall and on what it stands on (metres), if that is not to be
## taken from how high it is.
var shadows := 0.0
## The way it looks out of that wall, in the world.
var faces := Vector3.ZERO
## The id of the thing it stands on: it goes along when that moves.
var on := &""
## The level itself makes its lights bright and dark; the general change only carries them about.
var lit_by_level := false
## It is all round the player and nothing in particular (a room): it is meant when nothing else is looked at, and what is
## said about it changes how the player sees.
var surrounds := false
## Something so large that other things stand in it (a corridor that leans, the carpet): whatever else is looked at comes
## before it.
var yields := false
## Something to be picked up and read: the key of its pages in `content/words/readables.json`.
var reads := ""
## Something to be taken along for good: F fetches it, it is held before the eyes and can be turned, F again puts it away. What is held
## (`word_holding.gd`): "model" the path of a scene, "size" how large it is (metres, for the box that stands in while there is no such scene),
## "front" which way that looks where it stands in the room (for want of a scene she holds the very thing), "glass" how her hand looks behind the glass it is fetched from, "id" what it is called among what she has, if not as this thing.
var takes := {}
## No dot marks it from a few steps away, only its key once it is looked at: there are too many of its like.
var unmarked := false
## How much nearer the eye goes when F is pressed at it, for what has more on it than can be seen in passing (a screen).
var closer := 1.0
## The axes words can move here; empty for all of them. What is not in the list the narrator talks his way out of.
var can: Array[StringName] = []
## How the level made it, where that is not plain: a room that is too big is {"size": 1}, a corridor that leans
## {"right": -1}, a lamp that is out {"light": -1}. Saying it is not so takes it back to plain.
var by_nature := {}
## Whether it is a way out already.
var leads_out := false
## The entry of the level's line file that speaks about it; empty: its id without the number behind it.
var line := ""
## What words have made of it. Only `word_world.gd` writes it.
var state := {}


## A thing written down in one line: `place` a Vector3 or a Callable that says it, `more` any other field by its name, "nature" for `by_nature`.
static func made(name_of_it: String, called: Array, where: Variant, more := {}) -> RefCounted:
	var thing := new()
	thing.id = StringName(name_of_it)
	thing.kinds.assign(called)
	if where is Callable:
		thing.place_now = where
	else:
		thing.place = where
	for field: String in more:
		match field:
			"can":
				thing.can.assign(more[field])
			"nodes":
				thing.nodes.assign(more[field])
			"nature":
				thing.by_nature = (more[field] as Dictionary).duplicate()
			_:
				thing.set(field, more[field])
	return thing


## What she has once she has taken it along.
func what_is_taken() -> StringName:
	return StringName(str(takes.get("id", id)))


func at() -> Vector3:
	return place_now.call() if place_now.is_valid() else place


func answers_to(kind: StringName) -> bool:
	return kind in kinds


func allows(axis: StringName) -> bool:
	return can.is_empty() or axis in can


func line_key() -> String:
	return line if not line.is_empty() else str(id).rstrip("0123456789").trim_suffix("_")


## How it stands on an axis now: what was said about it last, else how it was made.
func stands(axis: StringName) -> int:
	return int(state.get(axis, by_nature.get(axis, 0)))


## Whether the level made something about it wrong: that it is lit or shut, silent or still is how it should be.
func is_wrong() -> bool:
	return by_nature.keys().any(func(axis: Variant) -> bool: return StringName(axis) not in TWO_SIDED)


func has_role(kind: StringName) -> bool:
	return kind in (state.get(&"roles", []) as Array) or (kind == &"exit" and leads_out and not bool(state.get(&"no_exit", false)))


## What there is to see of an axis that was spoken about: 0 where it is as the level made it.
func shown(axis: StringName, of := state) -> int:
	if not of.has(axis):
		return 0
	var value := int(of[axis])
	return -signi(int(by_nature.get(axis, 0))) if value == 0 and axis in TWO_SIDED else value
