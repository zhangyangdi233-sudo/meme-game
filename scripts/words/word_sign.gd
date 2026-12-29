extends "res://scripts/words/word_source.gd"
## A sign whose words come off: the letters glued on a door plate or a board, the pane of an exit lamp. Each is levered off
## by itself, and what is off stays off. The level has the pieces in a model of its own (`piece`: it is only hidden and
## shown), or they are built here: solid letters, or a board with the word printed on it.
##
## This node's own axes: x to the right of whoever reads the sign, y up, z out of the wall. Hung under the node the sign
## itself hangs under, it goes along with whatever words do to that.

const Piece = preload("res://scripts/words/word_piece.gd")
const Tile = preload("res://scripts/words/word_tile.gd")

## A word is off the sign, or on it again: the level may have more to change (a lamp that goes dark behind its pane).
signal came_off(word_id: String, gone: bool)

## What a scrap of it is in the notebook, how thick it is and how much longer than a plain word it holds, by what it is made of. A "panel" is a pane
## with a white ground, as on the lamps that show the way.
const MADE := {
	"metal": {"from": "metal", "thick": 0.0011, "hold": 0.40},
	"black": {"from": "black", "thick": 0.003, "hold": 0.40},
	"red": {"from": "red", "thick": 0.003, "hold": 0.40},
	"pane": {"from": "sign", "thick": 0.004, "hold": 0.55, "glows": 1.4},
	"panel": {"from": "panel", "thick": 0.004, "hold": 0.55, "glows": 0.9},
}
const PANE_INK := Color(0.94, 0.97, 0.92)
const PANE_GROUND := Color(0.035, 0.42, 0.20)

## How bright its panes are where they hang: what is right in one room is too much in the next. (In the hand they have MADE's own.)
var glows: float = MADE["pane"]["glows"]

var _words := {}


func _init(name_of_it := "") -> void:
	id = name_of_it
	name = "Sign_" + name_of_it


## `said` is the word in each language ({"zh", "ja", "en"}), `place` its middle on the sign and `area` the metres it covers;
## `shown` is what is written there in every language, if that is always the same. A pane that says it with a picture (the
## running man over a way out) has it in `picture`.
func put(word_id: String, said: Dictionary, place: Vector3, area: Vector2, made := "metal", piece: Node3D = null, shown := "", picture: Texture2D = null) -> void:
	var word := {"said": said, "place": place, "area": area, "made": made, "piece": piece, "shown": shown, "picture": picture, "gone": false, "held": false, "built": piece == null}
	_words[word_id] = word
	if piece == null:
		word["piece"] = MeshInstance3D.new()
		add_child(word["piece"])
		_build(word)


func _ready() -> void:
	for word: Dictionary in _words.values():
		_build(word)


func _written(word: Dictionary) -> String:
	return str(word["shown"]) if not str(word["shown"]).is_empty() else _in_language(word)


func _in_language(word: Dictionary) -> String:
	var said: Dictionary = word["said"]
	return str(said.get("zh" if locale.begins_with("zh") else ("ja" if locale.begins_with("ja") else "en"), said.get("en", "")))


func _build(word: Dictionary) -> void:
	if not word["built"]:
		return
	var mesh := word["piece"] as MeshInstance3D
	var text := _written(word)
	var face := Piece.face_for(MADE[word["made"]]["from"], locale)
	var thick: float = MADE[word["made"]]["thick"]
	mesh.position = (word["place"] as Vector3) + Vector3(0.0, 0.0, thick * 0.5)
	if word["made"] != "pane":
		mesh.mesh = Tile.letters(text, face, word["area"], thick)
		mesh.material_override = Tile.letter_skin(word["made"])
		return
	mesh.mesh = Tile.board(word["area"], thick)
	mesh.material_override = Tile.skin(word["picture"], glows if word["picture"] != null else 0.0)
	if word["picture"] != null:
		return
	if not is_inside_tree():
		return
	var printed: SubViewport = word.get("printed")
	if printed == null:
		printed = SubViewport.new()
		printed.disable_3d = true
		add_child(printed)
		word["printed"] = printed
	Tile.print_pane(printed, text, Vector2(384.0, 384.0 * (word["area"] as Vector2).y / (word["area"] as Vector2).x), face, PANE_INK, PANE_GROUND)
	mesh.material_override = Tile.skin(printed.get_texture(), glows)


func set_locale(code: String) -> void:
	if code == locale:
		return
	super(code)
	for word: Dictionary in _words.values():
		_build(word)


func keeps_holes() -> bool:
	return true


func set_gone(words: Array) -> void:
	for word_id: String in _words:
		_show(word_id, word_id in words, false)


func _show(word_id: String, gone: bool, by_hand: bool) -> void:
	var word: Dictionary = _words[word_id]
	word["held"] = false
	var piece: Node3D = word["piece"]
	if is_instance_valid(piece):
		piece.visible = not gone
	if bool(word["gone"]) != gone or by_hand:
		word["gone"] = gone
		came_off.emit(word_id, gone)


func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for word_id: String in _words:
		var word: Dictionary = _words[word_id]
		if word["gone"] or word["held"] or _is_out_of_sight(word["piece"]):
			continue
		var made: Dictionary = MADE[word["made"]]
		var stands := global_basis
		var area: Vector2 = (word["area"] as Vector2) * Vector2(stands.x.length(), stands.y.length())
		out.append({"id": word_id, "text": _in_language(word), "shown": _written(word), "at": global_transform * (word["place"] as Vector3), "tall": area.y, "area": area, "from": made["from"], "way": "pry",
				"hold": made["hold"], "near": 2.1, "faces": stands.z.normalized(), "stands": stands.orthonormalized(), "made": "pane" if made.has("glows") else word["made"], "thick": made["thick"], "glows": made.get("glows", 0.0), "picture": word["picture"]})
	return out


## What words have made vanish is on no layer any more (`thing_changer.gd`), and nothing is to be had of it.
static func _is_out_of_sight(piece: Node3D) -> bool:
	return piece is GeometryInstance3D and (piece as GeometryInstance3D).layers == 0


## Whether the hand has it: it is off, and not taken yet.
func is_held(word_id: String) -> bool:
	return _words[word_id]["held"]


func held(word_id: String) -> void:
	var word: Dictionary = _words[word_id]
	word["held"] = true
	# From now on the hand has it.
	if is_instance_valid(word["piece"]):
		(word["piece"] as Node3D).visible = false


func slipped(word_id: String) -> void:
	_show(word_id, false, false)


func taken(word_id: String) -> void:
	_show(word_id, true, true)
