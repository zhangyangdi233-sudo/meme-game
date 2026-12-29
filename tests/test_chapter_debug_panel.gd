extends SceneTree
## The F9 chapter debug panel (debug builds only) shows the basement round from the chapter progress model and asks
## to jump to a round with one button per round, or into the dream before the last elevator.

const BootScript = preload("res://scripts/game/property_boot.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")
const RegistryScript = preload("res://framework/service_registry.gd")
const GameEventBusScript = preload("res://scripts/ui/game_event_bus.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const ProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const PanelScene = preload("res://scenes/ui/chapter_debug_panel.tscn")
const Way = preload("res://scripts/world/floor_two/floor_two_way.gd")

var _failures: Array[String] = []
var _heard: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	RegistryScript.clear()
	BootScript.install()
	var bus: GameEventBus = GameEventBusScript.new()
	RegistryScript.bind(ServiceKeysScript.UI_EVENT_BUS, bus)
	bus.intent_emitted.connect(func(intent_name: String, payload: Dictionary) -> void: _heard.append([intent_name, payload]))
	var panel := PanelScene.instantiate() as Control
	root.add_child(panel)
	await process_frame
	_test_each_round_button_asks_to_jump_there(panel)
	_test_the_status_follows_the_chapter_progress(panel)
	_test_the_dream_is_one_click_away(panel)
	_test_floor_two_offers_its_places(panel)
	panel.queue_free()
	await process_frame
	RegistryScript.clear()
	if _failures.is_empty():
		print("chapter debug panel tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _test_each_round_button_asks_to_jump_there(panel: Control) -> void:
	for round_number in range(1, ProgressScript.BASEMENT_ROUND_COUNT + 1):
		_heard.clear()
		var button := panel.find_child("ChapterDebugRound%dButton" % round_number, true, false) as Button
		_assert_true(button != null, "the panel should offer round %d" % round_number)
		if button == null:
			continue
		button.pressed.emit()
		_assert_eq(_heard, [[UiIntentsScript.CHAPTER_ROUND_JUMP_REQUESTED, {UiIntentsScript.KEY_INDEX: round_number}]], "round %d's button should ask to jump there" % round_number)
	_assert_true(panel.find_child("ChapterDebugRound%dButton" % (ProgressScript.BASEMENT_ROUND_COUNT + 1), true, false) == null, "the panel should offer no round past the last")


func _test_the_status_follows_the_chapter_progress(panel: Control) -> void:
	var status := panel.find_child("ChapterDebugStatus", true, false) as Label
	var progress := RegistryScript.resolve(ServiceKeysScript.PROPERTY_MANAGER).model(PropertyKeysScript.CHAPTER_ONE_PROGRESS) as MapPropertyModel
	progress.replace_all(ProgressScript.jump_to_round(ProgressScript.initial(), 2))
	_assert_true(status != null and status.text.contains("2 / 3"), "the status should show round two: %s" % (status.text if status != null else "missing"))
	progress.replace_all(ProgressScript.deliver(ProgressScript.jump_to_round(ProgressScript.initial(), 3), ["door"]))
	_assert_true(status != null and status.text.contains("出口：开"), "the status should show the open exit: %s" % (status.text if status != null else "missing"))
	var passage := ProgressScript.leave_round(ProgressScript.deliver(ProgressScript.jump_to_round(ProgressScript.initial(), ProgressScript.BASEMENT_ROUND_COUNT), ["door"]), "door")
	progress.replace_all(passage)
	_assert_true(status != null and status.text.contains("白光门"), "the status should show the white door passage: %s" % (status.text if status != null else "missing"))
	progress.replace_all(ProgressScript.cross_passage(passage))
	_assert_true(status != null and status.text.contains("Demo"), "the status should show the demo's end: %s" % (status.text if status != null else "missing"))
	progress.replace_all(ProgressScript.in_order(ProgressScript.cross_passage(passage), ProgressScript.FULL_LEVEL_ORDER))
	_assert_true(status != null and status.text.contains("第二层"), "the status should show floor two: %s" % (status.text if status != null else "missing"))
	progress.replace_all(ProgressScript.tower())
	_assert_true(status != null and status.text.contains("十字路口"), "the status should show the crossroads past chapter one: %s" % (status.text if status != null else "missing"))


func _test_the_dream_is_one_click_away(panel: ChapterDebugPanel) -> void:
	_heard.clear()
	var button := panel.find_child("ChapterDebugDreamButton", true, false) as Button
	_assert_true(button != null and button.is_visible_in_tree(), "the panel should offer the dream before the last elevator")
	if button != null:
		button.pressed.emit()
		_assert_eq(_heard, [[UiIntentsScript.DREAM_JUMP_REQUESTED, {}]], "its button should ask to stand there")


func _test_floor_two_offers_its_places(panel: ChapterDebugPanel) -> void:
	var progress := RegistryScript.resolve(ServiceKeysScript.PROPERTY_MANAGER).model(PropertyKeysScript.CHAPTER_ONE_PROGRESS) as MapPropertyModel
	var offered := panel.find_child("ChapterDebugPlace_exit", true, false) as Button
	_assert_true(offered != null and not offered.is_visible_in_tree(), "the places of floor two should only be offered there")
	progress.replace_all(ProgressScript.jump_to_floor_two())
	_assert_eq(Array(panel.FLOOR_TWO_PLACES.keys()), Array(Way.PLACES), "the panel should know every place of floor two")
	for place: String in Way.PLACES:
		_heard.clear()
		var button := panel.find_child("ChapterDebugPlace_" + place, true, false) as Button
		_assert_true(button != null and button.is_visible_in_tree(), "the panel should offer %s" % place)
		if button != null:
			button.pressed.emit()
			_assert_eq(_heard, [[UiIntentsScript.FLOOR_TWO_JUMP_REQUESTED, {UiIntentsScript.KEY_PLACE: place}]], "%s's button should ask to stand there" % place)


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
