extends SceneTree
## The demo's end screen: the title on black. It runs by itself, waits until the game's name stands, and a click, a key
## or a pad button then raises the same intent as the settings window's way back to the main menu, once each.

const Harness = preload("res://tests/harness/minimal_game_harness.gd")
const PanelScene = preload("res://scenes/ui/demo_end.tscn")
const GameEventBusScript = preload("res://scripts/ui/game_event_bus.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const RegistryScript = preload("res://framework/service_registry.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")

var _failures: Array[String] = []
var _heard: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	root.size = Vector2i(1600, 900)
	await _run()
	RegistryScript.clear()
	if _failures.is_empty():
		print("demo end panel tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	var bus := GameEventBusScript.new()
	bus.intent_emitted.connect(func(intent_name: String, _payload: Dictionary) -> void: _heard.append(intent_name))
	RegistryScript.bind(ServiceKeysScript.UI_EVENT_BUS, bus)
	var panel := PanelScene.instantiate() as Control
	root.add_child(panel)
	for frame in 3:
		await process_frame
	var title := Harness.find_node_by_name(panel, "TitleCard") as TitleCard
	_assert_true(title != null and title.size.is_equal_approx(panel.size) and panel.size.x > 0.0, "the title should fill the screen")
	_assert_true(title.shown > 0.0, "the title should run by itself")
	title.shown = 0.5
	_press(InputEventMouseButton.new())
	_press(InputEventKey.new())
	_assert_eq(_heard, [], "nothing should be skipped before the name stands")
	for event: InputEvent in [InputEventMouseButton.new(), InputEventKey.new(), InputEventJoypadButton.new()]:
		_heard.clear()
		title.shown = TitleCard.READY_AT
		_press(event)
		_assert_eq(_heard, [UiIntentsScript.RETURN_MAIN_MENU_PRESSED], "%s should ask for the main menu" % event.get_class())
	panel.queue_free()
	await process_frame


func _press(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = Vector2(300.0, 200.0)
	elif event is InputEventKey:
		event.keycode = KEY_SPACE
		event.physical_keycode = KEY_SPACE
	elif event is InputEventJoypadButton:
		event.button_index = JOY_BUTTON_A
	event.pressed = true
	root.push_input(event, true)


func _assert_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
