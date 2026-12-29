@abstract
extends Node
## What a level tells the word play (`word_play.gd`) and what the word play asks of it. Every floor has one of these; the
## level itself knows nothing about words. A script of its own extends this file by its path.
##
## Only the four abstract functions have to be there. `change` may leave everything to `thing_changer.gd`, which can do
## all axes to any Node3D; a level answers true for what it does itself (a corridor that straightens, baked light).

const Thing = preload("res://scripts/words/word_thing.gd")
const Changer = preload("res://scripts/words/thing_changer.gd")
const Source = preload("res://scripts/words/word_source.gd")

## The general changer, for a level that does one axis itself and leaves the rest: `general.change(thing, rest, sudden)`.
var general: Changer

## Its things are others now, or stand elsewhere: they are asked for again.
@warning_ignore("unused_signal")
signal things_changed()


## Something the narrator has a word about by himself, once in a visit: a key under "says" in the line file.
@warning_ignore("unused_signal")
signal moment(occasion: String)


## The player has come on by themselves: the narrator need not give anything away yet.
@warning_ignore("unused_signal")
signal got_on()


## The level wants him to say something by himself (`recite`), and he is through with it.
signal recital_wanted(what: Variant)
@warning_ignore("unused_signal")
signal recited(what: Variant)
## The player has taken something along for good (`Thing.takes`).
@warning_ignore("unused_signal")
signal taken_along(id: StringName)


## What the player has taken along so far, in this level and before: ids of things. The word play and the save keep it.
var has := {}
## The recital that was asked for before anybody was there to say it.
var waits_for_him: Variant = null
var _asked_for := 0
const NOBODY_COMES := 2.0


## He says some lines by himself, one after the other, each as slowly as its dots are many: a name, for what "recites" has under it in the
## level's line file (in every language), or the lines themselves. Until `recited` (which brings the same back) nothing can be asked, grabbed or
## opened; walking and looking are the level's own business. It may be called before the word play has come to the level; where none comes at
## all, `recited` follows all the same.
func recite(what: Variant) -> void:
	if not recital_wanted.get_connections().is_empty():
		recital_wanted.emit(what)
		return
	waits_for_him = what
	_asked_for += 1
	var mine := _asked_for
	await get_tree().create_timer(NOBODY_COMES, true, false, false).timeout
	if is_instance_valid(self) and waits_for_him != null and _asked_for == mine:
		waits_for_him = null
		recited.emit(what)


func has_taken(id: StringName) -> bool:
	return has.has(id)


## The level's name in the save, and that of its line file: `content/words/<name>.json`.
@abstract func level_id() -> StringName


## Everything that can be spoken about, in no order. The same ids each time.
@abstract func things() -> Array[Thing]


## The camera the player sees through now.
@abstract func camera() -> Camera3D


## The player goes out by a thing that is a way out. Called once.
@abstract func leave_by(thing: Thing) -> void


## The thing stands as `state` says now (`word_thing.gd` lists the axes; what is missing is as the level made it).
## `sudden`: a save is read, nothing is played. False leaves it to the general changer.
func change(_thing: Thing, _state: Dictionary, _sudden: bool) -> bool:
	return false


## A change that must not count here, or not yet: the key of the narrator's answer in the level's line file, else "".
func refuses(_thing: Thing, _axis: StringName, _value: Variant) -> String:
	return ""


## He has begun to read a sentence that will come true at its end, a second or more from now: what is not ready to change yet (a
## door that is one with its wall) can be made ready.
func will_change(_things: Array[Thing]) -> void:
	pass


## Whether a way out leads on within this same level (`leave_by` puts the player elsewhere in it): what words had made one is
## none any more then.
func leads_on() -> bool:
	return false


## Whether the player can still get out as everything stands now. Asked after each change; a change that ends it is taken
## back and nothing is lost.
func way_out_stands() -> bool:
	return true


## Where a point of the world is on the finished picture, in the viewport's own units, for a level with a lens of its own.
func on_glass(point: Vector3) -> Vector2:
	return camera().unproject_position(point)


## Words were torn out of a readable: what lies about in the room shows the holes too.
func words_gone(_reads: String, _gone: Array) -> void:
	pass


## The level needs the hands or the keys itself just now (X is held, a phone is picked up): no words are heard or taken.
func is_busy() -> bool:
	return false


## How a lens over the whole picture bows it (`lens_barrel` and `lens_edge` of `vhs_screen.gdshader`; nothing where there is none). It
## pushes the picture's own edges out of sight, and the scraps in the notebook must not lie there.
func bowed() -> Vector2:
	return Vector2.ZERO


## Her hand is out, or a page or the notebook lies open, and when that is over: whatever the level itself has on the screen can go out
## of the way.
func hands_full(_yes: bool) -> void:
	pass


## The room itself, Emida or the narrator was made a way out, or is none any more: then F leads out wherever she stands
## (`leave_by(null)`).
func leads_out_everywhere(_yes: bool) -> void:
	pass


## The general changer is ready. A level whose light is baked, whose ceiling is lower, or whose walls are no bodies says so
## here (`thing_changer.gd`: `measure`, `ceiling`, `blocked`).
func prepare(_changer: Changer) -> void:
	pass


## How Emida sees now, every tick, for a level that holds its camera itself: `view` as `word_world.gd` gives it, and how much
## nearer things look (1: as they are), `towards` which place. Everywhere else the host sees to it.
func sees_as(_view: Dictionary, _nearer: float, _towards: Vector3) -> void:
	pass


## Which way the player looks (degrees, to the left and up), for a level that turns them itself. INF: as the host has it.
func facing() -> Vector2:
	return Vector2.INF


## Which visit this is, where the same level is entered again and all in it begins anew (floor one's rounds): what was said
## about its things holds for one visit. Her words go with Emida wherever she goes.
func visit() -> String:
	return ""


## F was pressed at a thing, before he says his line: a switch goes over, a bell rings.
func use(_thing: Thing) -> void:
	pass


## The round, room or chapter the narrator's lines may ask for (`"when"` in the line file), e.g. {"round": 2}.
func setting() -> Dictionary:
	return {}


## A way out the player walks through on their own feet (an open door): nothing has to be pressed at it.
func is_walked_through(_thing: Thing) -> bool:
	return false


## The part of the screen (1600 x 900) the picture fills: a film may be lower or narrower than that. His line and the hints keep
## to it.
func frame() -> Rect2:
	return Rect2(0.0, 0.0, 1600.0, 900.0)


## His line is at the foot of the picture, or no longer: whatever else has something to write there waits until it is gone.
func he_speaks(_yes: bool) -> void:
	pass


## He says nothing by himself here: he answers when he is asked, when a word is torn from him or he is made to read. What he would have given
## away is shown instead: the dot on the thing that helps (`points_to`) grows brighter.
func he_is_quiet() -> bool:
	return false


## What the player should look at now, while they get no further. Null: whatever is wrong and nearest.
func points_to() -> Thing:
	return null


## How bright it is where the player stands (0..1), for the hand on the screen.
func daylight() -> float:
	return 0.8


## How hard the narrator holds on to his words here: how many pulls slip through the fingers before one holds.
func grip_of_his() -> int:
	return 0


## Places words come from by themselves (`word_source.gd`): a glass (`word_pane.gd`), a sign whose words come off
## (`word_sign.gd`), a wall somebody talks behind (`word_voice.gd`), or a kind of the level's own. The level hangs them
## into its scene and lists them here; all the rest is done for them. Asked every frame; they may come and go.
func sources() -> Array[Source]:
	return []


## Whether nothing stands between the eye and a word in the world. Levels without walls that hide words need not answer.
func sees(_point: Vector3) -> bool:
	return true


## The sentence he is made to read, as he begins: a level may show it somewhere (floor one's television).
func sentence_read(_text: String) -> void:
	pass


## The language of the game was changed.
func set_locale(_code: String) -> void:
	pass
