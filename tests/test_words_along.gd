extends SceneTree
## What the narrator recites in a show, what tells that a thing can be asked about, and what Emida takes along for good, on a small level made
## up here: while he recites nothing can be touched, and then the level hears of it; there is no dot from afar and none in a show, a dot when she
## comes near, the key when she looks at a thing; what she takes is gone from its place, is told to the level, is in the save and stays gone; and
## where he is quiet he never says a word unasked, but what helps is marked for her.

const Play = preload("res://scripts/words/word_play.gd")
const Level = preload("res://scripts/words/word_level.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const Holding = preload("res://scripts/words/word_holding.gd")
const Book = preload("res://scripts/words/word_notebook.gd")
const Reading = preload("res://scripts/words/word_reading.gd")
const Feed = preload("res://scripts/words/word_feed.gd")
const TICK := 1.0 / 60.0


## A bare room of floor two's: he recites that floor's lines and is quiet.
class Room extends Level:
	var eye := Camera3D.new()
	var list: Array[Thing] = []
	var nodes := {}
	var said_moments := []

	func _init() -> void:
		name = "Room"
		add_child(eye)
		_put("monkey", [&"statue"], Vector3(0.0, 1.0, -6.0), {"line": "monkey_see", "wide": 0.25, "takes": {"id": "monkey_see", "model": "res://assets/special/none.scn", "front": Vector3(-1.0, 0.0, 1.0)}})
		_put("note", [&"paper"], Vector3(3.0, 0.8, -6.0), {"line": "slip", "wide": 0.16, "reads": "leaflet", "takes": {"id": "leaflet"}})
		_put("screen", [&"tv"], Vector3(6.0, 1.0, -6.0), {"wide": 0.24, "closer": 2.0, "takes": {"id": "red_post", "size": Vector3(0.1, 0.15, 0.004), "glass": Feed.BEHIND}})
		_put("way_out", [&"door"], Vector3(-9.0, 1.2, -6.0), {"line": "door", "near": 2.6, "wide": 0.5})

	func _put(id: String, kinds: Array, at: Vector3, more: Dictionary) -> void:
		var node := MeshInstance3D.new()
		node.mesh = BoxMesh.new()
		(node.mesh as BoxMesh).size = Vector3(0.18, 0.2, 0.18)
		node.position = at
		add_child(node)
		nodes[id] = node
		list.append(Thing.made(id, kinds, at, more.merged({"nodes": [node]}, true)))

	func level_id() -> StringName:
		return &"floor_two"

	func things() -> Array[Thing]:
		return list

	func camera() -> Camera3D:
		return eye

	func leave_by(_thing: Thing) -> void:
		pass

	func he_is_quiet() -> bool:
		return true

	func points_to() -> Thing:
		return list[3]


var _failures: Array[String] = []
var _stage := SubViewport.new()
var _room: Room
var _play: Play


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	AudioServer.set_bus_mute(0, true)
	for row: Array in [["reality_interact", KEY_F], ["reality_phone", KEY_TAB]]:
		if not InputMap.has_action(row[0]):
			var event := InputEventKey.new()
			event.physical_keycode = row[1]
			InputMap.add_action(row[0])
			InputMap.action_add_event(row[0], event)
	_stage.size = Vector2i(1600, 900)
	root.add_child(_stage)
	_play = Play.new()
	_stage.add_child(_play)
	await _open({})
	await _test_nothing_can_be_touched_while_he_recites()
	await _test_a_recital_waits_for_him()
	await _test_a_dot_comes_with_nearness_and_the_key_with_a_look()
	await _test_what_she_takes_is_gone_for_good()
	await _test_a_note_is_read_and_kept()
	await _test_a_post_is_fetched_out_of_a_screen()
	await _test_what_is_hers_can_be_looked_at_again()
	await _test_the_save_knows()
	await _test_no_word_gives_way_before_her_fingers_have_it()
	await _test_he_is_quiet_and_what_helps_is_marked()
	_play.stop()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("words along tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_nothing_can_be_touched_while_he_recites() -> void:
	for locale: String in ["zh", "ja", "en"]:
		_play.set_locale(locale)
		var done := []
		var on_done := func(name_of_it: String) -> void: done.append(name_of_it)
		_room.recited.connect(on_done)
		_stand(Vector3(0.0, 1.0, -4.4), Vector3(0.0, 1.0, -6.0))
		await _ticks(12)
		_room.recite("opening")
		var heard: Array[String] = []
		var seconds := 0.0
		while done.is_empty() and seconds < 60.0:
			await _ticks(1)
			seconds += TICK
			var says := "".join(PackedStringArray(_play.line.left()))
			if _play.line.is_up() and not says.is_empty() and (heard.is_empty() or heard.back() != says):
				heard.append(says)
			_assert(not done.is_empty() or _play._dots(_room.eye).is_empty(), "%s: a dot in the middle of a show" % locale)
			if int(seconds * 60.0) % 50 == 7 and done.is_empty():
				_key(KEY_F)
				_key(KEY_TAB)
				_button(MOUSE_BUTTON_RIGHT, true)
				_button(MOUSE_BUTTON_RIGHT, false)
				_assert(_play.state == Play.RECITING and _play.stock.is_empty(), "%s: something could be taken from what he recites" % locale)
		_assert(done == ["opening"], "%s: the level should hear once that he is through, not %s" % [locale, done])
		_assert(heard.size() == 3, "%s: he should say his three lines, he said %s" % [locale, heard])
		_assert(seconds > 9.0 and seconds < 24.0, "%s: three slow lines took %.1f seconds" % [locale, seconds])
		_assert(_play.state == Play.IDLE and not _play.holds_player(), "%s: afterwards her hands should be free" % locale)
		_room.recited.disconnect(on_done)
	_play.set_locale("zh")


## The show may begin before the words have come to the level, and it must go on where there are none.
func _test_a_recital_waits_for_him() -> void:
	_play.stop()
	var done := []
	_room.recited.connect(func(name_of_it: String) -> void: done.append(name_of_it))
	_room.recite("opening")
	await _ticks(20)
	_play.start(_room, {}, "zh")
	await _ticks(2)
	_assert(_play.state == Play.RECITING, "he should begin with what he was asked for before he came")
	await _until(func() -> bool: return not done.is_empty(), 60.0)
	_assert(done == ["opening"], "the show that waited for him heard %s" % [done])
	_play.stop()
	done.clear()
	_room.recite("opening")
	await _until(func() -> bool: return not done.is_empty(), 5.0)
	_assert(done == ["opening"], "without anybody to say it the show would stand still")
	done.clear()
	_play.start(_room, {}, "zh")
	await _ticks(2)
	_assert(_play.state == Play.IDLE, "what was given up must not be said later on")
	# Lines nobody has written down here are said as they come.
	for told_of in _room.recited.get_connections():
		_room.recited.disconnect(told_of["callable"])
	_room.recited.connect(func(what: Variant) -> void: done.append(what))
	var told: PackedStringArray = ["果然......", "也有可能......只是一场梦"]
	var heard: Array[String] = []
	_room.recite(told)
	await _until(func() -> bool:
		var says := "".join(PackedStringArray(_play.line.left()))
		if _play.line.is_up() and not says.is_empty() and (heard.is_empty() or heard.back() != says):
			heard.append(says)
		return not done.is_empty(), 40.0)
	_assert(heard == Array(told) and done == [told], "he was given two lines and said %s; the level heard %s" % [heard, done])


func _test_a_dot_comes_with_nearness_and_the_key_with_a_look() -> void:
	var at := Vector3(0.0, 1.0, -6.0)
	_stand(Vector3(0.0, 1.0, -2.4), at)
	await _ticks(20)
	_assert(_play._dots(_room.eye).is_empty() and _play._aimed == null, "from 3.6 metres there should be nothing on it")
	# Near, but looking past it.
	_stand(Vector3(0.0, 1.0, -4.0), at + Vector3(0.75, 0.0, 0.0))
	await _ticks(20)
	_assert(_play._dots(_room.eye).has(&"monkey"), "from two metres there should be a dot on it")
	_assert(_play._aimed == null, "no key as long as she looks past it")
	_stand(Vector3(0.0, 1.0, -4.4), at)
	await _ticks(20)
	_assert(_play._aimed != null and _play._aimed.id == &"monkey", "looked at from near it should be the one F is for")
	_stand(Vector3(0.0, 1.0, -4.4), Vector3(0.0, 1.0, 0.0))
	await _ticks(20)
	_assert(_play._dots(_room.eye).is_empty(), "nothing on what is behind her")


func _test_what_she_takes_is_gone_for_good() -> void:
	var told: Array[StringName] = []
	_room.taken_along.connect(func(id: StringName) -> void: told.append(id))
	_stand(Vector3(0.0, 1.0, -4.6), Vector3(0.0, 1.0, -6.0))
	await _ticks(20)
	_key(KEY_F)
	_assert(_play.state == Play.HAVING, "F should take it")
	_assert(_play.holds_player(), "while she looks at it she stands")
	await _until(func() -> bool: return _play.holding.state == Holding.HELD, 5.0)
	_assert(_play.holding.state == Holding.HELD, "it should be before her eyes by now")
	_assert(not _play.holding._arm.visible, "no hand is seen where something is looked at")
	_assert(told == [&"monkey_see"], "the level should be told once what she has, not %s" % [told])
	_assert(_room.has_taken(&"monkey_see"), "the level should know that she has it")
	_assert(_play.world.thing(&"monkey") == null, "it should not stand there any more")
	_assert(not _is_seen("monkey"), "it should not be seen there any more")
	for turn in 30:
		_play.take_input(_moved(Vector2(20.0, 6.0)))
		await _ticks(1)
	_assert(absf(_play.holding._turn.x) > 0.5, "the mouse should turn it")
	_key(KEY_F)
	await _until(func() -> bool: return _play.state == Play.IDLE, 5.0)
	_assert(_play.state == Play.IDLE and not _play.holding.visible, "F should put it away")
	await _ticks(20)
	_assert(_play._aimed == null or _play._aimed.id != &"monkey", "what is gone cannot be asked about")


func _test_a_note_is_read_and_kept() -> void:
	var told: Array[StringName] = []
	_room.taken_along.connect(func(id: StringName) -> void: told.append(id))
	_stand(Vector3(3.0, 1.0, -4.6), Vector3(3.0, 0.8, -6.0))
	await _ticks(20)
	_key(KEY_F)
	await _ticks(70)
	_assert(_play.state == Play.LOOKING, "F should bring the note up before her eyes")
	_assert(not _play.reading._right.visible, "and no hand with it")
	_key(KEY_F)
	await _until(func() -> bool: return _play.state == Play.IDLE, 5.0)
	_assert(told == [&"leaflet"] and _room.has_taken(&"leaflet"), "a note that was read is hers (%s)" % [told])
	_assert(_play.world.thing(&"note") == null and not _is_seen("note"), "and it does not lie there any more")


func _test_a_post_is_fetched_out_of_a_screen() -> void:
	var told: Array[StringName] = []
	_room.taken_along.connect(func(id: StringName) -> void: told.append(id))
	_stand(Vector3(6.0, 1.0, -4.6), Vector3(6.0, 1.0, -6.0))
	await _ticks(20)
	_key(KEY_F)
	await _until(func() -> bool: return _play.holding.state == Holding.GROPING, 4.0)
	_assert(_play.holding._arm.visible, "her hand should be in the screen")
	await _until(func() -> bool: return _play.holding.state == Holding.HELD, 6.0)
	_assert(_play.holding.state == Holding.HELD and told == [&"red_post"], "the hand should have it out of the screen (%s)" % [told])
	await _ticks(60)
	_assert(not _play.holding._arm.visible, "and be gone while it is looked at")
	_key(KEY_TAB)
	await _until(func() -> bool: return _play.state == Play.NOTING, 5.0)
	_assert(_play.state == Play.NOTING, "Tab should put it away and open the notebook")
	_assert(_play.stock.is_empty(), "it is no word and must not lie among them")
	_key(KEY_TAB)
	await _until(func() -> bool: return _play.state == Play.IDLE, 5.0)
	_assert(_play.zoom < 1.2 or _play.state == Play.IDLE, "she should stand back from the screen")


## What sticks in the notebook comes before her eyes once more when she presses on it; put away, the notebook is open again, and nothing is
## taken a second time.
func _test_what_is_hers_can_be_looked_at_again() -> void:
	var told: Array[StringName] = []
	var on_told := func(id: StringName) -> void: told.append(id)
	_room.taken_along.connect(on_told)
	for row: Array in [[&"monkey_see", Play.HAVING], [&"red_post", Play.HAVING], [&"leaflet", Play.LOOKING]]:
		for how: Key in [KEY_F, KEY_TAB]:
			if _play.state == Play.IDLE:
				_key(KEY_TAB)
			await _until(func() -> bool: return _play.state == Play.NOTING and _play.book.state == Book.OPEN, 5.0)
			_play.book.move((_play.book.kept._place_of(row[0])[0] as Vector2) - _play.book.pointer)
			_button(MOUSE_BUTTON_LEFT, true)
			_button(MOUSE_BUTTON_LEFT, false)
			await _until(func() -> bool: return _play.state == row[1], 5.0)
			_assert(_play.state == row[1], "%s should be before her eyes again, the state is %d" % [row[0], _play.state])
			await _until(func() -> bool: return _play.holding.state == Holding.HELD or _play.reading.state == Reading.OPEN, 5.0)
			_key(how)
			await _until(func() -> bool: return _play.state == Play.NOTING, 5.0)
			_assert(_play.state == Play.NOTING, "%s: put away, the notebook should be open again, the state is %d" % [row[0], _play.state])
	_key(KEY_TAB)
	await _until(func() -> bool: return _play.state == Play.IDLE, 5.0)
	_assert(told.is_empty() and _play.state == Play.IDLE, "nothing is taken twice (%s)" % [told])
	_room.taken_along.disconnect(on_told)


func _test_the_save_knows() -> void:
	var saved: Variant = JSON.parse_string(JSON.stringify(_play.to_save()))
	await _open(saved)
	for id: String in ["monkey", "note", "screen"]:
		_assert(_play.world.thing(StringName(id)) == null, "%s: it is there again in a run that goes on" % id)
		_assert(not _is_seen(id), "%s: it is seen again in a run that goes on" % id)
	for id: StringName in [&"monkey_see", &"leaflet", &"red_post"]:
		_assert(_room.has_taken(id), "%s: the level does not know any more that she has it" % id)
	await _open({})
	_assert(_play.world.thing(&"monkey") != null and _is_seen("monkey") and not _room.has_taken(&"monkey_see"), "a new run begins with everything in its place")


## Her hand is only seen where it tears something out: whoever presses before it is there waits for it.
func _test_no_word_gives_way_before_her_fingers_have_it() -> void:
	var page := _play.reading
	for waits: float in [0.0, 5.0]:
		await _open({})
		_stand(Vector3(3.0, 1.0, -4.6), Vector3(3.0, 0.8, -6.0))
		await _ticks(20)
		_key(KEY_F)
		await _until(func() -> bool: return page.state == Reading.OPEN, 5.0)
		await _ticks(5)
		_button(MOUSE_BUTTON_LEFT, true)
		_button(MOUSE_BUTTON_LEFT, false)
		_assert(page.state == Reading.OPEN, "nothing is pulled at before anything was pointed at")
		for time in 4:
			var rect: Rect2 = page._paper.words[0]["rect"]
			_play.take_input(_moved(page._seen(page._holder.transform * page._leaf(rect.get_center())) - page._pointer))
			await _ticks(2)
		_assert(page._at_word == 0, "the first word should be pointed at, not %d" % page._at_word)
		if waits > 0.0:
			await _ticks(int(waits * 60.0))
			_assert(not page._right.visible, "after %.0f seconds of reading her hand should be gone" % waits)
		var had := _play.stock.size()
		_button(MOUSE_BUTTON_LEFT, true)
		_assert(page.state == Reading.PULLING, "pressed, the word should be pulled at")
		var drawn := 0.0
		var alone := false
		for tick in 300:
			await _ticks(1)
			if page.state == Reading.OPEN:
				break
			alone = alone or not page._right.visible
			drawn = maxf(drawn, page._pull.length())
		_button(MOUSE_BUTTON_LEFT, false)
		_assert(not alone, "after %.0f seconds: the word came out by itself" % waits)
		_assert(drawn < 0.06, "after %.0f seconds: the paper was drawn %.2f m towards a hand that was not there" % [waits, drawn])
		_assert(_play.stock.size() == had + 1, "after %.0f seconds: the word should be hers" % waits)
		_key(KEY_F)
		await _until(func() -> bool: return _play.state == Play.IDLE, 5.0)
	await _open({})


func _test_he_is_quiet_and_what_helps_is_marked() -> void:
	_stand(Vector3(0.0, 1.0, 0.0), Vector3(-9.0, 1.2, -6.0))
	var spoke := false
	for tick in 60 * 200:
		_play.advance(TICK)
		spoke = spoke or _play.line.is_up()
		if tick % 600 == 0:
			await process_frame
	_assert(not spoke, "he should not say a word unasked here")
	var marks := _play._dots(_room.eye)
	_assert(marks.has(&"way_out") and float(marks[&"way_out"][1]) > 1.0, "after so long the way out should be marked (%s)" % [marks])
	_stand(Vector3(0.0, 1.0, -4.4), Vector3(0.0, 1.0, -6.0))
	await _ticks(20)
	_assert(_play._aimed != null, "the thing should be before her")
	_room.list[0].takes = {}
	_key(KEY_F)
	await _ticks(20)
	_assert(_play.line.is_up(), "asked, he answers")


# --- the level --------------------------------------------------------------------------------------------------------------


func _open(saved: Variant) -> void:
	_play.stop()
	if _room != null:
		_room.queue_free()
	_room = Room.new()
	_stage.add_child(_room)
	_room.eye.current = true
	_room.eye.fov = 60.0
	_stand(Vector3.ZERO + Vector3.UP, Vector3(0.0, 1.0, -6.0))
	await process_frame
	_play.start(_room, saved, "zh")
	await _ticks(3)


func _is_seen(id: String) -> bool:
	var node := _room.nodes[id] as MeshInstance3D
	return node.is_visible_in_tree() and node.layers != 0


func _stand(at: Vector3, look: Vector3) -> void:
	_room.eye.look_at_from_position(at, look)
	_play.stands_at = Vector3(at.x, 0.0, at.z)


func _ticks(count: int) -> void:
	for number in count:
		_play.advance(TICK)
		await process_frame


func _until(over: Callable, seconds: float) -> void:
	for number in int(seconds * 60.0):
		if over.call():
			return
		await _ticks(1)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	_play.take_input(event)


func _button(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = Vector2(800.0, 450.0)
	_play.take_input(event)


func _moved(by: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.relative = by
	return event


func _assert(holds: bool, what: String) -> void:
	if not holds:
		_failures.append(what)
