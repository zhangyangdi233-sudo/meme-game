extends Node
## The strip torn from the notebook, with the words that lay in the frame: a picture for the leaf in Emida's hand
## (`word_hand.gd`). The narrator reads it word by word, and every word he has said burns away.

const Piece = preload("res://scripts/words/word_piece.gd")
const SCRAP := preload("res://shaders/words_scrap.gdshader")
const PAPER := Color(0.72, 0.665, 0.53)
const MARGIN := Vector2(52.0, 30.0)
const GAP := 14.0
const WIDEST := 1240.0
const SHARP := 1.5

var words: Array = []
var area := Vector2.ZERO

var _view: SubViewport
var _paper: ColorRect
var _pieces: Array[Piece] = []
var _squeeze := 1.0


func _ready() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)


func texture() -> Texture2D:
	return _view.get_texture()


func make(from_words: Array) -> void:
	clear()
	words = from_words
	var width := 0.0
	var tall := 0.0
	for word: Dictionary in words:
		var piece := Piece.new()
		piece.set_up(word)
		piece.freeze = true
		_pieces.append(piece)
		width += piece.area.x + GAP
		tall = maxf(tall, piece.area.y)
	area = Vector2(maxf(width - GAP, 60.0), tall) + MARGIN * 2.0
	var squeeze := minf(1.0, WIDEST / area.x)
	_squeeze = squeeze
	area.x = minf(area.x, WIDEST)
	_paper = ColorRect.new()
	_paper.size = area
	var stock := ShaderMaterial.new()
	stock.shader = SCRAP
	stock.set_shader_parameter(&"size", area)
	stock.set_shader_parameter(&"stock", PAPER)
	stock.set_shader_parameter(&"seed", float(words.size() * 13 % 97))
	stock.set_shader_parameter(&"ragged", 1.5)
	_paper.material = stock
	_view.add_child(_paper)
	var x := MARGIN.x * squeeze
	for index in _pieces.size():
		var piece := _pieces[index]
		piece.scale = Vector2.ONE * squeeze
		piece.position = Vector2(x + piece.area.x * squeeze * 0.5, area.y * 0.5 + float(int(piece.word.get("seed", 1)) % 7 - 3))
		piece.rotation = float(int(piece.word.get("seed", 1)) % 13 - 6) * 0.010
		x += (piece.area.x + GAP) * squeeze
		_view.add_child(piece)
	_view.size = Vector2i(area * SHARP)
	_view.canvas_transform = Transform2D().scaled(Vector2.ONE * SHARP)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## How far a word has burnt, 0..1.
func burn_word(index: int, amount: float) -> void:
	if index < _pieces.size():
		_pieces[index].burn(amount)


## A word he is forced to say comes up a little from the paper: 0..1.
func raise_word(index: int, amount: float) -> void:
	if index < _pieces.size():
		_pieces[index].scale = Vector2.ONE * _squeeze * (1.0 + 0.085 * amount)


## The paper itself.
func burn(amount: float) -> void:
	if _paper != null:
		(_paper.material as ShaderMaterial).set_shader_parameter(&"burnt", amount)
		for piece in _pieces:
			piece.burn(maxf(piece._burnt, amount * 1.3))


func clear() -> void:
	for child: Node in _view.get_children():
		_view.remove_child(child)
		child.queue_free()
	_pieces.clear()
	_paper = null
	words = []
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
