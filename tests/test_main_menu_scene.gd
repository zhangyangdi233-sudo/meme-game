extends SceneTree
## Main menu layout scene: node contract, palette roles under both palettes, and isolation from the global UI theme walk.
## With a save, holding START swallows the menu into a black hole and erases the save, with no dialog;
## the hint above START shows only with a save.
## While START is held with a save, a ring fills clockwise and a black hole forms around the cursor (mouse) or on
## START (keys, pad).

const ScreenManagerScript = preload("res://scripts/ui/screen_manager.gd")
const GameEventBusScript = preload("res://scripts/ui/game_event_bus.gd")
const MainMenuScreenScript = preload("res://scripts/ui/main_menu_screen.gd")
const GameUiThemeScript = preload("res://scripts/ui/game_ui_theme.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const BootScript = preload("res://scripts/game/property_boot.gd")
const RegistryScript = preload("res://framework/service_registry.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const DialogScreenScript = preload("res://scripts/ui/dialog_screen.gd")
const DialogDebugPanelScene = preload("res://scenes/ui/dialog_debug_panel.tscn")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const HoldRingScript = preload("res://scripts/ui/hold_ring.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_deferred")


func _run_deferred() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	_run()
	await _run_hold()
	if _failures.is_empty():
		print("main menu scene tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	_test_mount_keeps_node_contract()
	_test_art_buttons_keep_their_art()
	_test_open_menu_follows_the_save()
	_test_closed_menu_keeps_its_last_look()
	_test_two_open_menus_follow_the_same_facts()
	_test_global_theme_walk_skips_menu()
	_test_misspelled_palette_role_is_reported()
	_test_off_grid_font_size_is_reported()
	_test_the_menu_opens_closed()
	_test_hovering_the_slabs_opens_the_red_area_then_the_words()
	_test_focusing_a_word_opens_the_menu()
	_test_reopening_the_menu_starts_closed()


func _run_hold() -> void:
	await _test_a_full_hold_swallows_the_menu_without_a_dialog()
	await _test_a_short_press_with_a_save_still_continues()
	await _test_keys_and_the_pad_hold_start_too()
	await _test_without_a_save_holding_start_starts_a_new_game()
	await _test_the_swallow_erases_the_save_and_reopens_the_menu_closed()
	await _test_no_word_answers_while_the_menu_is_swallowed()
	await _test_closing_the_menu_mid_swallow_keeps_the_save()
	await _test_the_swallow_takes_the_focus_and_stops_the_count()
	await _test_the_preview_plays_the_restart_without_erasing()
	await _test_a_press_during_the_preview_forming_takes_over()
	await _test_the_black_hole_forms_with_the_ring()
	await _test_releasing_early_hides_the_black_hole()
	await _test_without_a_save_no_black_hole_forms()
	await _test_keys_and_the_pad_put_the_black_hole_on_start()
	await _test_the_hold_hint_follows_the_save_language_and_hover()
	await _test_the_hold_hint_uses_the_language_font()
	await _test_the_debug_panel_shows_how_long_start_is_held()
	await _test_the_ring_fills_while_start_is_held()
	await _test_releasing_early_hides_and_resets_the_ring()
	await _test_without_a_save_no_ring_shows()
	await _test_the_ring_follows_the_mouse()
	await _test_keys_and_the_pad_put_the_ring_on_start()
	await _test_the_press_that_starts_the_hold_keeps_the_ring_where_it_is()
	_test_the_ring_fills_clockwise_from_twelve()


func _test_a_full_hold_swallows_the_menu_without_a_dialog() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	var hole := _hole(mounted)
	if _missing_hole(mounted, hole):
		return
	_mouse_start(mounted, true)
	_tick(mounted, 0.9)
	_tick(mounted, 0.29)
	_assert_eq(_param(hole, "swallow"), 0.0, "held under 1.2 seconds nothing is swallowed yet")
	_tick(mounted, 0.02)
	_assert_true(not _dialog_open(mounted), "a full hold opens no restart dialog")
	_tick(mounted, MainMenuScreenScript.SWALLOW_SECONDS * 0.5)
	_assert_true(_param(hole, "swallow") > 0.0 and _param(hole, "swallow") < 1.0, "a full hold starts swallowing the menu before release (got %s)" % _param(hole, "swallow"))
	_assert_eq(hole.mouse_filter, Control.MOUSE_FILTER_STOP, "while swallowing the black hole takes the mouse")
	_mouse_start(mounted, false)
	_assert_eq(heard, [] as Array[String], "releasing during the swallow raises nothing")
	_dispose_all(mounted)


func _test_a_short_press_with_a_save_still_continues() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	_mouse_start(mounted, true)
	_tick(mounted, 0.7)
	_mouse_start(mounted, false)
	_assert_eq(heard, [UiIntentsScript.CONTINUE_GAME] as Array[String], "released under 1.2 seconds START continues")
	_assert_true(not _dialog_open(mounted), "a short press opens no dialog")
	# A later hold starts its count again instead of adding to the short press.
	_mouse_start(mounted, true)
	_tick(mounted, 0.2)
	_assert_true(not _dialog_open(mounted), "a new hold counts from zero")
	_mouse_start(mounted, false)
	_dispose_all(mounted)


func _test_keys_and_the_pad_hold_start_too() -> void:
	for source in ["enter", "space", "pad"]:
		var mounted := await _mount_with_dialog(true)
		var heard := _listen(mounted)
		var start := _start(mounted)
		start.grab_focus()
		_confirm(source, true)
		_tick(mounted, 1.21)
		_tick(mounted, 0.1)
		_assert_true(not _dialog_open(mounted), "holding %s on a focused START opens no dialog" % source)
		_assert_true(_param(_hole(mounted), "swallow") > 0.0, "holding %s on a focused START swallows the menu" % source)
		_confirm(source, false)
		_assert_eq(heard, [] as Array[String], "releasing %s during the swallow raises nothing" % source)
		_dispose_all(mounted)
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	_start(mounted).grab_focus()
	_confirm("enter", true)
	_tick(mounted, 0.3)
	_confirm("enter", false)
	_assert_eq(heard, [UiIntentsScript.CONTINUE_GAME] as Array[String], "a short Enter on START continues")
	_dispose_all(mounted)


func _test_without_a_save_holding_start_starts_a_new_game() -> void:
	var mounted := await _mount_with_dialog(false)
	var heard := _listen(mounted)
	_mouse_start(mounted, true)
	_tick(mounted, 1.0)
	_tick(mounted, 1.0)
	_assert_true(not _dialog_open(mounted), "without a save holding START opens no dialog")
	_mouse_start(mounted, false)
	_assert_eq(heard, [UiIntentsScript.START_GAME] as Array[String], "without a save releasing a long hold starts a new game")
	_dispose_all(mounted)


func _test_the_swallow_erases_the_save_and_reopens_the_menu_closed() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	var hole := _hole(mounted)
	if _missing_hole(mounted, hole):
		return
	var screen := mounted["screen"] as MainMenuScreen
	screen.open_menu()
	_tick(mounted, MainMenuScreenScript.REVEAL_SECONDS + 0.01)
	_mouse_start(mounted, true)
	_tick(mounted, MainMenuScreenScript.HOLD_SECONDS + 0.01)
	_tick(mounted, MainMenuScreenScript.SWALLOW_SECONDS - 0.05)
	_assert_eq(heard, [] as Array[String], "the save is not erased before the screen is swallowed whole")
	_tick(mounted, 0.06)
	_assert_eq(heard, [UiIntentsScript.SAVE_ERASE_REQUESTED] as Array[String], "once swallowed whole the menu asks the host to erase the save")
	_assert_eq(screen.reveal_progress(), 0.0, "the menu comes back closed, as when first opened")
	_assert_true(hole.visible and is_equal_approx(_param(hole, "fade"), 1.0), "the screen is still black when the save is erased")
	# The host erases the save, which the title watches.
	Harness.publish_title_facts(0, false)
	_tick(mounted, MainMenuScreenScript.EMERGE_SECONDS * 0.5)
	_assert_true(_param(hole, "fade") > 0.0 and _param(hole, "fade") < 1.0, "the black fades out (got %s)" % _param(hole, "fade"))
	_tick(mounted, MainMenuScreenScript.EMERGE_SECONDS * 0.5 + 0.01)
	_assert_true(not hole.visible, "once faded the black hole is gone")
	_assert_eq(hole.mouse_filter, Control.MOUSE_FILTER_IGNORE, "once gone the black hole lets the mouse through")
	_mouse_start(mounted, false)
	_assert_eq(heard, [UiIntentsScript.SAVE_ERASE_REQUESTED] as Array[String], "releasing after the swallow still raises nothing")
	_assert_eq(_start_intent(mounted), UiIntentsScript.START_GAME, "with the save erased START starts a new game")
	var hint := Harness.find_node_by_name(mounted["screen"], "MainMenuHoldHint") as Label
	_assert_true(hint != null and not hint.visible, "with the save erased the hold hint hides")
	_dispose_all(mounted)


func _test_no_word_answers_while_the_menu_is_swallowed() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	_start(mounted).grab_focus()
	_confirm("enter", true)
	_tick(mounted, MainMenuScreenScript.HOLD_SECONDS + 0.01)
	_confirm("enter", false)
	for word in ["MainMenuExitButton", "MainMenuLanguageButton", "MainMenuStartButton"]:
		(Harness.find_node_by_name(mounted["screen"], word) as BaseButton).pressed.emit()
	_assert_eq(heard, [] as Array[String], "no word raises its intent while the menu is swallowed")
	_tick(mounted, MainMenuScreenScript.SWALLOW_SECONDS + 0.01)
	(Harness.find_node_by_name(mounted["screen"], "MainMenuExitButton") as BaseButton).pressed.emit()
	_assert_eq(heard, [UiIntentsScript.SAVE_ERASE_REQUESTED] as Array[String], "no word raises its intent while the black fades")
	_tick(mounted, MainMenuScreenScript.EMERGE_SECONDS + 0.01)
	(Harness.find_node_by_name(mounted["screen"], "MainMenuExitButton") as BaseButton).pressed.emit()
	_assert_eq(heard.back(), UiIntentsScript.EXIT_GAME, "once the black is gone the words answer again")
	_dispose_all(mounted)


func _test_the_swallow_takes_the_focus_and_stops_the_count() -> void:
	var mounted := await _mount_with_dialog(true)
	var screen := mounted["screen"] as MainMenuScreen
	var start := _start(mounted)
	var quit_word := Harness.find_node_by_name(screen, "MainMenuExitButton") as Control
	start.grab_focus()
	_confirm("enter", true)
	_tick(mounted, MainMenuScreenScript.HOLD_SECONDS + 0.01)
	_assert_eq(screen.get_viewport().gui_get_focus_owner(), null, "the swallow takes the focus off START")
	quit_word.grab_focus()
	_assert_eq(screen.get_viewport().gui_get_focus_owner(), null, "no word takes the focus while the menu is swallowed")
	_tick(mounted, 0.3)
	_assert_eq(_held_seconds(), 0.0, "once the swallow starts the debug panel stops counting the hold")
	_confirm("enter", false)
	_tick(mounted, MainMenuScreenScript.SWALLOW_SECONDS)
	quit_word.grab_focus()
	_assert_eq(screen.get_viewport().gui_get_focus_owner(), null, "no word takes the focus while the black fades")
	_tick(mounted, MainMenuScreenScript.EMERGE_SECONDS + 0.01)
	_assert_eq(screen.reveal_progress(), 0.0, "the faded-in menu is still closed, with nothing focused")
	_assert_eq(screen.get_viewport().gui_get_focus_owner(), null, "the faded-in menu has nothing focused, as when first opened")
	start.grab_focus()
	_assert_true(start.has_focus(), "once the black is gone the words take the focus again")
	_dispose_all(mounted)


func _test_the_preview_plays_the_restart_without_erasing() -> void:
	for saved in [true, false]:
		var mounted := await _mount_with_dialog(saved)
		var heard := _listen(mounted)
		var screen := mounted["screen"] as MainMenuScreen
		var hole := _hole(mounted)
		var ring := _ring(mounted)
		if _missing_hole(mounted, hole) or _missing_ring(mounted, ring):
			return
		screen.preview_restart()
		_tick(mounted, 0.6)
		_assert_true(hole.visible and ring.visible, "the preview forms the black hole and the ring (save %s)" % saved)
		_assert_true(is_equal_approx(_param(hole, "formation"), 0.5), "the preview forms it over the hold time (got %s)" % _param(hole, "formation"))
		_assert_true(_hole_center(hole).is_equal_approx(_start(mounted).get_global_rect().get_center()), "the preview forms it on START")
		_assert_eq(_held_seconds(), 0.0, "the preview is no hold, so the held seconds stay zero")
		_tick(mounted, 0.61)
		_tick(mounted, MainMenuScreenScript.SWALLOW_SECONDS + 0.01)
		_assert_true(hole.visible and is_equal_approx(_param(hole, "fade"), 1.0), "the preview swallows the menu to black (save %s)" % saved)
		_tick(mounted, MainMenuScreenScript.EMERGE_SECONDS + 0.01)
		_assert_true(not hole.visible, "the preview fades the menu back in (save %s)" % saved)
		_assert_eq(heard, [] as Array[String], "the preview erases no save (save %s)" % saved)
		_assert_eq(_start_intent(mounted), UiIntentsScript.CONTINUE_GAME if saved else UiIntentsScript.START_GAME, "after the preview START answers as before (save %s)" % saved)
		_dispose_all(mounted)


func _test_a_press_during_the_preview_forming_takes_over() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	var screen := mounted["screen"] as MainMenuScreen
	screen.preview_restart()
	_tick(mounted, 0.5)
	_mouse_start(mounted, true)
	_tick(mounted, 0.3)
	_assert_true(is_equal_approx(_held_seconds(), 0.3), "a real press restarts the count as a real hold (got %s)" % _held_seconds())
	_mouse_start(mounted, false)
	_assert_eq(heard, [UiIntentsScript.CONTINUE_GAME] as Array[String], "a short real press during the preview continues")
	_assert_true(not _hole(mounted).visible, "releasing the real press ends the preview's black hole")
	_dispose_all(mounted)


func _test_closing_the_menu_mid_swallow_keeps_the_save() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	var hole := _hole(mounted)
	if _missing_hole(mounted, hole):
		return
	_mouse_start(mounted, true)
	_tick(mounted, MainMenuScreenScript.HOLD_SECONDS + 0.01)
	_tick(mounted, 0.2)
	mounted["manager"].close()
	_mouse_start(mounted, false)
	_tick(mounted, MainMenuScreenScript.SWALLOW_SECONDS + MainMenuScreenScript.EMERGE_SECONDS)
	_assert_eq(heard, [] as Array[String], "a menu closed mid-swallow erases no save")
	_assert_true(not hole.visible and _param(hole, "swallow") == 0.0, "closing the menu clears the black hole")
	mounted["manager"].open({})
	_assert_eq(_start_intent(mounted), UiIntentsScript.CONTINUE_GAME, "reopened, START still continues the kept save")
	_dispose_all(mounted)


func _test_the_black_hole_forms_with_the_ring() -> void:
	var mounted := await _mount_with_dialog(true)
	var hole := _hole(mounted)
	var ring := _ring(mounted)
	if _missing_hole(mounted, hole) or _missing_ring(mounted, ring):
		return
	_assert_true(not hole.visible, "no black hole before START is held")
	var press_at := _start(mounted).get_global_rect().position + Vector2(40.0, 30.0)
	_mouse_start(mounted, true, press_at)
	_assert_true(hole.visible, "pressing START with a save shows the black hole")
	_tick(mounted, 0.6)
	_assert_true(is_equal_approx(_param(hole, "formation"), ring.progress), "the black hole forms with the ring (got %s, ring %s)" % [_param(hole, "formation"), ring.progress])
	_assert_true(_hole_center(hole).is_equal_approx(_ring_center(ring)), "the black hole sits where the ring is (got %s, want %s)" % [_hole_center(hole), _ring_center(ring)])
	var moved_to := press_at + Vector2(160.0, 90.0)
	_mouse_move(moved_to)
	_tick(mounted, 0.1)
	_assert_true(_hole_center(hole).is_equal_approx(moved_to), "the black hole follows the cursor (got %s, want %s)" % [_hole_center(hole), moved_to])
	_assert_eq(hole.mouse_filter, Control.MOUSE_FILTER_IGNORE, "while forming the black hole lets the mouse through")
	_tick(mounted, 0.51)
	_assert_true(not ring.visible, "the ring disappears once the swallow starts")
	_assert_true(is_equal_approx(_param(hole, "formation"), 1.0), "the swallow starts from a fully formed black hole")
	_mouse_start(mounted, false, moved_to)
	_dispose_all(mounted)


func _test_releasing_early_hides_the_black_hole() -> void:
	var mounted := await _mount_with_dialog(true)
	var hole := _hole(mounted)
	if _missing_hole(mounted, hole):
		return
	_mouse_start(mounted, true)
	_tick(mounted, 0.5)
	_mouse_start(mounted, false)
	_assert_true(not hole.visible, "releasing early hides the black hole at once")
	_assert_eq(_param(hole, "formation"), 0.0, "releasing early unforms the black hole")
	_dispose_all(mounted)


func _test_without_a_save_no_black_hole_forms() -> void:
	var mounted := await _mount_with_dialog(false)
	var hole := _hole(mounted)
	if _missing_hole(mounted, hole):
		return
	_mouse_start(mounted, true)
	_tick(mounted, 1.0)
	_tick(mounted, 1.0)
	_assert_true(not hole.visible, "without a save holding START forms no black hole")
	_mouse_start(mounted, false)
	_dispose_all(mounted)


func _test_keys_and_the_pad_put_the_black_hole_on_start() -> void:
	for source in ["enter", "space", "pad"]:
		var mounted := await _mount_with_dialog(true)
		var hole := _hole(mounted)
		if _missing_hole(mounted, hole):
			continue
		var start := _start(mounted)
		var center := start.get_global_rect().get_center()
		_mouse_move(start.get_global_rect().position + Vector2(10.0, 10.0), false)
		start.grab_focus()
		_confirm(source, true)
		_tick(mounted, 0.3)
		_assert_true(_hole_center(hole).is_equal_approx(center), "holding %s puts the black hole on START's center (got %s)" % [source, _hole_center(hole)])
		_confirm(source, false)
		_dispose_all(mounted)


func _test_the_hold_hint_follows_the_save_language_and_hover() -> void:
	var mounted := await _mount_with_dialog(false)
	var hint := Harness.find_node_by_name(mounted["screen"], "MainMenuHoldHint") as Label
	var start := _start(mounted)
	_assert_true(hint != null, "the main menu should have the hold hint label")
	if hint == null:
		_dispose_all(mounted)
		return
	_assert_true(not hint.visible, "without a save the hint is hidden")
	Harness.publish_title_facts(0, true)
	_assert_true(hint.visible, "the hint shows once a save appears")
	_assert_eq(hint.text, "[长按重新开始]", "the hint is the catalog source key, translated")
	var hint_rect := hint.get_global_rect()
	var start_rect := start.get_global_rect()
	_assert_true(is_equal_approx(hint_rect.position.x, start_rect.position.x), "the hint is left-aligned with START")
	_assert_true(hint_rect.end.y <= start_rect.position.y + 1.0, "the hint sits above START")
	var idle := hint.get_theme_color("font_color")
	_assert_eq(idle, MainMenuScreenScript.HINT_COLOR_IDLE, "the hint is pale while START is idle")
	start.mouse_entered.emit()
	_assert_eq(hint.get_theme_color("font_color"), MainMenuScreenScript.HINT_COLOR_ACTIVE, "hovering START darkens the hint")
	start.mouse_exited.emit()
	_assert_eq(hint.get_theme_color("font_color"), MainMenuScreenScript.HINT_COLOR_IDLE, "leaving START pales the hint again")
	start.grab_focus()
	_assert_eq(hint.get_theme_color("font_color"), MainMenuScreenScript.HINT_COLOR_ACTIVE, "focusing START darkens the hint")
	start.release_focus()
	_assert_eq(hint.get_theme_color("font_color"), MainMenuScreenScript.HINT_COLOR_IDLE, "START losing focus pales the hint")
	Harness.publish_title_facts(0, false)
	_assert_true(not hint.visible, "the hint hides when the save goes away")
	# The menu re-opens after a language switch and words the hint again.
	(mounted["theme"] as GameUiTheme).configure({"locale_translate": func(source: String) -> String: return "<%s>" % source})
	Harness.publish_title_facts(0, true)
	mounted["manager"].close()
	mounted["manager"].open({})
	_assert_eq(hint.text, "<长按重新开始>", "re-opening the menu words the hint in the new language")
	_dispose_all(mounted)


func _test_the_debug_panel_shows_how_long_start_is_held() -> void:
	var mounted := await _mount_with_dialog(true)
	var panel := DialogDebugPanelScene.instantiate() as Control
	(mounted["layer"] as Control).add_child(panel)
	var label := Harness.find_node_by_name(panel, "DialogDebugHoldTime") as Label
	_assert_true(label != null, "the debug panel should show how long START is held")
	if label == null:
		_dispose_all(mounted)
		return
	_assert_eq(label.text, "START 按住：0.00 秒", "before a hold the panel shows zero")
	_mouse_start(mounted, true)
	_tick(mounted, 0.25)
	_tick(mounted, 0.25)
	_assert_eq(label.text, "START 按住：0.50 秒", "while held the panel shows the seconds so far")
	_mouse_start(mounted, false)
	_assert_eq(label.text, "START 按住：0.00 秒", "releasing START resets the panel")
	_dispose_all(mounted)


func _test_the_ring_fills_while_start_is_held() -> void:
	var mounted := await _mount_with_dialog(true)
	var ring := _ring(mounted)
	if _missing_ring(mounted, ring):
		return
	_assert_true(not ring.visible, "the ring is hidden before START is held")
	_mouse_start(mounted, true)
	_assert_true(ring.visible, "pressing START with a save shows the ring")
	_assert_eq(ring.progress, 0.0, "the ring starts empty")
	_tick(mounted, 0.6)
	_assert_true(is_equal_approx(ring.progress, 0.5), "held 0.6 of 1.2 seconds the ring is half full (got %s)" % ring.progress)
	_assert_true(is_equal_approx(ring.progress * MainMenuScreenScript.HOLD_SECONDS, _held_seconds()), "the ring and the debug panel's held seconds agree")
	_tick(mounted, 0.59)
	_assert_true(ring.visible and ring.progress < 1.0, "just under 1.2 seconds the ring is not yet full")
	_tick(mounted, 0.02)
	_assert_true(not ring.visible, "a full ring disappears as the swallow starts")
	_tick(mounted, 0.5)
	_assert_true(not ring.visible, "the ring stays hidden while the menu is swallowed")
	_dispose_all(mounted)


func _test_releasing_early_hides_and_resets_the_ring() -> void:
	var mounted := await _mount_with_dialog(true)
	var heard := _listen(mounted)
	var ring := _ring(mounted)
	if _missing_ring(mounted, ring):
		return
	_mouse_start(mounted, true)
	_tick(mounted, 0.5)
	_mouse_start(mounted, false)
	_assert_true(not ring.visible, "releasing before the ring fills hides it at once")
	_assert_eq(ring.progress, 0.0, "releasing before the ring fills empties it")
	_assert_eq(heard, [UiIntentsScript.CONTINUE_GAME] as Array[String], "an early release is still a short press")
	_mouse_start(mounted, true)
	_assert_eq(ring.progress, 0.0, "the next hold starts the ring from empty")
	_mouse_start(mounted, false)
	_dispose_all(mounted)


func _test_without_a_save_no_ring_shows() -> void:
	var mounted := await _mount_with_dialog(false)
	var ring := _ring(mounted)
	if _missing_ring(mounted, ring):
		return
	_mouse_start(mounted, true)
	_assert_true(not ring.visible, "without a save pressing START shows no ring")
	_tick(mounted, 1.0)
	_tick(mounted, 1.0)
	_assert_true(not ring.visible, "without a save holding START shows no ring")
	_mouse_start(mounted, false)
	_dispose_all(mounted)


func _test_the_ring_follows_the_mouse() -> void:
	var mounted := await _mount_with_dialog(true)
	var ring := _ring(mounted)
	if _missing_ring(mounted, ring):
		return
	var rect := _start(mounted).get_global_rect()
	var press_at := rect.position + Vector2(40.0, 30.0)
	_mouse_start(mounted, true, press_at)
	_assert_true(_ring_center(ring).is_equal_approx(press_at), "a mouse hold centers the ring on the cursor (got %s, want %s)" % [_ring_center(ring), press_at])
	var moved_to := rect.position + Vector2(200.0, 120.0)
	_mouse_move(moved_to)
	_tick(mounted, 0.1)
	_assert_true(_ring_center(ring).is_equal_approx(moved_to), "the ring follows the cursor while held (got %s, want %s)" % [_ring_center(ring), moved_to])
	# The button keeps the mouse while pressed, so the ring follows a cursor dragged off START too.
	var outside := rect.end + Vector2(150.0, 60.0)
	_mouse_move(outside)
	_tick(mounted, 0.1)
	_assert_true(_ring_center(ring).is_equal_approx(outside), "the ring follows the cursor off START (got %s, want %s)" % [_ring_center(ring), outside])
	_mouse_start(mounted, false, outside)
	_dispose_all(mounted)


func _test_keys_and_the_pad_put_the_ring_on_start() -> void:
	for source in ["enter", "space", "pad"]:
		var mounted := await _mount_with_dialog(true)
		var ring := _ring(mounted)
		if _missing_ring(mounted, ring):
			continue
		var start := _start(mounted)
		var center := start.get_global_rect().get_center()
		# A cursor resting on START must not pull the ring away from its center.
		_mouse_move(start.get_global_rect().position + Vector2(10.0, 10.0), false)
		start.grab_focus()
		_confirm(source, true)
		_assert_true(ring.visible, "holding %s on a focused START shows the ring" % source)
		_tick(mounted, 0.3)
		_assert_true(_ring_center(ring).is_equal_approx(center), "holding %s puts the ring on START's center (got %s, want %s)" % [source, _ring_center(ring), center])
		_confirm(source, false)
		_dispose_all(mounted)


func _test_the_press_that_starts_the_hold_keeps_the_ring_where_it_is() -> void:
	# A wheel turn or right click on START during a key hold leaves the ring on START.
	var mounted := await _mount_with_dialog(true)
	var ring := _ring(mounted)
	if _missing_ring(mounted, ring):
		return
	var start := _start(mounted)
	var center := start.get_global_rect().get_center()
	var resting := start.get_global_rect().position + Vector2(10.0, 10.0)
	_mouse_move(resting, false)
	start.grab_focus()
	_confirm("enter", true)
	for button in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT]:
		_mouse_click(resting, button)
		_tick(mounted, 0.1)
		_assert_true(_ring_center(ring).is_equal_approx(center), "mouse button %d during an Enter hold leaves the ring on START (got %s)" % [button, _ring_center(ring)])
	_confirm("enter", false)
	_dispose_all(mounted)
	# A key pressed on the focused START during a mouse hold leaves the ring on the cursor.
	mounted = await _mount_with_dialog(true)
	ring = _ring(mounted)
	if _missing_ring(mounted, ring):
		return
	start = _start(mounted)
	start.grab_focus()
	var press_at := start.get_global_rect().position + Vector2(40.0, 30.0)
	_mouse_start(mounted, true, press_at)
	_confirm("enter", true)
	_tick(mounted, 0.1)
	_assert_true(_ring_center(ring).is_equal_approx(press_at), "Enter during a mouse hold leaves the ring on the cursor (got %s)" % _ring_center(ring))
	_confirm("enter", false)
	_mouse_start(mounted, false, press_at)
	_dispose_all(mounted)


func _test_the_ring_fills_clockwise_from_twelve() -> void:
	for fraction in [0.25, 0.5, 1.0]:
		var arc: Vector2 = HoldRingScript.fill_arc(fraction)
		_assert_true(is_equal_approx(arc.x, -PI / 2.0), "the fill starts at twelve o'clock")
		# Screen y points down, so a growing angle turns clockwise.
		_assert_true(is_equal_approx(arc.y - arc.x, TAU * fraction), "a %s fill sweeps %s of the circle clockwise" % [fraction, fraction])


func _ring(mounted: Dictionary) -> HoldRingScript:
	return Harness.find_node_by_name(mounted["screen"], "MainMenuHoldRing") as HoldRingScript


func _ring_center(ring: Control) -> Vector2:
	return ring.get_global_rect().get_center()


## Moves the cursor; `dragging` keeps the left button held, as while START is pressed by mouse.
func _mouse_move(at: Vector2, dragging := true) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	if dragging:
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion)


func _missing_ring(mounted: Dictionary, ring: Control) -> bool:
	if ring != null:
		return false
	_failures.append("the main menu should have the hold ring")
	_dispose_all(mounted)
	return true


func _mouse_click(at: Vector2, button: MouseButton) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.position = at
		click.global_position = at
		click.pressed = pressed
		root.push_input(click)


func _test_mount_keeps_node_contract() -> void:
	var mounted := _mount(0, false)
	var host: Control = mounted["host"]
	var layer: Control = mounted["screen"]
	_assert_true(layer != null and layer.name == "MainMenuLayer", "mount should expose the MainMenuLayer root")
	for node_name in [
		"MainMenuBackground",
		"MainMenuBand",
		"MainMenuStrip",
		"MainMenuRedBackdrop",
		"MainMenuTitleArt",
		"MainMenuStartButton",
		"MainMenuExitButton",
		"MainMenuLanguageButton",
	]:
		_assert_true(Harness.find_node_by_name(host, node_name) != null, "main menu should keep node %s" % node_name)

	_assert_true(Harness.find_node_by_name(host, "MainMenuContinueButton") == null, "START replaces the old continue button")

	mounted["manager"].close()
	_assert_true(is_instance_valid(layer) and not layer.visible, "closing the title should hide the same layer")
	_dispose(mounted)


func _test_art_buttons_keep_their_art() -> void:
	var mounted := _mount(0, false)
	var host: Control = mounted["host"]
	for button_name in ["MainMenuStartButton", "MainMenuLanguageButton", "MainMenuExitButton"]:
		var button := Harness.find_node_by_name(host, button_name) as TextureButton
		_assert_true(button != null, "%s should be a TextureButton" % button_name)
		if button != null:
			_assert_true(button.texture_normal != null and button.texture_hover != null and button.texture_normal != button.texture_hover, "%s should swap leave art for hover art" % button_name)
	_dispose(mounted)


func _test_the_menu_opens_closed() -> void:
	var mounted := _mount(0, false)
	var screen = mounted["screen"]
	_assert_eq(screen.reveal_progress(), 0.0, "the menu opens with only the band red")
	for word in ["MainMenuStartButton", "MainMenuLanguageButton", "MainMenuExitButton"]:
		_assert_eq(_word_alpha(mounted, word), 0.0, "%s is hidden until the menu opens" % word)
	_assert_eq(_cover_reveal(mounted, "MainMenuRedBackdrop"), 0.0, "the red backdrop starts folded into the band")
	_assert_eq(_cover_reveal(mounted, "MainMenuSlabs"), 0.0, "the slabs start cream only under the band")
	var outline := Harness.find_node_by_name(mounted["host"], "MainMenuSlabsOutline") as TextureRect
	_assert_true(outline != null and outline.mouse_filter != Control.MOUSE_FILTER_IGNORE, "the green slabs take the hover that opens the menu")
	_dispose(mounted)


func _test_hovering_the_slabs_opens_the_red_area_then_the_words() -> void:
	var mounted := _mount(0, false)
	var screen = mounted["screen"]
	var outline := Harness.find_node_by_name(mounted["host"], "MainMenuSlabsOutline") as Control
	outline.mouse_entered.emit()
	screen._process(MainMenuScreenScript.REVEAL_SECONDS * 0.3)
	_assert_true(_cover_reveal(mounted, "MainMenuRedBackdrop") > 0.0, "hovering the slabs starts swinging the red open")
	_assert_eq(_cover_reveal(mounted, "MainMenuSlabs"), _cover_reveal(mounted, "MainMenuRedBackdrop"), "the cream follows the red edge")
	_assert_eq(_word_alpha(mounted, "MainMenuStartButton"), 0.0, "the words wait for the red to open first")
	screen._process(MainMenuScreenScript.REVEAL_SECONDS * 0.4)
	_assert_true(_word_alpha(mounted, "MainMenuStartButton") > _word_alpha(mounted, "MainMenuExitButton"), "START shows before QUIT")
	screen._process(MainMenuScreenScript.REVEAL_SECONDS)
	_assert_eq(screen.reveal_progress(), 1.0, "the menu is open after REVEAL_SECONDS")
	_assert_eq(_cover_reveal(mounted, "MainMenuRedBackdrop"), 1.0, "the red backdrop is fully open")
	for word in ["MainMenuStartButton", "MainMenuLanguageButton", "MainMenuExitButton"]:
		_assert_eq(_word_alpha(mounted, word), 1.0, "%s shows once the menu is open" % word)
	outline.mouse_exited.emit()
	screen._process(1.0)
	_assert_eq(screen.reveal_progress(), 1.0, "leaving the slabs keeps the menu open")
	_dispose(mounted)


func _test_focusing_a_word_opens_the_menu() -> void:
	var mounted := _mount(0, false)
	var screen = mounted["screen"]
	(Harness.find_node_by_name(mounted["host"], "MainMenuExitButton") as Control).focus_entered.emit()
	screen._process(MainMenuScreenScript.REVEAL_SECONDS)
	_assert_eq(screen.reveal_progress(), 1.0, "a key or pad focusing a word opens the menu")
	_dispose(mounted)


func _test_reopening_the_menu_starts_closed() -> void:
	var mounted := _mount(0, false)
	var screen = mounted["screen"]
	screen.open_menu()
	screen._process(MainMenuScreenScript.REVEAL_SECONDS)
	mounted["manager"].close()
	mounted["manager"].open({})
	_assert_eq(screen.reveal_progress(), 0.0, "the next open starts closed again")
	_assert_eq(_word_alpha(mounted, "MainMenuStartButton"), 0.0, "the words hide again on the next open")
	_dispose(mounted)


func _word_alpha(mounted: Dictionary, word: String) -> float:
	var node := Harness.find_node_by_name(mounted["host"], word) as CanvasItem
	return node.modulate.a if node != null else -1.0


func _cover_reveal(mounted: Dictionary, node_name: String) -> float:
	var node := Harness.find_node_by_name(mounted["host"], node_name) as CanvasItem
	var material := node.material as ShaderMaterial if node != null else null
	return float(material.get_shader_parameter("reveal")) if material != null else -1.0


func _test_global_theme_walk_skips_menu() -> void:
	var mounted := _mount(0, false)
	var host: Control = mounted["host"]
	var ui_theme := GameUiThemeScript.new()
	var probe := Label.new()
	probe.name = "MainMenuWalkProbe"
	(mounted["screen"] as Node).add_child(probe)
	ui_theme.apply_ui_theme(host, {})
	_assert_true(not probe.has_theme_color_override("font_color"), "global theme walk must not restyle the menu")
	_dispose(mounted)


func _test_misspelled_palette_role_is_reported() -> void:
	var mounted := _mount(0, false)
	var layer = mounted["screen"]
	_assert_true(layer.palette_role_errors().is_empty(), "shipped main menu should have no palette role errors")
	var title := Harness.find_node_by_name(layer, "MainMenuStartButton")
	title.set_meta("palette_role", "surfce")
	var errors: PackedStringArray = layer.palette_role_errors()
	_assert_true(errors.size() == 1, "a misspelled role should be reported once")
	if errors.size() == 1:
		_assert_true(errors[0].contains("MainMenuStartButton") and errors[0].contains("surfce"), "the report should name the node and the bad role")
	_dispose(mounted)


func _test_off_grid_font_size_is_reported() -> void:
	var mounted := _mount(0, false)
	var layer = mounted["screen"]
	_assert_true(layer.font_size_errors().is_empty(), "shipped main menu should have no font size errors")
	var title := Harness.find_node_by_name(layer, "MainMenuStartButton") as Control
	title.add_theme_font_size_override("font_size", 95)
	var errors: PackedStringArray = layer.font_size_errors()
	_assert_true(errors.size() == 1, "an off-grid, over-cap size should be reported once")
	if errors.size() == 1:
		_assert_true(errors[0].contains("MainMenuStartButton") and errors[0].contains("95"), "the report should name the node and the size")
	title.add_theme_font_size_override("font_size", 99)
	_assert_true(layer.font_size_errors().size() == 1, "an on-grid size above 90 should still be reported")
	title.add_theme_font_size_override("font_size", 50)
	_assert_true(layer.font_size_errors().size() == 1, "an off-grid size under the cap should be reported")
	_dispose(mounted)


func _test_open_menu_follows_the_save() -> void:
	var mounted := _mount(0, false)
	_assert_eq(_start_intent(mounted), UiIntentsScript.START_GAME, "START starts a new game without a save")
	Harness.publish_title_facts(60, true)
	_assert_eq(_start_intent(mounted), UiIntentsScript.CONTINUE_GAME, "START continues once a save appears")
	_dispose(mounted)


func _test_closed_menu_keeps_its_last_look() -> void:
	var mounted := _mount(0, false)
	var screen: Control = mounted["screen"]
	mounted["manager"].close()
	Harness.publish_title_facts(60, true)
	_assert_true(is_instance_valid(screen) and not screen.visible, "a property change must not show a closed menu")
	_assert_eq(_start_intent(mounted), UiIntentsScript.START_GAME, "a closed menu keeps what START raised when it closed")
	_dispose(mounted)


func _test_two_open_menus_follow_the_same_facts() -> void:
	var first := _mount(0, false)
	var second := _mount(0, false)
	Harness.publish_title_facts(60, true)
	_assert_eq(_start_intent(first), UiIntentsScript.CONTINUE_GAME, "the first menu's START continues")
	_assert_eq(_start_intent(second), UiIntentsScript.CONTINUE_GAME, "the second menu's START continues")
	_dispose(first)
	_dispose(second)


func _start_intent(mounted: Dictionary) -> String:
	var heard: Array[String] = []
	var listener := func(intent_name: String, _payload: Dictionary) -> void:
		heard.append(intent_name)
	mounted["bus"].intent_emitted.connect(listener)
	var start := Harness.find_node_by_name(mounted["screen"], "MainMenuStartButton") as BaseButton
	if start != null:
		start.pressed.emit()
	mounted["bus"].intent_emitted.disconnect(listener)
	return heard.back() if not heard.is_empty() else ""


func _test_the_hold_hint_uses_the_language_font() -> void:
	var mounted := await _mount_with_dialog(true)
	var hint := Harness.find_node_by_name(mounted["screen"], "MainMenuHoldHint") as Label
	_assert_true(hint != null and hint.get_theme_font("font") == LocaleFontScript.font("zh"), "the hint opens in the Simplified Chinese font")
	for locale in ["en", "ja", "zh"]:
		Harness.write_locale(locale)
		_assert_true(hint != null and hint.get_theme_font("font") == LocaleFontScript.font(locale), "switching to %s swaps the hint font at once" % locale)
	mounted["manager"].close()
	Harness.write_locale("en")
	mounted["manager"].open({})
	_assert_true(hint != null and hint.get_theme_font("font") == LocaleFontScript.font("en"), "re-opening after a switch made while closed shows the new font")
	_dispose_all(mounted)


## A main menu and the dialog on one layer, with the bus, the dialog manager and a bracketing theme bound like the host does.
func _mount_with_dialog(has_save: bool) -> Dictionary:
	RegistryScript.clear()
	BootScript.install()
	Harness.publish_title_facts(0, has_save)
	var theme: GameUiTheme = GameUiThemeScript.new()
	theme.configure({"locale_translate": func(source: String) -> String: return "[%s]" % source})
	RegistryScript.bind(ServiceKeysScript.UI_THEME, theme)
	var bus: GameEventBus = GameEventBusScript.new()
	RegistryScript.bind(ServiceKeysScript.UI_EVENT_BUS, bus)
	var bucket := Node.new()
	bucket.name = "HoldMount"
	root.add_child(bucket)
	var canvas := CanvasLayer.new()
	bucket.add_child(canvas)
	var layer := Control.new()
	layer.name = "UIRoot"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(layer)
	var dialog_manager: ScreenManager = ScreenManagerScript.new(bus, DialogScreenScript, bucket)
	bucket.add_child(dialog_manager)
	RegistryScript.bind(ServiceKeysScript.DIALOG, dialog_manager)
	var manager: ScreenManager = ScreenManagerScript.new(bus, MainMenuScreenScript, bucket)
	bucket.add_child(manager)
	var screen: Control = manager.open({})
	await process_frame
	return {"bucket": bucket, "layer": layer, "bus": bus, "manager": manager, "dialog_manager": dialog_manager, "screen": screen, "theme": theme}


func _dispose_all(mounted: Dictionary) -> void:
	# A mouse press left down would otherwise reach the next mount's START.
	var lift := InputEventMouseButton.new()
	lift.button_index = MOUSE_BUTTON_LEFT
	lift.pressed = false
	root.push_input(lift)
	_dispose(mounted)
	RegistryScript.clear()


func _listen(mounted: Dictionary) -> Array[String]:
	var heard: Array[String] = []
	mounted["bus"].intent_emitted.connect(func(intent_name: String, _payload: Dictionary) -> void: heard.append(intent_name))
	return heard


func _held_seconds() -> float:
	var manager := RegistryScript.resolve(ServiceKeysScript.PROPERTY_MANAGER) as PropertyManager
	return float(manager.model(PropertyKeysScript.START_HOLD_SECONDS).read())


func _start(mounted: Dictionary) -> BaseButton:
	return Harness.find_node_by_name(mounted["screen"], "MainMenuStartButton") as BaseButton


## The screen's frame step with a chosen delta, so a test holds START for an exact time without waiting.
func _tick(mounted: Dictionary, delta: float) -> void:
	(mounted["screen"] as Node)._process(delta)


func _mouse_start(mounted: Dictionary, pressed: bool, at: Variant = null) -> void:
	if at == null:
		at = _start(mounted).get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = pressed
	root.push_input(click)


func _confirm(source: String, pressed: bool) -> void:
	if source == "pad":
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_A
		button.pressed = pressed
		root.push_input(button)
		return
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER if source == "enter" else KEY_SPACE
	key.physical_keycode = key.keycode
	key.pressed = pressed
	root.push_input(key)




func _hole(mounted: Dictionary) -> ColorRect:
	return Harness.find_node_by_name(mounted["screen"], "MainMenuBlackHole") as ColorRect


func _missing_hole(mounted: Dictionary, hole: ColorRect) -> bool:
	if hole != null and hole.material is ShaderMaterial:
		return false
	_failures.append("the main menu should have a MainMenuBlackHole drawn by a shader")
	_dispose_all(mounted)
	return true


func _param(hole: ColorRect, param_name: String) -> float:
	var material := hole.material as ShaderMaterial if hole != null else null
	return float(material.get_shader_parameter(param_name)) if material != null else -1.0


## The shader's center is in the black hole's own pixels; tests compare it in global ones.
func _hole_center(hole: ColorRect) -> Vector2:
	var material := hole.material as ShaderMaterial
	return hole.get_global_transform() * (material.get_shader_parameter("center") as Vector2)


func _dialog_screen(mounted: Dictionary) -> Control:
	return Harness.find_node_by_name(mounted["bucket"], "DialogLayer") as Control


func _dialog_open(mounted: Dictionary) -> bool:
	var dialog := _dialog_screen(mounted)
	return dialog != null and dialog.is_visible_in_tree()






func _mount(pollution_value: int, has_save: bool) -> Dictionary:
	Harness.publish_title_facts(pollution_value, has_save)
	var bucket := Node.new()
	bucket.name = "MenuMount"
	root.add_child(bucket)
	var host := Control.new()
	host.name = "UIRoot"
	bucket.add_child(host)
	var bus: GameEventBus = GameEventBusScript.new()
	var manager: ScreenManager = ScreenManagerScript.new(bus, MainMenuScreenScript, host)
	bucket.add_child(manager)
	var screen: Control = manager.open({})
	return {"bucket": bucket, "host": host, "bus": bus, "manager": manager, "screen": screen}


func _dispose(mounted: Dictionary) -> void:
	var bucket: Node = mounted.get("bucket")
	if is_instance_valid(bucket):
		bucket.free()


func _font_size(host: Node, node_name: String) -> int:
	var label := Harness.find_node_by_name(host, node_name) as Label
	return label.get_theme_font_size("font_size") if label != null else -1


func _assert_color(host: Node, node_name: String, rgb: Color, alpha: float, label: String) -> void:
	var rect := Harness.find_node_by_name(host, node_name) as ColorRect
	if rect == null:
		_failures.append("%s: missing %s" % [label, node_name])
		return
	_assert_eq(_rgb(rect.color), _rgb(rgb), "%s rgb" % label)
	_assert_true(is_equal_approx(rect.color.a, alpha), "%s alpha (expected %s, got %s)" % [label, alpha, rect.color.a])


func _assert_label_color(host: Node, node_name: String, rgb: Color, alpha: float, label: String) -> void:
	var text_label := Harness.find_node_by_name(host, node_name) as Label
	if text_label == null:
		_failures.append("%s: missing %s" % [label, node_name])
		return
	var color := text_label.get_theme_color("font_color")
	_assert_eq(_rgb(color), _rgb(rgb), "%s rgb" % label)
	_assert_true(is_equal_approx(color.a, alpha), "%s alpha (expected %s, got %s)" % [label, alpha, color.a])


func _rgb(color: Color) -> Color:
	return Color(color, 1.0)


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _assert_eq(actual, expected, message: String) -> void:
	if actual != expected:
		_failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])
