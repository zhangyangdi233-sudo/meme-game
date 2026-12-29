extends SceneTree
## Words in the church (`ChurchWords`), reached with the last lift: whatever can be named there has its line in all three languages and a place that
## is really there; what is said of it comes true and can be taken back; the water turns red and clear by words, and the red that comes by itself
## stands until words wash it away; the ball goes where it is told; a way out that words made leads back before the church; and whatever is put
## together at random, nobody falls out of the world and it all can be taken back. `-- <seed> <times as many>` draws other numbers. Without the
## models of floor two and of the church there is nothing to try.

const Way = preload("res://scripts/world/floor_two/floor_two_way.gd")
const Ride = preload("res://scripts/church/church_ride.gd")
const Church = preload("res://scripts/church/church_floor.gd")
const WordsInGameScript = preload("res://scripts/world/words_in_game.gd")
const Play = preload("res://scripts/words/word_play.gd")
const Reader = preload("res://scripts/words/word_reader.gd")
const Level = preload("res://scripts/words/word_level.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const LEXICON := "res://content/words/lexicon.json"
const LINES := "res://content/words/church.json"

const TICK := 1.0 / 60.0
const LOCALES := ["zh", "ja", "en"]
const ANSWERS := ["", "unknown", "not_here", "already", "no_way", "not_so", "not_yet", "water_stays"]
## What is said, and which thing it should happen to.
const COMES_TRUE := {
	"十字架 倒着": "cross", "祭坛 不在": "altar", "蜡烛 亮着": "candles", "讲台 是 红的": "lectern", "纸 不在": "sheet", "石头 很 大": "stone",
	"球 是 蓝的": "ball", "灯 灭了": "skylight", "柱子 是 红的": "pillar", "地毯 是 蓝的": "carpet", "楼梯 是 绿的": "steps", "水 是 蓝的": "water",
}
const SENTENCES := 40

var _failures: Array[String] = []
var _dice := RandomNumberGenerator.new()
var _way: Way
var _ride: Ride
var _words: WordsInGameScript
var _play: Play
var _level: Level
var _body := CharacterBody3D.new()
var _eye := Camera3D.new()
var _wish := Vector2.ZERO


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	if not Way.is_here() or not Ride.is_here():
		print("words in the church tests skipped: the models of floor two or of the church are not in this copy")
		quit()
		return
	var given := OS.get_cmdline_user_args()
	_dice.seed = int(given[0]) if given.size() > 0 else 20261227
	var times := int(given[1]) if given.size() > 1 else 1
	await _open()
	await _test_he_says_two_lines_when_it_is_light()
	_test_every_thing_has_its_line_and_place()
	await _test_what_is_said_comes_true()
	await _test_a_flame_is_light_only()
	await _test_the_water_heeds_words()
	await _test_the_ball_goes_where_it_is_told()
	await _test_a_made_exit_leads_back()
	await _test_the_pen_waits_for_the_monkeys()
	await _test_any_sentence(SENTENCES * times)
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("words in the church tests passed")
	quit(0 if _failures.is_empty() else 1)


## By himself, once, and nothing can be taken while he does. Whoever asks for it again is told that he is through, and hears nothing.
func _test_he_says_two_lines_when_it_is_light() -> void:
	var done: Array[String] = []
	var on_done := func(name_of_it: String) -> void: done.append(name_of_it)
	_level.recited.connect(on_done)
	await _until(func() -> bool: return _play.state == Play.RECITING, 1200)
	_assert(_play.state == Play.RECITING, "he should speak once it is light")
	_assert(_church().lit > 0.0, "and not in the dark")
	await _until(func() -> bool: return not done.is_empty(), 3000)
	_assert(done == ["light"] and _play.state == Play.IDLE, "he should come to an end: %s, state %d" % [done, _play.state])
	_level.recite("light")
	await _ticks(3)
	_assert(done == ["light", "light"] and _play.state == Play.IDLE, "once is enough: %s, state %d" % [done, _play.state])
	_level.recited.disconnect(on_done)


func _test_every_thing_has_its_line_and_place() -> void:
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LINES))
	var lexicon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LEXICON))
	var seen := {}
	_assert(_level.level_id() == &"church", "the words should be the church's here, not those of %s" % _level.level_id())
	_assert(_level.things().size() > 12, "hardly anything to speak about")
	for thing in _level.things():
		_assert(not seen.has(thing.id), "%s is there twice" % thing.id)
		seen[thing.id] = true
		var at := thing.at()
		_assert(at == Vector3.INF or at.is_finite(), "%s is nowhere (%s)" % [thing.id, at])
		for kind in thing.kinds:
			_assert((lexicon["things"] as Dictionary).has(str(kind)), "nobody can say what %s is (%s)" % [thing.id, kind])
		var told: Variant = (lines["lines"] as Dictionary).get(thing.line_key())
		_assert(told != null, "he has nothing to say about %s (%s)" % [thing.id, thing.line_key()])
		for row: Variant in (told if told is Array else [told]):
			for code: String in LOCALES:
				_assert(row is Dictionary and not str((row as Dictionary).get(code, "")).is_empty(), "%s has no line in %s" % [thing.line_key(), code])


func _test_what_is_said_comes_true() -> void:
	await _stand(Vector3(2.3, 0.1, -17.6), Vector3(0.0, 1.2, -18.8))
	for said: String in COMES_TRUE:
		var told := _tell(said)
		var changed: Array = told["changed"]
		_assert(told["answer"] == "" and not changed.is_empty() and str((changed[0] as Thing).id) == COMES_TRUE[said],
				"「%s」 should come true of %s, not be answered %s" % [said, COMES_TRUE[said], told["answer"]])
		await _ticks(30)
	_assert(_tell("水 不在")["answer"] == "water_stays", "the water cannot be sent away")
	for row: Array in [["altar", "影子"], ["stone", "黑的"], ["cross", "位置"]]:
		_tell({"altar": "祭坛 不在", "stone": "石头 不在", "cross": "十字架 不在"}[row[0]])
		_play.lines.changed(_thing(row[0]), &"there")
		var said: Dictionary = _play.lines.about(_thing(row[0]), "zh", _level.setting(), {})
		_assert(row[1] in Array(said["tokens"]), "gone, the %s should have him say something of its own, not %s" % [row[0], "".join(said["tokens"])])
	await _until(func() -> bool: return _bodies_of("altar").all(func(body: CollisionObject3D) -> bool: return body.collision_layer == 0), 3000)
	_assert(_bodies_of("altar").all(func(body: CollisionObject3D) -> bool: return body.collision_layer == 0), "nobody should run into an altar that is not there")
	_assert(_church().lit < 0.2, "the light should be out")
	_play.world.clear()
	await _until(func() -> bool: return is_equal_approx(_church().lit, 1.0) and _bodies_of("altar").all(func(body: CollisionObject3D) -> bool: return body.collision_layer != 0), 3000)
	for thing in _level.things():
		_assert(thing.state.is_empty(), "taken back, %s should be as it was, not %s" % [thing.id, thing.state])
	_assert(is_equal_approx(_church().lit, 1.0), "taken back, the light should be on again")
	_assert(_bodies_of("altar").all(func(body: CollisionObject3D) -> bool: return body.collision_layer != 0), "taken back, the altar should be solid again")


## What a thing is painted with, and its glow from inside, would fill the whole square a flame is drawn on.
func _test_a_flame_is_light_only() -> void:
	_tell("蜡烛 亮着")
	await _ticks(60)
	_assert(_level._flames.size() == 2, "both candles should burn, not %d" % _level._flames.size())
	for flame: MeshInstance3D in _level._flames:
		_assert(flame.visible and flame.material_overlay == null, "a flame should be seen, and nothing laid over it")
	_play.world.clear()
	# They fade with the pictures drawn, not with the ticks counted: on a busy machine those are not the same.
	await _until(func() -> bool: return _level._flames.all(func(flame: MeshInstance3D) -> bool: return not flame.visible), 3000)
	_assert(_level._flames.all(func(flame: MeshInstance3D) -> bool: return not flame.visible), "taken back, they should be out")


func _test_the_water_heeds_words() -> void:
	_church().red_by_itself = false
	_tell("水 是 红的")
	await _until(func() -> bool: return _church().water_red >= 1.0, 900)
	_assert(_church().water_red >= 1.0, "told so, the water should turn red")
	_tell("水 不 是 红的")
	await _ticks(60)
	_assert(_church().water_red == 0.0 and _church().lit > 0.9, "told so, it should be clear, and the light on")
	_play.world.clear()
	_church().red_by_itself = true
	await _stand(Vector3(0.0, 0.1, -12.0), Vector3(0.0, 1.0, -18.8))
	await _until(func() -> bool: return _church().water_red >= 1.0, 1500)
	_assert(str(_thing("water").by_nature.get(&"colour", "")) == "red", "red by itself, that is how the water is")
	_tell("水 不 是 红的")
	await _ticks(240)
	_assert(_church().water_red == 0.0, "words should wash it, and it should stay clear")
	_play.world.clear()
	await _until(func() -> bool: return _church().water_red >= 1.0, 900)
	_assert(_church().water_red >= 1.0, "taken back, it should be red again")
	_tell("水 不 是 红的")
	await _ticks(60)


func _test_the_ball_goes_where_it_is_told() -> void:
	var ball := _church().ball
	_play.world.clear()
	_church().begin_anew()
	_church().red_by_itself = false
	_church().lit = 1.0
	await _stand(Vector3(0.6, 0.1, -15.0), Vector3(0.0, 0.1, -16.7))
	var lay := ball.global_position
	var skin := ball.get_node_or_null("Skin") as MeshInstance3D
	_tell("球 是 红的")
	await _ticks(3)
	var dyed: Variant = (skin.material_override as ShaderMaterial).get_shader_parameter(&"green")
	_assert(dyed is Color and (dyed as Color).r > (dyed as Color).g * 2.0, "told so, the ball should be red, not %s" % [dyed])
	_play.world.clear()
	await _ticks(3)
	_assert((skin.material_override as ShaderMaterial).get_shader_parameter(&"green") == null, "taken back, it should have its own colour")
	_tell("球 过来")
	await _ticks(420)
	_assert(ball.global_position.distance_to(lay) > 0.7, "called, the ball should leave the spring")
	_tell("球 不在")
	await _ticks(3)
	_assert(not ball.visible, "told so, it should be gone")
	_play.world.clear()
	await _ticks(30)
	_assert(ball.visible and ball.global_position.is_finite(), "taken back, it should be there")


func _test_a_made_exit_leads_back() -> void:
	var stone: Vector3 = _thing("stone").at()
	await _stand(stone + Vector3(-1.7, 0.0, 1.2), stone)
	_assert(_tell("石头 是 出口")["answer"] == "", "the stone should become a way out")
	await _ticks(20)
	_key(KEY_F)
	await _until(func() -> bool: return _ride.body.global_position.distance_to(Church.DOORS_AT) < 1.8, 1500)
	_assert(_ride.body.global_position.distance_to(Church.DOORS_AT) < 1.8, "it should lead back before the doors, not to %s" % _ride.body.global_position)
	# It gets light in the church's own time, whatever a frame of this test takes.
	await _until(func() -> bool: return _way.maze.film.body.lens.darkness == 0.0, 1500)
	_assert(_way.maze.film.body.lens.darkness == 0.0, "and it should be light there")
	_assert(not _thing("stone").has_role(&"exit"), "a way out is used up once somebody went through it")
	_play.world.clear()


## Nothing lies on the altar's cloth for somebody who has not all three monkeys. For whoever has them a pen does: it can be taken, and is gone then.
func _test_the_pen_waits_for_the_monkeys() -> void:
	_assert(not _ride.earned and _thing("logos") == null, "without the monkeys no pen should lie there")
	_ride.earned = true
	await _ticks(4)
	var pen := _thing("logos")
	_assert(pen != null, "whoever has the three monkeys should find the pen")
	if pen == null:
		return
	var at := pen.at()
	var altar: Vector3 = _thing("altar").at()
	_assert(Vector2(at.x - altar.x, at.z - altar.z).length() < 1.2 and at.y > 0.8, "it should lie on the altar, not at %s" % at)
	for way: Vector3 in [Vector3(0.0, 0.0, 1.5), Vector3(0.0, 0.0, -1.5), Vector3(1.7, 0.0, 0.0), Vector3(-1.7, 0.0, 0.0)]:
		await _stand(Vector3(at.x, 0.0, at.z) + way, at)
		if _play._aimed != null and _play._aimed.id == &"logos":
			break
	_assert(_play._aimed != null and _play._aimed.id == &"logos", "from before the altar, F should be for the pen, not for %s" % [_play._aimed.id if _play._aimed != null else &"nothing"])
	_play.line.clear()
	_key(KEY_F)
	await _ticks(6)
	_assert(_play.state == Play.HAVING, "F should put the pen into her hand, the state is %d" % _play.state)
	await _until(func() -> bool: return _play.holding.state == _play.holding.HELD, 300)
	_key(KEY_F)
	await _until(func() -> bool: return _play.state == Play.IDLE, 300)
	await _ticks(4)
	_assert(_level.has_taken(&"logos"), "she should have the pen now")
	_assert(_thing("logos") == null, "and it should not lie on the altar any more")


func _test_any_sentence(count: int) -> void:
	var lexicon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LEXICON))
	var words := []
	for group: String in ["things", "states", "joints"]:
		for id: String in lexicon[group]:
			words.append(_some(lexicon[group][id]["zh"]))
	for number in count:
		var named: Array = (_some(_level.things()) as Thing).kinds
		var said := [_some(lexicon["things"][str(_some(named))]["zh"]), _some(words), _some(words)]
		if _dice.randf() < 0.5:
			said.append(_some(words))
		if _dice.randf() < 0.3:
			await _stand(Vector3(_dice.randf_range(-6.0, 6.0), 0.1, _dice.randf_range(-15.0, 6.0)), Vector3(0.0, 1.0, -18.8))
		_wish = Vector2(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-0.3, 1.0))
		var told := _tell(" ".join(PackedStringArray(said)))
		_assert(told["answer"] in ANSWERS, "「%s」 has an answer nobody knows: %s" % [" ".join(PackedStringArray(said)), told["answer"]])
		if _dice.randf() < 0.2:
			_key(KEY_F)
		await _ticks(_dice.randi_range(2, 30))
		var stands := _ride.body.global_position
		_assert(stands.is_finite() and stands.y > -2.0, "after 「%s」 the player is nowhere (%s)" % [" ".join(PackedStringArray(said)), stands])
		_assert(_level.camera().global_transform.is_finite(), "after 「%s」 the picture should be whole" % " ".join(PackedStringArray(said)))
		_assert(_church().ball.global_position.is_finite(), "after 「%s」 the ball is nowhere" % " ".join(PackedStringArray(said)))
	_wish = Vector2.ZERO
	_play.world.clear()
	await _until(func() -> bool: return not _level.is_busy(), 600)
	await _ticks(120)
	for thing in _level.things():
		if _level.has_taken(thing.what_is_taken()):
			continue
		_assert(thing.state.is_empty(), "taken back, %s should be as it was, not %s" % [thing.id, thing.state])
	_assert(is_equal_approx(_church().lit, 1.0), "in the end the light should be on")


func _open() -> void:
	AudioServer.set_bus_mute(0, true)
	for row: Array in [["reality_interact", KEY_F], ["reality_phone", KEY_TAB]]:
		if InputMap.has_action(row[0]):
			continue
		var event := InputEventKey.new()
		event.physical_keycode = row[1]
		InputMap.add_action(row[0])
		InputMap.action_add_event(row[0], event)
	var stage := SubViewport.new()
	stage.size = Vector2i(1600, 900)
	root.add_child(stage)
	_way = Way.new()
	_way.build()
	while not _way.is_built():
		await process_frame
	stage.add_child(_way)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	_body.add_child(shape)
	stage.add_child(_body)
	stage.add_child(_eye)
	_eye.current = true
	var car := ElevatorCar.new()
	car.build()
	stage.add_child(car)
	car.transform = ElevatorRideCrossing.CAR_PLACE
	car.stand_in_building()
	car.set_doors_open(1.0)
	_way.receive(_body, _eye, car)
	_words = WordsInGameScript.new()
	_words.busy = func() -> bool: return false
	stage.add_child(_words)
	await _ticks(3)
	_play = _words.play
	while not _way.is_maze_ready():
		await _tick()
	_way.start_at("lobby")
	await _ticks(2)
	_assert(_way.start_at("church"), "the player should be put into the last lift")
	await _until(func() -> bool: return _way.is_gone(), 1500)
	_ride = _way.church
	# Without a graphics card nobody holds the camera: the hands only do when there is a lens to look through.
	if not _way.maze.film.body.is_worn():
		_way.maze.film.body.wear(_way.maze.floor_two.camera)
	while _church() == null or not _church().is_inside_tree():
		await _tick()
	await _ticks(3)
	_level = _way.words()
	await _until(func() -> bool: return not _level.is_busy(), 3000)
	_assert(not _level.is_busy(), "when the doors are open there should be something to do")


## In the game's own order: the words first, with the picture as it was drawn last, then the player and the camera.
func _tick() -> void:
	_words.follow(null, _way.words(), 1, _eye, {}, "zh")
	_words.stands_at(_body.position)
	_words.advance(TICK)
	if _way.leads():
		_body.position = _way.lead(TICK, _wish, false).origin
	else:
		_way.walked(_body.position, true, TICK)
	await process_frame


func _ticks(count: int) -> void:
	for number in count:
		await _tick()


func _until(over: Callable, at_most: int) -> void:
	for number in at_most:
		if over.call():
			return
		await _tick()


func _church() -> Church:
	return _ride.church


func _thing(id: String) -> Thing:
	return _play.world.thing(StringName(id))


func _bodies_of(id: String) -> Array:
	return _thing(id).bodies


func _stand(feet: Vector3, at: Vector3) -> void:
	_ride.body.global_position = feet
	_ride.body.velocity = Vector3.ZERO
	_way.maze.film.body.put(feet)
	await _ticks(8)
	var ahead := at - _ride.body.global_position - Vector3.UP * _way.maze.film.body.eye_height
	_ride.look_by(wrapf(atan2(-ahead.x, -ahead.z) - _ride.yaw(), -PI, PI), 0.0)
	_ride.look_by(0.0, asin(clampf(ahead.normalized().y, -1.0, 1.0)) - _pitch())
	# The hands follow the look a moment later.
	await _ticks(30)


func _pitch() -> float:
	return asin(clampf(-_level.camera().global_basis.z.y, -1.0, 1.0))


func _tell(said: String) -> Dictionary:
	return _play.world.tell(Reader.read(Array(said.split(" ")), "zh"), _play._speaks_of(), _level.camera().global_position)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	_words.take_input(event)


func _some(of: Array) -> Variant:
	return of[_dice.randi_range(0, of.size() - 1)]


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
