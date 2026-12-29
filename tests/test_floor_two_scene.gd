extends SceneTree
## Floor two as it is drawn: every piece of the white box is there, a modelled one can take its place, the lobby and the
## hall that lies in the same place are never there at once, a frame of the X-ray that was laid goes on showing what it
## showed, and the scene it is tried out in takes its keys.

const Floor = preload("res://scripts/world/floor_two/floor_two.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Picture = preload("res://scripts/world/floor_two/floor_two_picture.gd")
const FloorSide = preload("res://scripts/world/floor_two/floor_two_side.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Hud = preload("res://scripts/ui/floor_two_hud.gd")
const VIEWER := "res://scenes/tools/floor_two_viewer.tscn"
const PIECES := "res://source_assets/floor_two_whitebox/pieces.json"

const STEP := 1.0 / 60.0

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_test_every_piece_is_there()
	_test_a_model_takes_a_pieces_place()
	_test_a_rooms_front_is_there()
	await _test_the_floor()
	await _test_it_can_be_tried_out()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two scene tests passed")
	quit(0 if _failures.is_empty() else 1)


func _test_every_piece_is_there() -> void:
	var pieces := Pieces.new()
	pieces.uses_models = false
	for listed: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(PIECES)):
		var piece := pieces.piece(listed["name"])
		_assert(piece != null, "the white box has no %s" % listed["name"])
		if piece != null:
			piece.free()


## As Blender exports it: y up, a lamp in it. It has to lie as the white box's piece does and to be dimmed with it.
func _test_a_model_takes_a_pieces_place() -> void:
	var model := Node3D.new()
	var lamp := OmniLight3D.new()
	lamp.light_energy = 2.0
	lamp.position = Vector3(1.0, 2.2, -5.0)
	model.add_child(lamp)
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	var shining := StandardMaterial3D.new()
	shining.emission_enabled = true
	shining.emission_energy_multiplier = 3.0
	part.mesh.surface_set_material(0, shining)
	model.add_child(part)
	var piece := Pieces.ModelPiece.new(model)
	_assert((model.transform * lamp.position).is_equal_approx(Vector3(1.0, 5.0, 2.2)), "a model's up should be the plan's up")
	piece.set_light(0.5)
	_assert(is_equal_approx(lamp.light_energy, 1.0), "a model's lamps should be dimmed by its level")
	var own := part.get_active_material(0) as StandardMaterial3D
	_assert(is_equal_approx(own.emission_energy_multiplier, 1.5), "what shines in a model should be dimmed with it")
	_assert(is_equal_approx(shining.emission_energy_multiplier, 3.0), "another piece of the same model should keep its light")
	piece.set_light(1.0)
	_assert(is_equal_approx(lamp.light_energy, 2.0), "a model's lamps should come back as they were")
	piece.free()


## A guest room's frames and the wall round them are the room's own: without it there is a hole in the corridor, though its doors are shut.
func _test_a_rooms_front_is_there() -> void:
	for here: Plan.Room in Plan.new().rooms:
		for corridor: float in [here.near - Plan.HALF, here.far + Plan.HALF]:
			for away: float in [0.0, -5.0, 15.0]:
				_assert(FloorSide.shows_its_front(here, Vector2(here.x + away, corridor)), "%s should have its front %.0f m along the corridor" % [here.id, away])
			var outwards := signf(corridor - 0.5 * (here.near + here.far))
			_assert(FloorSide.shows_its_front(here, Vector2(here.x, corridor + 10.0 * outwards)), "%s should have its front from far before its door" % here.id)
		_assert(not FloorSide.shows_its_front(here, Vector2(here.x + 5.0, 0.5 * (here.near + here.far))), "%s should not be drawn from behind its wall" % here.id)


func _test_the_floor() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(640, 360)
	stage.msaa_3d = Viewport.MSAA_2X
	root.add_child(stage)
	var floor_two := Floor.new()
	floor_two.build()
	stage.add_child(floor_two)
	var hud := Hud.new()
	stage.add_child(hud)
	await process_frame
	# Out of the lobby and into the maze.
	var side := floor_two.outside
	floor_two.begin()
	_assert(floor_two.rules.in_lobby and _lobby_is_there(floor_two) and not side._hall.visible, "the player should begin in the lobby, with no hall about")
	_assert(floor_two.find_child("Inside", true, false) == null, "there should be one floor, drawn once")
	for i in 720:
		if i == 180:
			_assert(not floor_two.rules.in_lobby and _lobby_is_there(floor_two), "through its open door the lobby should still be there")
			floor_two.rules.places.twist_times["crooked"] = 99.0
		floor_two.advance(STEP, Vector2(0.0, 1.0))
		hud.show_rules(floor_two.rules, STEP)
		_assert(not (_lobby_is_there(floor_two) and side._hall.visible), "the lobby and the hall should never be there at once")
	_assert(floor_two.rules.x > Rules.LEFT_BEHIND_X and not _lobby_is_there(floor_two), "behind its shut door the lobby should be gone")
	floor_two.begin("exit")
	_assert(side._hall.visible and not _lobby_is_there(floor_two), "the hall should be there at the end")
	for corner: Array in side._bare_corners.values():
		_assert(corner.size() == 2 and not corner.any(_is_shown), "behind a monkey that is there the walls should be as they are")
	_assert(side._bare_corners.size() == 3, "each of the three monkeys has its corner")
	floor_two.rules.take(&"monkey_hear")
	floor_two.show_now()
	_assert(side._bare_corners[&"monkey_hear"].all(_is_shown), "a monkey that was taken along should leave no shadow on the walls")
	_assert(not side._bare_corners[&"monkey_see"].any(_is_shown), "the others' shadows should stay with them")
	var picture := floor_two.find_child("FloorTwoPicture", true, false) as Picture
	_settle(floor_two)
	_assert(not picture.visible and _doorways(side) == 0, "without X nothing should hang about")
	floor_two.begin("crooked")
	_settle(floor_two)
	floor_two.rules.recall(["lesson"])
	var right: Array = side._right_rings["crooked"]
	_assert(not (right[0][0] as Node3D).visible, "the straight rings are not there for somebody who sees them crooked")
	floor_two.hold_xray(true)
	floor_two.advance(STEP)
	_assert(floor_two.rules.held_up != null and _doorways(side) == 1, "what is held up should hang before the player at once")
	_assert(floor_two.rules.looks_in_sight() == 1 | 1 << floor_two.rules.held_up.behind, "and show another look")
	_assert((right[0][0] as Node3D).visible, "in which the straight rings are there")
	for i in roundi((Rules.HOLD_SECONDS + 0.1) / STEP):
		floor_two.advance(STEP)
	floor_two.hold_xray(false)
	floor_two.advance(STEP)
	_assert(floor_two.rules.portals.size() == 1 and floor_two.rules.held_up == null and _doorways(side) == 1, "held for long enough it should stay")
	var behind := floor_two.rules.portals[0].behind
	for i in 150:
		floor_two.advance(STEP, Vector2(0.0, 1.0))
	_assert(floor_two.rules.x > 11.5 and floor_two.rules.look == behind, "and the player walks through it into that look")
	_assert(floor_two.rules.portals.size() == 1 and (right[0][0] as Node3D).visible, "with the portal behind them, and the corridor straight")
	hud.show_rules(floor_two.rules, STEP)
	await process_frame
	stage.queue_free()
	await process_frame


func _test_it_can_be_tried_out() -> void:
	var viewer := (load(VIEWER) as PackedScene).instantiate()
	root.add_child(viewer)
	await process_frame
	var floor_two := viewer.get("floor_two") as Floor
	_assert(floor_two.rules.in_lobby, "it should open in the lobby")
	var from := floor_two.rules.x
	await _press(KEY_W, 20)
	_assert(floor_two.rules.x > from + 0.01, "W should walk")
	var starts := Rules.STARTS.keys()
	var keys: Array = (viewer.get_script() as GDScript).get_script_constant_map()["NUMBERS"]
	for number in starts.size():
		await _press(keys[number])
		var start: Array = Rules.STARTS[starts[number]]
		_assert(Vector2(floor_two.rules.x - start[0], floor_two.rules.y - start[1]).length() < 0.2, "%d should begin at %s" % [(number + 1) % 10, starts[number]])
	await _press(KEY_1)
	# A window of another shape: the picture keeps its own, and the inside has to be just as large.
	root.size = Vector2i(1512, 982)
	_send(KEY_X, true)
	for i in 20:
		await process_frame
	_assert(floor_two.rules.holding, "X should be held")
	_assert(is_equal_approx(floor_two.rules.aspect, 1512.0 / 850.0) or absf(floor_two.rules.aspect - 16.0 / 9.0) < 0.01, "the frame should be reckoned by the picture's own shape, not %.3f" % floor_two.rules.aspect)
	_send(KEY_X, false)
	await process_frame
	_assert(not floor_two.rules.holding, "X should be let go")
	await _press(KEY_R)
	_assert(floor_two.rules.in_lobby and floor_two.rules.time < 1.0, "R should begin again in the lobby")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	viewer.queue_free()
	await process_frame


func _press(key: Key, frames: int = 1) -> void:
	_send(key, true)
	for i in frames:
		await process_frame
	_send(key, false)
	await process_frame


func _send(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## How many portals are drawn, those that are held up only among them.
func _is_shown(part: MeshInstance3D) -> bool:
	return part.visible


func _doorways(side: FloorSide) -> int:
	return side._edges.filter(func(edge: Node3D) -> bool: return edge.visible).size()


## Where the lobby is modelled it stands before the rest of this floor does and goes by the same rules (`FloorTwoWay.lead`).
func _lobby_is_there(floor_two: Floor) -> bool:
	var lobby := floor_two.outside._lobby
	return lobby.visible if lobby != null else floor_two.rules.in_lobby or floor_two.rules.lobby_door > 0.0


## Past the first few frames, in which the inside is drawn once to have it ready.
func _settle(floor_two: Floor) -> void:
	for i in 10:
		floor_two.advance(STEP)


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
