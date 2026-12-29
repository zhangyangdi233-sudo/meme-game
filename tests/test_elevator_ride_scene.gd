extends SceneTree
## The full version in the whole game: the dream's last elevator does not end it but rides on to floor two. Its doors shut before
## the player's own eyes, and then it is seen from its security camera, until the player has taken that off its wall there and
## stands in their own eyes at once (in a level that films them itself: test_elevator_ride_taking.gd). The ride is made behind
## their walk through the dream, and travels on for a floor two that is late; the dream goes behind the shut doors, settings
## hold the ride under a picture that does not change, and whoever leaves in the middle of it leaves nothing behind. Floor
## two is a level like any other: the game goes on there, no title comes at the end of its corridor (planner, 2026-12-26),
## and a save made there or on the way there goes on in the elevator that arrives. Here a plain room stands for it. Holding
## Space skips the ride, a tap does not. The demo makes none of this, and ends a run of the full version on its title.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const WAYS := ["door"]
const LAST_ROUND := ProgressScript.BASEMENT_ROUND_COUNT
const TEST_SAVE_PATH := "user://test_elevator_ride_scene_save.dat"
const TEST_PREFERENCES_PATH := "user://test_elevator_ride_scene_preferences.cfg"
const TICK := 1.0 / 60.0

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	_remove_files()
	await _run()
	_remove_files()
	if _failures.is_empty():
		print("elevator ride scene tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	# With the hotel itself: test_hotel_visit_scene.gd.
	HotelVisit.left_out = true
	var scene := load("res://scenes/babel_meme_game.tscn") as PackedScene
	var game_root = scene.instantiate()
	game_root._save_path = TEST_SAVE_PATH
	root.add_child(game_root)
	await process_frame
	game_root._locale.preferences_path = TEST_PREFERENCES_PATH
	game_root._locale.set_locale("zh")
	game_root.new_game()
	await process_frame
	while game_root.game.advance_opening_narration():
		pass
	game_root.game.complete_opening_knock()
	game_root.game.open_opening_door()
	game_root.game.pick_up_phone()
	game_root._save_progress()
	game_root.show_main_menu()
	await process_frame
	_assert_true(game_root.continue_game(), "setup should continue the basement save")
	await process_frame
	await _test_the_demo_makes_no_ride(game_root)
	_play(game_root, true)
	await _test_the_ride_is_made_behind_the_dream(game_root)
	await _test_a_jump_takes_the_ride_that_waits_away(game_root)
	await _test_the_doors_shut_before_the_players_own_eyes(game_root)
	await _test_the_last_elevator_rides_on(game_root)
	await _test_the_dream_goes_behind_the_shut_doors(game_root)
	await _test_the_debug_panel_lies_over_the_picture(game_root)
	await _test_settings_hold_the_ride(game_root)
	await _test_the_doors_open_on_floor_two_and_the_player_walks_out(game_root)
	await _test_the_game_goes_on_on_floor_two(game_root)
	await _test_a_save_on_floor_two_goes_on_in_the_elevator(game_root)
	await _test_a_save_with_the_phone_up_has_its_hands_free(game_root)
	await _test_the_main_menu_leaves_nothing_of_a_ride(game_root)
	await _test_holding_space_skips_the_ride(game_root)
	await _test_a_jump_out_of_the_ride_gives_the_picture_back(game_root)
	await _test_the_panel_leads_back_into_the_dream(game_root)
	await _test_settings_on_the_last_step_put_the_ride_off(game_root)
	await _test_floor_two_may_come_late(game_root)
	await _test_the_two_versions_share_the_save(game_root)
	await _test_a_ride_that_cannot_be_made_is_not_tried_again(game_root)
	game_root.queue_free()
	await process_frame


func _test_the_demo_makes_no_ride(game_root) -> void:
	_assert_true(not game_root._full_version, "a run without --full-version should be the demo")
	await _jump(game_root, LAST_ROUND)
	await _leave_the_last_round(game_root)
	for frame in 30:
		await physics_frame
	_assert_true(game_root._in_dream(), "setup should walk the dream")
	_assert_true(game_root._reality_scene_adapter._crossing == null and _find(game_root, "ElevatorRideCrossing") == null, "the demo should make no ride")


func _test_the_ride_is_made_behind_the_dream(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	await _wait_for_the_ride(adapter)
	var crossing: ElevatorRideCrossing = adapter._crossing
	_assert_true(crossing != null and crossing.built, "the ride should be made while the player walks the dream")
	_assert_true(adapter._floor_two != null and not adapter._floor_two.is_inside_tree(), "what stands on floor two should wait outside the world")
	_assert_true(not crossing.riding() and not crossing._picture_layer.visible and not crossing._glass.visible, "nothing of the ride should show in the dream")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "the dream should be walked as ever")
	_assert_true(not root.disable_3d, "the dream should be drawn")


func _test_a_jump_takes_the_ride_that_waits_away(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	var waits: Node3D = adapter._floor_two
	await _jump(game_root, 2)
	_assert_true(not is_instance_valid(crossing) and not is_instance_valid(waits), "a jump should take the ride and what waits for it away")
	_assert_true(adapter._crossing == null and adapter._floor_two == null, "nothing should be left to ride into")


## In the elevator the player still sees with their own eyes: they turn round, the dark dream stays before the doors until these
## have met, and none of it is theirs to steer.
func _test_the_doors_shut_before_the_players_own_eyes(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	await _step_into_the_last_elevator(game_root)
	var crossing: ElevatorRideCrossing = adapter._crossing
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "elevator", "the elevator should ride instead of ending the game")
	_assert_eq(ProgressScript.phase_of(game_root.game.chapter_one_progress), ProgressScript.PHASE_FLOOR_TWO, "the state should be on floor two already")
	_assert_true(crossing.before_own_eyes() and not adapter.on_security_camera() and not root.disable_3d, "but the player should see for themselves still")
	_assert_true(game_root._vhs_overlay.visible and game_root._vignette.visible and not crossing._picture_layer.visible, "in the game's own picture")
	_assert_true(crossing.car == adapter._ending._onward and adapter._ending.is_ancestor_of(crossing.car), "it should be the dream's own elevator, still in it")
	_assert_true(game_root._phone_locked(), "the phone should stay down")
	_assert_true(adapter.world_save_pose().is_empty(), "no place in the elevator should be saved")
	var settings_open = game_root._value_model(PropertyKeysScript.SETTINGS_OPEN)
	_tick(game_root, 1.2)
	var doors: float = crossing.car.doors_open
	_assert_true(doors < 1.0 and doors > 0.0, "its doors should be shutting: %.2f" % doors)
	_assert_true(adapter._ending.passage.darkness > 0.8, "and the hall before them be going black: %.2f" % adapter._ending.passage.darkness)
	settings_open.write(true)
	await process_frame
	_tick(game_root, 0.5)
	_assert_eq(crossing.car.doors_open, doors, "they should wait under open settings")
	settings_open.write(false)
	await process_frame
	var yaw: float = adapter.yaw
	Input.action_press("reality_forward")
	adapter.apply_look_delta(Vector2(300.0, 0.0), 0.1)
	_assert_eq(adapter.yaw, yaw, "the look should not be theirs")
	for tick in 60 * 6:
		_assert_true(adapter._ending.ended == 0.0 and adapter._ending.passage.visible, "the dream should stay before the doors until they have met")
		_tick(game_root, TICK)
		if not crossing.before_own_eyes():
			break
		_assert_true(crossing.car.holds_player(), "and the player inside them: %s" % str(crossing.car.to_local(adapter.player.position)))
	Input.action_release("reality_forward")
	_assert_true(crossing.car.doors_open <= 0.0, "then they should be shut: %.2f" % crossing.car.doors_open)
	_assert_true(absf(wrapf(adapter.yaw - 180.0, -180.0, 180.0)) < 1.0, "with the player looking at them: %.1f" % adapter.yaw)


func _test_the_last_elevator_rides_on(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	_assert_true(crossing.riding() and crossing._picture_layer.visible, "the security camera's picture should show")
	_assert_true(crossing._picture_layer.layer > game_root._canvas.layer, "it should lie over the game's own interface")
	_assert_true(root.disable_3d, "the view under the picture need not be drawn")
	_assert_true(not game_root._vhs_overlay.visible and not game_root._vignette.visible, "the game's own filter belongs to the player's eyes")
	_assert_true(adapter.player.position.distance_to(crossing.car.global_position) < 1.8, "the player should stand in it: %s" % str(adapter.player.position))
	_assert_true(game_root._phone_locked(), "the phone should stay down")
	_assert_true(adapter.world_save_pose().is_empty(), "no place in the elevator should be saved")


func _test_the_debug_panel_lies_over_the_picture(game_root) -> void:
	_push_key(game_root, KEY_F9)
	await process_frame
	var panel := Harness.find_node_by_name(game_root, "ChapterDebugPanel") as Control
	_assert_true(panel != null and panel.is_visible_in_tree(), "F9 should show the debug panel in the ride too")
	if panel != null:
		_assert_true(panel.get_canvas_layer_node().layer > game_root._reality_scene_adapter._crossing._picture_layer.layer, "and over the camera's picture, where it can be seen")
	_push_key(game_root, KEY_F9)
	await process_frame


func _test_settings_hold_the_ride(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	var settings_open = game_root._value_model(PropertyKeysScript.SETTINGS_OPEN)
	settings_open.write(true)
	await process_frame
	var clock: float = crossing.ride.time
	_tick(game_root, 0.5)
	_assert_eq(crossing.ride.time, clock, "the ride should wait under open settings")
	_assert_true(crossing._picture_layer.layer < game_root._canvas.layer, "the settings should lie over its picture")
	_assert_true(not game_root._vhs_overlay.visible and not game_root._vignette.visible, "but nothing else of the game's own should")
	game_root._present_vhs(false)
	game_root._present_vhs(true)
	_assert_true(not game_root._vhs_overlay.visible, "not even when the filter is switched on in them")
	settings_open.write(false)
	await process_frame
	_tick(game_root, 0.1)
	_assert_true(crossing.ride.time > clock and crossing._picture_layer.layer > game_root._canvas.layer, "the ride should go on once they are closed")


func _test_the_dream_goes_behind_the_shut_doors(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	var ending: DreamEnding = adapter._ending
	var gap := INF
	for tick in 600:
		_tick(game_root, TICK)
		if not adapter.in_dream():
			gap = crossing.car.doors_open
			break
	_assert_true(gap <= 0.0, "the dream should go only behind shut doors: %s" % str(gap))
	await process_frame
	await process_frame
	_assert_true(not is_instance_valid(ending) and AudioServer.get_bus_index(DreamSound.ALL_BUS) < 0, "nothing of the dream should be left or heard")
	_assert_true(is_instance_valid(crossing.car) and crossing.is_ancestor_of(crossing.car), "the elevator should ride on by itself")
	_assert_true(not adapter._floor_two.is_inside_tree(), "floor two should not be put up in the middle of a picture")
	_assert_true(adapter.player.position.distance_to(crossing.car.global_position) < 1.8, "the player should be carried with it: %s" % str(adapter.player.position))
	_assert_true(game_root._camera.global_position.distance_to(adapter.player.position + Vector3(0.0, RealitySceneAdapter.EYE_HEIGHT, 0.0)) < 0.5, "and their view with them: %s" % str(game_root._camera.global_position))
	_assert_eq(int(root.msaa_3d), int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")), "the drawing should be the game's own again")
	_assert_eq(game_root.session_mode(), "gameplay", "the title should not come")
	_assert_true(Harness.find_node_by_name(game_root, "DoorFade") == null, "the ride should bring no black of the game's own")
	_assert_true(Harness.find_node_by_name(game_root, "BasementRoom") == null and not adapter.floor.visible, "nothing else should be built under it")
	for player in [game_root._audio_controller.phone_ambience, game_root._audio_controller.reality_ambience, game_root._audio_controller.pollution_ambience]:
		_assert_eq(float(player.get_meta("target_volume_db")), -60.0, "the game's own music should stay silent")


func _test_the_doors_open_on_floor_two_and_the_player_walks_out(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	var blacks := 0
	var was_black := false
	var stands := [Vector3.INF]
	crossing.crossed.connect(func(place: Transform3D, _velocity: Vector3, _wish: Vector2) -> void: stands[0] = place.origin)
	var cuts := MotionBlur.cuts
	_assert_true(crossing.ride.is_told(), "the game's own ride is told")
	crossing.reads_by_itself = true
	Input.action_press("reality_forward")
	for tick in 9000:
		# Whatever keys are held, he comes back and takes the camera.
		if crossing.ride.part() in ElevatorRideCrossing.ARRIVED:
			Input.action_press("reality_right")
		var stood: bool = adapter._floor_two.is_inside_tree()
		_tick(game_root, TICK)
		if crossing.ride.black and not was_black:
			blacks += 1
		was_black = crossing.ride.black
		if not stood and adapter._floor_two.is_inside_tree():
			_assert_true(blacks == 1 and crossing.ride.black and crossing.outside == adapter._floor_two, "floor two should be put before the doors in the first black")
		if not crossing.riding():
			break
	Input.action_release("reality_right")
	_assert_true(absf(crossing.ride.heading) > 20.0, "setup should have him face the camera, not the doors: %.0f degrees" % crossing.ride.heading)
	var facing: Vector3 = game_root._camera.global_rotation_degrees
	_assert_true(absf(wrapf(facing.y - adapter.yaw, -180.0, 180.0)) < 1.0, "the view should stand in the player's eyes at once, not turn there: %.1f degrees off" % wrapf(facing.y - adapter.yaw, -180.0, 180.0))
	_assert_true(game_root._camera.global_position.distance_to(stands[0] + Vector3(0.0, RealitySceneAdapter.EYE_HEIGHT, 0.0)) < 0.05, "and where they came out: %s, not %s" % [game_root._camera.global_position, stands[0]])
	_assert_eq(MotionBlur.cuts, cuts + 1, "that is a cut, and its first picture should not be smeared")
	_assert_true(game_root._vhs_overlay.visible and game_root._vignette.visible, "the game's own filter should lie over it again")
	_assert_eq(float(crossing._glass._material.get_shader_parameter("lens_bow")), game_root._vhs_overlay.lens_bow(), "the print should know how far that filter bows the view")
	_assert_eq(blacks, 6, "the camera should go black for each of its five texts and once under the hand")
	_assert_true(not crossing.riding() and not crossing._picture_layer.visible, "with the camera off its wall its picture should go")
	_assert_true(not root.disable_3d, "and the player's own view come back")
	_assert_true(crossing._glass.visible, "the print of the hand should still be before their eyes")
	_assert_true(crossing.car.doors_open >= 1.0, "the doors should stand open")
	var out: Vector3 = crossing.to_local(adapter.player.position)
	_assert_true(absf(out.x) < 0.4 and out.z > 0.8 and out.z < 1.3, "the player should stand where the camera hung over them: %s" % str(out))
	_assert_true(absf(angle_difference(deg_to_rad(adapter.yaw), 0.0)) < 0.02, "looking out of the doors: %s" % str(adapter.yaw))
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "the elevator should have let go of them")
	_assert_true(game_root._in_world_view() and not game_root._reality_interaction_is_active(), "they should have the look and their feet")
	_assert_true(game_root._phone_locked(), "the phone should stay down")
	Input.action_press("reality_xray")
	await process_frame
	_assert_true(game_root._world_hotkeys_installed and game_root.game.basement_xray_works() and not game_root._xray_tint.visible, "X is floor two's to give, and the game's old veil should not lie over it")
	Input.action_release("reality_xray")
	var yaw: float = adapter.yaw
	adapter.apply_look_delta(Vector2(-100.0, 0.0), 0.1)
	await physics_frame
	await process_frame
	_assert_true(absf(adapter.yaw - yaw) > 5.0, "the look should be the player's again")
	adapter.yaw = 0.0
	var steps: int = adapter._footsteps.step_count
	for frame in 170:
		await physics_frame
	Input.action_release("reality_forward")
	_assert_true(crossing.to_local(adapter.player.position).z < -4.0, "the player should walk into floor two: %s" % str(adapter.player.position))
	_assert_true(adapter._footsteps.step_count > steps, "its carpet should sound underfoot")
	_assert_true(crossing.car.doors_open < 1.0, "the elevator should shut behind them")
	_tick(game_root, 2.5)
	_assert_true(crossing.over(), "the print should have dried and the doors met")
	_assert_true(crossing._picture_layer == null and crossing._view == null, "and what the camera's picture was drawn in should be given back")


## Floor two does not end: whoever walks to the end of its corridor still plays, and no title and no black comes. The phone
## and F of the game before it do nothing there.
func _test_the_game_goes_on_on_floor_two(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter.player.position = adapter._crossing.to_global(Vector3(0.0, 0.05, -11.0))
	Input.action_press("reality_forward")
	for frame in 240:
		await physics_frame
		if str(adapter.interaction_outcome().get("kind")) != "none" or game_root.session_mode() != "gameplay":
			break
	Input.action_release("reality_forward")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "nothing should end at the end of the corridor")
	_assert_eq(game_root.session_mode(), "gameplay", "the game should go on")
	_assert_true(_find(game_root, "TitleCard") == null and _find(game_root, "DoorFade") == null, "with no title and no black")
	_assert_eq(ProgressScript.phase_of(game_root.game.chapter_one_progress), ProgressScript.PHASE_FLOOR_TWO, "on floor two")
	_assert_true(adapter.player.is_on_floor() and adapter._crossing.to_local(adapter.player.position).z < -12.0, "where the player stands: %s" % str(adapter.player.position))
	for key: Key in [KEY_F, KEY_TAB]:
		_push_key(game_root, key)
		await process_frame
		_assert_eq(str(game_root._phone_shell_snapshot().get("view_state")), "npc_up", "the phone should stay down: %s" % OS.get_keycode_string(key))
		_assert_eq([str(adapter.interaction_outcome().get("kind")), game_root.session_mode()], ["none", "gameplay"], "and nothing else should come of it: %s" % OS.get_keycode_string(key))
	for part: Control in [game_root._phone_dock.get_tab(), game_root._phone_dock.get_body(), game_root._world_prompt]:
		_assert_true(not part.is_visible_in_tree(), "and nothing of the game before should show: %s" % part.name)
	_assert_true(adapter.world_save_pose().is_empty(), "no place on floor two should be saved, it begins in its elevator")


## Leaving for the main menu on floor two and coming back: the elevator arrives there once more, and nothing of the title
## or of the ride's scares comes before it.
func _test_a_save_on_floor_two_goes_on_in_the_elevator(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	var left: ElevatorRideCrossing = adapter._crossing
	_assert_true(ProgressScript.has_arrived(game_root.game.chapter_one_progress), "the run should know that the player has been there")
	game_root.show_main_menu()
	await process_frame
	await process_frame
	_assert_eq(game_root.session_mode(), "main_menu", "the main menu should show")
	_assert_true(not is_instance_valid(left) and _find(game_root, "ElevatorRideCrossing") == null and not adapter.past_dream(), "with nothing of floor two behind it")
	await _go_on_in_the_elevator(game_root)
	var crossing: ElevatorRideCrossing = adapter._crossing
	var blacks := 0
	Input.action_press("reality_forward")
	for tick in 1200:
		_tick(game_root, TICK)
		blacks += int(crossing.ride.black)
		if not crossing.riding():
			break
	Input.action_release("reality_forward")
	_assert_true(not crossing.riding() and adapter._floor_two.is_inside_tree(), "the player should have the camera on floor two")
	_assert_true(not crossing.ride.is_told() and blacks == 0, "without the texts and the scares of the ride there")
	_assert_true(not root.disable_3d and game_root._in_world_view() and crossing._glass.visible, "and stand there in their own eyes")
	await process_frame
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "with their feet")
	_assert_eq(game_root.session_mode(), "gameplay", "the game goes on there")


## A save that was looking at the phone, or whose look is broken, comes back with the player's own hands on floor two: there is no phone to put away.
func _test_a_save_with_the_phone_up_has_its_hands_free(game_root) -> void:
	for look: Variant in ["phone_down", "moon", null]:
		game_root.show_main_menu()
		await process_frame
		var reader := FileAccess.open(TEST_SAVE_PATH, FileAccess.READ)
		var payload: Dictionary = reader.get_var()
		reader.close()
		_assert_true((payload["game"]["state"] as Dictionary).has("view_state"), "setup should find the look in the save")
		payload["game"]["state"]["view_state"] = look
		var writer := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		writer.store_var(payload)
		writer.close()
		_assert_true(game_root.continue_game(), "the save should continue")
		await process_frame
		_assert_true(game_root._in_world_view() and game_root._reality_scene_adapter.past_dream(), "a save that looks at %s should have the player's hands free" % str(look))


## Leaving for the main menu in the middle of the ride: the picture goes, the view is drawn again, and the save goes on in
## the elevator, with all of the ride before it.
func _test_the_main_menu_leaves_nothing_of_a_ride(game_root) -> void:
	await _step_into_the_last_elevator(game_root)
	var adapter = game_root._reality_scene_adapter
	_tick(game_root, 7.0)
	var crossing: ElevatorRideCrossing = adapter._crossing
	_assert_true(crossing.riding() and not adapter.in_dream(), "setup should be in the middle of the ride")
	game_root.show_main_menu()
	await process_frame
	await process_frame
	_assert_eq(game_root.session_mode(), "main_menu", "the main menu should show")
	_assert_true(not is_instance_valid(crossing) and _find(game_root, "ElevatorRideCrossing") == null, "the ride should be gone")
	_assert_true(not root.disable_3d, "the view should be drawn again")
	await _go_on_in_the_elevator(game_root, false)
	crossing = adapter._crossing
	_assert_true(crossing.ride.is_told() and crossing.ride.smudge == 0.0, "whoever has not been on floor two yet takes the whole ride")
	for tick in 60 * 12:
		_tick(game_root, TICK)
		if crossing.ride.page != null:
			break
	_assert_true(crossing.ride.page != null and crossing._text.visible, "with what is to be read on the way, not in %s" % crossing.ride.part())


func _test_holding_space_skips_the_ride(game_root) -> void:
	await _step_into_the_last_elevator(game_root)
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	var heard := INF
	for frame in 60 * 8:
		await physics_frame
		if not adapter.in_dream():
			break
		heard = adapter._ending.sound._through
	_assert_eq(heard, 0.0, "the dream should be silent before it goes, or its last moment clicks")
	_hold_space(true)
	_tick(game_root, 0.3)
	_hold_space(false)
	_tick(game_root, 0.1)
	_assert_true(crossing.riding() and crossing.ride.part() == &"stroll", "a tap should skip nothing: %s" % crossing.ride.part())
	_hold_space(true)
	for frame in 180:
		await physics_frame
		if crossing.ride.part() == &"arrival":
			break
	_hold_space(false)
	_assert_eq(crossing.ride.part(), &"arrival", "holding Space should go to just before the doors open")
	_assert_true(crossing.riding() and not adapter.in_dream() and adapter._floor_two.is_inside_tree(), "on floor two, still in the camera's picture")
	_assert_true(crossing.ride.smudge > 0.0, "his print should be on the lens all the same")
	Input.action_press("reality_forward")
	for tick in 900:
		_tick(game_root, TICK)
		if not crossing.riding():
			break
	Input.action_release("reality_forward")
	_assert_true(not crossing.riding() and crossing._glass.visible, "the player should have the camera as ever, with the print before their eyes")


## A jump to another round in the middle of the ride: its picture goes, and the game's own is whole again.
func _test_a_jump_out_of_the_ride_gives_the_picture_back(game_root) -> void:
	for seconds: float in [1.0, 3.35, 5.0]:
		await _step_into_the_last_elevator(game_root)
		_tick(game_root, seconds)
		var adapter = game_root._reality_scene_adapter
		_assert_true(adapter.on_security_camera() == (seconds > 4.0) and adapter._crossing._picture_layer.visible == (seconds > 3.0), "setup should be before, in and after the tear, at %.2f s" % seconds)
		await _jump(game_root, 2)
		_assert_true(not adapter.on_security_camera() and not root.disable_3d and adapter._crossing == null, "the ride should be gone after %.2f s" % seconds)
		_assert_true(game_root._vhs_overlay.visible and game_root._vignette.visible, "the game's own picture should be whole again")


## The F9 panel's dream, for whoever tests: from wherever one is, the dream begins where its last elevator is about to come,
## and the ride behind it is the whole one, though this run has been on floor two before.
func _test_the_panel_leads_back_into_the_dream(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	for from: String in ["the ride", "floor two", "the basement", "the dream", "the opening"]:
		match from:
			"the ride":
				await _step_into_the_last_elevator(game_root)
				_tick(game_root, 5.0)
				_assert_true(adapter.on_security_camera(), "setup should be in the ride")
			"floor two":
				game_root.game.jump_to_floor_two()
				_assert_true(ProgressScript.has_arrived(game_root.game.chapter_one_progress), "setup should have been on floor two")
			"the basement":
				await _jump(game_root, 2)
			"the opening":
				game_root.new_game()
				await process_frame
				_assert_eq(game_root.session_mode(), "prologue", "setup should be in the opening")
		GameEventBus.raise(UiIntentsScript.DREAM_JUMP_REQUESTED)
		for frame in 4:
			await process_frame
		_assert_true(adapter.in_dream() and not adapter.past_dream(), "from %s: the player should be in the dream" % from)
		_assert_eq(game_root.session_mode(), "gameplay", "from %s: and play" % from)
		_assert_true(not adapter.on_security_camera() and not root.disable_3d and game_root._vhs_overlay.visible, "from %s: seeing with their own eyes" % from)
		_assert_true(not ProgressScript.has_arrived(game_root.game.chapter_one_progress), "from %s: with floor two still to come" % from)
	Input.action_press("reality_forward")
	for frame in 60 * 25:
		await physics_frame
		if adapter._crossing != null and adapter._crossing.car != null:
			break
	Input.action_release("reality_forward")
	await process_frame
	_assert_true(adapter._crossing != null and adapter._crossing.car != null and adapter._crossing.ride.is_told(), "the elevator should be there to walk into, and the ride the whole one")


## Settings opened on the last step before the elevator: the player slides into it, but the ride waits, and the dream stays
## in sight behind the settings.
func _test_settings_on_the_last_step_put_the_ride_off(game_root) -> void:
	await _stand_before_the_last_elevator(game_root)
	var adapter = game_root._reality_scene_adapter
	var settings_open = game_root._value_model(PropertyKeysScript.SETTINGS_OPEN)
	adapter.player.position = Vector3(0.0, 0.03, -66.9)
	adapter.player.velocity = Vector3(0.0, 0.0, -6.1)
	settings_open.write(true)
	for frame in 60:
		await physics_frame
	_assert_true(adapter._ending.passage._car.boarded(), "setup should slide into the elevator: %s" % str(adapter.player.position))
	_assert_true(not adapter.on_security_camera() and not root.disable_3d, "the dream should still be what is seen")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "none", "the elevator should not have taken the player yet")
	settings_open.write(false)
	for frame in 10:
		await physics_frame
	_assert_true(adapter.past_dream() and adapter._crossing.before_own_eyes(), "it should once they are closed")


## Whoever is in the elevator before floor two is made rides all the same, and it travels until the floor is there.
func _test_floor_two_may_come_late(game_root) -> void:
	await _step_into_the_last_elevator(game_root, true)
	var adapter = game_root._reality_scene_adapter
	var crossing: ElevatorRideCrossing = adapter._crossing
	_assert_true(crossing != null and crossing.before_own_eyes(), "the ride should begin without floor two")
	if crossing == null or not crossing.before_own_eyes():
		return
	_tick(game_root, 4.0)
	_assert_true(crossing.riding() and adapter.on_security_camera(), "and go on")
	for frame in 3000:
		await physics_frame
		if adapter._floor_two != null:
			break
	_assert_true(adapter._floor_two != null, "floor two should be made during the ride")
	crossing.reads_by_itself = true
	Input.action_press("reality_forward")
	for tick in 9000:
		_tick(game_root, TICK)
		if not crossing.riding():
			break
	Input.action_release("reality_forward")
	_assert_true(not crossing.riding() and adapter._floor_two.is_inside_tree(), "and the player should have the camera there")


## Demo and full version have one save. A run left on floor two has ended the demo; opened in the full version again, that same
## save is on floor two.
func _test_the_two_versions_share_the_save(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	game_root.show_main_menu()
	await process_frame
	game_root._full_version = false
	_assert_true(game_root.continue_game(), "the demo should open the save")
	for frame in 6:
		await process_frame
	_assert_eq(game_root.session_mode(), "ending", "the demo should show its title")
	_assert_true(_find(game_root, "ElevatorRideCrossing") == null and not adapter.past_dream(), "with no ride behind it")
	game_root.show_main_menu()
	await process_frame
	game_root._full_version = true
	# The demo has forgotten that they had got there.
	await _go_on_in_the_elevator(game_root, false)


## A copy of the game in which a file of the ride is missing: the ride is not tried again in every tick, and the player stands still.
func _test_a_ride_that_cannot_be_made_is_not_tried_again(game_root) -> void:
	var adapter = game_root._reality_scene_adapter
	adapter._clear_crossing()
	adapter._make_crossing_ready()
	var broken: ElevatorRideCrossing = adapter._crossing
	broken._tried = true
	_assert_true(not broken.build(), "setup should have a ride that cannot be made")
	adapter._built_stage = ProgressScript.PHASE_FLOOR_TWO
	var stands: Vector3 = adapter.player.position
	for frame in 30:
		_tick(game_root, TICK)
		await process_frame
	_assert_true(adapter._crossing == broken and not adapter.past_dream(), "it should not be tried again and again")
	_assert_eq(adapter.player.position, stands, "there is nothing to walk on")
	_assert_eq(game_root.session_mode(), "gameplay", "and no title either")


## Continues a save made on floor two or on the way there: no title, the security camera shows the player in the elevator on
## its way, and floor two is made meanwhile.
func _go_on_in_the_elevator(game_root, arrives := true) -> void:
	var adapter = game_root._reality_scene_adapter
	_assert_true(game_root.continue_game(), "the save should continue")
	_assert_eq(game_root.session_mode(), "gameplay", "with the game, not with the title")
	_assert_true(adapter.on_security_camera() and adapter.past_dream() and root.disable_3d, "in the elevator, seen from its camera")
	var crossing: ElevatorRideCrossing = adapter._crossing
	_assert_true(crossing.car.doors_open <= 0.0 and crossing.ride.part() == &"stroll", "on its way behind shut doors: %s" % crossing.ride.part())
	for frame in 6:
		await process_frame
	_assert_true(_find(game_root, "TitleCard") == null and _find(game_root, "DoorFade") == null, "with no title and no black")
	_assert_true(not game_root._vhs_overlay.visible and not game_root._vignette.visible, "nor the game's own filter over the camera's picture")
	_assert_eq(str(adapter.interaction_outcome().get("kind")), "elevator", "it should be ridden like the first time")
	_assert_true(adapter._crossing == crossing and adapter.player.position.distance_to(crossing.car.global_position) < 1.8, "with the player in it: %s" % str(adapter.player.position))
	for player in [game_root._audio_controller.phone_ambience, game_root._audio_controller.reality_ambience, game_root._audio_controller.pollution_ambience]:
		_assert_eq(float(player.get_meta("target_volume_db")), -60.0, "and the game's own music silent")
	if not arrives:
		return
	await _wait_for_the_ride(adapter)
	for frame in 40:
		await physics_frame
	_assert_true(crossing.riding() and crossing.ride.part() == &"arrival" and adapter._floor_two.is_inside_tree(), "it should arrive as soon as floor two is there: %s" % crossing.ride.part())


## The demo, or the full version with floor two behind the dream.
func _play(game_root, full_version: bool) -> void:
	game_root._full_version = full_version
	game_root.game.play_levels(ProgressScript.FULL_LEVEL_ORDER if full_version else ProgressScript.LEVEL_ORDER)


## Pressed and let go, as a keyboard says it: the game asks for some keys by their place, for others by their letter.
func _push_key(game_root, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		game_root.get_viewport().push_input(event)


func _hold_space(down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()


func _jump(game_root, round_number: int) -> void:
	GameEventBus.raise(UiIntentsScript.CHAPTER_ROUND_JUMP_REQUESTED, {UiIntentsScript.KEY_INDEX: round_number})
	for frame in 4:
		await process_frame


func _leave_the_last_round(game_root) -> void:
	game_root.game._step_chapter_one(ProgressScript.deliver(game_root.game.chapter_one_progress, WAYS))
	_assert_true(game_root.game.leave_basement_round(WAYS[0]), "the last round should be left by its exit")
	for frame in 4:
		await process_frame


## The files come in from another thread, so this waits for as long as that takes.
func _wait_for_the_ride(adapter) -> void:
	for frame in 3000:
		await physics_frame
		if adapter._floor_two != null:
			return


## Leaves the last round, lets the dream's two shows be over, and stands the player before its last elevator.
func _stand_before_the_last_elevator(game_root) -> void:
	await _jump(game_root, LAST_ROUND)
	await _leave_the_last_round(game_root)
	var adapter = game_root._reality_scene_adapter
	await _wait_for_the_ride(adapter)
	var passage: DreamPassage = adapter._ending.passage
	for show: Vector2 in [Vector2(DreamPassage.LINE_ONE, DreamPassage.SHOW_ONE + 1.0), Vector2(DreamPassage.LINE_TWO, DreamPassage.SHOW_TWO + 4.0)]:
		passage.track_player(Vector3(0.0, 0.0, show.x - 0.1))
		for tick in roundi(show.y * 10.0):
			passage.advance(0.1)
	adapter.player.position = Vector3(0.0, 0.03, -65.4)
	adapter.yaw = 0.0


## Walks the player into the dream's last elevator. `too_early` has the ride and floor two not made yet when they get there.
func _step_into_the_last_elevator(game_root, too_early: bool = false) -> void:
	await _stand_before_the_last_elevator(game_root)
	var adapter = game_root._reality_scene_adapter
	if too_early:
		adapter._clear_crossing()
		adapter._make_crossing_ready()
		adapter._ending.entered.emit()
		_assert_true(adapter._floor_two == null, "setup should be too early for floor two")
		return
	Input.action_press("reality_forward")
	for frame in 300:
		await physics_frame
		if adapter._crossing.car != null:
			break
	Input.action_release("reality_forward")
	await process_frame
	_assert_true(adapter._crossing.car != null, "walking into the last elevator should begin the ride: %s" % str(adapter.player.position))


## Time goes by for the player and the ride, faster than it does.
func _tick(game_root, seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		game_root._reality_scene_adapter.update_player(TICK, game_root._reality_scene_deps())


func _find(game_root, node_name: String) -> Node:
	return game_root.find_child(node_name, true, false)


func _remove_files() -> void:
	for path in [TEST_SAVE_PATH, TEST_PREFERENCES_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
