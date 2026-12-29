extends SceneTree
## Words on floor two (`FloorTwoThings`), from the hotel through the lobby into the maze: whatever can be named there has its
## line in all three languages and a place that is really there; every wrong corridor and room can be said right; the signs
## and exit lamps give up their words; a door that words made an exit leads one stretch further, again and again, up to the
## end; and whatever is put together or pressed at random, the picture stays whole, the hands come free again and there is a
## way on. `-- <seed> <times as many>` draws other numbers. Without floor two's models there is nothing to try.

const Way = preload("res://scripts/world/floor_two/floor_two_way.gd")
const WordsInGameScript = preload("res://scripts/world/words_in_game.gd")
const Play = preload("res://scripts/words/word_play.gd")
const Reader = preload("res://scripts/words/word_reader.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")
const Passage = preload("res://scripts/world/floor_two/floor_two_passage.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")
const Level = preload("res://scripts/words/word_level.gd")
const Things = preload("res://scripts/world/floor_two/floor_two_things.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const WallLamp = preload("res://scripts/words/word_lamp.gd")
const LEXICON := "res://content/words/lexicon.json"
const LINES := "res://content/words/floor_two.json"

const TICK := 1.0 / 60.0
const EYE := 1.56
const LOCALES := ["zh", "ja", "en"]
const ANSWERS := ["", "unknown", "not_here", "already", "no_way", "not_so", "not_yet"]
## A place of the maze that is wrong, and what is said to put it right.
const SAID_RIGHT := {
	"crooked": "走廊 正常", "narrow": "走廊 宽", "stretched": "房间 不 长", "road": "路 在 这里", "upside": "走廊 不 倒",
	"giant": "房间 小", "doors": "门 一扇", "turning": "走廊 停",
	"first_wall": "路 在 这里", "second_wall": "路 在 这里",
}
## And the walls that give way instead, where films lie behind them.
const OPENED := {"road": SAID_RIGHT["road"], "sunk": "门 高", "doors": SAID_RIGHT["doors"]}
## Words that can be prised off, and where whoever takes them stands (the maze's plan).
const PRISED: Array[String] = ["exit_lamp_0", "exit_lamp_1"]
## So far before a lamp she stands to take its word off.
const BEFORE_IT := 1.25
const SENTENCES := 45
const PRESSES := 90

var _failures: Array[String] = []
var _dice := RandomNumberGenerator.new()
var _way: Way
var _words: WordsInGameScript
var _play: Play
var _level: Level
var _body := CharacterBody3D.new()
var _eye := Camera3D.new()
var _yaw := 0.0
var _pitch := 0.0
var _wish := Vector2.ZERO


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	if not Way.is_here():
		print("words on floor two tests skipped: floor two's models are not in this copy")
		quit()
		return
	var given := OS.get_cmdline_user_args()
	_dice.seed = int(given[0]) if given.size() > 0 else 20261227
	var times := int(given[1]) if given.size() > 1 else 1
	await _open()
	_test_every_thing_has_its_line_and_place("hotel")
	await _test_it_changes_and_comes_back()
	await _test_a_thing_goes_as_a_whole()
	await _test_every_word_on_the_window_can_be_reached()
	while not _way.is_maze_ready():
		await _tick()
	await _stand_at("lobby")
	_test_every_thing_has_its_line_and_place("lobby")
	await _stand_at("crooked")
	while _level.bodies.is_looking():
		await _tick()
	await _ticks(4)
	_test_every_thing_has_its_line_and_place("maze")
	await _test_wrong_places_can_be_said_right()
	await _test_walls_in_the_way_give_way()
	await _test_walls_give_way_in_every_look()
	await _test_words_go_further_than_a_portal()
	await _test_paint_ends_at_a_portal()
	await _test_what_the_level_moves_goes_on_moving()
	await _test_a_film_has_words_of_its_own()
	await _test_the_notes_lie_in_their_own_look()
	await _test_the_monkeys_go_along()
	await _test_many_machines_stand_by_the_walls()
	await _test_what_goes_takes_its_shadow()
	await _test_the_mirror_goes_with_its_frame()
	await _test_words_come_off_the_signs()
	await _test_the_word_comes_off_the_lamps_that_show_the_way()
	await _test_a_lamp_that_is_in_two_places_changes_where_it_is()
	await _test_any_sentence(SENTENCES * times)
	await _test_any_key(PRESSES * times)
	# Any keys may have taken the lift at the end: nobody comes back from there.
	if not _way.is_gone():
		await _test_made_exits_lead_to_the_end()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("words on floor two tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_every_thing_has_its_line_and_place(part: String) -> void:
	_assert(_way.part_of_floor() == part, "this should be the %s, not the %s" % [part, _way.part_of_floor()])
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LINES))
	var lexicon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LEXICON))
	var seen := {}
	_assert(_level.things().size() > 5, "%s: hardly anything to speak about" % part)
	for thing in _level.things():
		_assert(not seen.has(thing.id), "%s: %s is there twice" % [part, thing.id])
		seen[thing.id] = true
		var at := thing.at()
		_assert(at == Vector3.INF or at.is_finite(), "%s: %s is nowhere (%s)" % [part, thing.id, at])
		for kind in thing.kinds:
			_assert((lexicon["things"] as Dictionary).has(str(kind)), "%s: nobody can say what %s is (%s)" % [part, thing.id, kind])
		var told: Variant = (lines["lines"] as Dictionary).get(thing.line_key())
		_assert(told != null, "%s: he has nothing to say about %s (%s)" % [part, thing.id, thing.line_key()])
		for row: Variant in (told if told is Array else [told]):
			for code: String in LOCALES:
				_assert(row is Dictionary and not str((row as Dictionary).get(code, "")).is_empty(), "%s: %s has no line in %s" % [part, thing.line_key(), code])


## Said of the door before her it is so, and taken back it is as it was.
func _test_it_changes_and_comes_back() -> void:
	while _level.bodies.is_looking():
		await _tick()
	_stand(Vector3(0.45, 0.0, -14.9), Vector3(-0.95, 1.25, -15.5))
	await _ticks(20)
	for said: String in ["门 开着", "门 红", "门 巨大", "门 不见了", "门 很多", "灯 灭", "走廊 歪", "我 小"]:
		var told := _tell(said)
		_assert(told["answer"] == "", "hotel: 「%s」 should come true, not be answered %s" % [said, told["answer"]])
		await _ticks(24)
		_assert(_whole(), "hotel: after 「%s」 the picture should be whole" % said)
	_play.world.clear()
	await _ticks(60)
	for thing in _level.things():
		_assert(thing.state.is_empty(), "hotel: taken back, %s should be as it was, not %s" % [thing.id, thing.state])


## What the room's things are made of goes by the names in its model: when one is made anew, none of them may be left standing half.
func _test_a_thing_goes_as_a_whole() -> void:
	var room: MeshInstance3D = _way.hotel.hotel.level.get_node("room_0")
	var called := range(room.mesh.get_surface_count()).map(func(number: int) -> String: return Things.Bodies.Cutter.name_of(room.mesh, number))
	for id: String in Things.ROOM_THINGS:
		var row: Array = Things.ROOM_THINGS[id]
		var names: Array = row[2].duplicate()
		for more: Dictionary in row.slice(4):
			names.append_array(more["called"])
		for wanted: String in names:
			_assert(called.any(func(one: String) -> bool: return one.begins_with(wanted)), "the room has nothing that is called %s, of which its %s should be" % [wanted, id])
	_stand(Vector3(11.75, 0.0, -0.75), Vector3(10.70, 0.30, 1.60))
	await _ticks(4)
	# One runs into it as long as it is there. When it is gone one walks over its place up to the wall, and there is a floor there, too.
	var from := Vector3(11.90, 0.30, 1.20)
	_assert(absf(_goes_on(from, Vector3.LEFT) - 0.48) < 0.05, "the bed should be in the way, not %.2f m off" % _goes_on(from, Vector3.LEFT))
	_tell("床 不见了")
	_level.bodies.cutter.finish()
	await _changes(60)
	var shape: Variant = _play.changer._shapes.get(&"room_bed")
	_assert(shape != null and shape.meshes.size() == 2, "the bed should come loose with its frame, not %s" % (shape.meshes.size() if shape != null else -1))
	_assert(shape != null and shape.meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.layers == 0), "nothing of the bed should be seen")
	_assert(absf(_goes_on(from, Vector3.LEFT) - 1.74) < 0.05, "where the bed was the way should be free up to the wall, not %.2f m" % _goes_on(from, Vector3.LEFT))
	_assert(absf(_goes_on(Vector3(10.80, 1.0, 1.60), Vector3.DOWN) - 1.0) < 0.02, "there should be a floor under the bed")
	for out: Array in [[Vector3(10.80, 1.0, 1.60), Vector3.LEFT, 0.64], [Vector3(10.80, 1.0, 1.60), Vector3.BACK, 1.10]]:
		_assert(absf(_goes_on(out[0], out[1]) - float(out[2])) < 0.05, "the room should have its walls behind the bed (%s: %.2f)" % [out[1], _goes_on(out[0], out[1])])
	_play.world.clear()
	await _changes(90)
	_assert(absf(_goes_on(from, Vector3.LEFT) - 0.48) < 0.05, "the bed should be in the way again")


## The curtain hides half of the window, and beside the bed there is one place to stand, from which the rest is seen aslant: the words run down
## what is open, can be had from edge to edge of it, and none of them through the wall.
func _test_every_word_on_the_window_can_be_reached() -> void:
	var pane: Vector3 = Things.HOTEL_WINDOW[0]
	var wide: float = (Things.HOTEL_WINDOW[1] as Vector2).x
	for from: Array in [[Vector3(11.87, 0.0, 1.55), true], [Vector3(11.32, 0.0, -2.6), false]]:
		_stand(_way.to_global(from[0]), _way.to_global(pane))
		await _ticks(6)
		for part: float in [-0.44, -0.2, 0.0, 0.2, 0.44]:
			var at := _way.to_global(pane + Vector3(wide * part, 0.2, 0.0))
			_assert(_level.sees(at) == from[1], "from %s the window should%s be seen at %.2f of its width" % [from[0], "" if from[1] else " not", part])


## How far one gets from a place in the hotel.
func _goes_on(from: Vector3, way: Vector3) -> float:
	var asked := PhysicsRayQueryParameters3D.create(_way.to_global(from), _way.to_global(from + way * 6.0))
	var met := _way.get_world_3d().direct_space_state.intersect_ray(asked)
	return INF if met.is_empty() else asked.from.distance_to(met["position"])


## In every film look a place is wrong in: what is said puts it right there, too.
func _test_wrong_places_can_be_said_right() -> void:
	var rules := _way.maze.floor_two.rules
	for place: String in SAID_RIGHT:
		for look: int in _looks_wrong_in(place):
			var where := "%s (%s)" % [place, Looks.NAMES[look]]
			await _stand_at(place)
			rules.call("_go_over", look)
			await _ticks(18)
			if place == "crooked":
				rules.learnt["lesson"] = true
			elif place == "road":
				# It goes dark, and then it is gone, for whoever looks along it.
				_look_at_on_plan(Vector2(15.8, 17.85), Vector2(10.0, 17.85))
			else:
				# A few steps in: most of them only turn wrong once they are walked into.
				await _walk(70)
			await _until(func() -> bool: return rules.can_be_put_right_by_words(place), 400)
			_assert(rules.can_be_put_right_by_words(place), "%s should be wrong now, with the player before it" % where)
			var told := _tell(SAID_RIGHT[place])
			_assert(told["answer"] == "", "%s: 「%s」 should put it right, not be answered %s" % [where, SAID_RIGHT[place], told["answer"]])
			await _ticks(90)
			_assert(not rules.can_be_put_right_by_words(place), "%s should not be wrong any more" % where)
			_play.world.clear()
			await _ticks(3)


func _looks_wrong_in(place: String) -> Array:
	var rules := _way.maze.floor_two.rules
	return range(Looks.NAMES.size()).filter(func(look: int) -> bool: return rules.is_wrong_in(place, look))


## Walls that stand where a corridor goes on, each of them in some looks only: said to be a way they are one, and whoever walks on gets past.
func _test_walls_in_the_way_give_way() -> void:
	for wall: String in ["first_wall", "second_wall", "third_wall"]:
		# The third stands behind the second, in the looks in which that does not.
		var place := "second_wall" if wall == "third_wall" else wall
		if not place in Way.PLACES:
			continue
		var rules := _way.maze.floor_two.rules
		await _stand_at(place)
		while not rules.is_wrong_in(wall, rules.look):
			rules.look = (rules.look + 1) % Looks.NAMES.size()
		await _until(func() -> bool:
			_wish = Vector2(0.0, 1.0) if not rules.can_be_put_right_by_words(wall) else Vector2.ZERO
			return rules.can_be_put_right_by_words(wall), 400)
		_wish = Vector2.ZERO
		_assert(rules.can_be_put_right_by_words(wall), "%s should stand in the way" % wall)
		var before := Vector2(rules.x, rules.y)
		await _walk(60)
		var held := Vector2(rules.x, rules.y)
		var told := _tell("路 在 这里")
		_assert(told["answer"] == "", "%s: 「路 在 这里」 should open it, not be answered %s" % [wall, told["answer"]])
		await _ticks(40)
		await _walk(70)
		_assert(Vector2(rules.x, rules.y).distance_to(held) > 1.2, "%s: one should get on from %s, not stand at %s (it began at %s)" % [wall, held, Vector2(rules.x, rules.y), before])
		_play.world.clear()
		await _ticks(3)


## The same for each of them in each of the looks it stands in.
func _test_walls_give_way_in_every_look() -> void:
	for row: Array in [["first_wall", "first_wall"], ["second_wall", "second_wall"], ["second_wall", "third_wall"]]:
		var wall: String = row[1]
		for look: int in _looks_wrong_in(wall):
			var where := "%s (%s)" % [wall, Looks.NAMES[look]]
			await _stand_at(row[0])
			var rules := _way.maze.floor_two.rules
			rules.call("_go_over", look)
			await _walk(210)
			_assert(rules.can_be_put_right_by_words(wall), "%s should stand in the way" % where)
			var held := Vector2(rules.x, rules.y)
			var told := _tell("路 在 这里")
			_assert(told["answer"] == "", "%s: 「路 在 这里」 should open it, not be answered %s" % [where, told["answer"]])
			await _ticks(40)
			await _walk(70)
			_assert(Vector2(rules.x, rules.y).distance_to(held) > 1.2, "%s: one should get on from %s, not stand at %s" % [where, held, Vector2(rules.x, rules.y)])
			_play.world.clear()
			await _ticks(3)


## What the X-ray shows right in some looks only, words put right in all of them.
func _test_words_go_further_than_a_portal() -> void:
	var rules := _way.maze.floor_two.rules
	for place: String in ["narrow", "upside"]:
		await _stand_at(place)
		await _walk(70 if place == "upside" else 0)
		await _until(func() -> bool: return _way.maze.floor_two.rules.can_be_put_right_by_words(place), 400)
		_assert(rules.is_wrong_in(place, rules.look), "%s: something should be the matter with it" % place)
		var told := _tell(SAID_RIGHT[place])
		_assert(told["answer"] == "", "%s: 「%s」 should not be answered %s" % [place, SAID_RIGHT[place], told["answer"]])
		await _ticks(30)
		_assert(not _way.maze.floor_two.rules.can_be_put_right_by_words(place), "%s should be right altogether" % place)
		for look in Looks.NAMES.size():
			_assert(rules.is_right_in(place, look), "%s: in the look %d too" % [place, look])
		_play.world.clear()
		await _ticks(3)


## A thing that is there in some looks only is cut open where a portal hangs, and so is the paint on it; that on the walls too.
func _test_paint_ends_at_a_portal() -> void:
	await _stand_at("crooked")
	await _ticks(18)
	for said: String in ["牌子 红", "墙 蓝"]:
		_assert(_tell(said)["answer"] == "", "「%s」 should come true" % said)
	await _ticks(30)
	var painted := 0
	for piece: Node in _way.maze.floor_two.outside.find_children("*", "MeshInstance3D", true, false):
		var mesh := piece as MeshInstance3D
		var paint: Array[Material] = [mesh.material_overlay]
		for surface in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			var worn := mesh.get_active_material(surface)
			if worn != null:
				paint.append(worn.next_pass)
		for coat in paint:
			if coat is ShaderMaterial and (coat as ShaderMaterial).shader.code.contains("What words did to a thing whose light is baked"):
				painted += 1
				_assert((coat as ShaderMaterial).shader.code.contains("is_cut_off"), "%s: its paint should end where a portal does" % mesh.name)
	_assert(painted > 1, "a sign and the walls should be painted, not %d meshes" % painted)
	_play.world.clear()
	await _ticks(30)


## The phone rings somewhere else after a while. Whatever was said about it, there it is to be found.
func _test_what_the_level_moves_goes_on_moving() -> void:
	await _stand_at("crooked")
	await _ticks(18)
	var floor_two := _way.maze.floor_two
	var rules := floor_two.rules
	var had: bool = rules.has_phone
	var rang: int = rules.call_place
	var shell: Node3D = floor_two.outside.part("phone")
	rules.has_phone = false
	rules.call_place = 1
	await _ticks(12)
	for said: String in ["手机 红", "手机 大"]:
		_play.world.clear()
		rules.call_place = 1
		await _ticks(40)
		var first := shell.global_position
		_assert(_tell(said)["answer"] == "", "「%s」 should come true" % said)
		await _ticks(60)
		rules.call_place = 2
		await _ticks(12)
		var calls: Vector3 = floor_two.outside.global_transform * rules.CALLS[2]
		_assert(first.distance_to(calls) > 1.0, "it rings somewhere else: %s, %s" % [first, calls])
		_assert(shell.global_position.distance_to(calls) < 0.25, "「%s」: it lies where it rings: %s, not %s" % [said, shell.global_position, calls])
	_play.world.clear()
	await _ticks(40)
	_assert(shell.global_transform.basis.get_scale().distance_to(Vector3.ONE) < 0.05, "and is as large as it was: %s" % shell.global_transform.basis.get_scale())
	rules.has_phone = had
	rules.call_place = rang
	await _ticks(6)


## A wall that was said right gives way to a film: what is said in there holds only there, and whoever comes out of it on top
## finds the maze's things where the maze is now. (Without films in this copy there is nothing to try.)
func _test_a_film_has_words_of_its_own() -> void:
	if not &"films" in _way.maze:
		return
	await _stand_at("crooked")
	await _until(func() -> bool: return _way.maze.films != null, 1500)
	for wall: String in OPENED if _way.maze.films != null else []:
		await _stand_at(wall)
		await _ticks(18)
		if wall == "road":
			_look_at_on_plan(Vector2(15.8, 17.85), Vector2(10.0, 17.85))
			await _until(func() -> bool: return _way.maze.floor_two.rules.can_be_put_right_by_words(wall), 420)
		var passage: Passage = _way.maze.films.passage
		var gate := Plan.passage(wall)
		var places := _places_on_the_plan()
		_look_at_on_plan(_flat(gate * Vector3(0.0, -2.2, 0.0)), _flat(gate * Vector3(0.0, 3.0, 0.0)))
		await _ticks(40)
		var told := _tell(OPENED[wall])
		_assert(told["answer"] == "" and _way.maze.floor_two.rules.opened == wall, "%s: the wall should give way, not be answered %s" % [wall, told["answer"]])
		_wish = Vector2(0.0, 1.0)
		await _until(func() -> bool: return passage.inside, 200)
		await _ticks(40)
		_wish = Vector2.ZERO
		_assert(passage.inside, "%s: the player should be in a film" % wall)
		if not passage.inside:
			continue
		await _until(func() -> bool: return not _level.bodies.is_looking(), 600)
		await _ticks(4)
		_test_every_thing_has_its_line_and_place("maze")
		for said: String in ["灯 灭", "墙 蓝", "地板 黑", "天花板 红", "走廊 倒着", "走廊 大", "门 开着"]:
			told = _tell(said)
			_assert(told["answer"] == "", "in a film 「%s」 should come true, not be answered %s" % [said, told["answer"]])
			await _ticks(20)
			_assert(_whole(), "in a film: after 「%s」 the picture should be whole" % said)
		# To its last doorway, and out.
		var room: Passage.Worlds.World = passage.films.world(passage.behind)
		var out: Transform3D = room.place * (room.gates[Passage.EXIT] as Transform3D)
		var before := out * Vector3(0.0, -1.2, 0.0)
		passage.feet = Vector3(before.x, before.y, passage.films.ground(out * Vector3(0.0, -1.2, 0.6), [passage.behind] as Array[StringName]))
		var way_out := out.basis * Vector3(0.0, 1.0, 0.0)
		_yaw = rad_to_deg(atan2(-way_out.x, way_out.y) + _way.maze.floor_two.global_rotation.y)
		_pitch = 0.0
		await _ticks(4)
		_wish = Vector2(0.0, 1.0)
		await _until(func() -> bool: return not passage.inside, 300)
		await _ticks(30)
		_wish = Vector2.ZERO
		_assert(not passage.inside and passage.up, "%s: the player should have come out one storey higher" % wall)
		_assert(_way.maze.floor_two.lamps > 0.9, "%s: the lamps that were put out are the film's, not the hotel's" % wall)
		var there := _places_on_the_plan()
		_assert(places.size() > 20, "%s: the maze should have lamps and doors, not only %d" % [wall, places.size()])
		for what: Variant in places:
			# Doors out of sight have no place.
			_assert(not there.has(what) or (there[what] as Vector3).distance_to(places[what]) < 0.05, "%s: %s did not come along to the next storey" % [wall, what])
		_play.world.clear()
		await _ticks(30)


## The maze's lamps (by number) and those of its doors that can be seen from here (by name), where they are in it.
func _places_on_the_plan() -> Dictionary:
	var out: Dictionary = {}
	var stands := _way.maze.floor_two.global_transform.affine_inverse()
	var lamps: Array = _level.bodies.lamps["maze"]
	for number in lamps.size():
		out[number] = stands * (lamps[number] as Vector3)
	for thing in _level.things():
		if str(thing.id).begins_with("door_maze") and thing.at().is_finite():
			out[thing.id] = stands * thing.at()
	return out


func _source(id: String) -> Level.Source:
	for one in _level.sources():
		if str(one.id) == id:
			return one
	return null


## As many notes as the plan has, each to be found in one look only, where the plan has it. The one she takes along lies there no more, and the
## floor is told of it.
func _test_the_notes_lie_in_their_own_look() -> void:
	var rules := _way.maze.floor_two.rules
	_assert(_level._slips.size() == Plan.SLIPS.size(), "there should be %d notes, not %d" % [Plan.SLIPS.size(), _level._slips.size()])
	var was := rules.look
	for row: Array in Plan.SLIPS:
		rules._go_over(int(row[4]))
		await _ticks(2)
		for id: StringName in _level._slips:
			var note := _thing_of(id)
			_assert(note != null and note.at().is_finite() == (id == StringName(row[0])),
					"in the look of %s, %s should %s" % [row[0], id, "lie there" if id == StringName(row[0]) else "not lie there"])
		var lies := _way.maze.floor_two.global_transform.affine_inverse() * (_level._slips[StringName(row[0])][0] as Node3D).global_position
		_assert(Vector2(lies.x, -lies.z).distance_to(Vector2(row[1], row[2])) < 0.05, "%s should lie where the plan has it, not at %s" % [row[0], lies])
	var first: Array = Plan.SLIPS[0]
	var id := StringName(first[0])
	rules._go_over(int(first[4]))
	await _ticks(2)
	var note := _level._slips[id][0] as Node3D
	await _take_up(id, Vector2(first[1], first[2]), note.global_position)
	_assert(_play.state == Play.HAVING, "F should bring the note before her eyes, the state is %d" % _play.state)
	await _until(func() -> bool: return _play.holding.state == _play.holding.HELD, 200)
	_key(KEY_F)
	await _until(func() -> bool: return _play.state == Play.IDLE, 200)
	await _ticks(4)
	_assert(_level.has_taken(id) and rules.taken.has(id), "she has it, and the floor should know (%s)" % [rules.taken])
	_assert(_play.world.thing(id) == null, "the note she has should not lie there any more")
	rules._go_over(was)
	await _ticks(2)


func _thing_of(id: StringName) -> Level.Thing:
	for one: Level.Thing in _level.things():
		if one.id == id:
			return one
	return null


## The monkeys go with her; the floor counts them, and with all three something waits in the church.
func _test_the_monkeys_go_along() -> void:
	var rules := _way.maze.floor_two.rules
	for number in Plan.STATUES.size():
		var row: Array = Plan.STATUES[number]
		var id := StringName(row[0])
		var thing := _play.world.thing(StringName("statue_%d" % number))
		_assert(thing != null and not rules.has_all_monkeys(), "%s should stand there before she has all three" % id)
		if thing == null:
			continue
		await _take_up(thing.id, Plan.statue(row), thing.at())
		_assert(_play.state == Play.HAVING, "F should put %s into her hand, the state is %d" % [id, _play.state])
		await _until(func() -> bool: return _play.holding.state == _play.holding.HELD, 200)
		_key(KEY_F)
		await _until(func() -> bool: return _play.state == Play.IDLE, 200)
		await _ticks(4)
		_assert(_level.has_taken(id) and rules.taken.has(id), "she has %s, and the floor should know" % id)
		_assert(_play.world.thing(thing.id) == null, "%s should not stand there any more" % id)
	_assert(rules.has_all_monkeys(), "with all three the floor should know that there are no more (%s)" % [rules.taken])


## Before something on the plan, from wherever it can be seen, and F.
func _take_up(id: StringName, lies: Vector2, point: Vector3) -> void:
	for turn in 24:
		var feet := lies + Vector2.from_angle(turn * TAU / 24.0) * 0.95
		if not _level._can_stand(_way.maze.floor_two.global_transform * Vector3(feet.x, 0.0, -feet.y)):
			continue
		_stand_on_plan(feet, point)
		await _ticks(24)
		if _play._aimed != null and _play._aimed.id == id:
			break
	_assert(_play._aimed != null and _play._aimed.id == id, "from near, F should be for %s, not for %s" % [id, _play._aimed.id if _play._aimed != null else &"nothing"])
	_play.line.clear()
	_key(KEY_F)
	await _ticks(6)


func _test_many_machines_stand_by_the_walls() -> void:
	var machine := _play.world.thing(&"vending_0")
	_stand_before_the_machine(machine)
	await _ticks(4)
	_tell("贩卖机 很多")
	await _ticks(60)
	var shape: Variant = _play.changer._shapes[&"vending_0"]
	_assert(shape.copies.size() >= 2, "there should be many machines, not %d more" % shape.copies.size())
	var ends: Callable = _play.changer.blocked
	for copy: Node3D in shape.copies:
		var middle := copy.global_transform * (shape.box.get_center() as Vector3)
		var ahead := (copy.global_basis * (_way.maze.floor_two.outside.part("vending_0").global_basis * Vector3.UP)).normalized()
		_assert([ahead, -ahead].any(func(back: Vector3) -> bool: return ends.call(middle, middle + back * 0.8) != Vector3.INF), "a machine should have a wall behind it")
		_assert([ahead, -ahead].any(func(before: Vector3) -> bool: return ends.call(middle, middle + before * 1.0) == Vector3.INF), "nothing should be before a machine")
	_play.world.clear()
	await _ticks(4)


## A metre and a half before the first drinks machine, at the end of its dead end.
func _stand_before_the_machine(machine: Variant) -> void:
	_stand_on_plan(Plan.at(Slips.MACHINES[0][0]) - Plan.HEADINGS[Slips.MACHINES[0][1]] * 1.45, machine.at())


func _test_what_goes_takes_its_shadow() -> void:
	var machine := _play.world.thing(&"vending_0")
	_stand_before_the_machine(machine)
	await _ticks(4)
	_tell("贩卖机 不见了")
	await _changes(60)
	var shape: Variant = _play.changer._shapes[&"vending_0"]
	_assert(shape.patches.size() >= 2 and shape.patches.all(func(patch: MeshInstance3D) -> bool: return patch.visible), "the wall and the floor should be healed where it stood")
	_assert(shape.meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.layers == 0), "nothing of it should be seen")
	_play.world.clear()
	await _changes(90)
	_assert(shape.meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.layers != 0), "it should be back")
	_assert(not shape.patches.any(func(patch: MeshInstance3D) -> bool: return patch.visible), "its place should be as it was")


## Its frame is one with the wall.
func _test_the_mirror_goes_with_its_frame() -> void:
	var mirror := _thing_of(&"mirror")
	var row: Array = Plan.LANDMARKS.filter(func(one: Array) -> bool: return one[0] == "mirror")[0]
	_stand_on_plan(Plan.at(Vector2i(row[1], row[2])), mirror.nodes[0].global_position)
	await _ticks(4)
	_assert(_tell("镜子 不见了")["answer"] == "", "the mirror should go")
	_level.bodies.cutter.finish()
	await _changes(60)
	var shape: Variant = _play.changer._shapes.get(&"mirror")
	_assert(shape != null and shape.meshes.size() >= 2 and shape.meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.layers == 0), "the mirror and its frame should be gone")
	_play.world.clear()
	await _changes(90)
	_assert(shape != null and shape.meshes.all(func(mesh: MeshInstance3D) -> bool: return mesh.layers != 0), "the mirror and its frame should be back")


func _test_words_come_off_the_signs() -> void:
	for id: String in PRISED:
		var source := _source(id)
		_assert(source != null, "there should be words on %s" % id)
		if source == null:
			continue
		await _stand_at("narrow")
		var stands := source.global_position + source.global_basis.z.normalized() * BEFORE_IT
		_stand_on_plan(_level._on_plan(stands), source.global_position)
		_play.line.clear()
		await _ticks(90)
		_lamp_hangs_low(id)
		var had := _play.stock.size()
		_button(MOUSE_BUTTON_RIGHT, true)
		var knees: Array[float] = [1.0]
		await _until(func() -> bool:
			knees[0] = minf(knees[0], _play.kneels())
			return _play.stock.size() > had, 260)
		_button(MOUSE_BUTTON_RIGHT, false)
		_assert(_play.stock.size() == had + 1, "a word should come off %s" % id)
		_assert(knees[0] < 0.62 and knees[0] > 0.2, "one should kneel before %s to do so (%.2f)" % [id, knees[0]])
		await _until(func() -> bool: return not _words.holds_player(), 200)
		await _ticks(150)
		_assert(_play.kneels() == 1.0, "and get up again from %s (%.2f)" % [id, _play.kneels()])
		var lamp: WallLamp = _level._lamps[StringName(id)]
		_assert(_tell("灯 灭")["answer"] == "", "%s should go out" % id)
		await _ticks(30)
		_assert(lamp.burns == 0.0 and lamp._burns_now < 0.05, "%s should be out, not %.2f" % [id, lamp._burns_now])
		_play.world.clear()
		await _ticks(30)
		_assert(lamp._burns_now > 0.95, "%s should burn again" % id)


## The same word is on the maze's own lamps. A sign that lies has two of them, each there in its own looks: the word is always on the one that is to be
## seen, and when it is gone one sees into the lamp, whichever of them that is.
func _test_the_word_comes_off_the_lamps_that_show_the_way() -> void:
	var floor_two := _way.maze.floor_two
	var rules := floor_two.rules
	var was := rules.look
	var words: Array = _level._way_lamps.values()
	_assert(words.size() == Plan.SIGNS.size(), "each of the maze's %d signs should have its word to break off, not %d" % [Plan.SIGNS.size(), words.size()])
	var lies := -1
	for index in words.size():
		var places: Array[Vector3] = []
		for look: int in [Looks.NOW, Looks.RET]:
			rules._go_over(look)
			await _ticks(2)
			var spot: Dictionary = words[index].sign.spots()[0]
			var hangs := floor_two.global_transform * _in_world_axes(rules.sign_place(index))
			_assert((spot["at"] as Vector3).distance_to(hangs) < 0.12, "the word of sign %d should be on its lamp in look %d, not %.2f m off" % [index, look, (spot["at"] as Vector3).distance_to(hangs)])
			var behind: Vector2 = _level._on_plan((spot["at"] as Vector3) - (spot["faces"] as Vector3) * 0.15)
			_assert(rules.plan.ground(behind.x, behind.y) == Plan.Ground.WALL, "sign %d should have its wall behind it in look %d" % [index, look])
			places.append(spot["at"])
		if places[0].distance_to(places[1]) > 1.0:
			lies = index
	_assert(lies >= 0, "one of the signs should hang somewhere else in another look")
	rules._go_over(Looks.NOW)
	await _ticks(2)
	var spot: Dictionary = words[lies].sign.spots()[0]
	var before: Vector3 = (spot["at"] as Vector3) + (spot["faces"] as Vector3) * BEFORE_IT
	_stand_on_plan(_level._on_plan(before), spot["at"])
	_play.line.clear()
	await _ticks(90)
	var had := _play.stock.size()
	_button(MOUSE_BUTTON_RIGHT, true)
	await _until(func() -> bool: return _play.stock.size() > had, 260)
	_button(MOUSE_BUTTON_RIGHT, false)
	_assert(_play.stock.size() == had + 1 and _play.stock[-1]["from"] == "panel", "the word should come off sign %d" % lies)
	await _until(func() -> bool: return not _words.holds_player(), 200)
	_assert(words[lies].sign.spots().is_empty(), "sign %d should have no word any more" % lies)
	for look: int in [Looks.NOW, Looks.RET]:
		rules._go_over(look)
		await _ticks(2)
		var open := 0
		for number in words[lies]._gaps.size():
			var gap: Node3D = words[lies]._gaps[number]
			_assert(gap.visible == words[lies]._lamps[number].visible, "in look %d a gap should be where a lamp is, and nowhere else" % look)
			open += int(gap.visible)
		_assert(open > 0, "one should see into sign %d in look %d" % [lies, look])
	rules._go_over(was)
	await _ticks(90)


## Where a sign lies there are two lamps, and one of them is seen: each grows, falls and goes in its own place, and nothing is to be had of one
## that is gone.
func _test_a_lamp_that_is_in_two_places_changes_where_it_is() -> void:
	var rules := _way.maze.floor_two.rules
	var was := rules.look
	var id := &""
	for one: StringName in _level._way_lamps:
		var lamps: Array = _level._way_lamps[one].lamps()
		if lamps.size() > 1 and (lamps[0] as Node3D).global_position.distance_to((lamps[1] as Node3D).global_position) > 0.3:
			id = one
	_assert(id != &"", "one of the signs should hang in two places by turns")
	var word: Node3D = _level._way_lamps[id]
	var lamps: Array = word.lamps()
	var stood := lamps.map(func(lamp: Node3D) -> Transform3D: return lamp.global_transform)
	var thing := _thing_of(id)
	for look: int in [Looks.NOW, Looks.RET]:
		rules._go_over(look)
		await _ticks(4)
		for said: String in ["巨大", "倒", "很多", "消失", "灭", "红"]:
			_tell_about(thing, "牌子 " + said)
			await _changes(150)
			for index in lamps.size():
				var off: Vector3 = (lamps[index] as Node3D).global_position - (stood[index] as Transform3D).origin
				_assert(Vector2(off.x, off.z).length() < 0.2, "「牌子 %s」 in look %d should change a lamp where it is, not %.2f m aside" % [said, look, Vector2(off.x, off.z).length()])
			_assert(word.sign.is_visible_in_tree() == (said != "消失"), "after 「牌子 %s」 its word should %s" % [said, "be gone too" if said == "消失" else "still be there"])
			for pool: MeshInstance3D in word._pools:
				_assert(not pool.visible or said == "很多" or pool.layers == 0, "after 「牌子 %s」 there should be no white light on the carpet" % said)
			_tell_about(thing, "牌子 正常")
			await _changes(150)
			for index in lamps.size():
				_assert((lamps[index] as Node3D).global_transform.is_equal_approx(stood[index]), "a lamp should be back in its place after 「牌子 %s」" % said)
			_assert(word.sign.is_visible_in_tree() and word._pools.keys().all(func(pool: MeshInstance3D) -> bool: return pool.visible and pool.layers != 0),
					"with everything back after 「牌子 %s」 the word and the light should be there" % said)
	rules._go_over(was)
	await _ticks(90)


static func _in_world_axes(place: Vector3) -> Vector3:
	return Vector3(place.x, place.z, -place.y)


## An exit lamp hangs on its wall a little above the skirting, with free ground before it, and nothing says so from the ceiling any more.
func _lamp_hangs_low(id: String) -> void:
	var lamp: WallLamp = _level._lamps.get(StringName(id))
	_assert(lamp != null, "%s should hang on a wall" % id)
	if lamp == null:
		return
	var floor_two := _way.maze.floor_two
	var at: Vector3 = _level._on_plan3(lamp.global_position)
	var before: Vector2 = _level._on_plan(lamp.global_position + lamp.global_basis.z * 0.5)
	var behind: Vector2 = _level._on_plan(lamp.global_position - lamp.global_basis.z * 0.1)
	_assert(at.z - WallLamp.SIZE.y * 0.5 > 0.12 and at.z < 0.45, "%s should hang a little above the skirting, not at %.2f" % [id, at.z])
	_assert(floor_two.rules.plan.ground(behind.x, behind.y) == Plan.Ground.WALL, "%s should have its wall behind it" % id)
	_assert(_level._clear_ground() >> floor_two.rules.plan.ground(before.x, before.y) & 1 == 1, "one should be able to stand before %s" % id)
	var old := floor_two.outside.part(id)
	for mesh: Node in old.find_children("*", "MeshInstance3D", true, false) if old != null else []:
		for index in (mesh as MeshInstance3D).mesh.get_surface_count():
			var skin := (mesh as MeshInstance3D).get_surface_override_material(index) as ShaderMaterial
			_assert(skin != null and skin.shader == WallLamp.NOTHING, "nothing of the hanging sign %s should be drawn" % id)


func _test_any_sentence(count: int) -> void:
	var lexicon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LEXICON))
	var heaps := {}
	for code: String in LOCALES:
		heaps[code] = []
		for group: String in ["things", "states", "joints"]:
			for id: String in lexicon.get(group, {}):
				heaps[code].append_array(lexicon[group][id][code])
	for number in count:
		if number % 11 == 0:
			await _stand_at(_any_place())
		var code: String = LOCALES[_dice.randi() % 3]
		var heap: Array = heaps[code]
		var said: Array = []
		# Half of it about something that is really here.
		if _dice.randf() < 0.5:
			var thing: Thing = _level.things()[_dice.randi() % _level.things().size()]
			said.append((lexicon["things"][str(thing.kinds[0])][code] as Array)[0])
		for index in _dice.randi_range(1, 4):
			said.append(heap[_dice.randi() % heap.size()])
		var told: Dictionary = _play.world.tell(Reader.read(said, code), _play._speaks_of(), _level.camera().global_position)
		_assert(told["answer"] in ANSWERS, "「%s」 is answered %s" % [" ".join(said), told["answer"]])
		if told["answer"] == "":
			_play._after_change(told["changed"])
		await _ticks(6)
		_assert(_whole(), "after 「%s」 the picture should be whole" % " ".join(said))
	_play.world.clear()
	await _ticks(60)


func _test_any_key(count: int) -> void:
	for number in count:
		match _dice.randi() % 9:
			0, 1:
				_key(KEY_F)
			2:
				_key(KEY_TAB)
			3, 4:
				_button(MOUSE_BUTTON_RIGHT, _dice.randf() < 0.65)
			5:
				_button(MOUSE_BUTTON_LEFT, _dice.randf() < 0.6)
			6, 7:
				var moved := InputEventMouseMotion.new()
				moved.relative = Vector2(_dice.randf_range(-260.0, 260.0), _dice.randf_range(-160.0, 220.0))
				_words.take_input(moved)
			8:
				if _dice.randf() < 0.4:
					_key(KEY_ESCAPE)
				elif not _words.holds_player() and not _way.is_busy():
					await _stand_at(_any_place())
		_wish = Vector2(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-0.3, 1.0)) if _dice.randf() < 0.3 and not _words.holds_player() else Vector2.ZERO
		await _ticks(_dice.randi_range(1, 16))
		_assert(_whole(), "after key %d the picture should be whole" % number)
		if _way.is_gone():
			break
	_wish = Vector2.ZERO
	_button(MOUSE_BUTTON_RIGHT, false)
	_button(MOUSE_BUTTON_LEFT, false)
	await _ticks(500)
	if _play.state in [Play.NOTING, Play.HOLDING]:
		_key(KEY_TAB)
	await _until(func() -> bool: return _play.state == Play.IDLE and not _words.holds_player(), 500)
	_assert(_play.state == Play.IDLE and not _words.holds_player(), "at the end the hands should be free, not in state %d" % _play.state)
	var kept := JSON.stringify(_play.to_save())
	_assert(JSON.parse_string(kept) is Dictionary, "what is kept should fit into a save")
	_play.world.clear()


func _test_made_exits_lead_to_the_end() -> void:
	await _stand_at("crooked")
	_level.set("_reached", 0)
	var stages := Way.PLACES.size()
	var rules := _way.maze.floor_two.rules
	rules.stay_in(3, "crooked")
	for number in stages:
		var was_in := rules.look
		_tell("我 是 出口")
		_assert(_play.world.leads_out_anywhere(), "with 「我是出口」 there should be a way out anywhere")
		await _until(func() -> bool: return not _way.is_busy() and not _level.is_busy(), 900)
		if _way.maze.floor_two.rules.phone_in_reach():
			_way.use()
			await _ticks(200)
		_key(KEY_F)
		await _ticks(5)
		var to: String = (_level.get("_going") as Dictionary).get("to", "")
		await _until(func() -> bool: return (_level.get("_going") as Dictionary).is_empty(), 600)
		# The look is the player's own choice: a word takes them on, not back into the hotel as it is. That is only before the lift to the church.
		var stays := 0 if to == Way.CHURCH else was_in
		_assert(rules.look == stays, "a made exit to %s should leave the look %d, not make it %d" % [to, stays, rules.look])
		await _ticks(80)
		_play.world.clear()
	_assert(int(_level.get("_reached")) >= 24, "made exits should lead to the last stretch, not stop at %s" % _level.get("_reached"))


# --- setup ------------------------------------------------------------------------------------------------------------


## The floor as the ride leaves it: its doors open, the player before them, the camera already in their eyes.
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
	_body.position = Vector3(0.0, 0.0, -1.6)
	stage.add_child(_body)
	stage.add_child(_eye)
	_eye.current = true
	var car := ElevatorCar.new()
	car.build()
	stage.add_child(car)
	car.transform = ElevatorRideCrossing.CAR_PLACE
	car.stand_in_building()
	car.set_doors_open(1.0)
	if _way.has_method(&"take_camera"):
		_way.call(&"take_camera", _eye, car)
	_way.receive(_body, _eye, car)
	if _way.has_method(&"camera_has_come"):
		_way.call(&"camera_has_come")
	_words = WordsInGameScript.new()
	_words.busy = func() -> bool: return false
	stage.add_child(_words)
	await _ticks(5)
	_play = _words.play
	_level = _way.words()
	_assert(_level != null, "floor two should have words")


## In the game's own order: the words first, with the picture as it was drawn last, then the player and the camera.
func _tick() -> void:
	_words.follow(null, _way.words(), 1, _eye, {}, "zh")
	_words.stands_at(_body.position)
	_words.advance(TICK)
	var turned: Vector2 = _words.turns(TICK, _yaw, _pitch)
	_yaw -= turned.x
	_pitch = clampf(_pitch - turned.y, -80.0, 80.0)
	_way.look(_yaw, _pitch)
	if _way.leads():
		_body.position = _way.lead(TICK, _wish, false).origin
	else:
		_way.walked(_body.position, true, TICK)
	await process_frame


func _ticks(count: int) -> void:
	for number in count:
		await _tick()


## Things change by the clock of the screen, which hardly moves without one.
func _changes(count: int) -> void:
	for number in count:
		_play.changer.advance(TICK)
		await _tick()


func _until(over: Callable, at_most: int) -> void:
	for number in at_most:
		if over.call():
			return
		await _tick()


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.y)


func _walk(count: int) -> void:
	_wish = Vector2(0.0, 1.0)
	await _ticks(count)
	_wish = Vector2.ZERO


func _stand(feet: Vector3, at: Vector3) -> void:
	_body.position = feet
	_way.hotel.filming.put(feet)
	_look_along(at - feet - Vector3.UP * EYE)


func _stand_on_plan(feet: Vector2, at: Vector3) -> void:
	var floor_two := _way.maze.floor_two
	floor_two.rules.x = feet.x
	floor_two.rules.y = feet.y
	_look_along(at - floor_two.global_transform * Vector3(feet.x, EYE, -feet.y))
	floor_two.rules.yaw = deg_to_rad(_yaw) - floor_two.global_rotation.y
	floor_two.rules.pitch = deg_to_rad(_pitch)


func _look_at_on_plan(feet: Vector2, at: Vector2) -> void:
	_stand_on_plan(feet, _way.maze.floor_two.global_transform * Vector3(at.x, EYE, -at.y))


func _look_along(ahead: Vector3) -> void:
	_yaw = rad_to_deg(atan2(-ahead.x, -ahead.z))
	_pitch = rad_to_deg(asin(clampf(ahead.normalized().y, -1.0, 1.0)))
	_way.look(_yaw, _pitch)


## Somewhere in the maze: neither its lobby nor what comes after it.
func _any_place() -> String:
	var places := Array(Way.PLACES).filter(func(place: String) -> bool: return not place in ["lobby", "church"])
	return places[_dice.randi() % places.size()]


func _stand_at(place: String) -> void:
	_assert(_way.start_at(place), "the player should be put at %s" % place)
	await _ticks(3)


func _tell(said: String) -> Dictionary:
	return _play.world.tell(Reader.read(Array(said.split(" ")), "zh"), _play._speaks_of(), _level.camera().global_position)


func _tell_about(thing: Thing, said: String) -> void:
	var told: Dictionary = _play.world.tell(Reader.read(Array(said.split(" ")), "zh"), thing, _level.camera().global_position)
	_assert(told["answer"] == "", "「%s」 should come true, not be answered %s" % [said, told["answer"]])
	_play._after_change(told["changed"])


func _whole() -> bool:
	return _level.camera().global_transform.is_finite() and is_finite(_level.camera().fov)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	if not _words.take_input(event) and key == KEY_F:
		_way.use()


func _button(button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	_words.take_input(event)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
