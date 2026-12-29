extends SceneTree
## Whatever is put together and whatever is pressed, floor one stays a room one can leave: thousands of sentences drawn
## at random in all three languages, and keys and mouse pressed at random. After every stretch of it there is a way out or
## the narrator can still let one slip, the way out leads out, a save holds exactly what was said, and taken back it all
## stands where it stood. The numbers are drawn the same way each time; `-- <seed> <times as many> <round>` draws others,
## or plays one round only.

const StageScript = preload("res://scripts/world/chapter_one_stage.gd")
const BasementWords = preload("res://scripts/world/basement_words.gd")
const Play = preload("res://scripts/words/word_play.gd")
const Reader = preload("res://scripts/words/word_reader.gd")
const TICK := 1.0 / 60.0
const SENTENCES := 500
const PRESSES := 900
const LOCALES := ["zh", "ja", "en"]
## What puts everything back, in the words of the narrator's own line about the room.
const USUAL := {"zh": ["一切", "正常"], "ja": ["すべて", "正常"], "en": ["Everything", "is", "normal"]}
const ANSWERS := ["", "unknown", "not_here", "already", "no_way", "not_so"]

var _failures: Array[String] = []
var _dice := RandomNumberGenerator.new()
var _seed := 20261226
var _times := 1
var _stage: StageScript
var _level: BasementWords
var _play: Play
var _eye: Camera3D
var _exits := []
var _left := []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	var asked := OS.get_cmdline_user_args()
	if asked.size() > 0:
		_seed = int(asked[0])
	if asked.size() > 1:
		_times = int(asked[1])
	for action: String in {"reality_interact": KEY_F, "reality_phone": KEY_TAB, "ui_cancel": KEY_ESCAPE}:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = {"reality_interact": KEY_F, "reality_phone": KEY_TAB, "ui_cancel": KEY_ESCAPE}[action]
		InputMap.action_add_event(action, key)
	for number: int in [1, 2, 3] if asked.size() < 3 else [int(asked[2])]:
		await _enter(number)
		await _test_any_sentence(number)
		await _test_all_goes_back(number)
		await _test_any_key(number)
		_test_a_button_let_go_elsewhere(number)
		await _leave()
	if _failures.is_empty():
		print("words fuzz tests passed")
		quit(0)
	else:
		for failure in _failures.slice(0, 40):
			push_error(failure)
		quit(1)


func _enter(number: int) -> void:
	_dice.seed = _seed + number
	_stage = StageScript.new()
	root.add_child(_stage)
	_stage.build("basement", number, false, false)
	_eye = Camera3D.new()
	root.add_child(_eye)
	_eye.look_at_from_position(Vector3(-1.2, 1.6, -2.6), Vector3(0.5, 1.0, 1.0))
	_eye.make_current()
	_level = BasementWords.new()
	_stage.add_child(_level)
	_assert_true(_level.set_up(_stage, number, _eye), "round %d should have words" % number)
	_level.exits_changed.connect(func(names: Array) -> void: _exits = names)
	_level.left_by.connect(func(object_name: String) -> void: _left.append(object_name))
	_play = Play.new()
	root.add_child(_play)
	_play.start(_level, {}, "zh")
	await process_frame


func _leave() -> void:
	_play.stop()
	_play.queue_free()
	_stage.queue_free()
	_eye.queue_free()
	await process_frame
	await process_frame


func _test_any_sentence(number: int) -> void:
	var things := _play.world.things()
	for turn in SENTENCES * _times:
		var locale: String = LOCALES[_dice.randi() % 3]
		var words := _any_words(locale)
		var claims := Reader.read(words, locale)
		var about = null if _dice.randf() < 0.3 else things[_dice.randi() % things.size()]
		_eye.position = Vector3(_dice.randf_range(-2.6, 2.4), 1.6, _dice.randf_range(-3.2, 3.2))
		var expected := _play.world.would(claims, about, _eye.position)
		var outcome := _play.world.tell(claims, about, _eye.position)
		var said := "round %d, sentence %d, %s" % [number, turn, " ".join(PackedStringArray(words))]
		_assert_true(outcome["answer"] in ANSWERS or _level.refuses(things[0], &"", 0) != "", "%s: he has no answer for \"%s\"" % [said, outcome["answer"]])
		_assert_true((expected == "") == (outcome["answer"] == "") or outcome["answer"] == "no_way", "%s: he was to say \"%s\" and says \"%s\"" % [said, expected, outcome["answer"]])
		for tick in 3:
			_play.changer.advance(0.05)
		if turn % 25 == 24:
			_check_a_way_out(said)
		if turn % 40 == 39:
			_check_the_save(said)
		if turn % 50 == 49:
			_check_all_is_somewhere(said)
			await process_frame
		if _dice.randf() < 0.02:
			_play.world.clear()


## There is one, or his tongue slips after a while and there is one; and it leads out.
func _check_a_way_out(said: String) -> void:
	if _play.world.ways_out().is_empty():
		var slip: Dictionary = _play.lines.for_occasion("hint_3", _play.locale, _level.setting())
		_play.world.tell(Reader.read(Array(slip["tokens"]), _play.locale), null, _eye.position)
	var ways := _play.world.ways_out()
	_assert_true(not ways.is_empty() or _play.world.leads_out_anywhere(), "%s: no way out, not even by a slip of his tongue" % said)
	for way in ways:
		_left.clear()
		_level.leave_by(way)
		_assert_true(_left.size() == 1 and _left[0] in _exits, "%s: %s is a way out and leads to %s of %s" % [said, way.id, str(_left), str(_exits)])


func _check_the_save(said: String) -> void:
	var kept := _play.world.to_save()
	var written := JSON.stringify(kept)
	_play.world.clear()
	_play.world.from_save(JSON.parse_string(written))
	_assert_true(JSON.stringify(_play.world.to_save()) == written, "%s: the save %s came back as %s" % [said, written, JSON.stringify(_play.world.to_save())])


func _check_all_is_somewhere(said: String) -> void:
	for thing in _play.world.things():
		for node in thing.nodes:
			if is_instance_valid(node) and node is Node3D:
				var place := (node as Node3D).global_transform
				_assert_true(place.is_finite() and place.origin.length() < 40.0 and place.basis.get_scale().length() < 60.0, "%s: %s has gone to %s" % [said, thing.id, str(place)])
	var seen := _play.world.view()
	_assert_true(float(seen["height"]) > 0.2 and float(seen["height"]) < 1.6, "%s: her eyes are at %s" % [said, str(seen["height"])])


## Said that all is as usual, or taken back, everything stands to the millimetre where the level put it.
func _test_all_goes_back(number: int) -> void:
	_play.world.clear()
	for tick in 200:
		_play.changer.advance(0.1)
	var stood := {}
	for thing in _play.world.things():
		for node in thing.nodes:
			if node is Node3D:
				stood[node] = [(node as Node3D).transform, (node as Node3D).visible]
	for locale: String in LOCALES + [""]:
		for turn in 60 * _times:
			_play.world.tell(Reader.read(_any_words("zh"), "zh"), _play.world.things()[_dice.randi() % _play.world.things().size()], _eye.position)
			_play.changer.advance(0.05)
		if locale.is_empty():
			_play.world.clear()
		else:
			_play.world.tell(Reader.read(USUAL[locale], locale), null, _eye.position)
		_assert_true(JSON.stringify(_play.world.to_save()) == '{"me":{},"things":{},"you":{}}', "round %d, %s: with all as usual there is left %s" % [number, " ".join(PackedStringArray(USUAL.get(locale, []))), JSON.stringify(_play.world.to_save())])
		_check_all_is_back(number, stood)
	await process_frame


func _check_all_is_back(number: int, stood: Dictionary) -> void:
	for tick in 200:
		_play.changer.advance(0.1)
	for node: Node3D in stood:
		var was: Transform3D = stood[node][0]
		_assert_true(node.transform.origin.distance_to(was.origin) < 0.002 and node.transform.basis.is_equal_approx(was.basis), "round %d: %s should stand where it stood, not %s from there" % [number, node.name, node.transform.origin.distance_to(was.origin)])
		_assert_true(node.visible == stood[node][1], "round %d: %s should be seen as before" % [number, node.name])


## A hand on every key at once: whatever comes of it, she can put everything down again and look round.
func _test_any_key(number: int) -> void:
	for press in PRESSES * _times:
		match _dice.randi() % 9:
			0, 1:
				_key(KEY_F)
			2:
				_key(KEY_TAB)
			3:
				_button(MOUSE_BUTTON_RIGHT, _dice.randf() < 0.6)
			4:
				_button(MOUSE_BUTTON_LEFT, _dice.randf() < 0.6)
			5, 6:
				var moved := InputEventMouseMotion.new()
				moved.relative = Vector2(_dice.randf_range(-260.0, 260.0), _dice.randf_range(-160.0, 220.0))
				_play.take_input(moved)
			7:
				if _dice.randf() < 0.3:
					_key(KEY_ESCAPE)
				elif _dice.randf() < 0.2:
					_play.set_locale(LOCALES[_dice.randi() % 3])
				elif _dice.randf() < 0.2:
					_play.set_paused(true)
					_play.advance(TICK)
					_play.set_paused(false)
			8:
				var things := _play.world.things()
				var thing = things[_dice.randi() % things.size()]
				var from: Vector3 = thing.at() + Vector3(_dice.randf_range(-0.9, 0.9), 0.5, _dice.randf_range(-0.9, 0.9))
				_eye.position = from
				if from.distance_to(thing.at()) > 0.1 and absf((thing.at() - from).normalized().y) < 0.98:
					_eye.look_at(thing.at())
		for tick in _dice.randi_range(1, 14):
			_play.advance(TICK)
		if press % 30 == 0:
			await process_frame
	_button(MOUSE_BUTTON_RIGHT, false)
	_button(MOUSE_BUTTON_LEFT, false)
	_play.set_locale("zh")
	var went_out := _goes_out_by_itself(900)
	if _play.state == Play.NOTING or _play.state == Play.HOLDING:
		_key(KEY_TAB)
	went_out = _goes_out_by_itself(600) or went_out
	_assert_true(_play.state == Play.IDLE, "round %d: at the end she should have her hands free, not be in %s" % [number, str(_play.state)])
	_assert_true(not _play.holds_player(), "round %d: and be able to walk" % number)
	_assert_true(not went_out, "round %d: with no button held her hand should not go out for a word" % number)
	var kept: Dictionary = _play.to_save()
	_assert_true(JSON.parse_string(JSON.stringify(kept)) is Dictionary, "round %d: what is kept can be written down" % number)
	_check_a_way_out("round %d, after any key" % number)


## A button that goes up while a page, the notebook or the settings are open is let go too: the hand does not go out by
## itself once she looks round again.
func _test_a_button_let_go_elsewhere(number: int) -> void:
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		for elsewhere: String in ["notebook", "settings"]:
			_play.line.clear()
			_play.advance(TICK)
			_eye.look_at_from_position(Vector3(-1.2, 1.6, -2.6), Vector3(-1.2, 3.0, -2.5))
			_play.advance(TICK)
			_button(button, true)
			_play.advance(TICK)
			if elsewhere == "notebook":
				_key(KEY_TAB)
			else:
				_play.set_paused(true)
			for tick in 90:
				_play.advance(TICK)
			_button(button, false)
			if elsewhere == "notebook":
				_key(KEY_TAB)
			else:
				_play.set_paused(false)
			for tick in 90:
				_play.advance(TICK)
			_play.speak(_play.world.thing(&"room"))
			var went_out := _goes_out_by_itself(240)
			_assert_true(_play.line.is_up(), "round %d: he should speak of the room" % number)
			_assert_true(not went_out, "round %d: button %d went up while the %s was open, the hand should stay where it is" % [number, button, elsewhere])


## So many ticks later: whether her hand has gone out meanwhile.
func _goes_out_by_itself(ticks: int) -> bool:
	var went_out := false
	for tick in ticks:
		_play.advance(TICK)
		went_out = went_out or _play.state == Play.REACHING or _play.state == Play.GRIPPING
	return went_out


# --- setup ----------------------------------------------------------------------------------------------------------------


## Up to six words: mostly of things that are here and what they can be, sometimes of nothing at all.
func _any_words(locale: String) -> Array:
	var lexicon := Reader.lexicon()
	var out := []
	for index in _dice.randi_range(1, 6):
		var drawn := _dice.randf()
		var listed: Array = []
		if drawn < 0.40:
			var kinds := [&"exit", &"exit"]
			for thing in _play.world.things():
				kinds.append_array(thing.kinds)
			if _dice.randf() < 0.12:
				kinds = lexicon["things"].keys()
			listed = lexicon["things"].get(str(kinds[_dice.randi() % kinds.size()]), {}).get(locale, [])
		elif drawn < 0.68:
			var states: Array = lexicon["states"].values()
			listed = (states[_dice.randi() % states.size()] as Dictionary).get(locale, [])
		else:
			var joints: Array = lexicon["joints"].values()
			listed = (joints[_dice.randi() % joints.size()] as Dictionary).get(locale, [])
		if not listed.is_empty():
			out.append(str(listed[_dice.randi() % listed.size()]))
	return out


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	_play.take_input(event)


func _button(which: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	_play.take_input(event)


func _assert_true(value: bool, message: String) -> void:
	if not value and _failures.size() < 200:
		_failures.append(message)
