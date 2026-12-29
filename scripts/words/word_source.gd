@abstract
extends Node3D
## A place in the world words come from by themselves: glass with something behind it, a plate whose letters come off, a
## wall somebody talks behind. A level puts it up, hangs it into its own scene and names it in `word_level.gd::sources`; the
## word play asks it for its words every frame, takes one and says so. Nothing of it needs a drawn or built asset.

## A sound of the kit (`word_sounds.gd`), as it is heard by whoever stands there.
@warning_ignore("unused_signal")
signal sounded(what: String, louder: float, pitch: float)

## A name that never changes: under it the save keeps what is gone here for good (`keeps_holes`).
var id := ""
var locale := "zh"


## Its words now, as `word_play.gd` reads them: {"id", "text", "at": Vector3 in the world, "tall": metres, "from": the stock
## it is printed on (`word_piece.gd`), "way": how the hand takes it ("fish", "pry", "ear")}; and where it matters: "hold":
## seconds longer than a plain word, "near": metres from which it can be reached, "close": how tall she wants to see it (canvas pixels) when
## she bends towards it, "closest": how many times nearer at most, "look": what she looks at then (Vector3), if not the word itself, "faces": the way it looks (Vector3),
## "stands": how it stands (Basis, +Z to whoever reads it), "area": metres it covers (Vector2), "shown": what is written there, where that is not
## the word itself, "glass": how the hand looks behind it (`words_dip.gdshader`), "made", "thick", "glows", "picture": what is broken
## off (`word_hand.gd::grip`).
@abstract func spots() -> Array[Dictionary]


## The hand has hold of a word, it slipped back, it is gone.
@abstract func held(word_id: String) -> void
@abstract func slipped(word_id: String) -> void
@abstract func taken(word_id: String) -> void


## How hard the hand pulls at the word it holds (0..1). `by` is how far it has dragged it over the glass (metres: right, up), `out` how much of
## it has come out (0..1).
func pulled(_word_id: String, _strain: float, _by := Vector2.ZERO, _out := 0.0) -> void:
	pass


## Every tick, with the eye that looks at it and whether words can be taken now.
func attend(_eye: Camera3D, _delta: float, _awake: bool) -> void:
	pass


## 0..1: how far the picture closes in from its edges for it.
func closes_in() -> float:
	return 0.0


## What was taken here stays gone, and this is which.
func keeps_holes() -> bool:
	return false


func set_gone(_words: Array) -> void:
	pass


func set_locale(code: String) -> void:
	locale = code


## The world is held (settings, a window out of focus).
func set_paused(_paused: bool) -> void:
	pass
