extends "res://scripts/words/word_source.gd"
## What runs down behind the glass of the television on floor one: posts without end, a picture and a few words each. It is
## where the words come from that nobody down here would say. Whoever puts a hand in takes a word out of a post, and the
## hole runs on with it. The sentence he had to read comes back as a post of its own, in red.

## The tube goes dark and comes again (0..1): something was torn out of it, and what it lights flickers with it.
signal flickered(share: float)

const FONT := preload("res://assets/fonts/BoutiqueBitmap9x9.ttf")
const Pictures = preload("res://scripts/words/word_paper.gd").Pictures
const TUBE := preload("res://shaders/words_feed.gdshader")
const POOL_PATH := "res://content/words/feed.json"

## The picture in its own fat dots, and how many times finer the glass is.
const SIZE := Vector2i(300, 225)
const SHARP := 3
const COLUMNS := 3
const CARD := 90
const GAP := 6
const LETTERS := 9
const STEP := 12
const INK := Color(0.81, 0.91, 0.77)
const GROUND := Color(0.012, 0.028, 0.016)
const FILL := Color(0.040, 0.078, 0.047)
const RED := Color(1.0, 0.28, 0.20)
const RED_FILL := Color(0.18, 0.031, 0.024)
const SPEEDS := [10.5, 8.0, 12.0]
const POST_SECONDS := 7.0
## So tall she wants to see its letters when she reaches in: then the tube fills the picture.
const CLOSE := 41.0
## How the hand looks in there: in green dots, with a bright line where it goes in.
const BEHIND := {"dots": 1.0, "amount": 1.0, "grain": 5.0, "ink": Color(0.66, 1.0, 0.72), "ground": Color(0.010, 0.085, 0.040), "rim": Color(0.86, 1.0, 0.88)}
## What the tube does when a word is torn out: how bright it is, step by step, and how long a step lasts; and by how many dots the column that hung
## on the hand springs back.
const FLICKERS := [0.24, 0.66, 0.38, 0.86, 0.72]
const FLICKER_SECONDS := 0.065
const SPRINGS_BACK := 12.0
## A few dots each: what stands under a post.
const DIGITS := ["755557", "262227", "711747", "713117", "555711", "747117", "747557", "711222", "757557", "757117"]

## How fast it runs.
var haste := 1.0
## Where the glass is now, and its size in metres: a Callable that gives [Transform3D (its middle, +Z out of it), Vector2].
var glass := Callable()

var _view: SubViewport
var _sheet: Node2D
var _tube_view: SubViewport
var _tube: ShaderMaterial
var _columns: Array = []
var _pool: Array = []
var _random := RandomNumberGenerator.new()
var _number := 0
var _wait := 0.0
var _posted := 0.0
var _rings: Array[Vector4] = []
var _dent := Vector3(0.5, 0.5, 0.0)
var _deep := false
var _printed := {}
var _last := -1
## The column the hand holds on to (-1: none) and how far it is dragged (dots); how long ago a word was torn out, of which column.
var _hangs := -1
var _dragged := Vector2.ZERO
var _torn_for := 99.0
var _torn_column := -1
var _sprung := 0.0


func set_up(round_number: int) -> void:
	id = "tv"
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(POOL_PATH))
	_pool = ((read as Dictionary).get("posts", []) as Array).filter(func(post: Dictionary) -> bool:
		return str(clampi(round_number, 1, 3)) in str(post["in_rounds"])) if read is Dictionary else []
	_random.seed = 4211 + round_number
	_refill()


func _refill() -> void:
	_columns.clear()
	for column in COLUMNS:
		_columns.append([])
		var y := float(SIZE.y) + _random.randf_range(-40.0, 0.0)
		while y > -60.0:
			var card := _new_card()
			y -= int(card["height"]) + GAP
			card["y"] = y
			(_columns[column] as Array).push_front(card)


func _ready() -> void:
	_view = _new_view(SIZE)
	_sheet = Node2D.new()
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet.draw.connect(_draw_sheet)
	_view.add_child(_sheet)
	_tube_view = _new_view(SIZE * SHARP)
	_tube_view.use_hdr_2d = true
	_tube = ShaderMaterial.new()
	_tube.shader = TUBE
	_tube.set_shader_parameter(&"low", _view.get_texture())
	_tube.set_shader_parameter(&"cells", Vector2(SIZE))
	var glass := ColorRect.new()
	glass.size = Vector2(SIZE * SHARP)
	glass.material = _tube
	_tube_view.add_child(glass)


func _new_view(size: Vector2i) -> SubViewport:
	var made := SubViewport.new()
	made.size = size
	made.disable_3d = true
	made.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(made)
	return made


func texture() -> Texture2D:
	return _tube_view.get_texture()


func set_locale(code: String) -> void:
	if code == locale:
		return
	super(code)
	_refill()


func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not glass.is_valid():
		return out
	var where: Array = glass.call()
	var stands: Transform3D = where[0]
	var size: Vector2 = where[1]
	for column in _columns.size():
		for card: Dictionary in _columns[column]:
			for word: Dictionary in card["words"]:
				var at := Vector2(_left(column), card["y"]) + (word["area"] as Rect2).get_center()
				if word["taken"] == "" and at.y > 12.0 and at.y < SIZE.y - 12.0:
					var there := stands * Vector3((at.x / SIZE.x - 0.5) * size.x, (0.5 - at.y / SIZE.y) * size.y, 0.0)
					out.append({"id": str(word["id"]), "text": word["text"], "at": there, "tall": float(card["letters"]) * 1.2 / SIZE.y * size.y,
							"from": "screen", "way": "fish", "hold": 0.48, "near": 2.4, "faces": stands.basis.z, "stands": stands.basis, "glass": BEHIND,
							"close": CLOSE, "closest": 5.0, "look": stands.origin.lerp(there, 0.22)})
	return out


func held(word_id: String) -> void:
	_mark(int(word_id), "held")


## Back it goes into its post, and one that is gone leaves its hole there.
func slipped(word_id: String) -> void:
	_mark(int(word_id), "")


func taken(word_id: String) -> void:
	_mark(int(word_id), "gone")
	_torn_for = 0.0
	_sprung = 0.0


## It hangs on the hand, and its whole column with it; the others run on.
func pulled(word_id: String, _strain: float, by := Vector2.ZERO, out := 0.0) -> void:
	if not glass.is_valid():
		return
	var size: Vector2 = (glass.call() as Array)[1]
	_dragged = by / size * Vector2(SIZE)
	for column in _columns.size():
		for card: Dictionary in _columns[column]:
			for word: Dictionary in card["words"]:
				if word["id"] == int(word_id):
					_hangs = column
					word["out"] = out


func set_paused(paused: bool) -> void:
	set_process(not paused)


func _mark(number: int, what: String) -> void:
	for column in _columns.size():
		for card: Dictionary in _columns[column]:
			for word: Dictionary in card["words"]:
				if word["id"] != number:
					continue
				var at := (Vector2(_left(column), card["y"]) + (word["area"] as Rect2).get_center()) / Vector2(SIZE)
				word["taken"] = what
				word["out"] = 0.0
				_hangs = column if what == "held" else -1
				if what != "held":
					_dragged = Vector2.ZERO
					_torn_column = column
				_dent = Vector3(at.x, at.y, _dent.z)
				_deep = what == "held"
				ring(at, 0.8 if _deep else 1.25)
				return


## A ring runs out from there.
func ring(at: Vector2, power: float) -> void:
	_rings.push_front(Vector4(at.x, at.y, 0.0, power))
	_rings.resize(mini(_rings.size(), 4))


## The sentence he has to read, as it was sent: in red, down the middle.
func post(text: String) -> void:
	var card := _new_card({"p": "post_door", "zh": text, "ja": text, "en": text}, true)
	var middle: Array = _columns[1]
	card["y"] = (float((middle[0] as Dictionary)["y"]) if not middle.is_empty() else 0.0) - int(card["height"]) - GAP
	middle.push_front(card)
	_posted = POST_SECONDS


func _left(column: int) -> float:
	return (SIZE.x - COLUMNS * CARD - (COLUMNS - 1) * GAP) * 0.5 + column * (CARD + GAP)


func _process(delta: float) -> void:
	_posted = maxf(0.0, _posted - delta)
	for column in _columns.size():
		var cards: Array = _columns[column]
		var speed: float = float(SPEEDS[column]) * haste * (0.0 if column == _hangs else 1.0)
		if column == 1 and _posted > 0.0:
			# It comes down at once, and then waits to be seen.
			speed = clampf((34.0 - float((cards[0] as Dictionary)["y"])) * 3.2, 0.0, 190.0) if bool((cards[0] as Dictionary)["red"]) else speed
		for card: Dictionary in cards:
			card["y"] = float(card["y"]) + speed * delta
		if not cards.is_empty() and float((cards[0] as Dictionary)["y"]) > -2.0 and not (column == 1 and _posted > 0.0):
			var card := _new_card()
			card["y"] = float((cards[0] as Dictionary)["y"]) - int(card["height"]) - GAP
			cards.push_front(card)
		if cards.size() > 2 and float((cards[-1] as Dictionary)["y"]) > SIZE.y + 4.0:
			cards.pop_back()
	_flicker(delta)
	for index in _rings.size():
		_rings[index].z += delta
	_rings = _rings.filter(func(one: Vector4) -> bool: return one.z < 2.2)
	_dent.z = move_toward(_dent.z, 1.0 if _deep else 0.0, delta * (5.0 if _deep else 3.0))
	# A television picture need not be drawn sixty times a second.
	_wait += delta
	if _wait < 1.0 / 30.0:
		return
	_wait = 0.0
	_sheet.queue_redraw()
	var shown := _rings.duplicate()
	while shown.size() < 4:
		shown.append(Vector4.ZERO)
	_tube.set_shader_parameter(&"rings", shown)
	_tube.set_shader_parameter(&"dent", _dent)
	_tube.set_shader_parameter(&"drag", Vector2(_dragged.x, -_dragged.y) / Vector2(SIZE))
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_tube_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## It was torn out: the tube goes dark, its lines are thrown aside, and the column that hung there springs back.
func _flicker(delta: float) -> void:
	if _torn_for > 3.0:
		return
	_torn_for += delta
	var step := int(_torn_for / FLICKER_SECONDS)
	var share: float = FLICKERS[step] if step < FLICKERS.size() else 1.0 - 0.28 * exp(-(_torn_for - FLICKER_SECONDS * FLICKERS.size()) * 5.0)
	_tube.set_shader_parameter(&"shine", share)
	_tube.set_shader_parameter(&"jolt", exp(-_torn_for * 5.5) if _torn_for < 0.62 else 0.0)
	_tube.set_shader_parameter(&"throw", float(int(_torn_for / 0.055)))
	flickered.emit(share)
	var sprung := SPRINGS_BACK * (1.0 - exp(-6.0 * _torn_for) * cos(13.0 * _torn_for))
	if _torn_column >= 0 and _hangs != _torn_column:
		for card: Dictionary in _columns[_torn_column]:
			card["y"] = float(card["y"]) + sprung - _sprung
	_sprung = sprung


func _new_card(of := {}, red := false) -> Dictionary:
	if of.is_empty() and not _pool.is_empty():
		var pick := _random.randi_range(0, _pool.size() - 1)
		if pick == _last:
			pick = (pick + 1) % _pool.size()
		_last = pick
		of = _pool[pick]
	var picture := Pictures.photo(str(of.get("p", "")))
	var letters := LETTERS * 2 if red else LETTERS
	var y := 3 + (picture.get_height() if picture != null else 0) + 3
	var words: Array[Dictionary] = []
	var language := "zh" if locale.begins_with("zh") else ("ja" if locale.begins_with("ja") else "en")
	for line in str(of.get(language, "")).split("|", false):
		var x := 4.0
		for text in line.split("/", false):
			var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
			if x + wide > CARD - 3.0 and x > 5.0:
				x = 4.0
				y += letters + 3
			_number += 1
			words.append({"id": _number, "text": text, "area": Rect2(x, y, wide, letters), "taken": "", "out": 0.0})
			x += wide + (4.0 if language == "en" else 0.0)
		y += letters + 3
	return {"y": 0.0, "height": y + 9, "words": words, "picture": str(of.get("p", "")), "red": red, "letters": letters, "seen": _random.randi_range(3, 980)}


func _print_of(name_of_it: String) -> Texture2D:
	if not _printed.has(name_of_it):
		var grey := Pictures.photo(name_of_it)
		if grey == null:
			return null
		var made := grey.duplicate() as Image
		made.convert(Image.FORMAT_RGBA8)
		_printed[name_of_it] = ImageTexture.create_from_image(made)
	return _printed[name_of_it]


func _draw_sheet() -> void:
	_sheet.draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), GROUND)
	for column in _columns.size():
		for card: Dictionary in _columns[column]:
			# Whole dots only: such a picture does not glide.
			var corner := Vector2(_left(column), roundf(card["y"]))
			if column == _hangs:
				corner += Vector2(roundf(_dragged.x * 0.45), roundf(-_dragged.y))
			if corner.y > SIZE.y or corner.y + int(card["height"]) < 0.0:
				continue
			var ink: Color = RED if card["red"] else INK
			var area := Rect2(corner, Vector2(CARD, card["height"]))
			_sheet.draw_rect(area, ink)
			_sheet.draw_rect(area.grow(-2.0 if card["red"] else -1.0), RED_FILL if card["red"] else FILL)
			var picture := _print_of(card["picture"])
			if picture != null:
				_sheet.draw_texture(picture, corner + Vector2(3.0, 3.0), ink)
			for word: Dictionary in card["words"]:
				var at: Rect2 = word["area"]
				at.position += corner
				if word["taken"] != "gone":
					_sheet.draw_string(FONT, at.position + Vector2(0.0, FONT.get_ascent(card["letters"])), word["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, card["letters"], ink)
				var out: float = 1.0 if word["taken"] == "gone" else float(word["out"])
				if out > 0.02:
					# It comes out by the end the fingers have: the hole opens from there.
					var hole := at.grow(1.0)
					hole.position.x += roundf(hole.size.x * (1.0 - out))
					hole.size.x = roundf(hole.size.x * out)
					_draw_hole(hole, int(word["id"]))
			_draw_number(corner + Vector2(5.0, int(card["height"]) - 8.0), int(card["seen"]), Color(ink, 0.55))


## Where a word was, the tube is black, and its edge is torn in whole dots.
func _draw_hole(area: Rect2, seed_of_it: int) -> void:
	_sheet.draw_rect(area, GROUND * 0.4)
	for x in int(area.size.x):
		var up := (x * 7 + seed_of_it * 13) % 5
		var down := (x * 11 + seed_of_it * 5) % 4
		_sheet.draw_rect(Rect2(area.position.x + x, area.position.y - (1 if up < 2 else 0), 1.0, 1.0), GROUND * 0.4)
		_sheet.draw_rect(Rect2(area.position.x + x, area.end.y, 1.0, 1.0 if down < 2 else 0.0), GROUND * 0.4)


func _draw_number(at: Vector2, number: int, ink: Color) -> void:
	for digit in str(number):
		var rows: String = DIGITS[int(digit)]
		for row in rows.length():
			for bit in 3:
				if int(rows[row]) >> (2 - bit) & 1:
					_sheet.draw_rect(Rect2(at + Vector2(bit, row), Vector2.ONE), ink)
		at.x += 4.0
