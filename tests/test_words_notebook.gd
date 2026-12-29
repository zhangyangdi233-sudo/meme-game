extends SceneTree
## Emida's notebook, played with the mouse: words are carried into the frame one after another and stand in the order they were put down,
## also when each is let go of on top of the last; one can be put before or between others and taken out again, and no scrap is ever lost.

const Holding = preload("res://scripts/words/word_holding.gd")
const Notebook = preload("res://scripts/words/word_notebook.gd")
const Reader = preload("res://scripts/words/word_reader.gd")
const TICK := 1.0 / 60.0

var _failures: Array[String] = []
var _book: Notebook


class StillHand extends TextureRect:
	func guide(_to: Vector2, _pose: String, _seconds: float) -> void:
		pass

	func leave() -> void:
		pass


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	await _test_words_stand_as_they_were_put_down()
	await _test_a_word_goes_between_others_and_out_again()
	await _test_a_full_frame_takes_no_more_and_loses_nothing()
	await _test_what_is_in_the_frame_stays_in_it_while_the_book_is_shut()
	await _test_what_is_kept_sticks_beside_the_frame()
	_test_a_kept_thing_is_whole_wherever_a_saved_game_goes_on()
	if _failures.is_empty():
		print("words notebook tests passed")
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _test_words_stand_as_they_were_put_down() -> void:
	# From wherever each lies: left, right and below.
	for lies: Array in [[300.0, 800.0, 1300.0], [1300.0, 300.0, 800.0], [800.0, 1300.0, 300.0]]:
		for off: float in [0.0, 12.0, -12.0]:
			await _open(["椅子", "是", "出口"], lies)
			for text: String in ["椅子", "是", "出口"]:
				await _carry(text, Notebook.FRAME.get_center() if _row().is_empty() else (_book._framed.back() as Node2D).position + Vector2(off, 0.0))
			_check(_row() == ["椅子", "是", "出口"], "put down on each other from %s, %d aside, they should stand as 椅子 是 出口, not %s" % [lies, off, _row()])
			await _close()


func _test_a_word_goes_between_others_and_out_again() -> void:
	await _open(["门", "出口", "是", "不"], [300.0, 700.0, 1000.0, 1300.0])
	await _carry("门", Vector2(560.0, 244.0))
	await _carry("出口", Vector2(1040.0, 244.0))
	await _carry("是", Vector2(_middle_between("门", "出口"), 244.0))
	_check(_row() == ["门", "是", "出口"], "between the two: %s" % [_row()])
	await _carry("不", Vector2(430.0, 244.0))
	_check(_row() == ["不", "门", "是", "出口"], "at the left edge a word comes first: %s" % [_row()])
	await _carry("不", Vector2(800.0, 640.0))
	_check(_row() == ["门", "是", "出口"], "carried out of the frame it is out: %s" % [_row()])
	_check(_book._pieces.size() == 4, "and lies on the page again")
	await _close()


func _test_a_full_frame_takes_no_more_and_loses_nothing() -> void:
	var words: Array[String] = []
	var lies: Array[float] = []
	for number in Notebook.MOST_IN_FRAME + 2:
		words.append("字%d" % number)
		lies.append(150.0 + 95.0 * number)
	await _open(words, lies)
	for text in words:
		await _carry(text, Vector2(1120.0, Notebook.FRAME.get_center().y))
	_check(_book.framed_words().size() == Notebook.MOST_IN_FRAME, "so many go into the frame: %d" % _book.framed_words().size())
	_check(_book._pieces.size() == words.size(), "and none is lost: %d" % _book._pieces.size())
	for piece in _book._pieces:
		_check(Rect2(0.0, 0.0, 1600.0, 900.0).has_point(piece.position), "%s lies beside the page: %s" % [piece.word["text"], piece.position])
	await _close()


## Half a sentence is still one after she has looked at something else in between, and a save has it, too.
func _test_what_is_in_the_frame_stays_in_it_while_the_book_is_shut() -> void:
	await _open(["门", "出口", "是", "不"], [300.0, 700.0, 1000.0, 1300.0])
	for text: String in ["出口", "不", "是"]:
		await _carry(text, Vector2(1120.0, 244.0))
	_check(_row() == ["出口", "不", "是"], "one after the other: %s" % [_row()])
	var words := _book.stock
	var hand := _book.hand
	_book.close()
	await _pass(0.6)
	_check(not _book.is_open(), "it should be shut")
	words.assign(JSON.parse_string(JSON.stringify(words)))
	words.reverse()
	_book.open(words, hand)
	await _pass(1.0)
	_check(_row() == ["出口", "不", "是"], "opened again the row should be what it was, not %s" % [_row()])
	for piece in _book._framed:
		_check(Notebook.FRAME.has_point(piece.position), "%s should lie in the frame, not at %s" % [piece.word["text"], piece.position])
	await _carry("不", Vector2(800.0, 640.0))
	_book.close()
	await _pass(0.6)
	_book.open(words, hand)
	await _pass(1.0)
	_check(_row() == ["出口", "是"], "what was carried out of it stays out: %s" % [_row()])
	_check(_book.tear(), "and it can be torn out")
	await _pass(1.2)
	_check(words.size() == 2 and words.all(func(word: Dictionary) -> bool: return not word.has("slot")), "what is left was never in the frame: %s" % [words])
	await _close()


## Everything she has taken along has a place of its own on the page, clear of the frame, where a press finds it; a word that lies on it comes first.
func _test_what_is_kept_sticks_beside_the_frame() -> void:
	await _open(["门"], [300.0])
	var kept := _book.kept
	var all: Array = Notebook.Kept.PLACES.keys() + [&"something", &"something_else"]
	kept.show_all(all, "zh")
	var asked: Array[StringName] = []
	_book.wanted.connect(func(id: StringName) -> void: asked.append(id))
	for id: StringName in all:
		var middle: Vector2 = kept._place_of(id)[0]
		_check(kept.thing_at(middle) == id, "%s should be found at %s, not %s" % [id, middle, kept.thing_at(middle)])
		var area := kept._area_of(id)
		_check(Rect2(16.0, 24.0, 1568.0, 560.0).encloses(Rect2(middle + area.position, area.size)), "%s should be on the page" % id)
		_check(not Notebook.FRAME.grow(20.0).intersects(Rect2(middle + area.position, area.size)), "%s should not lie on the frame" % id)
		_book.move(middle - _book.pointer)
		_book.press()
		_book.release()
	_check(asked == Array(all, TYPE_STRING_NAME, &"", null), "a press asks for what it is on: %s" % [asked])
	_check(kept.thing_at(Notebook.FRAME.get_center()) == &"" and kept.thing_at(Vector2(800.0, 700.0)) == &"", "and nothing is found elsewhere")
	asked.clear()
	(_book._pieces[0] as Node2D).position = kept._place_of(&"red_post")[0]
	_book.move((_book._pieces[0] as Node2D).position - _book.pointer)
	_book.press()
	_check(asked.is_empty() and _book._dragged != null, "a word that lies on it comes first")
	_book.release()
	await _close()


## Of a game that was saved and goes on elsewhere only the names of the things are left. Each is still to be had, upright and out of its room's light.
func _test_a_kept_thing_is_whole_wherever_a_saved_game_goes_on() -> void:
	var kept := Notebook.Kept.new()
	for id: StringName in [&"red_post", &"logos", &"monkey_see", &"monkey_hear", &"monkey_speak"]:
		var takes := kept.takes(id)
		if takes.is_empty():
			# The models of that floor are not in this copy.
			continue
		var model := Holding.model_of(takes)
		var size := Holding.box_of(model).size
		_check(maxf(size.x, maxf(size.y, size.z)) > 0.08 and maxf(size.x, maxf(size.y, size.z)) < 0.5, "%s should be as large as something to hold, not %s" % [id, size])
		if takes.has("stood"):
			_check(size.y > 0.18 and size.y < 0.23, "%s should stand upright, about twenty centimetres high: %s" % [id, size])
			for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				var skin := part.get_active_material(0) as StandardMaterial3D
				_check(skin != null and skin.albedo_texture != null and skin.normal_texture != null, "%s should have its pictures without the light of its room" % id)
		model.free()
	kept.free()


# --- helpers ------------------------------------------------------------------------------------------------------------


func _open(texts: Array, lies: Array) -> void:
	var words: Array[Dictionary] = []
	for number in texts.size():
		words.append({"text": texts[number], "sense": Reader.sense(texts[number], "zh"), "from": "voice", "seed": 31 * number + 7, "locale": "zh", "x": lies[number], "y": 780.0, "turn": 0.0})
	_book = Notebook.new()
	root.add_child(_book)
	_book.open(words, StillHand.new())
	await _pass(1.5)


func _close() -> void:
	_book.hand.free()
	_book.queue_free()
	await process_frame


func _pass(seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		_book.advance(TICK)
		await physics_frame


func _carry(text: String, to: Vector2) -> void:
	var found: Array = _book._pieces.filter(func(piece: Notebook.Piece) -> bool: return piece.word["text"] == text)
	if found.is_empty():
		_check(false, "%s is not on the page" % text)
		return
	_book.move((found[0] as Node2D).position - _book.pointer)
	_book.press()
	_check(_book._dragged == found[0], "the hand should take hold of %s" % text)
	for step in 40:
		_book.move((to - _book.pointer) * 0.2)
		await _pass(TICK)
	_book.release()
	await _pass(0.4)


func _row() -> Array:
	return _book.framed_words().map(func(word: Dictionary) -> String: return word["text"])


func _middle_between(one: String, other: String) -> float:
	var at := 0.0
	for piece in _book._framed:
		if piece.word["text"] in [one, other]:
			at += piece.position.x * 0.5
	return at


func _check(yes: bool, told: String) -> void:
	if not yes:
		_failures.append(told)
