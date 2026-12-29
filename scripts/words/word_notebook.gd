extends Control
## Emida's notebook, held open over the whole screen. The words she has lie on the page as they fell; she drags them into
## the taped frame, where they make a row in the order they lie, and tears the row out to use it.
##
## The page is seen through the hand's world above it, so the hand that picks up a word is the one that took it.

const Piece = preload("res://scripts/words/word_piece.gd")
const Kept = preload("res://scripts/words/word_kept.gd")
const PAGE := "res://assets/words/page.res"

## The row was torn out: the words, in order.
signal torn_out(words: Array)
signal closed()
## She wants to look at something again that is stuck in here.
signal wanted(id: StringName)
## For the ear: "pick", "drop", "land", "place", "tear", "open", "close".
signal sounded(what: String)

const FRAME := Rect2(400.0, 118.0, 776.0, 250.0)
const FLOOR_Y := 884.0
const OPEN_SECONDS := 0.42
const CLOSE_SECONDS := 0.30
const ROW_HEIGHT := 116.0
const ROW_GAP := 13.0
const MOST_IN_FRAME := 12
const PICK_REACH := 16.0
const DRAG_PULL := 19.0

enum {SHUT, OPENING, OPEN, TEARING, CLOSING}

var state := SHUT
var hand: TextureRect
## What she has taken along so far, stuck on the page.
var kept: Kept
## The words she has: {"text", "sense", "from", "seed", "locale", "x", "y", "turn"} -- a word without x has not fallen yet.
var stock: Array[Dictionary] = []
## The keys of what stands in the frame, in order.
var pointer := Vector2(1000.0, 560.0)

var _walls: StaticBody2D
var _fits := Vector2.INF
var _page: TextureRect
var _dim: ColorRect
var _pile: Node2D
var _pieces: Array[Piece] = []
var _framed: Array[Piece] = []
var _dragged: Piece
var _drag_from := Vector2.ZERO
var _time := 0.0
var _falling: Array[Dictionary] = []
var _fall_wait := 0.0
var _hint: Label
var _slot := -1


func _init() -> void:
	name = "Notebook"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false


func _ready() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_page = TextureRect.new()
	_page.texture = load(PAGE) if ResourceLoader.exists(PAGE) else null
	_page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_page.stretch_mode = TextureRect.STRETCH_SCALE
	_page.size = Vector2(1640.0, 922.0)
	_page.position = Vector2(-20.0, -11.0)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	kept = Kept.new(_page.texture)
	kept.position = -_page.position
	_page.add_child(kept)
	_pile = Node2D.new()
	add_child(_pile)
	_walls = StaticBody2D.new()
	for side in 3:
		_walls.add_child(CollisionShape2D.new())
	_pile.add_child(_walls)
	fit(Vector2.ZERO)


## The page ends where the picture does: at the foot and at both sides, as a lens over it (`word_level.gd::bowed`) shows them.
func fit(lens: Vector2) -> void:
	if lens == _fits:
		return
	_fits = lens
	for side in 3:
		var edge := PackedVector2Array()
		for step in 13:
			var along := lerpf(-1.0, 1.0, step / 12.0)
			edge.append(_seen_at([Vector2(along, 1.0), Vector2(-1.0, along), Vector2(1.0, along)][side], lens))
		match side:
			0: edge.append_array([Vector2(1900.0, 900.0), Vector2(1900.0, 1200.0), Vector2(-300.0, 1200.0), Vector2(-300.0, 900.0)])
			1: edge.append_array([Vector2(0.0, 1200.0), Vector2(-300.0, 1200.0), Vector2(-300.0, -700.0), Vector2(0.0, -700.0)])
			2: edge.append_array([Vector2(1600.0, 1200.0), Vector2(1900.0, 1200.0), Vector2(1900.0, -700.0), Vector2(1600.0, -700.0)])
		var shape := ConvexPolygonShape2D.new()
		shape.set_point_cloud(edge)
		var wall := _walls.get_child(side) as CollisionShape2D
		wall.shape = shape
		wall.position = [Vector2(0.0, FLOOR_Y - 900.0), Vector2(6.0, 0.0), Vector2(-6.0, 0.0)][side]


## Which point of the page is seen at this place of the screen's edge (-1..1 both ways).
static func _seen_at(place: Vector2, lens: Vector2) -> Vector2:
	var wide := 16.0 / 9.0
	var far := (place.x * place.x * wide * wide + place.y * place.y) / (wide * wide + 1.0)
	return (place * (1.0 + lens.x * far + lens.y * far * far) / (1.0 + lens.x + lens.y) * 0.5 + Vector2(0.5, 0.5)) * Vector2(1600.0, 900.0)


## The words themselves are not lost when the book is shut; where they lie is kept with them.
func open(words: Array[Dictionary], with_hand: TextureRect) -> void:
	if state != SHUT:
		return
	hand = with_hand
	stock = words
	state = OPENING
	_time = 0.0
	visible = true
	_falling.clear()
	for word in stock:
		if word.has("x"):
			var piece := _drop_in(word, Vector2(float(word["x"]), float(word["y"])), float(word.get("turn", 0.0)))
			if word.has("slot") and _framed.size() < MOST_IN_FRAME:
				_lay_in_frame(piece)
		else:
			_falling.append(word)
	# What was in the frame when the book was shut is in it still, in the same order.
	_framed.sort_custom(func(a: Piece, b: Piece) -> bool: return int(a.word["slot"]) < int(b.word["slot"]))
	_settle_row()
	for piece in _framed:
		piece.position = piece.place
	_fall_wait = OPEN_SECONDS * 0.8
	pointer = Vector2(1080.0, 620.0)
	hand.guide(pointer + Vector2(120.0, 260.0), "rest", 0.02)
	sounded.emit("open")


func is_open() -> bool:
	return state != SHUT


func close() -> void:
	if state in [OPENING, OPEN]:
		_let_go()
		_keep_places()
		_hold_still(true)
		state = CLOSING
		_time = 0.0
		hand.leave()
		sounded.emit("close")


## At once, without a movement: the level is left, a save is read.
func shut() -> void:
	_keep_places()
	_empty()
	state = SHUT
	visible = false


func framed_words() -> Array:
	return _framed.map(func(piece: Piece) -> Dictionary: return piece.word)


## Presses into the page, lets go, moves: canvas points and movements, so a test can play it.
func press() -> void:
	if state != OPEN or _dragged != null:
		return
	var found := _piece_at(pointer)
	if found == null:
		var thing := kept.thing_at(pointer)
		if thing != &"":
			wanted.emit(thing)
		return
	_dragged = found
	_drag_from = found.to_local(pointer)
	_dragged.held = true
	_dragged.place = null
	_dragged.freeze = false
	_dragged.gravity_scale = 0.0
	_dragged.collision_mask = 0
	_dragged.collision_layer = 0
	_framed.erase(_dragged)
	_pile.move_child(_dragged, -1)
	sounded.emit("pick")


func release() -> void:
	if _dragged == null:
		return
	var piece := _dragged
	_let_go()
	if _over_frame(piece.position) and _framed.size() < MOST_IN_FRAME:
		_lay_in_frame(piece, _slot_for(piece.position))
		_settle_row()
		sounded.emit("place")
	else:
		sounded.emit("drop")


func move(by: Vector2) -> void:
	pointer = (pointer + by).clamp(Vector2(24.0, 40.0), Vector2(1576.0, 868.0))


## The nearest loose word goes to the end of the row, or out of it: for whoever would rather click than drag.
func toss() -> void:
	if state != OPEN or _dragged != null:
		return
	var found := _piece_at(pointer)
	if found == null:
		return
	if found in _framed:
		_framed.erase(found)
		_loosen(found)
		found.linear_velocity = Vector2(randf_range(-60.0, 60.0), 120.0)
		sounded.emit("drop")
	elif _framed.size() < MOST_IN_FRAME:
		_lay_in_frame(found)
		_pile.move_child(found, -1)
		sounded.emit("place")
	_settle_row()


## Tears the row out. False while there is nothing in the frame.
func tear() -> bool:
	if state != OPEN or _framed.is_empty():
		return false
	_let_go()
	state = TEARING
	_time = 0.0
	sounded.emit("tear")
	return true


func advance(delta: float) -> void:
	if state == SHUT:
		return
	_time += delta
	match state:
		OPENING:
			var t := clampf(_time / OPEN_SECONDS, 0.0, 1.0)
			_slide(1.0 - pow(1.0 - t, 3.0))
			if t >= 1.0:
				state = OPEN
				_hold_still(false)
		CLOSING:
			var t := clampf(_time / CLOSE_SECONDS, 0.0, 1.0)
			_slide(1.0 - t * t)
			if t >= 1.0:
				_empty()
				state = SHUT
				visible = false
				closed.emit()
				return
		TEARING:
			var t := clampf(_time / 0.55, 0.0, 1.0)
			var pull := t * t * (3.0 - 2.0 * t)
			for index in _framed.size():
				_framed[index].rotation = lerpf(_framed[index].rotation, -0.12, pull * 0.2)
				_framed[index].position += Vector2(260.0, 150.0) * delta * 3.4 * pull * (0.35 + 0.65 * float(index + 1) / _framed.size())
			hand.guide(FRAME.get_center() + Vector2(300.0, 70.0) + Vector2(330.0, 250.0) * pull, "pinch", 0.02 + 0.05 * pull)
			if t >= 1.0:
				_finish_tear()
				return
	if state == OPEN:
		_follow_pointer()
	_fall(delta)
	_lay_row(delta)


# --- pieces ---------------------------------------------------------------------------------------------------------


func _drop_in(word: Dictionary, at: Vector2, turn: float) -> Piece:
	var piece := Piece.new()
	piece.set_up(word)
	# Where it lay under another lens may be out of sight now.
	var foot := _seen_at(Vector2(clampf(at.x / 800.0 - 1.0, -1.0, 1.0), 1.0), _fits).y + FLOOR_Y - 900.0
	piece.position = Vector2(at.x, minf(at.y, foot - piece.area.y * 0.4))
	piece.rotation = turn
	if state == OPENING and word.has("x"):
		piece.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
		piece.freeze = true
	_pile.add_child(piece)
	_pieces.append(piece)
	return piece


func _fall(delta: float) -> void:
	if _falling.is_empty() or state not in [OPENING, OPEN]:
		return
	_fall_wait -= delta
	if _fall_wait > 0.0:
		return
	_fall_wait = 0.11
	var word: Dictionary = _falling.pop_front()
	var random := RandomNumberGenerator.new()
	random.seed = int(word.get("seed", 1)) * 7919 + 13
	var piece := _drop_in(word, Vector2(random.randf_range(150.0, 1450.0), -70.0), random.randf_range(-0.7, 0.7))
	piece.linear_velocity = Vector2(random.randf_range(-90.0, 90.0), 260.0)
	piece.angular_velocity = random.randf_range(-2.5, 2.5)
	sounded.emit("land")


func _piece_at(point: Vector2) -> Piece:
	var best: Piece = null
	var best_distance := PICK_REACH
	var children := _pile.get_children()
	children.reverse()
	for child: Node in children:
		var piece := child as Piece
		if piece == null:
			continue
		if piece.holds(point):
			return piece
		var at := piece.to_local(point)
		var distance := at.distance_to(at.clamp(-piece.area * 0.5, piece.area * 0.5))
		if distance < best_distance:
			best = piece
			best_distance = distance
	return best


func _follow_pointer() -> void:
	if _dragged != null:
		var grip := _dragged.to_global(_drag_from)
		_dragged.linear_velocity = (pointer - grip) * DRAG_PULL
		var upright := -wrapf(_dragged.rotation, -PI, PI)
		_dragged.angular_velocity = upright * (7.0 if _over_frame(pointer) else 1.2) - _dragged.angular_velocity * 0.05
		_slot = _slot_for(_dragged.position) if _over_frame(_dragged.position) else -1
		hand.guide(pointer, "pinch", 0.016)
	else:
		_slot = -1
		var over := _piece_at(pointer)
		kept.point_at(pointer if over == null else Vector2.INF)
		hand.guide(pointer, "reach" if over != null or kept.thing_at(pointer) != &"" else "rest", 0.030)


func _let_go() -> void:
	if _dragged != null:
		_loosen(_dragged)
		_dragged = null
	_slot = -1


func _loosen(piece: Piece) -> void:
	piece.held = false
	piece.place = null
	piece.freeze = false
	piece.gravity_scale = 2.1
	piece.collision_layer = 1
	piece.collision_mask = 1
	piece.linear_velocity = piece.linear_velocity.limit_length(900.0)
	piece.queue_redraw()


# --- the row ----------------------------------------------------------------------------------------------------------


func _over_frame(point: Vector2) -> bool:
	return FRAME.grow_individual(34.0, 40.0, 34.0, 26.0).has_point(point)


## The place in the row for something let go of at `point`: after all that lies left of it while nothing makes room for it. A word put down
## on another one comes after it, as one goes on writing.
func _slot_for(point: Vector2) -> int:
	var index := 0
	var places := _places(-1, 0.0)
	for number in _framed.size():
		var at := places[number]
		var is_beside := absf(at.y - point.y) <= ROW_HEIGHT * 0.6
		if at.y < point.y - ROW_HEIGHT * 0.6 or is_beside and at.x - _framed[number].area.x * 0.25 < point.x:
			index += 1
	return index


## Where the words of the row lie, in two rows if one is too short, with room for something `gap` wide before the one numbered `gap_at` (-1:
## no room).
func _places(gap_at: int, gap: float) -> PackedVector2Array:
	var rows: Array[Array] = [[]]
	var widths: Array[float] = [0.0]
	for index in _framed.size() + 1:
		if index == gap_at:
			widths[-1] += gap + ROW_GAP
			(rows[-1] as Array).append(null)
		if index == _framed.size():
			break
		var piece := _framed[index]
		if widths[-1] + piece.area.x > FRAME.size.x - 36.0 and not (rows[-1] as Array).is_empty() and rows.size() < 2:
			rows.append([])
			widths.append(0.0)
		widths[-1] += piece.area.x + ROW_GAP
		(rows[-1] as Array).append(piece)
	var places := PackedVector2Array()
	for row in rows.size():
		var squeeze := minf(1.0, (FRAME.size.x - 24.0) / maxf(widths[row], 1.0))
		var x := FRAME.get_center().x - (widths[row] - ROW_GAP) * squeeze * 0.5
		var y := FRAME.get_center().y + (row - (rows.size() - 1) * 0.5) * ROW_HEIGHT
		for piece: Variant in rows[row]:
			var width: float = gap if piece == null else (piece as Piece).area.x
			if piece != null:
				places.append(Vector2(x + width * squeeze * 0.5, y))
			x += (width + ROW_GAP) * squeeze
	return places


## `slot`: the place in the row; at its end without one.
func _lay_in_frame(piece: Piece, slot := -1) -> void:
	_framed.insert(slot if slot >= 0 else _framed.size(), piece)
	piece.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	piece.freeze = true
	piece.collision_layer = 0
	piece.collision_mask = 0


func _settle_row() -> void:
	var places := _places(_slot, _dragged.area.x if _dragged != null else 0.0)
	for number in _framed.size():
		var piece := _framed[number]
		var lean := float(int(piece.word.get("seed", 1)) % 13 - 6)
		piece.place = places[number] + Vector2(0.0, lean * 0.7)
		piece.set_meta(&"lean", lean * 0.011)


func _lay_row(delta: float) -> void:
	if state == OPEN:
		_settle_row()
	var ease_in := 1.0 - exp(-delta * 13.0)
	for piece in _framed:
		if piece.place != null and state != TEARING:
			piece.position = piece.position.lerp(piece.place, ease_in)
			piece.rotation = lerp_angle(piece.rotation, float(piece.get_meta(&"lean", 0.0)), ease_in)


func _finish_tear() -> void:
	var words := framed_words()
	for piece in _framed:
		piece.word.erase("slot")
		stock.erase(piece.word)
		_pieces.erase(piece)
		piece.queue_free()
	_framed.clear()
	_keep_places()
	_hold_still(true)
	state = CLOSING
	_time = 0.0
	torn_out.emit(words)


# --- opening and shutting -----------------------------------------------------------------------------------------------


func _slide(open_ratio: float) -> void:
	_dim.color.a = 0.62 * open_ratio
	var drop := (1.0 - open_ratio) * 980.0
	_page.position = Vector2(-20.0, -11.0 + drop)
	_page.rotation = (1.0 - open_ratio) * 0.10
	_pile.position = Vector2(0.0, drop)


## While the page comes and goes the words lie on it as if glued: a falling body would stay where it is in the air.
func _hold_still(still: bool) -> void:
	for piece in _pieces:
		if is_instance_valid(piece) and piece not in _framed:
			piece.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
			piece.freeze = still


func _keep_places() -> void:
	for piece in _pieces:
		if is_instance_valid(piece):
			var at := piece.position
			piece.word.erase("slot")
			if piece in _framed:
				at = Vector2(piece.position.x, 600.0)
				piece.word["slot"] = _framed.find(piece)
			piece.word["x"] = snappedf(clampf(at.x, 40.0, 1560.0), 0.1)
			piece.word["y"] = snappedf(clampf(at.y, 60.0, FLOOR_Y - 20.0), 0.1)
			piece.word["turn"] = snappedf(wrapf(piece.rotation, -PI, PI), 0.001)


func _empty() -> void:
	for piece in _pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	_pieces.clear()
	_framed.clear()
	_falling.clear()
	_dragged = null
