@tool
class_name MainMenuScreen
extends UIBase
## Title layout. Opening watches pollution and has_save; closing stops.
## Palette and what START raises are computed here. They are not models.
## START continues when a save exists and starts a new game otherwise.
## With a save, holding START (mouse, or a confirm key or pad button on a focused START) for HOLD_SECONDS restarts
## with no dialog (#107): the menu is swallowed into a black hole over SWALLOW_SECONDS, then, black, it closes, asks the
## host to erase the save (SAVE_ERASE_REQUESTED) and fades back in over EMERGE_SECONDS. That hold's release raises
## nothing, and no word raises anything until the black is gone. A shorter hold is a plain press.
## Without a save the hold restarts nothing and its release starts a new game.
## With a save, a ring fills clockwise and the black hole forms while START is held: around the cursor for a mouse
## hold (following it), on START's center for a key or pad hold. Both hide, empty, on release; the ring also once the
## swallow starts. Closing the menu mid-swallow erases nothing and clears the black hole.
## `preview_restart` (the title debug panel) plays the same hold on START, with or without a save, and erases nothing;
## a real press of START takes over from its hold.
## The hint above START shows only with a save, pale until START is hovered or focused.
## While open the hint follows the language in that language's formal font (LocaleFont), not the pixel font.
## Each open starts closed: only the red band covers, the slabs are green where it does not, and the words are hidden.
## Hovering the slabs, or hovering or focusing a word, opens it once: the band's upper edge swings up around its tip
## into the red backdrop over REVEAL_SECONDS, the slabs turn cream wherever red covers them, then START, SETTING
## and QUIT fade in one after another. It stays open until the menu closes. The words take presses either way.


const SCENE_PATH := "res://scenes/ui/main_menu.tscn"
const LAYER_NAME := "UIRoot"
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const START_BUTTON := "MainMenuStartButton"
const HINT_LABEL := "MainMenuHoldHint"
const HOLD_RING := "MainMenuHoldRing"
const BLACK_HOLE := "MainMenuBlackHole"
const BUTTON_INTENTS := {
	START_BUTTON: UiIntentsScript.START_GAME,
	"MainMenuExitButton": UiIntentsScript.EXIT_GAME,
	"MainMenuLanguageButton": UiIntentsScript.LANGUAGE_PICKER,
}
const HOLD_SECONDS := 1.2
const SWALLOW_SECONDS := 1.0
const EMERGE_SECONDS := 0.6
const SLABS_OUTLINE := "MainMenuSlabsOutline"
const SLABS_CREAM := "MainMenuSlabs"
const RED_BACKDROP := "MainMenuRedBackdrop"
const REVEAL_SECONDS := 0.55
## Words in the order they fade in, each starting WORD_STAGGER after the one before, once the red is
## WORD_START of the way open, and taking WORD_FADE of the reveal to show fully. The hint fades with START.
const REVEAL_WORDS: Array[String] = [START_BUTTON, "MainMenuLanguageButton", "MainMenuExitButton"]
const WORD_START := 0.35
const WORD_STAGGER := 0.15
const WORD_FADE := 0.35
## The hint's look, sampled from the art mock (Restart_prompt_uc / _c) until art sends final values.
## Fixed colors, not palette roles. The pixel font set in the scene is only the editor's stand-in for the locale font.
const HINT_COLOR_IDLE := Color("8d303880")
const HINT_COLOR_ACTIVE := Color("8f2f37")

const GameUiThemeScript = preload("res://scripts/ui/game_ui_theme.gd")
const GameModelsScript = preload("res://scripts/game/game_models.gd")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const HoldRingScript = preload("res://scripts/ui/hold_ring.gd")
const PollutionStageScript = preload("res://scripts/world/pollution_stage.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const PropertyWatchScript = preload("res://scripts/game/property_watch.gd")

var _watch: PropertyWatchScript = PropertyWatchScript.new(self, {
	PropertyKeysScript.POLLUTION: _on_pollution,
	PropertyKeysScript.HAS_SAVE: _on_has_save,
	PropertyKeysScript.LOCALE: _on_locale,
})
var _saved := false
var _holding := false
var _held_seconds := 0.0
## The current press already started the swallow, so its release raises nothing.
var _hold_fired := false
## A full hold restarts in two steps: the menu is swallowed (`_swallow` 0 to 1), then the black fades (`_fade` 1 to 0).
enum Restart { NONE, SWALLOWING, EMERGING }
var _restart := Restart.NONE
var _swallow := 0.0
var _fade := 0.0
## Each word's focus mode, kept while the restart takes the focus away.
## The current hold, swallow and fade are the debug preview: no held seconds are written and no save is erased.
var _previewing := false
var _word_focus := {}
var _start_hovered := false
var _start_focused := false
## The press that started the current hold was the left mouse button, so the ring follows `_cursor` instead of sitting on START.
var _held_by_mouse := false
var _cursor := Vector2.ZERO
## Asked to open; `_reveal` runs from 0 (closed) to 1 (open) in `_process`.
var _opening := false
var _reveal := 0.0


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	var start := _start_button()
	if start == null:
		return
	start.gui_input.connect(_on_start_input)
	start.button_down.connect(_on_start_down)
	start.button_up.connect(_on_start_up)
	start.mouse_entered.connect(_on_start_hover.bind(true))
	start.mouse_exited.connect(_on_start_hover.bind(false))
	start.focus_entered.connect(_on_start_focus.bind(true))
	start.focus_exited.connect(_on_start_focus.bind(false))
	_paint_hint()
	var outline := get_node_or_null("%" + SLABS_OUTLINE) as Control
	if outline != null:
		outline.mouse_entered.connect(open_menu)
	for word in REVEAL_WORDS:
		var button := get_node_or_null("%" + word) as Control
		if button != null:
			button.mouse_entered.connect(open_menu)
			button.focus_entered.connect(open_menu)
	_place_cover()
	_close_menu()


## Opens the red area and the words; does nothing once opening or open.
func open_menu() -> void:
	if _opening:
		return
	_opening = true
	_sync_process()


## Plays the restart on START from an empty hold to the fade, without erasing the save; ignored while one plays.
func preview_restart() -> void:
	if _holding or _restart != Restart.NONE:
		return
	_previewing = true
	_held_by_mouse = false
	_hold_fired = false
	_holding = true
	_held_seconds = 0.0
	_sync_process()
	_paint_hold()


## How far the menu is open, 0 closed to 1 open.
func reveal_progress() -> float:
	return _reveal


func present(_context: Dictionary) -> void:
	_watch.stop()
	_close_menu()
	_watch.start()
	var hint := _hint()
	var theme := GameUiThemeScript.bound()
	if hint != null and theme != null:
		theme.set_localized_property(hint, "text")


func dismiss() -> void:
	_watch.stop()
	_end_hold()
	_clear_black_hole()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		super._process(delta)
		return
	if _opening and _reveal < 1.0:
		_paint_reveal(minf(1.0, _reveal + delta / REVEAL_SECONDS))
		_sync_process()
	match _restart:
		Restart.SWALLOWING:
			_advance_swallow(delta)
		Restart.EMERGING:
			_advance_emerge(delta)
	if not _holding:
		return
	_held_seconds += delta
	if not _previewing:
		_write_held(_held_seconds)
	if (_saved or _previewing) and not _hold_fired and _held_seconds >= HOLD_SECONDS:
		_start_swallow()
		return
	_paint_hold()


func _on_pollution(value: Variant) -> void:
	var stage: Dictionary = PollutionStageScript.stage(int(value))
	apply_palette(UiPaletteScript.palette(str(stage.get("palette_key", "palette_1"))))


func _on_has_save(value: Variant) -> void:
	_saved = bool(value)
	var hint := _hint()
	if hint != null:
		hint.visible = _saved


func _on_locale(value: Variant) -> void:
	var hint := _hint()
	if hint != null:
		hint.add_theme_font_override("font", LocaleFontScript.font(str(value)))


func _intent_for(button_name: String, intent_name: String) -> String:
	if _restart != Restart.NONE:
		return ""
	if button_name != START_BUTTON:
		return intent_name
	if _hold_fired:
		return ""
	if _saved:
		return UiIntentsScript.CONTINUE_GAME
	return intent_name


## The signal comes before the button's own handling, so the press's source is known by `button_down`.
## Only a press before the hold starts picks the source; a wheel turn or a key during the hold leaves the ring where it is.
## While pressed by mouse the button keeps the mouse, so motion off START still arrives here.
func _on_start_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_cursor = _start_button().get_global_transform() * (event as InputEventMouse).position
	if _holding or not event.is_pressed():
		return
	var mouse := event as InputEventMouseButton
	_held_by_mouse = mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT


func _on_start_down() -> void:
	_previewing = false
	_hold_fired = false
	_holding = true
	_held_seconds = 0.0
	_sync_process()
	_paint_hold()


func _on_start_up() -> void:
	_end_hold()


## Release comes after the press it ends, so clearing `_hold_fired` here cannot let that press through.
func _end_hold() -> void:
	_holding = false
	_hold_fired = false
	_held_seconds = 0.0
	_sync_process()
	_write_held(0.0)
	_paint_hold()


## The hold is spent: it stops counting, and no word holds or takes the focus until the black is gone, so a key
## cannot move between the hidden words or reopen the menu. `_hold_fired` stays until the next press, so this
## press's release raises nothing even if it comes after the black is gone.
func _start_swallow() -> void:
	_holding = false
	_hold_fired = true
	_held_seconds = 0.0
	_write_held(0.0)
	_restart = Restart.SWALLOWING
	_swallow = 0.0
	_take_word_focus()
	_sync_process()
	_paint_hold()


## Swallowed whole, the black screen hides the menu closing and the host erasing the save before it fades.
func _advance_swallow(delta: float) -> void:
	_swallow = minf(1.0, _swallow + delta / SWALLOW_SECONDS)
	if _swallow >= 1.0:
		_restart = Restart.EMERGING
		_fade = 1.0
		_close_menu()
		if not _previewing:
			GameEventBus.raise(UiIntentsScript.SAVE_ERASE_REQUESTED)
	_sync_process()
	_paint_black_hole()


func _advance_emerge(delta: float) -> void:
	_fade = maxf(0.0, _fade - delta / EMERGE_SECONDS)
	if _fade <= 0.0:
		_clear_black_hole()
		return
	_paint_black_hole()


func _clear_black_hole() -> void:
	_restart = Restart.NONE
	# A preview has no release to clear its spent hold.
	if _previewing:
		_hold_fired = false
	_previewing = false
	_swallow = 0.0
	_fade = 0.0
	_give_word_focus()
	_sync_process()
	_paint_black_hole()


func _take_word_focus() -> void:
	for word in REVEAL_WORDS:
		var button := get_node_or_null("%" + word) as Control
		if button != null and not _word_focus.has(word):
			_word_focus[word] = button.focus_mode
			button.focus_mode = Control.FOCUS_NONE


func _give_word_focus() -> void:
	for word in _word_focus:
		var button := get_node_or_null("%" + word) as Control
		if button != null:
			button.focus_mode = _word_focus[word]
	_word_focus.clear()


func _paint_hold() -> void:
	_paint_ring()
	_paint_black_hole()


## How long START has been held, for the debug panel; zero when it is not held.
func _write_held(seconds: float) -> void:
	var held := GameModelsScript.value(PropertyKeysScript.START_HOLD_SECONDS)
	if held != null:
		held.write(seconds)


## Tracked from the signals: while they are emitted the button's own hover and focus state may not have changed yet.
func _on_start_hover(hovered: bool) -> void:
	_start_hovered = hovered
	_paint_hint()


func _on_start_focus(focused: bool) -> void:
	_start_focused = focused
	_paint_hint()


## Shown only while a hold with a save can still start the swallow. Progress is the debug panel's held seconds over HOLD_SECONDS.
func _paint_ring() -> void:
	var ring := _ring()
	if ring == null:
		return
	ring.visible = _forming()
	ring.progress = _held_seconds / HOLD_SECONDS if ring.visible else 0.0
	if ring.visible:
		ring.center_at(_hold_point())


## Forms with the ring, at the same point, then holds that point while it swallows. Once the screen is black only
## `fade` lifts it, over the menu as it now is.
## It takes the mouse only once the swallow starts, so a mouse hold keeps moving it until then.
func _paint_black_hole() -> void:
	var hole := _black_hole()
	var material := hole.material as ShaderMaterial if hole != null else null
	if material == null:
		return
	var forming := _forming()
	hole.visible = forming or _restart != Restart.NONE
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE if _restart == Restart.NONE else Control.MOUSE_FILTER_STOP
	var formation := 0.0
	if forming:
		formation = _held_seconds / HOLD_SECONDS
		material.set_shader_parameter("center", hole.get_global_transform().affine_inverse() * _hold_point())
	elif _restart == Restart.SWALLOWING:
		formation = 1.0
	material.set_shader_parameter("rect_size", hole.size)
	material.set_shader_parameter("formation", formation)
	material.set_shader_parameter("swallow", _swallow if _restart == Restart.SWALLOWING else 0.0)
	material.set_shader_parameter("fade", _fade)


func _forming() -> bool:
	return _holding and (_saved or _previewing) and not _hold_fired


## The cursor for a mouse hold, START's center for a key or pad hold.
func _hold_point() -> Vector2:
	if _held_by_mouse:
		return _cursor
	var start := _start_button()
	return start.get_global_rect().get_center() if start != null else Vector2.ZERO


## Dark while START shows its hover art (hovered or focused), pale otherwise.
func _paint_hint() -> void:
	var hint := _hint()
	if hint != null:
		hint.add_theme_color_override("font_color", HINT_COLOR_ACTIVE if _start_hovered or _start_focused else HINT_COLOR_IDLE)


func _start_button() -> BaseButton:
	return get_node_or_null("%" + START_BUTTON) as BaseButton


func _hint() -> Label:
	return get_node_or_null("%" + HINT_LABEL) as Label


func _ring() -> HoldRingScript:
	return get_node_or_null("%" + HOLD_RING) as HoldRingScript


func _black_hole() -> ColorRect:
	return get_node_or_null("%" + BLACK_HOLE) as ColorRect


func _sync_process() -> void:
	set_process(_holding or _restart != Restart.NONE or (_opening and _reveal < 1.0))


func _close_menu() -> void:
	_opening = false
	_paint_reveal(0.0)
	_sync_process()


## The shaders read layer points, so they learn where their own rect sits in the layer.
func _place_cover() -> void:
	for node_name in [RED_BACKDROP, SLABS_CREAM]:
		var rect := get_node_or_null("%" + node_name) as CanvasItem
		var material := rect.material as ShaderMaterial if rect != null else null
		if material != null:
			material.set_shader_parameter("node_origin", (rect as Control).position)


func _paint_reveal(value: float) -> void:
	_reveal = value
	for node_name in [RED_BACKDROP, SLABS_CREAM]:
		var rect := get_node_or_null("%" + node_name) as CanvasItem
		var material := rect.material as ShaderMaterial if rect != null else null
		if material != null:
			material.set_shader_parameter("reveal", _eased(value))
	for index in REVEAL_WORDS.size():
		var shown := clampf((value - WORD_START - WORD_STAGGER * index) / WORD_FADE, 0.0, 1.0)
		var word := get_node_or_null("%" + REVEAL_WORDS[index]) as CanvasItem
		if word != null:
			word.modulate.a = shown
		if index == 0:
			var hint := _hint()
			if hint != null:
				hint.modulate.a = shown


## Fast start, soft landing.
static func _eased(value: float) -> float:
	return 1.0 - pow(1.0 - clampf(value, 0.0, 1.0), 3.0)
