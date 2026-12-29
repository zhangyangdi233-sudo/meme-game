extends SceneTree
## The walking view's shake (`scripts/world/walk_sway.gd`): nothing while the player stands, a small drop at every
## contact at the footsteps' own stride, more at a sprint, gone soon after the last step, and nothing from a jump.
## Through the Reality scene adapter: only a walking player's own look has it, never one the settings or the CRT hold.

const WalkSwayScript = preload("res://scripts/world/walk_sway.gd")
const RealitySceneAdapterScript = preload("res://scripts/world/reality_scene_adapter.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const RoomContentScript = preload("res://scripts/game/room_content.gd")
const RoomRulesScript = preload("res://scripts/game/room_rules.gd")

const TICK := 1.0 / 60.0
const STRIDE := 1.95

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	await _run()
	if _failures.is_empty():
		print("walk sway tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	for action_name in ["reality_forward", "reality_back", "reality_left", "reality_right", "reality_sprint"]:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
	_test_standing_still_never_moves_the_view()
	_test_each_contact_drops_the_view_a_little()
	_test_a_sprint_shakes_more_and_a_stop_ends_it()
	_test_a_jump_is_no_step()
	_test_the_sounding_step_sets_the_pace()
	await _test_only_a_walking_players_look_shakes()


func _test_standing_still_never_moves_the_view() -> void:
	var sway := WalkSwayScript.new()
	for tick in 120:
		sway.advance(Vector3(2.0, 0.0, 1.0), true, STRIDE, TICK)
	_assert_true(sway.strength() == 0.0, "standing should leave the view at rest")
	_assert_true(sway.offset() == Vector2.ZERO and sway.turn() == Vector2.ZERO, "a view at rest should be nowhere else")


func _test_each_contact_drops_the_view_a_little() -> void:
	var sway := WalkSwayScript.new()
	var heights := _walk(sway, 3.3, 4.0)
	var settled := heights.slice(60)
	var lowest: float = settled.min()
	_assert_true(lowest < -0.015 and lowest > -0.04, "a step should drop the view by a few centimetres: %f" % lowest)
	_assert_true(settled.max() > -0.004, "between two contacts the view should be back up: %f" % settled.max())
	var contacts := 0
	for index in range(1, settled.size() - 1):
		if settled[index] < settled[index - 1] and settled[index] <= settled[index + 1] and settled[index] < -0.01:
			contacts += 1
	_assert_true(absi(contacts - 5) <= 1, "3 s at 3.3 m/s are five steps: %d" % contacts)
	_assert_true(absf(sway.offset().x) < 0.02 and absf(sway.turn().y) < 0.5 and absf(sway.turn().x) < 0.5, "the sway should stay small")


func _test_a_sprint_shakes_more_and_a_stop_ends_it() -> void:
	var walk: float = _walk(WalkSwayScript.new(), 3.3, 4.0).min()
	var sway := WalkSwayScript.new()
	var run: float = _walk(sway, 6.105, 4.0).min()
	_assert_true(run < walk * 1.3, "a sprint should shake more than a walk: %f and %f" % [run, walk])
	for tick in 90:
		sway.advance(Vector3.ZERO if tick == 0 else Vector3.ONE * 0.0, true, STRIDE, TICK)
	_assert_true(sway.strength() < 0.01, "the shake should end soon after the last step: %f" % sway.strength())


func _test_a_jump_is_no_step() -> void:
	var sway := WalkSwayScript.new()
	sway.advance(Vector3.ZERO, true, STRIDE, TICK)
	sway.advance(Vector3(0.0, 0.0, 12.0), true, STRIDE, TICK)
	_assert_true(sway.strength() == 0.0, "being put somewhere else should not shake the view")


func _test_the_sounding_step_sets_the_pace() -> void:
	var sway := WalkSwayScript.new()
	_walk(sway, 3.3, 2.0)
	var place := Vector3(3.3 * 2.0, 0.0, 0.0)
	sway.advance(place, true, STRIDE, TICK, 0.0)
	var at_contact: float = sway.offset().y / sway.strength()
	sway.advance(place, true, STRIDE, TICK, 0.5)
	var between: float = sway.offset().y / sway.strength()
	_assert_true(at_contact < -0.02 and between > -0.001, "the view should be lowest at the contact that sounds: %f and %f" % [at_contact, between])


func _test_only_a_walking_players_look_shakes() -> void:
	var progress := ProgressScript.jump_to_round(ProgressScript.initial(), 1)
	var room := RoomContentScript.room(1)
	var deps := {
		"day_progress": {"tower_floor": 1, "day": 1},
		"chapter_one_progress": progress,
		"view_state": "npc_up",
		"room_state": RoomRulesScript.world_state(room, {}, 1, ProgressScript.started_events(progress), ProgressScript.ended_events(progress)),
		"room_events": room.get("events", []),
		"run_seed": 1701,
	}
	var host := Node3D.new()
	root.add_child(host)
	var adapter = RealitySceneAdapterScript.new()
	adapter.attach_to(host)
	adapter.build_world_nodes()
	adapter.rebuild_floor(deps)
	await process_frame
	adapter.player.position = Vector3(-1.0, 0.05, 1.5)
	await _tick(adapter, deps, 20)
	_assert_true(not adapter.pose().has("sway_offset"), "a standing player's look should rest")
	Input.action_press("reality_forward")
	await _tick(adapter, deps, 20)
	_assert_true(adapter.pose().has("sway_offset") and adapter.pose().has("sway_turn"), "a walking player's look should shake")
	adapter._terminal_active = true
	_assert_true(not adapter.pose().has("sway_offset"), "a look the CRT holds should rest")
	adapter._terminal_active = false
	adapter.set_paused(true)
	await _tick(adapter, deps, 120)
	_assert_true(not adapter.pose().has("sway_offset"), "a held world should let the look come to rest")
	Input.action_release("reality_forward")
	host.free()
	await process_frame


func _tick(adapter, deps: Dictionary, ticks: int) -> void:
	for tick in ticks:
		await physics_frame
		adapter.update_player(TICK, deps)


## Walks along x and returns how high the view stood at every tick.
func _walk(sway: WalkSwayScript, speed: float, seconds: float) -> Array[float]:
	var heights: Array[float] = []
	for tick in roundi(seconds / TICK):
		sway.advance(Vector3(speed * tick * TICK, 0.0, 0.0), true, STRIDE, TICK)
		heights.append(sway.offset().y)
	return heights


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
