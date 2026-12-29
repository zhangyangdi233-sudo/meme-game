extends Node3D

const MemeGameStateScript = preload("res://scripts/meme_game_state.gd")
const GameLocaleScript = preload("res://scripts/localization/game_locale.gd")
const LanguageCorruptionContentScript = preload("res://scripts/narrative/language_corruption_content.gd")
const RicherTextLabelScript = preload("res://addons/richtext2/richer_text_label.gd")
const RuleEngineScript = preload("res://scripts/narrative/rule_engine.gd")
const SocialFeedCatalogScript = preload("res://scripts/game/social_feed_catalog.gd")
const NarrativeSessionCatalogScript = preload("res://scripts/game/narrative_session_catalog.gd")
const CinematicBarsScript = preload("res://framework/ui/cinematic_bars.gd")
const VhsOverlayScript = preload("res://framework/ui/vhs_overlay.gd")
const MotionBlurScript = preload("res://scripts/world/motion_blur.gd")
const DraggableWindowManagerScript = preload("res://framework/ui/draggable_window_manager.gd")
const EdgeDrawerScript = preload("res://framework/ui/edge_drawer.gd")
const SettingsHistoryPanelScript = preload("res://scripts/ui/settings_history_panel.gd")
const SocialFeedPanelScript = preload("res://scripts/ui/social_feed_panel.gd")
const ScreenManagerScript = preload("res://scripts/ui/screen_manager.gd")
const GameEventBusScript = preload("res://scripts/ui/game_event_bus.gd")
const MainMenuScreenScript = preload("res://scripts/ui/main_menu_screen.gd")
const DialogScreenScript = preload("res://scripts/ui/dialog_screen.gd")
const DialogDebugPanelScene = preload("res://scenes/ui/dialog_debug_panel.tscn")
const SaveSlotScript = preload("res://scripts/game/save_slot.gd")
const LanguageSelectionPanelScript = preload("res://scripts/ui/language_selection_panel.gd")
const OpeningNarrationScene = preload("res://scenes/ui/opening_narration.tscn")
const MovementHintScene = preload("res://scenes/ui/movement_hint.tscn")
## Camera3D's default cull mask: every render layer.
const CAMERA_CULL_ALL := 0xFFFFF
## The world is drawn with at most this many lines and then shown as large as the window: the lens over it shows no more,
## and a full-screen window on a fine display would otherwise cost three times as much.
const WORLD_LINES := 1080
## How fast the view takes up the walking shake (1/s): it only smooths the steps between physics ticks.
const WALK_SWAY_FOLLOW := 30.0
## The dream draws all its needles and fog in fewer lines (the camera filter softens them anyway).
const DREAM_LINES := 864
## The nearest and the farthest the camera sees, in metres: the engine's own, and the dream's.
const WORLD_SIGHT := Vector2(0.05, 4000.0)
const DREAM_SIGHT := Vector2(0.04, 160.0)
## The portal: how long the X-ray's frame is held before it stays in the room; the frame the X key looks through (the
## hands bring their own); and how far the hands' frame may drift (its middle, or its size, as a share of the screen)
## and still count as held still.
const PORTAL_HOLD_SECONDS := 3.0
const PORTAL_KEY_FRAME := Rect2(0.30, 0.22, 0.40, 0.52)
const PORTAL_STEADY_DRIFT := 0.06
## How long a look may be lost (the camera drops a packet, X slips) and still go on as the same look.
const PORTAL_LOOK_GRACE := 0.35
const DemoEndScene = preload("res://scenes/ui/demo_end.tscn")
const ChapterOneProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const ChapterDebugPanelScene = preload("res://scenes/ui/chapter_debug_panel.tscn")
const CHAPTER_DEBUG_LAYER := 3
const TypingKeysScript = preload("res://scripts/game/typing_keys.gd")
const ConversationReplyClockScript = preload("res://scripts/game/conversation_reply_clock.gd")
const CameraConsentPanelScript = preload("res://scripts/ui/camera_consent_panel.gd")
const PhoneCameraConnectionPanelScript = preload("res://scripts/ui/phone_camera_connection_panel.gd")
const PhoneDockPanelScript = preload("res://scripts/ui/phone_dock_panel.gd")
const RealityConversationPanelScript = preload("res://scripts/ui/reality_conversation_panel.gd")
const NotebookAppPanelScript = preload("res://scripts/ui/notebook_app_panel.gd")
const CrtTerminalPanelScript = preload("res://scripts/ui/crt_terminal_panel.gd")
const WordsInGameScript = preload("res://scripts/world/words_in_game.gd")
const EndingScreenPanelScript = preload("res://scripts/ui/ending_screen_panel.gd")
const AppleHudPanelScript = preload("res://scripts/ui/apple_hud_panel.gd")
const PollutionStageScript = preload("res://scripts/world/pollution_stage.gd")
const RealitySceneAdapterScript = preload("res://scripts/world/reality_scene_adapter.gd")
const CameraSessionScript = preload("res://scripts/integrations/camera_session.gd")
const HandTrackingStatusScript = preload("res://framework/integrations/hand_tracking_status.gd")
const GameAudioControllerScript = preload("res://scripts/integrations/game_audio_controller.gd")
const GameSocialFeedSourceScript = preload("res://scripts/game/game_social_feed_source.gd")
const RuntimeTextureCacheScript = preload("res://scripts/game/runtime_texture_cache.gd")
const LanguageMaterialScript = preload("res://scripts/game/language_material.gd")
const CoverWatcherSightingsScript = preload("res://scripts/game/cover_watcher_sightings.gd")
const LanguagePresenterScript = preload("res://scripts/game/language_presenter.gd")
const GameEventsScript = preload("res://scripts/game_events.gd")
const IntentResultScript = preload("res://scripts/game/intent_result.gd")
const SocialIntentHandlerScript = preload("res://scripts/game/social_intent_handler.gd")
const NotebookIntentHandlerScript = preload("res://scripts/game/notebook_intent_handler.gd")
const SettingsIntentHandlerScript = preload("res://scripts/game/settings_intent_handler.gd")
const GameModelsScript = preload("res://scripts/game/game_models.gd")
const NarrativeOverlayDirectorScript = preload("res://scripts/game/narrative_overlay_director.gd")
const GameUiThemeScript = preload("res://scripts/ui/game_ui_theme.gd")
const PropertyBootScript = preload("res://scripts/game/property_boot.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const DeskLogLabelScript = preload("res://scripts/ui/desk_log_label.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")
const ServiceRegistryScript = preload("res://framework/service_registry.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")
const FlowManagerScript = preload("res://framework/flow/flow_manager.gd")
const MainMenuFlowStateScript = preload("res://scripts/game/flow/main_menu_flow_state.gd")
const PrologueFlowStateScript = preload("res://scripts/game/flow/prologue_flow_state.gd")
const GameplayFlowStateScript = preload("res://scripts/game/flow/gameplay_flow_state.gd")
const NarrativeFlowStateScript = preload("res://scripts/game/flow/narrative_flow_state.gd")
const EndingFlowStateScript = preload("res://scripts/game/flow/ending_flow_state.gd")
const ActionOutcomeScript = preload("res://scripts/game/action_outcome.gd")

const GUIDE_DOLL_CHARACTER_PATH := "res://assets/generated/characters/guide_doll.png"
const NPC_CHARACTER_PATHS := NpcPortraits.PORTRAIT_PATHS
const HUD_POLLUTION_ICON_PATH := "res://assets/generated/ui/hud_pollution_icon.png"
const HUD_SETTINGS_ICON_PATH := "res://assets/generated/ui/hud_settings_icon.png"
const REALITY_MOUSE_SENSITIVITY := 0.064
## The share of each transition after which the screen starts to fade. The elevator's ride has none: its doors open on
## the next level.
const TRANSITION_FADE_FROM := {"exit": 0.45, "door": 0.7, "ending": 0.0}
const REALITY_TOUCH_SENSITIVITY := 0.082
const REALITY_TRACKPAD_SENSITIVITY := 1.8
# 点阵字体(Boutique Bitmap 9x9,OFL):三语共用一套字形,字号必须吸附到 9 的整数倍。
const UI_FONT_PATH := "res://assets/fonts/BoutiqueBitmap9x9.ttf"
const UI_FONT_GRID := 9
const UI_FONT_MIN_SIZE := 9
const UI_FONT_MAX_SIZE := 45
const CINEMATIC_ASPECT_RATIO := 2.35
const CINEMATIC_MAX_BAR_RATIO := 0.12
const HUD_RAIL_WIDTH := 158.0
## The left HUD rail (pollution icon, settings gear) is a first-generation leftover the old version always hid
## once settings opened from Esc / F10; it stays built but hidden.
const HUD_RAIL_RETIRED := true
const HUD_RAIL_MAX_HEIGHT := 700.0
const HUD_RAIL_FRAME_MARGIN := 10.0
const HUD_DRAWER_EDGE_HIT_WIDTH := 44.0
const HUD_DRAWER_EDGE_CUE_WIDTH := 5.0
const HUD_DRAWER_OPEN_DURATION := 0.26
const HUD_DRAWER_CLOSE_DURATION := 0.18
const HUD_DRAWER_CLOSE_DELAY := 0.22
const SAVE_PATH := "user://babel_meme_save.dat"
## The run that `--floor-two` opens; it leaves the player's own alone.
const FLOOR_TWO_TRY_PATH := "user://floor_two_try_save.dat"
const SAVE_FILE_VERSION := 1
## The X-ray's green, the hand frame's, laid over the view while X is held.
const XRAY_TINT_COLOR := Color(0.32, 0.92, 0.42, 0.22)
const WORLD_HOTKEY_ACTIONS := [
	"reality_forward",
	"reality_back",
	"reality_left",
	"reality_right",
	"reality_sprint",
	"reality_interact",
	"reality_phone",
	"reality_xray",
]


var game: MemeGameState = MemeGameStateScript.new()
var _locale = GameLocaleScript.new()

var _camera: Camera3D
## The walking shake on the camera now, in degrees: its nod and its roll.
var _walk_turn := Vector2.ZERO
var _walk_swing := 0.0
var _walk_offset := Vector2.ZERO
## What the dream lays over the view now (pitch, yaw, roll in degrees), and whether the camera is dressed for it.
var _shake_turn := Vector3.ZERO
var _dream_view := false
## The view is floor two's own film (`_sight_is_filmed`).
var _filmed_view := false
## The player has just walked through the portal; the view was carried along.
## The view goes into the dream from where it was (through the portal, or in the elevator), with no cut.
var _view_goes_on := false
var _xray_tint: ColorRect
## The window lost its focus: the world is held as with settings open (#114).
var _focus_lost := false
var _reality_scene_adapter
var _reality_mouse_look_enabled := false
var _reality_touch_look_index := -1
var _canvas: CanvasLayer
var _ui_root: Control
var _textures: RuntimeTextureCache = RuntimeTextureCacheScript.new()
var _camera_session
var _audio_controller
var _narrative_director: NarrativeOverlayDirector
var _ui_theme_helper := GameUiThemeScript.new()
var _camera_consent_overlay: Control
var _camera_access_toggle: CheckButton
var _camera_consent_source_option: OptionButton
var _camera_computer_button: Button
var _camera_phone_button: Button
var _camera_source_button_group: ButtonGroup
var _camera_status_label: Label
var _phone_camera_connection_overlay: Control
var _phone_camera_connection_panel: PhoneCameraConnectionPanel
var _cinematic_bars: CinematicBars
var _apple_hud_panel: AppleHudPanel
var _edge_drawer: EdgeDrawer
var _world_prompt: Label
var _desk_log: DeskLogLabelScript
var _screen_manager: ScreenManager
var _dialog_manager: ScreenManager
var _dialog_debug_panel: DialogDebugPanel
var _ui_event_bus: GameEventBus
var _language_selection_panel: LanguageSelectionPanel
var _opening_narration_panel: OpeningNarrationPanel
## The same narrator speaking round one's CRT focus cinematic, mounted while it plays.
var _crt_focus_panel: OpeningNarrationPanel
## Black cover over the white door opening; it darkens as the door finishes and lifts in the next stage.
var _door_fade: ColorRect
## Debug builds only: the chapter panel F9 shows and hides during a run.
var _chapter_debug_panel: ChapterDebugPanel
## How long the NPC's reply in a linear conversation stays before the conversation moves on.
var _reply_clock: ConversationReplyClockScript = ConversationReplyClockScript.new()
var _transition_was_playing := false
## The door being crossed is the passage's: the screen fills with its white light, not with black.
var _door_light := false
var _camera_consent_panel: CameraConsentPanel
var _settings_window: PanelContainer
var _settings_history_panel: SettingsHistoryPanel
var _social_feed_panel: SocialFeedPanel
var _social_source: GameSocialFeedSource
var _language_material: LanguageMaterial
var _cover_watcher_sightings: CoverWatcherSightings =CoverWatcherSightingsScript.new()
var _language_presenter: LanguagePresenter
var _social_intent_handler: SocialIntentHandler = SocialIntentHandlerScript.new()
var _notebook_intent_handler: NotebookIntentHandler = NotebookIntentHandlerScript.new()
var _settings_intent_handler: SettingsIntentHandler = SettingsIntentHandlerScript.new()
## Asked in turn for every intent; the first that claims it handles it and the host presents the result (ADR 0007).
var _intent_handlers: Array[IntentHandler] = [_social_intent_handler, _notebook_intent_handler, _settings_intent_handler]
## The found phone, docked at the right edge of the live world; its apps open inside its screen.
var _phone_dock: PhoneDockPanelScript
var _notebook_app_panel: NotebookAppPanel
## The basement CRT's screen; the adapter shows its display on the CRT's glass while the terminal is entered.
var _crt_terminal_panel: CrtTerminalPanel
## Emida's hand, notebook and the narrator's line; the full version only.
var _words: WordsInGameScript
## The portal's frame being held: for how long, which part of the screen, and whether a new look may begin (the look
## that fixed a portal has been let go).
var _portal_held := 0.0
var _portal_frame := Rect2()
var _portal_armed := true
var _portal_lost := 0.0
var _language_overlay: Control
## The phone's edge tab; the play chrome counts as built while it exists.
var _view_toggle_button: Button
var _vhs_overlay: VhsOverlayScript
var _vignette: ColorRect
var _app_window: PanelContainer
var _app_title: Label
var _app_body: VBoxContainer
var _app_windows: Dictionary = {}
var _app_titles: Dictionary = {}
var _app_bodies: Dictionary = {}
var _reality_conversation_panel
## Debug builds only: the F9 chapter debug panel and its round jumps.
var _dialog_debug_enabled := OS.is_debug_build()
## The F9 panel's switch: the next elevator ride reveals the hidden floor's button without its condition.
var _debug_hidden_floor := false
## The title-corner dialog debug panel also needs `--dev-title` in the user args: the owner always runs the editor
## binary (a debug build) and should see the title as players do.
var _title_debug_enabled := OS.is_debug_build() and OS.get_cmdline_user_args().has("--dev-title")
## The full version: the dream's last elevator goes on to floor two instead of ending the game on the title, as it does in
## the demo. A package is one if its export preset has the custom feature `full_version`, a run from the editor binary with
## `--full-version` in the user args.
var _full_version := OS.has_feature("full_version") or OS.has_feature("editor") and OS.get_cmdline_user_args().has("--full-version")
var _pickup_flight_layer: FlyToTargetLayer
var _notebook_squash_tween: Tween
var _ending_screen_panel
var _demo_end_panel: DemoEndPanel
var _window_manager: DraggableWindowManager
var _last_responsive_layout_size := Vector2.ZERO
var _game_started := false
var _flow: FlowManager
var _play_screen_installed := false
var _ending_screen_installed := false
var _world_hotkeys_installed := false
var _vhs_enabled := true
var _camera_session_decided := false
var _save_path := SAVE_PATH
var _session_world_data: Dictionary = {}


func _ensure_camera_session() -> void:
	if _camera_session != null and is_instance_valid(_camera_session):
		return
	_camera_session = CameraSessionScript.new()
	_camera_session.attach_to(self)
	_camera_session.ensure_receiver()
	if not _camera_session.tracking_ui_changed.is_connected(_on_camera_tracking_ui_changed):
		_camera_session.tracking_ui_changed.connect(_on_camera_tracking_ui_changed)


## Saves the player's preferences. The camera's are its session's; the title has none once the world was built again behind it, and
## then they stay as they were saved.
func _save_preferences() -> bool:
	if _camera_session != null and is_instance_valid(_camera_session):
		return _locale.save_preferences(_vhs_enabled, _camera_session.enabled, _camera_session.source)
	var camera := _locale.saved_camera()
	return _locale.save_preferences(_vhs_enabled, bool(camera["enabled"]), str(camera["source"]))


func _ensure_audio_controller() -> void:
	if _audio_controller != null and is_instance_valid(_audio_controller):
		return
	_audio_controller = GameAudioControllerScript.new()
	_audio_controller.attach_to(self)


func _ensure_narrative_director() -> void:
	if _narrative_director != null and is_instance_valid(_narrative_director):
		return
	_narrative_director = NarrativeOverlayDirectorScript.new()
	_narrative_director.attach_to(self)


func _narrative_overlay_deps() -> Dictionary:
	return {
		"ui_root": _ui_root,
		"audio": _audio_controller,
		"request_narrative": func() -> void:
			_request_session_mode("narrative"),
		"complete_beat": _complete_narrative_beat,
		"ending_unlocked": _ending_is_unlocked,
		"capture_frozen_frame": _capture_frozen_frame_texture,
	}


func _camera_session_deps() -> Dictionary:
	return {
		"game_started": _game_started,
		"persist_preferences": func() -> void:
			_save_preferences(),
		"on_phone_source_enabled": _show_phone_camera_connection_overlay,
		"on_camera_disabled": _hide_phone_camera_connection_overlay,
		"hide_phone_connection_overlay": _hide_phone_camera_connection_overlay,
		"refresh_phone_connection_ui": _refresh_phone_camera_connection_ui,
		"locale_translate": func(text: String) -> String: return _locale.translate(text),
		"ui_root": _ui_root,
	}


func _audio_controller_deps() -> Dictionary:
	return {
		"game": game,
		"game_started": _game_started,
		"day_progress": game.get_day_progress_snapshot() if game != null else {},
		"phone_shell": _phone_shell_snapshot(),
		"reality_interaction_active": _reality_interaction_is_active(),
		"reality_conversation": _reality_conversation_snapshot(),
		"pollution_stage": _pollution_stage_snapshot(),
		# The dream has its own sound, and so has the way on from it; nothing is heard behind the title after it.
		"world_silent": _in_dream() or _past_dream() or _demo_ended(),
	}


## The social panel's content, kept on the current run, locale and language material.
func _social_feed_source() -> GameSocialFeedSource:
	if _social_source == null:
		_social_source = GameSocialFeedSourceScript.new(_textures)
		_social_source.configure(game, _locale, _language_material)
	return _social_source


## Binds this host's social source as a service so the social panel can resolve it.
## A source left by an earlier host is replaced, like the UI theme.
func _bind_social_feed_source() -> void:
	_rebind_service(ServiceKeysScript.SOCIAL_FEED_SOURCE, _social_feed_source())


func _on_camera_tracking_ui_changed() -> void:
	if _camera_session == null:
		return
	_camera_session.refresh_source_buttons()
	_camera_session.refresh_status_ui()
	_refresh_phone_camera_connection_ui()


func _on_hand_tracking_status_changed(status: HandTrackingStatusScript.Status) -> void:
	if _camera_session == null:
		return
	_camera_session.tracking_status = status
	if HandTrackingStatusScript.clears_ready_source(status):
		_camera_session.ready_source = ""
		_camera_session.ready_index = -1
	_on_camera_tracking_ui_changed()


func _on_camera_source_ready(source: String, selected_index: int) -> void:
	if _camera_session == null or source not in ["computer", "phone"]:
		return
	_camera_session.ready_source = source
	_camera_session.ready_index = selected_index
	_on_camera_tracking_ui_changed()


func _ready() -> void:
	PropertyBootScript.install()
	_bind_ui_theme()
	_bind_social_feed_source()
	_ui_theme_helper.configure({
		"ui_font_path": UI_FONT_PATH,
		"ui_font_grid": UI_FONT_GRID,
		"ui_font_min_size": UI_FONT_MIN_SIZE,
		"ui_font_max_size": UI_FONT_MAX_SIZE,
		"locale_translate": func(text: String) -> String: return _locale.translate(text),
		"pollution_stage": _pollution_stage_snapshot,
	})
	var preferences := _locale.load_preferences(_vhs_enabled)
	_vhs_enabled = bool(preferences.get("vhs_enabled", _vhs_enabled))
	_ensure_camera_session()
	_camera_session.enabled = bool(preferences.get("camera_enabled", false))
	_camera_session.source = str(preferences.get("camera_source", "computer"))
	_camera_session_decided = false
	_camera_session.ensure_receiver()
	_ensure_window_manager()
	_ensure_edge_drawer()
	_ensure_dialog_manager()
	_ensure_flow_manager()
	show_main_menu()
	if not _locale.language_selected:
		_build_language_selection_overlay(true)
	elif _full_version and OS.is_debug_build() and OS.get_cmdline_user_args().has("--floor-two"):
		start_on_floor_two()
	elif _full_version and OS.is_debug_build() and OS.get_cmdline_user_args().has("--last-lift"):
		start_before_last_lift()


func _process(delta: float) -> void:
	if _camera_session != null:
		_camera_session.poll_receiver()
	if _camera == null:
		return
	if _game_started:
		if not _ending_screen_installed:
			_ensure_reality_floor_current()
		_refresh_nearby_reality_actor()
		_sync_dream_view()
		_advance_words(delta)
		_update_door_fade(delta)
		_update_crt_focus_presentation()
		_advance_linear_reply(delta)
		_apply_responsive_layouts_if_needed()
		if _edge_drawer != null:
			_edge_drawer.tick(delta)
	_animate_world(delta)


func _enter_tree() -> void:
	_ensure_ui_event_bus()
	_cover_watcher_sightings.configure(game)
	_cover_watcher_sightings.attach(_ui_event_bus)
	_ui_event_bus.subscribe(GameEventsScript.OPENING_KNOCK_FINISHED, _on_opening_knock_finished)
	_ui_event_bus.subscribe(GameEventsScript.OPENING_ELEVATOR_BOARDED, _on_opening_elevator_boarded)
	_ui_event_bus.subscribe(GameEventsScript.BASEMENT_EXIT_CROSSED, _on_basement_exit_crossed)
	_ui_event_bus.subscribe(GameEventsScript.PASSAGE_DOOR_ENTERED, _on_passage_door_entered)
	_ui_event_bus.subscribe(GameEventsScript.ROOM_EVENT_STARTED, _on_room_event_started)
	var volume := _master_volume_model()
	if volume != null:
		volume.register(_apply_master_volume)
	var settings_open := _value_model(PropertyKeysScript.SETTINGS_OPEN)
	if settings_open != null:
		settings_open.register(_on_settings_open_changed)
	var terminal_vhs := _value_model(PropertyKeysScript.TERMINAL_VHS_ENABLED)
	if terminal_vhs != null:
		terminal_vhs.register(_on_terminal_vhs_changed)


func _exit_tree() -> void:
	if _camera_session != null:
		_camera_session.stop_receiver()
	if _ui_event_bus != null and _ui_event_bus.intent_emitted.is_connected(_on_ui_intent):
		_ui_event_bus.intent_emitted.disconnect(_on_ui_intent)
	_cover_watcher_sightings.detach()
	if _ui_event_bus != null:
		_ui_event_bus.unsubscribe(GameEventsScript.OPENING_KNOCK_FINISHED, _on_opening_knock_finished)
		_ui_event_bus.unsubscribe(GameEventsScript.OPENING_ELEVATOR_BOARDED, _on_opening_elevator_boarded)
		_ui_event_bus.unsubscribe(GameEventsScript.BASEMENT_EXIT_CROSSED, _on_basement_exit_crossed)
		_ui_event_bus.unsubscribe(GameEventsScript.PASSAGE_DOOR_ENTERED, _on_passage_door_entered)
		_ui_event_bus.unsubscribe(GameEventsScript.ROOM_EVENT_STARTED, _on_room_event_started)
	# The theme caches a font Theme; leaving it in the static table crashes engine shutdown.
	ServiceRegistryScript.unbind(ServiceKeysScript.UI_THEME, _ui_theme_helper)
	ServiceRegistryScript.unbind(ServiceKeysScript.SOCIAL_FEED_SOURCE, _social_source)
	ServiceRegistryScript.unbind(ServiceKeysScript.WINDOW_MANAGER, _window_manager)
	ServiceRegistryScript.unbind(ServiceKeysScript.DIALOG, _dialog_manager)
	if ServiceRegistryScript.has(ServiceKeysScript.PROPERTY_MANAGER):
		var volume := _master_volume_model()
		if volume != null:
			volume.unregister(_apply_master_volume)
		var settings_open := _value_model(PropertyKeysScript.SETTINGS_OPEN)
		if settings_open != null:
			settings_open.unregister(_on_settings_open_changed)
		var terminal_vhs := _value_model(PropertyKeysScript.TERMINAL_VHS_ENABLED)
		if terminal_vhs != null:
			terminal_vhs.unregister(_on_terminal_vhs_changed)


func _physics_process(delta: float) -> void:
	if not _world_hotkeys_installed or _reality_scene_adapter == null or not bool(_reality_scene_adapter.pose().get("has_player", false)):
		return
	_update_reality_player(delta)


func _input(event: InputEvent) -> void:
	_free_pointer_for_system_shortcut(event)
	if not _world_hotkeys_installed:
		_reality_touch_look_index = -1
		return
	if _edge_drawer != null and _edge_drawer.handle_global_input(event):
		return
	if _handle_reality_touch_look(event):
		return
	if _handle_reality_trackpad_pan(event):
		return
	if _window_manager != null:
		_window_manager.handle_global_input(event)


func _handle_reality_touch_look(event: InputEvent) -> bool:
	var can_touch_look: bool = str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and not _reality_interaction_is_active() and not _swipes_are_held()
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed:
			if touch.index == _reality_touch_look_index:
				_reality_touch_look_index = -1
			return false
		if can_touch_look and _reality_touch_look_index < 0:
			_reality_touch_look_index = touch.index
		return false
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if not can_touch_look:
			_reality_touch_look_index = -1
			return false
		if _reality_touch_look_index < 0:
			_reality_touch_look_index = drag.index
		if drag.index != _reality_touch_look_index:
			return false
		var delta: Vector2 = drag.screen_relative
		if delta.is_zero_approx():
			delta = drag.relative
		if not delta.is_zero_approx():
			_apply_reality_look_delta(delta, REALITY_TOUCH_SENSITIVITY)
		get_viewport().set_input_as_handled()
		return true
	return false


## Whoever swipes over open settings scrolls them and does not look round behind them. The demo is left as it was.
func _swipes_are_held() -> bool:
	return _full_version and (_model_is_on(PropertyKeysScript.SETTINGS_OPEN) or _focus_lost)


func _handle_reality_trackpad_pan(event: InputEvent) -> bool:
	if not event is InputEventPanGesture:
		return false
	var can_trackpad_look: bool = str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and not _reality_interaction_is_active()
	if not can_trackpad_look or _swipes_are_held():
		return false
	var pan := event as InputEventPanGesture
	if pan.delta.is_zero_approx():
		return false
	# macOS reports pan as content-scroll direction, opposite to the fingers.
	_apply_reality_look_delta(-pan.delta, REALITY_TRACKPAD_SENSITIVITY)
	get_viewport().set_input_as_handled()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _handle_chapter_debug_key(event):
		return
	if _handle_settings_key(event):
		return
	if _flow != null:
		_flow.handle_input(event)


## F10 toggles settings anywhere in a run and Escape closes it, as in the old version, so settings no longer hide
## behind the HUD drawer's gear. An open Dialog keeps both: it takes every key before the host sees it.
func _handle_settings_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	var closing := key.keycode == KEY_ESCAPE and _model_is_on(PropertyKeysScript.SETTINGS_OPEN)
	if key.keycode != KEY_F10 and not closing:
		return false
	if not session_mode() in ["prologue", "gameplay"]:
		return false
	_toggle_settings_window()
	get_viewport().set_input_as_handled()
	return true


## Escape with nothing to leave opens settings (the old version's Esc), in the prologue and in the world alike.
func _open_settings_from_escape(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return false
	if _settings_history_panel != null:
		_settings_history_panel.set_settings_open(true)
	get_viewport().set_input_as_handled()
	return true


func handle_prologue_unhandled_input(event: InputEvent) -> void:
	_open_settings_from_escape(event)


## F9 in a debug build shows or hides the chapter debug panel while a run is on.
func _handle_chapter_debug_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F9:
		return false
	get_viewport().set_input_as_handled()
	if not _dialog_debug_enabled or not _session_is_in_run() or _ui_root == null:
		return true
	if _chapter_debug_panel == null or not is_instance_valid(_chapter_debug_panel) or not _ui_root.is_ancestor_of(_chapter_debug_panel):
		_chapter_debug_panel = ChapterDebugPanelScene.instantiate() as ChapterDebugPanel
		# Over everything, the picture of the elevator's security camera too.
		var over_all := CanvasLayer.new()
		over_all.layer = CHAPTER_DEBUG_LAYER
		_ui_root.add_child(over_all)
		over_all.add_child(_chapter_debug_panel)
	else:
		_chapter_debug_panel.visible = not _chapter_debug_panel.visible
	return true


func handle_gameplay_unhandled_input(event: InputEvent) -> void:
	# Open settings hold every world key and click (F, Tab, typing, a click on the CRT's glass): Escape and F10 were
	# taken before this, and without the hold Tab could capture the mouse under the settings window.
	if _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		return
	if _terminal_is_open():
		_handle_terminal_input(event)
		return
	# Round one's CRT focus cinematic takes control: no F, Tab, walking or looking; Escape still opens settings, and
	# its narrator panel takes the clicks that read on.
	if _crt_focus_playing():
		if not _open_settings_from_escape(event) and (event is InputEventKey or event is InputEventMouse or event is InputEventScreenDrag):
			get_viewport().set_input_as_handled()
		return
	if _words != null and _words.take_input(event):
		get_viewport().set_input_as_handled()
		return
	if _conversation_takes_keys(event):
		if event.pressed and _conversation_phase() == "typing" and TypingKeysScript.types_a_unit(event):
			_advance_typed_reality_character()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("reality_interact"):
			_try_reality_interaction()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("reality_phone"):
			_toggle_view_state()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE:
			# A walk into the white door's light cannot be turned back.
			if _reality_interaction_is_active() and not _reality_transition_playing():
				_exit_reality_interaction()
			else:
				# Nothing to leave: Escape opens settings (old version) instead of only releasing the mouse.
				_open_settings_from_escape(event)
			get_viewport().set_input_as_handled()
			return
	if str(_phone_shell_snapshot().get("view_state", "")) != "npc_up" or _reality_interaction_is_active():
		return
	# Open settings keep the cursor: a click beside the window must not capture the mouse under it.
	if _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_set_reality_mouse_look(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _reality_mouse_look_enabled:
		var motion := event as InputEventMouseMotion
		_apply_reality_look_delta(_words.looks(motion.relative) if _words != null else motion.relative, REALITY_MOUSE_SENSITIVITY)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _reality_mouse_look_enabled:
		var drag := event as InputEventScreenDrag
		_apply_reality_look_delta(drag.relative, REALITY_TOUCH_SENSITIVITY)
		get_viewport().set_input_as_handled()


func new_game() -> void:
	var fresh_state: MemeGameState = MemeGameStateScript.new()
	fresh_state.new_run()
	_begin_game_session(fresh_state, {})


func continue_game() -> bool:
	var payload := _load_save_payload()
	if payload.is_empty():
		return false
	var restored_state: MemeGameState = MemeGameStateScript.new()
	var saved_state: Variant = payload.get("game", {})
	if not saved_state is Dictionary or not restored_state.load_save_data(saved_state):
		return false
	_begin_game_session(restored_state, payload.get("world", {}))
	return true


## START sends continue whenever the title believes a save exists; a save that cannot be read starts a new game.
func _continue_or_new_game() -> void:
	if continue_game():
		return
	push_warning("无法读取存档，改为开新游戏：%s" % _save_path)
	new_game()


## A run still reading chapter one's opening narration (a new one, or a save made during it) opens on the
## narration; any other run goes straight to the world.
func _begin_game_session(session_state: MemeGameState, world_data: Dictionary) -> void:
	_game_started = true
	if _camera_session != null:
		_camera_session.second_layer_texture = null
	game = session_state
	game.play_levels(ChapterOneProgressScript.FULL_LEVEL_ORDER if _full_version else ChapterOneProgressScript.LEVEL_ORDER)
	_cover_watcher_sightings.configure(game)
	if _language_material != null:
		_language_material.configure(game, _locale)
	_social_feed_source().configure(game, _locale, _language_material)
	_migrate_social_author_ids()
	if _social_feed_panel != null:
		_social_feed_panel.reset_view()
	_app_windows = {}
	_app_titles = {}
	_app_bodies = {}
	if _narrative_director != null:
		_narrative_director.reset_session()
	_ensure_window_manager()
	_window_manager.clear()
	_last_responsive_layout_size = Vector2.ZERO
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.reset_session_state()
	_set_reality_mouse_look(false)
	var show_opening := _reading_opening_narration()
	if show_opening or ChapterOneProgressScript.phase_of(game.chapter_one_progress) == ChapterOneProgressScript.PHASE_FLOOR_TWO:
		# There is no phone to look down at: it has not been picked up yet, or it is left behind.
		game.set_view_state("npc_up")
	_write_feedback_text("你低头，手机边框从视野下方亮起来。" if show_opening else "你回到离开时的位置。")
	_session_world_data = world_data
	# Leave the title mounted until main-menu exit. Prologue and ending enter mount the in-run scene.
	if show_opening:
		if session_mode() == "prologue":
			# A new run started from inside the opening remounts it for the new run.
			uninstall_prologue_screen()
			install_prologue_screen()
		else:
			_request_session_mode("prologue")
	elif not _request_ending_if_unlocked():
		if session_mode() != "gameplay":
			_request_session_mode("gameplay")
		_mount_in_run_scene()
	var look_in_world := _world_hotkeys_installed and str(_phone_shell_snapshot().get("view_state", "")) == "npc_up"
	_set_reality_mouse_look(look_in_world)
	_render()
	_sync_audio_state(true)


func _mount_in_run_scene() -> void:
	_build_world(not _ending_is_unlocked())
	_restore_saved_world(_session_world_data)
	_build_ui()


func show_main_menu() -> void:
	if _game_started:
		if _reality_interaction_is_active():
			_exit_reality_interaction(false)
		_save_progress()
	_save_preferences()
	_game_started = false
	if _settings_history_panel != null and is_instance_valid(_settings_history_panel):
		_settings_history_panel.close_settings()
	if _reality_scene_adapter != null:
		_reality_scene_adapter.apply_interaction({"action": "end"})
		_reality_scene_adapter.clear_nearby_targets()
	_set_reality_mouse_look(false)
	var staying_on_title := session_mode() == "main_menu"
	_build_world()
	if staying_on_title:
		install_title_screen()
	else:
		_request_session_mode("main_menu")
	if _locale.language_selected and not _camera_session_decided:
		_build_camera_consent_overlay()
	_sync_audio_state(true)


func _save_progress() -> bool:
	if not _game_started or game == null:
		return false
	_commit_notebook_canvas_positions()
	var world_pose: Dictionary = _reality_scene_adapter.world_save_pose() if _reality_scene_adapter != null else {}
	# No pose (leaving a stage by its exit) saves none, so the next stage starts at its own beginning.
	var world_data := {} if world_pose.is_empty() else {
		"player_position": world_pose.get("player_position", Vector3.ZERO),
		"yaw": world_pose.get("yaw", 0.0),
		"pitch": world_pose.get("pitch", 0.0),
	}
	var payload := {
		"version": SAVE_FILE_VERSION,
		"game": game.to_save_data(),
		"world": world_data,
	}
	var file := FileAccess.open(_save_path, FileAccess.WRITE)
	if file == null:
		push_warning("无法写入存档：%s" % _save_path)
		return false
	file.store_var(payload)
	file.flush()
	# Close before has_save is read back from the same path.
	file.close()
	_publish_has_save()
	return true


func _load_save_payload() -> Dictionary:
	return _save_slot().load_payload()


func _has_save_progress() -> bool:
	return _save_slot().has_progress()


func _save_slot() -> SaveSlotScript:
	return SaveSlotScript.new(_save_path, SAVE_FILE_VERSION)


func _publish_has_save() -> void:
	var has_save := _value_model(PropertyKeysScript.HAS_SAVE)
	if has_save == null:
		return
	has_save.write(_has_save_progress())


func _restore_saved_world(world_data: Dictionary) -> void:
	if world_data.is_empty():
		return
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.restore_world_pose(world_data)


func _migrate_social_author_ids() -> void:
	var migrated: Array[String] = []
	for stored_author in game.get_social_followed_handles():
		var stable_id := str(stored_author)
		for post in _social_feed_source().post_cards:
			if str(post.get("handle", "")) == stable_id:
				stable_id = str(post.get("id", stable_id))
				break
		if stable_id not in migrated:
			migrated.append(stable_id)
	game.replace_social_followed_handles(migrated)


func _phone_shell_snapshot() -> Dictionary:
	if game == null:
		return {"view_state": "phone_down"}
	return game.get_phone_shell_snapshot()


func _reality_conversation_snapshot() -> Dictionary:
	if game == null:
		return {
			"phase": "idle",
			"mode": "authored",
			"actor_type": "npc",
			"actor_label": "",
			"prompt": "",
			"result_line": "",
			"choices": [],
			"can_continue": false,
			"feedback": "",
			"reveal_index": 0,
			"revealed_units": [],
		}
	return game.get_reality_conversation_snapshot()


func _reality_interaction_is_active() -> bool:
	if _reality_scene_adapter == null:
		return false
	return bool(_reality_scene_adapter.interaction_outcome().get("interaction_active", false))


func _reality_hud_snapshot() -> Dictionary:
	var nearby: Dictionary = {}
	var look_pose: Dictionary = {}
	var active_actor: Dictionary = {}
	if _reality_scene_adapter != null:
		nearby = _reality_scene_adapter.nearby_outcome()
		look_pose = _reality_scene_adapter.pose()
		active_actor = _reality_scene_adapter.active_actor_outcome()
	else:
		nearby = {"kind": "none", "action": "none"}
		look_pose = {
			"player_position": Vector3.ZERO,
			"yaw": 0.0,
			"pitch": 0.0,
			"has_player": false,
		}
		active_actor = {"kind": "none", "action": "none"}
	return {
		"nearby": nearby,
		"pose": look_pose,
		"active_actor": active_actor,
		"conversation": _reality_conversation_snapshot(),
		"interaction_active": _reality_interaction_is_active(),
		"view_state": str(_phone_shell_snapshot().get("view_state", "")),
		"day_progress": game.get_day_progress_snapshot() if game != null else {},
	}


func set_view_state(value: String) -> void:
	if value == "phone_down" and _phone_locked():
		return
	if value == "npc_up" and str(_phone_shell_snapshot().get("view_state", "")) == "phone_down":
		_capture_phone_layer_for_xray()
	if game.set_view_state(value):
		if _reality_scene_adapter != null:
			_reality_scene_adapter.apply_interaction({"action": "end"})
			_reality_scene_adapter.clear_nearby_targets()
		game.reset_typed_reality_conversation()
		if value == "npc_up":
			_set_reality_mouse_look(true)
			_write_feedback_text("你放下手机，大街重新获得纵深。")
		else:
			_set_reality_mouse_look(false)
			_write_feedback_text("你又低头看向手机。")
		_refresh_phone_shell()
		_update_world_for_phone_view()
		_sync_audio_state(false)


func _toggle_view_state() -> void:
	if str(_phone_shell_snapshot().get("view_state", "")) == "phone_down":
		set_view_state("npc_up")
	else:
		set_view_state("phone_down")


func _capture_phone_layer_for_xray() -> bool:
	# The docked phone lies over the live room: in chapter one a screenshot would only freeze the room, and the
	# basement's X-ray looks at the live world, so only the old tower keeps the phone layer (as the old version did).
	if game != null and ChapterOneProgressScript.phase_of(game.chapter_one_progress) != ChapterOneProgressScript.PHASE_TOWER:
		return false
	return _camera_session.capture_phone_layer_for_xray(_camera_session_deps()) if _camera_session != null else false


func _set_reality_mouse_look(enabled: bool) -> void:
	_reality_mouse_look_enabled = enabled
	if not enabled or str(_phone_shell_snapshot().get("view_state", "")) != "npc_up":
		_reality_touch_look_index = -1
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE)
	# The camera filter's lens bows the picture only while the pointer is captured: under a free pointer the bow would
	# show the terminal's words and the menus' buttons away from where a click lands.
	if _vhs_overlay != null:
		_vhs_overlay.set_lens_bowed(enabled)


## Every system screenshot shortcut starts with Cmd on macOS (Cmd+Shift+3/4/5) or Win on Windows (Win+Shift+S), and
## Print Screen opens Windows' snipping tool: a captured pointer would freeze the screenshot's crosshair. The modifier
## frees the pointer before the shortcut's last key lands.
func _free_pointer_for_system_shortcut(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo or not key.keycode in [KEY_META, KEY_PRINT]:
		return
	_free_captured_pointer()


## Gives a captured pointer back to the system (a screenshot, another app) without leaving the world view: the look
## stops until a click on the street takes it back, and the lens keeps its bow so a screenshot shows the picture as
## played. Nothing else is open in the world view, so no click can land away from what the bowed picture shows.
func _free_captured_pointer() -> void:
	if not _reality_mouse_look_enabled:
		return
	_reality_mouse_look_enabled = false
	_reality_touch_look_index = -1
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _ensure_reality_scene_adapter() -> void:
	if _reality_scene_adapter != null and is_instance_valid(_reality_scene_adapter):
		return
	_reality_scene_adapter = RealitySceneAdapterScript.new()
	_reality_scene_adapter.attach_to(self)
	if not _reality_scene_adapter.nearby_targets_changed.is_connected(_on_reality_nearby_targets_changed):
		_reality_scene_adapter.nearby_targets_changed.connect(_on_reality_nearby_targets_changed)
	if not _reality_scene_adapter.view_carried.is_connected(_on_reality_view_carried):
		_reality_scene_adapter.view_carried.connect(_on_reality_view_carried)
	if not _reality_scene_adapter.sight_cut.is_connected(_on_reality_sight_cut):
		_reality_scene_adapter.sight_cut.connect(_on_reality_sight_cut)
	if not _reality_scene_adapter.floor_two_reached.is_connected(_on_floor_two_reached):
		_reality_scene_adapter.floor_two_reached.connect(_on_floor_two_reached)
	if not _reality_scene_adapter.floor_two_left.is_connected(_on_floor_two_left):
		_reality_scene_adapter.floor_two_left.connect(_on_floor_two_left)


func _reality_scene_deps() -> Dictionary:
	var progress: Dictionary = game.get_day_progress_snapshot() if game != null else {}
	var tower_floor := clampi(int(progress.get("tower_floor", 1)), 1, MemeGameStateScript.MAX_TOWER_FLOOR)
	var locale_code: String = "zh"
	if _locale != null:
		locale_code = str(_locale.current_locale)
	return {
		"in_run": _game_started,
		"day_progress": progress,
		"palette": _ui_theme_helper.active_palette(),
		"load_texture": _load_runtime_texture,
		"npc_character_paths": NPC_CHARACTER_PATHS,
		"guide_doll_path": GUIDE_DOLL_CHARACTER_PATH,
		"view_state": str(_phone_shell_snapshot().get("view_state", "")) if game != null else "",
		"locale": locale_code,
		"locale_translate": func(text: String) -> String: return _locale.translate(text),
		"cover_watcher_seen": game.has_seen_cover_watcher(tower_floor) if game != null else false,
		"collected_world_item_ids": game.collected_world_item_ids.duplicate() if game != null else [],
		"revealed_prerequisite_item_ids": game.revealed_prerequisite_item_ids.duplicate() if game != null else [],
		"collected_prerequisite_item_ids": game.collected_prerequisite_item_ids.duplicate() if game != null else [],
		"claimed_doll_ids": game.claimed_doll_ids.duplicate() if game != null else [],
		"floor3_task_complete": game.floor3_task_complete if game != null else false,
		"floor4_task_complete": game.floor4_task_complete if game != null else false,
		"chapter_one_progress": game.chapter_one_progress if game != null else ChapterOneProgressScript.tower(),
		# The full version has no phone and no terminal on floor one: its words come from what stands there.
		"phone_owned": _full_version or (game.phone_owned if game != null else true),
		"words_rule": _full_version,
		"hands_busy": _words != null and _words.holds_player(),
		"walks_at": _words.walks_at() if _words != null else 1.0,
		"basement_npc_stands": game.basement_npc_stands() if game != null else true,
		"room_state": game.room_world_state() if game != null else {},
		"room_events": _room_events(),
		"run_seed": game.run_seed if game != null else 0,
		"lens_bow": _vhs_overlay.lens_bow() if _vhs_overlay != null and _vhs_enabled else 0.0,
	}


## The elevator took the player on to the next level's floor: the camera, which trails their eyes, goes with them.
func _on_reality_view_carried(by: Transform3D) -> void:
	if _camera != null:
		_camera.transform = by * _camera.transform
	_view_goes_on = _in_dream()


## The elevator's security camera has taken the player's sight over, or given it back: then the view stands in their eyes at
## once, and does not turn there first.
func _on_reality_sight_cut() -> void:
	if not _on_security_camera():
		_stand_view()
		MotionBlurScript.cuts += 1
	_sync_own_picture()


## From here on the run comes back to floor two without the whole ride.
func _on_floor_two_reached() -> void:
	if game != null:
		game.arrive_on_floor_two()


## The exit of floor two has taken the player away. The floor it brings them to is not made yet: the game goes back to its menu.
func _on_floor_two_left() -> void:
	GameEventBus.raise(UiIntentsScript.RETURN_MAIN_MENU_PRESSED)


func _on_security_camera() -> bool:
	return _reality_scene_adapter != null and _reality_scene_adapter.on_security_camera()


func _sight_is_filmed() -> bool:
	return _reality_scene_adapter != null and _reality_scene_adapter.sight_is_filmed()


## The game's own filter and its dark corners lie over what the player sees for themselves. The elevator's security camera
## has a picture of its own, and so has the camera that films floor two: nothing is laid over those, not even while settings
## hold them under themselves.
func _sync_own_picture() -> void:
	var own := not _on_security_camera() and not _sight_is_filmed()
	if _vhs_overlay != null:
		_vhs_overlay.visible = _vhs_enabled and _session_shows_play_chrome() and own
	if _vignette != null:
		_vignette.visible = own


func _on_reality_nearby_targets_changed() -> void:
	_refresh_reality_hud()


func _apply_reality_look_delta(relative_motion: Vector2, sensitivity: float) -> void:
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.apply_look_delta(relative_motion, sensitivity)


func _build_world(build_playable_floor: bool = true) -> void:
	if _audio_controller != null:
		_audio_controller.reset_session()
	if _camera_session != null:
		_camera_session.reset_session()
	_camera_consent_overlay = null
	_camera_access_toggle = null
	_camera_consent_source_option = null
	_camera_computer_button = null
	_camera_phone_button = null
	_camera_source_button_group = null
	_camera_status_label = null
	_phone_camera_connection_overlay = null
	if _phone_camera_connection_panel != null:
		_phone_camera_connection_panel.close()
	_phone_camera_connection_panel = null
	if _screen_manager != null and is_instance_valid(_screen_manager):
		_screen_manager.retain()
	# A dialog never outlives the world it was opened over; it closes without running a callback.
	if _dialog_manager != null and is_instance_valid(_dialog_manager):
		_dialog_manager.close()
	# The window manager is freed with the other children; the next one binds itself.
	ServiceRegistryScript.unbind(ServiceKeysScript.WINDOW_MANAGER, _window_manager)
	_window_manager = null
	for child in get_children():
		if child == _reality_scene_adapter or child == _narrative_director or child == _screen_manager or child == _dialog_manager:
			continue
		remove_child(child)
		child.free()

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	add_child(_camera)
	_camera.current = true
	_camera.fov = 58.0
	if not get_viewport().size_changed.is_connected(_fit_world_lines):
		get_viewport().size_changed.connect(_fit_world_lines)
	_dream_view = false
	_dress_view()

	_ensure_reality_scene_adapter()
	_reality_scene_adapter.build_world_nodes()
	if build_playable_floor:
		_reality_scene_adapter.rebuild_floor(_reality_scene_deps())

	_canvas = CanvasLayer.new()
	_canvas.name = "CanvasLayer"
	add_child(_canvas)
	_ui_root = null
	_ensure_audio_controller()
	_audio_controller.build_players(_audio_controller_deps())


## Whether the player walks the dream after the last round.
func _in_dream() -> bool:
	return _reality_scene_adapter != null and _reality_scene_adapter.in_dream()


## Whether the player has the dream behind them: on the ride to floor two, or on it.
func _past_dream() -> bool:
	return _reality_scene_adapter != null and _reality_scene_adapter.past_dream()


## The dream brings its own picture: what the player walked into it with is put away, and comes back when they leave it.
func _sync_dream_view() -> void:
	var filmed := _sight_is_filmed()
	if filmed != _filmed_view:
		_filmed_view = filmed
		if not filmed:
			# Floor two lets go of the camera: it is the game's again, wherever the player is now.
			_dress_view()
	var dreaming := _in_dream()
	if dreaming == _dream_view:
		return
	_dream_view = dreaming
	_dress_view()
	if dreaming:
		if _phone_view_is_down():
			set_view_state("npc_up")
		# Out of the dark the view stands where the player does.
		if not _view_goes_on:
			_stand_view()
	_view_goes_on = false
	_refresh_play_surfaces()
	_sync_audio_state(false)


## The view stands in the player's eyes at once, without trailing after them.
func _stand_view() -> void:
	var look_pose: Dictionary = _reality_scene_adapter.pose()
	_camera.position = (look_pose["player_position"] as Vector3) + Vector3(0.0, RealitySceneAdapter.EYE_HEIGHT, 0.0)
	_camera.rotation_degrees = Vector3(float(look_pose["pitch"]), float(look_pose["yaw"]), 0.0)
	_walk_turn = Vector2.ZERO
	_walk_swing = 0.0
	_walk_offset = Vector2.ZERO
	_shake_turn = Vector3.ZERO


## The camera and the drawing for where the player is. In the dream smoothing the finished picture costs a tenth of what
## multisampling all its needles does, its fog keeps the distance soft, and its shows move the view without blur.
func _dress_view() -> void:
	if _sight_is_filmed():
		return
	var viewport := get_viewport()
	viewport.msaa_3d = Viewport.MSAA_DISABLED if _dream_view else ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if _dream_view else ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa", 0)
	_fit_world_lines()
	_camera.compositor = null if _dream_view else MotionBlurScript.compositor()
	_camera.near = DREAM_SIGHT.x if _dream_view else WORLD_SIGHT.x
	_camera.far = DREAM_SIGHT.y if _dream_view else WORLD_SIGHT.y
	if _dream_view:
		_camera.attributes = null
	else:
		_configure_reality_depth_of_field()


func _fit_world_lines() -> void:
	var viewport := get_viewport()
	var size := Vector2i(WORLD_LINES, WORLD_LINES)
	if viewport is Window:
		size = (viewport as Window).size
	elif viewport is SubViewport:
		size = (viewport as SubViewport).size
	viewport.scaling_3d_scale = world_scale(size.y, DREAM_LINES if _dream_view else WORLD_LINES)


static func world_scale(window_lines: int, world_lines: int = WORLD_LINES) -> float:
	return minf(1.0, float(world_lines) / maxf(float(window_lines), 1.0))


func _configure_reality_depth_of_field() -> void:
	if _camera == null:
		return
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_far_distance = 18.0
	attributes.dof_blur_far_transition = 12.0
	attributes.dof_blur_amount = 0.08
	attributes.dof_blur_near_enabled = false
	_camera.attributes = attributes
	_camera.set_meta("fixed_focus_profile", "near_clear_far_soft")
	_camera.set_meta("focus_distance_m", 18.0)
	_camera.set_meta("far_transition_m", 12.0)


func _ensure_reality_input_map() -> void:
	_set_key_action("reality_forward", [KEY_W, KEY_UP])
	_set_key_action("reality_back", [KEY_S, KEY_DOWN])
	_set_key_action("reality_left", [KEY_A, KEY_LEFT])
	_set_key_action("reality_right", [KEY_D, KEY_RIGHT])
	_set_key_action("reality_sprint", [KEY_SHIFT])
	_set_key_action("reality_interact", [KEY_F])
	_set_key_action("reality_phone", [KEY_TAB])
	# Held, it looks through the X-ray without a camera (#119 Q9).
	_set_key_action("reality_xray", [KEY_X])


func _clear_reality_input_map() -> void:
	for action_name in WORLD_HOTKEY_ACTIONS:
		if InputMap.has_action(action_name):
			InputMap.action_erase_events(action_name)
			InputMap.erase_action(action_name)


func install_world_hotkeys() -> void:
	_world_hotkeys_installed = true
	_ensure_reality_input_map()
	_sync_window_manager_enabled()


func uninstall_world_hotkeys() -> void:
	_world_hotkeys_installed = false
	_clear_reality_input_map()
	_sync_window_manager_enabled()


func install_play_screen() -> void:
	_play_screen_installed = true
	if _play_chrome_is_live():
		_update_visibility()


func uninstall_play_screen() -> void:
	_play_screen_installed = false
	if _play_chrome_is_live():
		_update_visibility()


func _play_chrome_is_live() -> bool:
	return _view_toggle_button != null and is_instance_valid(_view_toggle_button)


func install_narrative_screen() -> void:
	_bind_narrative_director()
	_narrative_director.present_installed_screen()


func uninstall_narrative_screen() -> void:
	if _narrative_director != null:
		_narrative_director.dismiss_installed_screen()


func install_title_screen() -> void:
	if _canvas == null:
		return
	# Play windows lived on the previous canvas. Drop the refs before the next visibility pass.
	_app_windows.clear()
	_app_titles.clear()
	_app_bodies.clear()
	_ensure_title_ui_root()
	_ensure_screen_manager()
	_publish_has_save()
	_screen_manager.open({})
	_mount_dialog_debug_panel()
	_apply_ui_theme()
	_ui_theme_helper.refresh_localized_ui(_ui_root)
	_ensure_settings_history_panel()
	_update_visibility()


func uninstall_title_screen() -> void:
	if _screen_manager != null and is_instance_valid(_screen_manager):
		_screen_manager.close()
	_unmount_dialog_debug_panel()


## Debug builds run with `--dev-title` only: a title-corner panel that opens sample dialogs and simulates the save.
func _mount_dialog_debug_panel() -> void:
	_unmount_dialog_debug_panel()
	if not _title_debug_enabled or _ui_root == null:
		return
	var panel := DialogDebugPanelScene.instantiate() as DialogDebugPanel
	panel.configure(_save_slot())
	_dialog_debug_panel = panel
	_ui_root.add_child(panel)


func _unmount_dialog_debug_panel() -> void:
	if _dialog_debug_panel != null and is_instance_valid(_dialog_debug_panel):
		# Leave the tree now, so the next mount keeps the panel's name.
		if _dialog_debug_panel.get_parent() != null:
			_dialog_debug_panel.get_parent().remove_child(_dialog_debug_panel)
		_dialog_debug_panel.queue_free()
	_dialog_debug_panel = null


## The opening narration sits under the rest of the in-run UI, so the HUD and settings stay clickable above it.
func install_prologue_screen() -> void:
	_mount_in_run_scene()
	_unmount_opening_narration()
	_opening_narration_panel = OpeningNarrationScene.instantiate() as OpeningNarrationPanel
	_ui_root.add_child(_opening_narration_panel)
	_ui_root.move_child(_opening_narration_panel, 0)
	install_play_screen()


func uninstall_prologue_screen() -> void:
	_unmount_opening_narration()
	uninstall_play_screen()


func _unmount_opening_narration() -> void:
	if _opening_narration_panel != null and is_instance_valid(_opening_narration_panel):
		_opening_narration_panel.get_parent().remove_child(_opening_narration_panel)
		_opening_narration_panel.queue_free()
	_opening_narration_panel = null


func install_ending_screen() -> void:
	_ending_screen_installed = true
	# Continue from the title has no play chrome yet. An in-run unlock must not rebuild it.
	if _view_toggle_button == null or not is_instance_valid(_view_toggle_button):
		_mount_in_run_scene()
	_render_ending()
	_update_visibility()


func uninstall_ending_screen() -> void:
	_ending_screen_installed = false
	if _ending_screen_panel != null and is_instance_valid(_ending_screen_panel):
		_ending_screen_panel.unmount()
	_unmount_demo_end()


func _set_key_action(action_name: StringName, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	InputMap.action_erase_events(action_name)
	for keycode in keycodes:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = int(keycode)
		InputMap.action_add_event(action_name, key_event)


func _rebuild_reality_floor() -> void:
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.rebuild_floor(_reality_scene_deps())


func _ensure_reality_floor_current() -> void:
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.ensure_floor_current(_reality_scene_deps())


## The words of the full version (`words_in_game.gd`): they go with the player from level to level, and what they make true
## goes into the run.
func _advance_words(delta: float) -> void:
	if not _full_version or game == null:
		return
	if _words == null:
		_words = WordsInGameScript.new()
		_words.busy = _words_have_to_wait
		_words.left_by.connect(func(object_name: String) -> void: _leave_by_exit(object_name))
		_words.exits_changed.connect(func(now: Array, before: Array) -> void: game.set_word_exits(now, before))
		_words.switch_pressed.connect(func() -> void: _press_switch())
		_words.kept.connect(func(words: Dictionary) -> void: game.words = words)
		add_child(_words)
	_words.follow(_reality_scene_adapter.basement_stage(), _reality_scene_adapter.floor_two_words(), ChapterOneProgressScript.round_of(game.chapter_one_progress), _camera, game.words, str(_locale.current_locale))
	_words.grant(game.basement_exits())
	if _reality_scene_adapter.player != null:
		_words.stands_at(_reality_scene_adapter.player.global_position)
	_words.advance(delta)
	_apply_reality_look_delta(_words.turns(delta, _reality_scene_adapter.yaw, _reality_scene_adapter.pitch), 1.0)


func _words_have_to_wait() -> bool:
	return not _in_world_view() or _xray_key_held()


## Round one's CRT focus cinematic teaches the terminal, which the full version does not have.
func _room_events() -> Array:
	var events: Array = game.basement_room_events() if game != null else []
	return events.filter(func(event: Dictionary) -> bool: return event.get("id") != "crt_focus") if _full_version else events


## Where the player's eyes are over their feet: words can make them small, and whoever wants a word bends towards it.
func _eye_place(feet: Vector3) -> Vector3:
	if _words == null or _reality_scene_adapter.player == null:
		return feet + Vector3.UP * RealitySceneAdapter.EYE_HEIGHT
	return _words.eye_place(RealitySceneAdapter.EYE_HEIGHT, feet, get_world_3d().direct_space_state, _reality_scene_adapter.player.get_rid())


func _update_reality_player(delta: float) -> void:
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.update_player(delta, _reality_scene_deps())


func _refresh_nearby_reality_actor() -> void:
	_ensure_reality_scene_adapter()
	_look_through_xray()
	_reality_scene_adapter.refresh_nearby_actor(_reality_scene_deps())


## #127 / #142 Q1: holding X, or the camera's hand frame, looks through the X-ray unannounced, in a basement round only
## where its room lets it (round two, planner 2026-12-17). Holding X tints the view; an object the basement round hides a way out at, in reach while the X-ray looks, becomes its exit.
func _look_through_xray() -> void:
	if _reality_scene_adapter != null and _reality_scene_adapter.floor_two_leads():
		_look_through_floor_two_xray()
		return
	var held := _xray_key_held()
	if _xray_tint != null:
		_xray_tint.visible = held
	# The CRT focus cinematic shows nothing but the CRT, so the X-ray (the hands' frame too) does not look meanwhile.
	var looking := (held or _hand_frame_looking()) and not _crt_focus_playing()
	if _reality_scene_adapter != null:
		_reality_scene_adapter.set_xray_looking(looking)
	_update_portal(held, looking)
	if game == null or not looking:
		return
	var hidden := game.basement_xray_objects()
	if not hidden.is_empty():
		game.see_through_xray(_reality_scene_adapter.exit_objects_in_reach(hidden))


## Floor two has an X-ray of its own (`FloorTwoRules`): the key holds its frame up in the middle of the screen, the hands
## where they are.
func _look_through_floor_two_xray() -> void:
	var by_key := _world_hotkeys_installed and Input.is_action_pressed("reality_xray")
	var in_hands: bool = _camera_session != null and _camera_session.hand_frame_tracked()
	var free := str(_phone_shell_snapshot().get("view_state", "")) == "npc_up"
	_reality_scene_adapter.hold_floor_two_xray((by_key or in_hands) and free, Rect2() if by_key or not in_hands else _camera_session.hand_frame_rect())


## X is held in the world: the phone is up out of the way and nothing else has the keys. Past the dream the key is kept
## for floor two (`_look_through_floor_two_xray`).
func _xray_key_held() -> bool:
	if not _world_hotkeys_installed or not InputMap.has_action("reality_xray") or not Input.is_action_pressed("reality_xray"):
		return false
	if game == null or not game.basement_xray_works():
		return false
	return str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and not _reality_interaction_is_active() and not _in_dream() and not _past_dream()


func _hand_frame_looking() -> bool:
	if _camera_session == null or game == null or not game.basement_xray_works():
		return false
	if _camera_session.hand_frame_active():
		return true
	# In a basement round the frame needs no second layer: the portal looks through it. It looks where the X key
	# would: with the phone up out of the way and nothing else holding the view.
	return (
		_in_basement_round() and _camera_session.hand_frame_tracked()
		and str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and not _reality_interaction_is_active()
	)


func _in_basement_round() -> bool:
	return game != null and ChapterOneProgressScript.phase_of(game.chapter_one_progress) == ChapterOneProgressScript.PHASE_BASEMENT


## The portal (planner's design, 2026-10-31, after Viewfinder; "hold X for three seconds", 2026-11-20). In a basement
## round the X-ray's frame looks into the white door's passage: the hands' frame, or for the X key a frame in the middle
## of the screen. Held for `PORTAL_HOLD_SECONDS` (the hands' frame: held still) it stays in the room, and a player who
## walks into it has left the round for the passage. It works in every round the X-ray works in. The look that fixed a portal must be let go before another can begin.
func _update_portal(key_held: bool, looking: bool) -> void:
	if _reality_scene_adapter == null or game == null or _camera == null:
		return
	var in_basement := _in_basement_round()
	if in_basement and not _reality_interaction_is_active() and _reality_scene_adapter.portal_holds_player():
		_enter_portal()
		return
	# Open settings, a lost focus and a door or exit that plays hold the world: no frame is counted or fixed meanwhile.
	if _model_is_on(PropertyKeysScript.SETTINGS_OPEN) or _focus_lost or _reality_transition_playing():
		looking = false
	if not looking or not in_basement:
		# A look lost for a moment (a camera packet without the hands) goes on where it was, and does not let a new one
		# begin over a portal just fixed.
		_portal_lost += get_process_delta_time()
		if in_basement and _portal_lost < PORTAL_LOOK_GRACE:
			return
		_portal_held = 0.0
		_portal_armed = true
		_reality_scene_adapter.portal_look_away()
		return
	_portal_lost = 0.0
	if not _portal_armed:
		return
	var frame := PORTAL_KEY_FRAME
	if not key_held and _camera_session != null:
		frame = _camera_session.hand_frame_rect()
	if frame.size.x <= 0.0 or frame.size.y <= 0.0:
		return
	# The hands' frame has to stay where it is; the key's frame is the same part of the screen all along.
	var drift := maxf(frame.get_center().distance_to(_portal_frame.get_center()), (frame.size - _portal_frame.size).length())
	if _portal_held <= 0.0 or drift > PORTAL_STEADY_DRIFT:
		_portal_held = 0.0
		_portal_frame = frame
	_portal_held += get_process_delta_time()
	var screen := get_viewport().get_visible_rect().size
	var aspect := screen.x / maxf(screen.y, 1.0)
	if _portal_held >= PORTAL_HOLD_SECONDS:
		_reality_scene_adapter.portal_fix(_camera.global_transform, frame, _camera.fov, aspect, game.portal_used)
		_portal_held = 0.0
		_portal_armed = false
	else:
		_reality_scene_adapter.portal_look_through(_camera.global_transform, frame, _camera.fov, aspect, _portal_held / PORTAL_HOLD_SECONDS)


## The player walked into the fixed portal: the round is left for the white door's passage, and the view goes on from
## where it was, carried into the passage's space, so stepping through shows no cut but the room dropping away.
func _enter_portal() -> void:
	var crossing: Dictionary = _reality_scene_adapter.portal_crossing()
	if crossing.is_empty() or not game.leave_basement_round_by_portal():
		return
	_rebuild_reality_floor()
	_reality_scene_adapter.restore_world_pose(crossing)
	_camera.global_transform = (crossing["to_passage"] as Transform3D) * _camera.global_transform
	_portal_held = 0.0
	_portal_armed = false
	_view_goes_on = true
	_refresh_play_surfaces()
	_sync_audio_state(false)


## The look of the X-ray held on the keyboard: the X-ray's green over the whole view. What it shows in the room (round
## five's missing numbers) the stage shows while it looks.
func _build_xray_tint() -> void:
	_xray_tint = ColorRect.new()
	_xray_tint.name = "XRayTint"
	_xray_tint.color = XRAY_TINT_COLOR
	_xray_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xray_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xray_tint.z_index = 9
	_xray_tint.visible = false
	_ui_root.add_child(_xray_tint)


## Inside the CRT's screen the mouse and a trackpad's two-finger scroll (a pan on macOS) reach the terminal through its
## glass; F, Tab and Escape leave it.
func _handle_terminal_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("reality_phone") or event.is_action_pressed("reality_interact") or event.keycode == KEY_ESCAPE:
			_exit_terminal()
			get_viewport().set_input_as_handled()
		return
	var mouse := event as InputEventMouse
	var pan := event as InputEventPanGesture
	if (mouse == null and pan == null) or _camera == null or _crt_terminal_panel == null:
		return
	var at: Vector2 = mouse.position if mouse != null else pan.position
	var uv: Vector2 = _reality_scene_adapter.terminal_screen_uv(_camera.project_ray_origin(at), _camera.project_ray_normal(at))
	if mouse != null:
		_crt_terminal_panel.push_pointer(mouse, uv)
	else:
		_crt_terminal_panel.push_pan(pan, uv)
	get_viewport().set_input_as_handled()


func _terminal_is_open() -> bool:
	if _reality_scene_adapter == null:
		return false
	return str(_reality_scene_adapter.interaction_outcome().get("kind", "none")) == "terminal"


func _enter_terminal() -> bool:
	var entered: Dictionary = _reality_scene_adapter.apply_interaction({"action": "enter_terminal"})
	if str(entered.get("kind", "none")) != "terminal":
		return false
	_set_reality_mouse_look(false)
	# A portal fixed at the CRT covers its glass: the terminal takes it away.
	_reality_scene_adapter.portal_clear()
	_show_terminal_display()
	_update_world_for_phone_view()
	_refresh_reality_hud()
	return true


## Leaving the screen gives the look from before back; nothing about the run changes.
func _exit_terminal() -> void:
	if not _terminal_is_open():
		return
	_reality_scene_adapter.apply_interaction({"action": "end"})
	# Open settings keep the cursor (a language change in settings leaves the terminal); closing them captures it.
	if str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and not _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		_set_reality_mouse_look(true)
	_update_world_for_phone_view()
	_refresh_reality_hud()


func _show_terminal_display() -> void:
	if _crt_terminal_panel == null or _reality_scene_adapter == null:
		return
	_reality_scene_adapter.show_terminal_display(_crt_terminal_panel.display_texture(), _model_is_on(PropertyKeysScript.TERMINAL_VHS_ENABLED))


func _on_terminal_vhs_changed(_value: Variant) -> void:
	# Registering in _enter_tree delivers the current value before the world exists.
	if is_node_ready() and _terminal_is_open():
		_show_terminal_display()


func _try_reality_interaction() -> bool:
	if str(_phone_shell_snapshot().get("view_state", "")) != "npc_up":
		return false
	# Nothing is picked up, opened or left while a transition plays.
	if _reality_transition_playing():
		return true
	if _reality_interaction_is_active():
		_exit_reality_interaction()
		return true
	_ensure_reality_scene_adapter()
	if _reality_scene_adapter.floor_two_leads():
		return _reality_scene_adapter.use_on_floor_two()
	var outcome: Dictionary = _reality_scene_adapter.probe_interaction(_reality_scene_deps())
	match str(outcome.get("action", "none")):
		"collect":
			return _collect_nearby_reality_item(outcome.get("item_data", {}) as Dictionary)
		"converse":
			return _begin_reality_actor_interaction(outcome)
		"enter_terminal":
			return _enter_terminal()
		"pick_up_phone":
			return _pick_up_phone()
		"leave_by_exit":
			return _leave_by_exit(str(outcome.get("object", "")))
		"press_switch":
			return _press_switch()
	return false


## Pressing the basement's wall switch (#114): the stage ends the events it can end there, and the state records them,
## so the room's light comes back from the data.
func _press_switch() -> bool:
	var pressed: Dictionary = _reality_scene_adapter.apply_interaction({"action": "press_switch"})
	var ended: Array = pressed.get("events", [])
	if ended.is_empty():
		return false
	game.end_room_events(ended)
	_refresh_play_surfaces()
	return true


## The stage started one of the room's one-shot events: it is saved at once, so neither a save nor walking back replays it.
func _on_room_event_started(payload: Dictionary) -> void:
	if game != null:
		game.start_room_event(str(payload.get(GameEventsScript.KEY_EVENT, "")))


## Picking up the phone from the basement's table: the state owns it, the adapter takes it off the table, and the
## edge tab and Tab can raise it from now on.
func _pick_up_phone() -> bool:
	if not game.pick_up_phone():
		return false
	_reality_scene_adapter.apply_interaction({"action": "pick_up_phone"})
	_write_feedback_text("你拿起桌上的手机。屏幕右侧留着一道可以拉开的边。")
	_refresh_play_surfaces()
	return true


func _begin_reality_actor_interaction(outcome: Dictionary) -> bool:
	var actor_id := str(outcome.get("actor_id", "")).strip_edges()
	if actor_id.is_empty():
		return false
	var actor_type := str(outcome.get("actor_type", "npc"))
	var actor_label := str(outcome.get("actor_label", "对方"))
	var started := game.start_typed_reality_conversation(actor_id, actor_type, actor_label)
	_ensure_reality_scene_adapter()
	var applied: Dictionary = _reality_scene_adapter.apply_interaction({
		"action": "converse",
		"actor_id": actor_id,
		"accepted": started,
	})
	if not bool(applied.get("interaction_active", false)):
		if started:
			game.reset_typed_reality_conversation()
		return false
	_localize_active_conversation()
	_set_reality_mouse_look(false)
	_write_feedback_text("你停在%s面前。" % _active_actor_display_name())
	_update_world_for_phone_view()
	_refresh_reality_hud()
	_sync_audio_state(false)
	return true


func _localize_active_conversation() -> void:
	game.configure_conversation_locale(_locale.current_locale)


func _collect_nearby_reality_item(item_data: Dictionary = {}) -> bool:
	if item_data.is_empty() and _reality_scene_adapter != null:
		item_data = _reality_scene_adapter.nearby_outcome().get("item_data", {}) as Dictionary
	if item_data.is_empty():
		return false
	if not game.collect_world_item(item_data):
		return false
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.apply_interaction({
		"action": "collect",
		"item_id": str(item_data.get("id", "")),
	})
	if not game.event_log.is_empty():
		_write_feedback_text(game.event_log[0])
	_present_progress()
	return true


## Leaving a conversation the player spoke in completes an interaction; the state checks progress and the host
## presents a new floor or the ending.
func _exit_reality_interaction(should_render: bool = true) -> void:
	if _terminal_is_open():
		_exit_terminal()
		return
	_reply_clock.cancel()
	if _reality_scene_adapter != null:
		_reality_scene_adapter.apply_interaction({"action": "end"})
	var outcome: ActionOutcomeScript = game.end_typed_reality_conversation()
	# Open settings keep the cursor; closing them captures it again in the world view.
	if str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and not _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		_set_reality_mouse_look(true)
	if not should_render:
		return
	_update_world_for_phone_view()
	_present_conversation_outcome(outcome)


## A conversation already shows through the models; the host presents it only when it changed more than the street.
func _present_conversation_outcome(outcome: ActionOutcomeScript) -> void:
	if _interaction_changed_the_run(outcome):
		_present_interaction_outcome(outcome)
		return
	_refresh_reality_hud()
	_sync_audio_state(false)


func _active_actor_display_name() -> String:
	return _reality_hud_actor_label(_reality_hud_snapshot())


func _reality_hud_actor_label(hud: Dictionary) -> String:
	var conversation: Dictionary = hud.get("conversation", {})
	var label := str(conversation.get("actor_label", "")).strip_edges()
	if label.is_empty():
		label = str((hud.get("active_actor", {}) as Dictionary).get("actor_label", "")).strip_edges()
	if label.is_empty():
		return _locale.translate("对方")
	return _locale.translate(label)


func _sync_audio_state(immediate: bool = false) -> void:
	if _audio_controller != null:
		_audio_controller.sync_state(_audio_controller_deps(), immediate)


func _pollution_stage_snapshot() -> Dictionary:
	if game == null:
		return PollutionStageScript.stage(0, 1)
	return PollutionStageScript.stage(game.pollution, game.day)


func _ensure_title_ui_root() -> void:
	if _canvas == null:
		return
	if _ui_root != null and is_instance_valid(_ui_root):
		return
	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_theme_helper.apply_ui_font_theme(_ui_root)
	_canvas.add_child(_ui_root)


func _build_language_selection_overlay(first_run: bool = false) -> void:
	if _ui_root == null:
		return
	_ensure_language_selection_panel()
	_language_selection_panel.build(_ui_root, first_run, _language_selection_mount_deps())
	_language_overlay = _language_selection_panel.get_overlay()


func _on_language_selected(locale_code: String) -> void:
	if not _locale.select_language(locale_code):
		return
	# 首次启动尚未选语言,show_main_menu() 不会建 consent overlay,
	# 于是 _build_world() 释放的 session 无人重建。
	_ensure_camera_session()
	_save_preferences()
	_close_language_selection_overlay()
	# 换语言即换字池:清空造句台,避免旧语言的字混进新语言的句子。
	if game != null:
		game.free_sentence_clear()
	if _session_is_in_run():
		_render()
	else:
		install_title_screen()
		if not _camera_session_decided:
			_build_camera_consent_overlay()
	_ui_theme_helper.refresh_localized_ui(_ui_root)


func _close_language_selection_overlay() -> void:
	if _language_selection_panel == null:
		return
	if not _language_selection_panel.close():
		return
	_language_overlay = null


func _build_camera_consent_overlay() -> void:
	if _ui_root == null or _camera_session_decided:
		return
	_ensure_camera_consent_panel()
	_camera_consent_panel.build(_ui_root, _camera_consent_mount_deps())
	_camera_consent_overlay = _camera_consent_panel.get_overlay()
	_camera_consent_source_option = _camera_consent_panel.get_source_option()
	if _camera_session != null:
		_camera_session.consent_source_option = _camera_consent_source_option


func _resolve_camera_consent(allowed: bool) -> void:
	_camera_session_decided = true
	_set_camera_enabled(allowed, true)
	if _camera_consent_panel != null:
		_camera_consent_panel.close()
	_camera_consent_overlay = null
	_camera_consent_source_option = null


func _set_camera_enabled(value: bool, persist: bool = true) -> void:
	_ensure_camera_session()
	_camera_session.access_toggle = _camera_access_toggle
	_camera_session.set_enabled(value, _camera_session_deps(), persist)


func _set_camera_source(value: String, persist: bool = true) -> void:
	_ensure_camera_session()
	_camera_session.consent_source_option = _camera_consent_source_option
	_camera_session.set_source(value, _camera_session_deps(), persist)


func _populate_camera_source_option(option: OptionButton) -> void:
	_ensure_camera_session()
	_camera_session.populate_source_option(option, _camera_session_deps())


func _refresh_camera_source_option_labels() -> void:
	if _camera_session != null:
		_camera_session.consent_source_option = _camera_consent_source_option
		_camera_session.refresh_source_option_labels(_camera_session_deps())


func _on_camera_source_selected(index: int, option: OptionButton) -> void:
	if option == null or index < 0 or index >= option.item_count:
		return
	_set_camera_source(str(option.get_item_metadata(index)), true)


func _activate_camera_source(source: String) -> void:
	_camera_session_decided = true
	if _camera_session != null:
		_camera_session.computer_button = _camera_computer_button
		_camera_session.phone_button = _camera_phone_button
		_camera_session.activate_source(source, _camera_session_deps())


func _refresh_camera_source_buttons() -> void:
	if _camera_session != null:
		_camera_session.computer_button = _camera_computer_button
		_camera_session.phone_button = _camera_phone_button
		_camera_session.refresh_source_buttons()


func _refresh_camera_status_ui() -> void:
	if _camera_session != null:
		_camera_session.status_label = _camera_status_label
		_camera_session.refresh_status_ui()


func _build_hand_xray_overlay() -> void:
	_ensure_camera_session()
	_camera_session.build_hand_xray_overlay(_camera_session_deps())


func _build_ui() -> void:
	if _canvas == null:
		return
	for child in _canvas.get_children():
		child.queue_free()

	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Full-screen layers must let mouse events through, or street look and click-to-capture never reach _unhandled_input.
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_theme_helper.apply_ui_font_theme(_ui_root)
	_canvas.add_child(_ui_root)

	_vignette = ColorRect.new()
	_vignette.color = _ui_theme_helper.theme_color("ink").darkened(0.15)
	_vignette.modulate.a = 0.16
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.z_index = 2
	_ui_root.add_child(_vignette)

	_build_vhs_overlay()

	# No street-and-hand picture behind the phone any more: the phone is docked over the live world (old version).
	_build_hand_xray_overlay()
	_build_xray_tint()
	_build_cinematic_bars()

	_build_apple_hud()

	_world_prompt = _ui_theme_helper.label("", 18, _ui_theme_helper.theme_color("surface"))
	_world_prompt.name = "WorldPrompt"
	_world_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_world_prompt.offset_left = 520
	_world_prompt.offset_top = -162
	_world_prompt.offset_right = -520
	_world_prompt.offset_bottom = -108
	_world_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_world_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_prompt.set_meta("on_dark", true)
	_world_prompt.add_theme_color_override("font_outline_color", UiPalette.OUTLINE)
	_world_prompt.add_theme_constant_override("outline_size", 6)
	_world_prompt.z_index = 10
	_ui_root.add_child(_world_prompt)
	# It watches the chapter itself and shows only in the opening, to a player who stands still.
	_ui_root.add_child(MovementHintScene.instantiate())

	# One phone at the right edge; its apps open inside its screen, one at a time, as in the old version.
	_ensure_phone_dock()
	_phone_dock.mount(_ui_root)
	_ensure_social_feed_panel()
	# Inside the phone the feed is a page: not dragged, but its close still goes back to the home.
	_social_feed_panel.mount(_phone_dock.get_screen(), false, true)
	_phone_dock.add_page("social", _social_feed_panel.get_app_window())
	_phone_dock.add_overlay(_social_feed_panel.get_detail_window())
	_app_windows["social"] = _social_feed_panel.get_app_window()
	_app_titles["social"] = _social_feed_panel.get_app_title() as Label
	_app_bodies["social"] = _social_feed_panel.get_app_body() as VBoxContainer
	_app_windows["notebook"] = _phone_dock.get_app_window("notebook")
	_app_titles["notebook"] = _phone_dock.get_app_title("notebook")
	_app_bodies["notebook"] = _phone_dock.get_app_body("notebook")
	_ensure_notebook_app_panel()
	_ensure_crt_terminal_panel()

	# The tab sticking out of the right edge once the phone is owned is the phone's own; it raises its intent.
	_view_toggle_button = _phone_dock.get_tab()

	_ensure_reality_conversation_panel()
	_reality_conversation_panel.mount(_ui_root, _reality_conversation_mount_deps())

	_desk_log = DeskLogLabelScript.new()
	_desk_log.add_theme_font_size_override("font_size", _ui_theme_helper.ui_font_size(16))
	_desk_log.add_theme_color_override("font_color", _ui_theme_helper.theme_color("accent"))
	_desk_log.name = "DeskLog"
	_desk_log.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_desk_log.offset_left = 282
	_desk_log.offset_top = -146
	_desk_log.offset_right = 820
	_desk_log.offset_bottom = -112
	_desk_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ui_root.add_child(_desk_log)

	_bind_narrative_director()
	_build_settings_window()
	_build_phone_camera_connection_overlay()
	_build_history_window()
	_build_pickup_flight_layer()
	_narrative_director.build_flashback_overlay()
	_apply_responsive_layouts_if_needed(true)


func _reading_opening_narration() -> bool:
	return game != null and ChapterOneProgressScript.is_reading_narration(game.chapter_one_progress)


## The phone cannot be raised before it is picked up; the narration locks it until it is read, and a door that is
## opening and the dream after the last round keep it down. So does what comes behind the dream: floor two has a phone of its
## own to give.
func _phone_locked() -> bool:
	if _full_version or game != null and not game.phone_owned:
		return true
	return _reading_opening_narration() or _reality_transition_playing() or _terminal_is_open() or _crt_focus_playing() or _in_dream() or _past_dream()


## Round one's CRT focus cinematic plays (a Room event the adapter reports as the `crt_focus` interaction).
func _crt_focus_playing() -> bool:
	if _reality_scene_adapter == null:
		return false
	return str(_reality_scene_adapter.interaction_outcome().get("kind", "none")) == "crt_focus"


## A click on the cinematic's shown line reads on; open settings hold it.
func _advance_crt_focus() -> void:
	if not _crt_focus_playing() or _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		return
	_reality_scene_adapter.apply_interaction({"action": "advance_crt_focus"})


## While the cinematic plays its narrator shows the line the adapter reports, under the rest of the in-run UI so
## settings stay clickable, and the mouse is free for its clicks; once the view has turned back the panel goes and the
## look is the player's again.
func _update_crt_focus_presentation() -> void:
	if _crt_focus_playing():
		if _crt_focus_panel == null or not is_instance_valid(_crt_focus_panel):
			if _ui_root == null or not is_instance_valid(_ui_root):
				return
			_crt_focus_panel = OpeningNarrationScene.instantiate() as OpeningNarrationPanel
			_crt_focus_panel.name = "CrtFocusNarration"
			_crt_focus_panel.configure_crt_focus()
			_ui_root.add_child(_crt_focus_panel)
			_ui_root.move_child(_crt_focus_panel, 0)
			_set_reality_mouse_look(false)
			_refresh_play_surfaces()
		_crt_focus_panel.show_crt_focus_line(int(_reality_scene_adapter.interaction_outcome().get("line", -1)))
		return
	if _crt_focus_panel == null:
		return
	if is_instance_valid(_crt_focus_panel):
		_crt_focus_panel.get_parent().remove_child(_crt_focus_panel)
		_crt_focus_panel.queue_free()
	_crt_focus_panel = null
	if _in_world_view() and not _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		_set_reality_mouse_look(true)
	_refresh_play_surfaces()


## The player walking into the white door's light, leaving a basement round by an exit, riding the elevator, or standing
## in the dream's: none can be turned back.
func _reality_transition_playing() -> bool:
	if _reality_scene_adapter == null:
		return false
	return str(_reality_scene_adapter.interaction_outcome().get("kind", "none")) in ["door", "exit", "elevator", "ending"]


## The elevator rides and the player has the look and their feet (not while the look is held on the hidden button).
func _riding_elevator_freely() -> bool:
	if _reality_scene_adapter == null:
		return false
	var outcome: Dictionary = _reality_scene_adapter.interaction_outcome()
	return str(outcome.get("kind", "none")) == "elevator" and not bool(outcome.get("interaction_active", false))


func _advance_opening_narration() -> void:
	if game == null or session_mode() != "prologue" or _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		return
	if not game.advance_opening_narration():
		return
	if not _reading_opening_narration():
		_finish_opening_narration()


func _finish_opening_narration() -> void:
	if _request_ending_if_unlocked():
		_set_reality_mouse_look(false)
		_refresh_ending()
	else:
		_request_session_mode("gameplay")
		_set_reality_mouse_look(str(_phone_shell_snapshot().get("view_state", "")) == "npc_up")
		_refresh_play_surfaces()
	_sync_audio_state(false)


func _on_opening_knock_finished(_payload: Dictionary) -> void:
	if game != null:
		game.complete_opening_knock()


## The player walked out through the basement's open exit door, or into the elevator behind it: the same as leaving by it
## with F.
func _on_basement_exit_crossed(_payload: Dictionary) -> void:
	_leave_by_exit(ChapterOneProgressScript.DOOR_EXIT)


## Leaving a basement round by an object it made its exit (#144): the state moves on to the next round or the passage,
## and the adapter plays the exit transition every object shares (the view pushes in while the screen darkens) before
## it builds the next stage; from the elevator behind the last round's door it rides on into the dream with no cut. False
## for an object that is no exit.
func _leave_by_exit(exit_object: String) -> bool:
	if game == null or not game.leave_basement_round(exit_object):
		return false
	_ensure_reality_scene_adapter()
	var leaving: Dictionary = _reality_scene_adapter.apply_interaction({"action": "leave_by_exit", "object": exit_object})
	if str(leaving.get("kind", "none")) not in ["exit", "elevator"]:
		# Without a stage to play it in, the next one is built at once.
		_rebuild_reality_floor()
		_refresh_play_surfaces()
		_sync_audio_state(false)
		return true
	_transition_was_playing = true
	_door_light = false
	_refresh_play_surfaces()
	return true


## The player walked into the passage's light, or into the dream's elevator: the state moves on to the next level. The
## adapter walks the player through the light before it follows. In the elevator the demo's screen goes black; in the full
## version it rides on.
func _on_passage_door_entered(_payload: Dictionary) -> void:
	if game == null or not game.cross_passage():
		return
	_ensure_reality_scene_adapter()
	var crossing: Dictionary = _reality_scene_adapter.apply_interaction({"action": "enter_passage"})
	_transition_was_playing = true
	_door_light = str(crossing.get("kind", "")) == "door"
	_update_visibility()
	_refresh_reality_hud()


## Debug builds only (the F9 panel): starts a basement round fresh with the phone down.
func _jump_to_basement_round(round_number: int) -> void:
	if not _dialog_debug_enabled or game == null or not _session_is_in_run():
		return
	_exit_reality_interaction(false)
	game.jump_to_basement_round(round_number)
	if ChapterOneProgressScript.round_of(game.chapter_one_progress) != round_number:
		return
	_show_where_it_jumped()


func _jump_to_last_lift() -> void:
	if not _dialog_debug_enabled or game == null or not _session_is_in_run():
		return
	_exit_reality_interaction(false)
	game.jump_to_dream()
	# In the demo the dream ends it, as ever.
	game.play_levels(game.level_order)
	_show_where_it_jumped()
	_reality_scene_adapter.wait_for_last_lift()


func _show_where_it_jumped() -> void:
	game.set_view_state("npc_up")
	if session_mode() in ["prologue", "ending"]:
		_finish_opening_narration()
	_rebuild_reality_floor()
	_render()
	_sync_audio_state(true)


## Development seam (`--full-version --last-lift`): a run of its own begins in the dream, where the elevator to floor two is about to come.
func start_before_last_lift() -> void:
	_start_late(func() -> void: game.jump_to_dream())
	_reality_scene_adapter.wait_for_last_lift()


## Development seam (`--full-version --floor-two`): a run of its own begins in the elevator to floor two.
func start_on_floor_two() -> void:
	_start_late(func() -> void: game.jump_to_floor_two())


func _start_late(jumps: Callable) -> void:
	_save_path = FLOOR_TWO_TRY_PATH
	new_game()
	jumps.call()
	_show_where_it_jumped()


## Development and test seam: leaves chapter one for the tower street with the phone up, as a run used to begin.
func _skip_chapter_one() -> void:
	game.skip_chapter_one()
	game.set_view_state("phone_down")
	_finish_opening_narration()
	_rebuild_reality_floor()
	_render()
	_sync_audio_state(true)


## The player stepped into the elevator behind the opening's white door: the state moves on to the basement and the
## adapter rides the player there, with no cut: the doors open on the basement and they walk out themselves. Where the hidden floor can be reached, the ride shows its button.
func _on_opening_elevator_boarded(_payload: Dictionary) -> void:
	if game == null or not game.open_opening_door():
		return
	_ensure_reality_scene_adapter()
	_reality_scene_adapter.apply_interaction({
		"action": "ride_elevator",
		"reveals_hidden_floor": game.hidden_floor_reachable() or _debug_hidden_floor,
	})
	_transition_was_playing = true
	_door_light = false
	_update_visibility()
	_refresh_reality_hud()


## Darkens the screen as an exit ends, or whitens it in the passage, then lifts it once the next stage is built or the
## end screen shows.
func _update_door_fade(delta: float) -> void:
	if _ui_root == null or not is_instance_valid(_ui_root):
		return
	var target := 0.0
	var opening := _reality_transition_playing()
	if opening:
		var outcome: Dictionary = _reality_scene_adapter.interaction_outcome()
		# An exit darkens over the second half of its push; the passage whitens only as it ends.
		var kind := str(outcome.get("kind", ""))
		if TRANSITION_FADE_FROM.has(kind):
			target = smoothstep(float(TRANSITION_FADE_FROM[kind]), 1.0, float(outcome.get("progress", 0.0)))
	if _transition_was_playing and not opening:
		# The next stage is built: the phone, the prompt and the next stage's surfaces and sound come back. On floor two none
		# of them does, and the first look at it must not wait for them.
		_transition_was_playing = false
		if _past_dream():
			_update_visibility()
		else:
			_refresh_play_surfaces()
		_sync_audio_state(false)
		_present_ending_if_unlocked()
	if _door_fade == null or not is_instance_valid(_door_fade):
		if target <= 0.0:
			return
		_door_fade = ColorRect.new()
		_door_fade.name = "DoorFade"
		_door_fade.color = Color(_door_fade_color(), 0.0)
		_door_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_door_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui_root.add_child(_door_fade)
	var alpha := target if target > 0.0 else move_toward(_door_fade.color.a, 0.0, delta * 2.0)
	_door_fade.color = Color(_door_fade_color(), alpha)
	# A fade still lifting when the next transition starts (the passage's light right after a round's exit) is handed
	# on to it, so its color follows the new transition.
	if alpha <= 0.0 and not opening:
		_door_fade.queue_free()
		_door_fade = null
		_door_light = false


func _door_fade_color() -> Color:
	return Color.WHITE if _door_light else UiPalette.VOID


func _build_apple_hud() -> void:
	_ensure_apple_hud_panel()
	_apple_hud_panel.mount(_ui_root, _apple_hud_mount_deps())
	_ensure_edge_drawer()
	_edge_drawer.configure(
		HUD_RAIL_WIDTH,
		HUD_DRAWER_OPEN_DURATION,
		HUD_DRAWER_CLOSE_DURATION,
		HUD_DRAWER_CLOSE_DELAY
	)
	_edge_drawer.attach(_apple_hud_panel.get_rail(), _apple_hud_panel.get_reveal_zone())
	_edge_drawer.add_companion(_apple_hud_panel.get_tooltip())
	_sync_edge_drawer_enabled()
	_layout_hud_rail()


func _ensure_apple_hud_panel() -> void:
	if _apple_hud_panel != null and is_instance_valid(_apple_hud_panel):
		return
	_apple_hud_panel = AppleHudPanelScript.new()
	_apple_hud_panel.name = "AppleHudPanelHost"
	add_child(_apple_hud_panel)


func _apple_hud_mount_deps() -> Dictionary:
	return {
		"load_texture": _load_runtime_texture,
		"rail_width": HUD_RAIL_WIDTH,
		"rail_max_height": HUD_RAIL_MAX_HEIGHT,
		"drawer_edge_hit_width": HUD_DRAWER_EDGE_HIT_WIDTH,
		"drawer_edge_cue_width": HUD_DRAWER_EDGE_CUE_WIDTH,
		"drawer_open_duration": HUD_DRAWER_OPEN_DURATION,
		"drawer_close_duration": HUD_DRAWER_CLOSE_DURATION,
		"pollution_icon_path": HUD_POLLUTION_ICON_PATH,
		"settings_icon_path": HUD_SETTINGS_ICON_PATH,
		"on_tooltip_hidden": _on_apple_hud_tooltip_hidden,
	}


func _on_apple_hud_tooltip_hidden() -> void:
	if _edge_drawer != null:
		_edge_drawer.schedule_close()


func _hud_rail() -> PanelContainer:
	if _apple_hud_panel == null:
		return null
	return _apple_hud_panel.get_rail()


func _is_hud_drawer_expanded() -> bool:
	_ensure_edge_drawer()
	return _edge_drawer.is_expanded()


func _set_hud_drawer_expanded(expanded: bool, animate: bool = true) -> void:
	_ensure_edge_drawer()
	_edge_drawer.set_expanded(expanded, animate)


func _hud_drawer_x(expanded: bool) -> float:
	_ensure_edge_drawer()
	return _edge_drawer.panel_x(expanded)


func _ensure_edge_drawer() -> void:
	if _edge_drawer != null:
		return
	_edge_drawer = EdgeDrawerScript.new()
	_edge_drawer.name = "EdgeDrawer"
	add_child(_edge_drawer)


func _sync_edge_drawer_enabled() -> void:
	if _edge_drawer != null:
		# The retired HUD rail is the drawer's only panel, so it never opens either.
		_edge_drawer.enabled = _world_hotkeys_installed and not HUD_RAIL_RETIRED


func _build_vhs_overlay() -> void:
	_vhs_overlay = VhsOverlayScript.new()
	_vhs_overlay.name = "VHSOverlay"
	_vhs_overlay.visible = _vhs_enabled
	_vhs_overlay.z_index = 3
	_vhs_overlay.set_lens_bowed(_reality_mouse_look_enabled)
	_ui_root.add_child(_vhs_overlay)


func _build_cinematic_bars() -> void:
	_cinematic_bars = CinematicBarsScript.new()
	_cinematic_bars.name = "CinematicBars"
	_ui_root.add_child(_cinematic_bars)
	_cinematic_bars.bar_color = UiPalette.VOID
	_cinematic_bars.configure(CINEMATIC_ASPECT_RATIO, CINEMATIC_MAX_BAR_RATIO)
	_cinematic_bars.relayout(_viewport_size())


func _layout_hud_rail() -> void:
	var hud_rail := _hud_rail()
	if hud_rail == null:
		return
	var hud_reveal_zone: Control = _apple_hud_panel.get_reveal_zone() if _apple_hud_panel != null else null
	var viewport_size := _viewport_size()
	var uses_cinematic_frame: bool = _session_shows_play_chrome() and game != null and str(_phone_shell_snapshot().get("view_state", "")) == "npc_up"
	var frame_inset := 0.0
	if uses_cinematic_frame and _cinematic_bars != null:
		frame_inset = _cinematic_bars.bar_height(viewport_size)
	var top_limit := frame_inset + HUD_RAIL_FRAME_MARGIN
	var bottom_limit := viewport_size.y - frame_inset - HUD_RAIL_FRAME_MARGIN
	var available_height := maxf(1.0, bottom_limit - top_limit)
	var rail_height := minf(HUD_RAIL_MAX_HEIGHT, available_height)
	var center_y := (top_limit + bottom_limit) * 0.5
	var rail_x := _edge_drawer.layout_panel_x() if _edge_drawer != null else _hud_drawer_x(_is_hud_drawer_expanded())
	var desired_top := center_y - rail_height * 0.5
	var desired_bottom := center_y + rail_height * 0.5
	var clamped_top := maxf(top_limit, desired_top)
	var clamped_bottom := minf(bottom_limit, desired_bottom)
	if clamped_bottom - clamped_top > available_height:
		clamped_top = top_limit
		clamped_bottom = bottom_limit
	hud_rail.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud_rail.offset_left = 0.0
	hud_rail.offset_top = clamped_top
	hud_rail.offset_right = HUD_RAIL_WIDTH
	hud_rail.offset_bottom = clamped_bottom
	hud_rail.position.x = rail_x
	hud_rail.set_meta("cinematic_safe_top", top_limit)
	hud_rail.set_meta("cinematic_safe_bottom", bottom_limit)
	hud_rail.set_meta("collapsed_x", _hud_drawer_x(false))
	hud_rail.set_meta("expanded_x", _hud_drawer_x(true))
	if hud_reveal_zone != null:
		hud_reveal_zone.set_anchors_preset(Control.PRESET_TOP_LEFT)
		hud_reveal_zone.offset_left = 0.0
		hud_reveal_zone.offset_top = center_y - rail_height * 0.5
		hud_reveal_zone.offset_right = HUD_DRAWER_EDGE_HIT_WIDTH
		hud_reveal_zone.offset_bottom = center_y + rail_height * 0.5


func _build_settings_window() -> void:
	_ensure_settings_history_panel()
	_settings_history_panel.mount(_ui_root, _settings_history_mount_deps())
	_settings_window = _settings_history_panel.get_settings_window() as PanelContainer
	_inject_settings_camera_block()
	_layout_settings_window()
	if _edge_drawer != null and _settings_window != null:
		_edge_drawer.add_exclusion(_settings_window)


func _build_phone_camera_connection_overlay() -> void:
	if _ui_root == null:
		return
	_ensure_phone_camera_connection_panel()
	_phone_camera_connection_panel.build(_ui_root, _phone_camera_connection_mount_deps())
	_phone_camera_connection_overlay = _phone_camera_connection_panel.get_overlay()
	_refresh_phone_camera_connection_ui()
	if _camera_session != null and _camera_session.enabled and _camera_session.source == "phone":
		_show_phone_camera_connection_overlay()


func _show_phone_camera_connection_overlay() -> void:
	if _phone_camera_connection_panel == null:
		return
	_phone_camera_connection_panel.show_overlay()
	_refresh_phone_camera_connection_ui()


func _hide_phone_camera_connection_overlay() -> void:
	if _phone_camera_connection_panel == null:
		return
	_phone_camera_connection_panel.hide_overlay()


func _retry_phone_camera_connection() -> void:
	_activate_camera_source("phone")


func _disable_phone_camera_from_connection() -> void:
	_set_camera_enabled(false, true)
	_hide_phone_camera_connection_overlay()


func _refresh_phone_camera_connection_ui() -> void:
	if _phone_camera_connection_panel == null:
		return
	_phone_camera_connection_panel.refresh(_phone_camera_connection_view())


func _phone_camera_connection_view() -> Dictionary:
	return _camera_session.connection_view() if _camera_session != null else {}


func _layout_settings_window() -> void:
	if _settings_history_panel == null:
		return
	_settings_history_panel.layout_settings(_viewport_size())


func _ensure_screen_manager() -> void:
	if _screen_manager != null and is_instance_valid(_screen_manager):
		return
	_ensure_ui_event_bus()
	_screen_manager = ScreenManagerScript.new(_ui_event_bus, MainMenuScreenScript, self)
	_screen_manager.name = "ScreenManager"
	add_child(_screen_manager)


## The dialog opener every panel resolves under ServiceKeys.DIALOG. Built once at boot and kept across world rebuilds.
func _ensure_dialog_manager() -> void:
	if _dialog_manager != null and is_instance_valid(_dialog_manager):
		return
	_ensure_ui_event_bus()
	_dialog_manager = ScreenManagerScript.new(_ui_event_bus, DialogScreenScript, self)
	_dialog_manager.name = "DialogManager"
	add_child(_dialog_manager)
	_rebind_service(ServiceKeysScript.DIALOG, _dialog_manager)


## Binds this host's UI theme as a service so panels can resolve it instead of taking theme callables.
## A theme left by an earlier host is replaced, so that host's exit cannot unbind the theme in use.
func _bind_ui_theme() -> void:
	_rebind_service(ServiceKeysScript.UI_THEME, _ui_theme_helper)


## Binds this host's service under the key, replacing whatever an earlier host left there.
func _rebind_service(key: String, service: Object) -> void:
	if ServiceRegistryScript.has(key):
		ServiceRegistryScript.unbind(key, ServiceRegistryScript.resolve(key))
	ServiceRegistryScript.bind(key, service)


## Binds the UI event bus as a service so runtime-built controls can resolve it.
## A bus already bound (an earlier host in the same process) is reused, like the property manager.
func _ensure_ui_event_bus() -> void:
	if _ui_event_bus == null:
		if ServiceRegistryScript.has(ServiceKeysScript.UI_EVENT_BUS):
			_ui_event_bus = ServiceRegistryScript.resolve(ServiceKeysScript.UI_EVENT_BUS) as GameEventBus
		else:
			_ui_event_bus = GameEventBusScript.new()
			ServiceRegistryScript.bind(ServiceKeysScript.UI_EVENT_BUS, _ui_event_bus)
	if not _ui_event_bus.intent_emitted.is_connected(_on_ui_intent):
		_ui_event_bus.intent_emitted.connect(_on_ui_intent)


func _on_ui_intent(intent_name: String, payload: Dictionary) -> void:
	# Round one's CRT lesson refuses what would break its step when a click on the terminal raised it; the phone's own
	# intents always pass (the old version's `tutorial_allows`).
	if _crt_terminal_panel != null and is_instance_valid(_crt_terminal_panel) and not _crt_terminal_panel.allows_intent(intent_name, payload):
		return
	for handler in _intent_handlers:
		if handler.handles(intent_name):
			_configure_intent_handler(handler)
			_present_intent_result(handler.handle(intent_name, payload))
			return
	match intent_name:
		UiIntentsScript.START_GAME:
			new_game.call_deferred()
		UiIntentsScript.CONTINUE_GAME:
			_continue_or_new_game.call_deferred()
		UiIntentsScript.EXIT_GAME:
			_request_quit_game()
		UiIntentsScript.LANGUAGE_PICKER:
			_build_language_selection_overlay(false)
		UiIntentsScript.LANGUAGE_SELECTED:
			# The settings window picks a language mid-run; the picker only opens outside a run.
			var locale_code := str(payload.get(UiIntentsScript.KEY_LOCALE, ""))
			if _session_is_in_run():
				_on_settings_language_selected(locale_code)
			else:
				_on_language_selected(locale_code)
		UiIntentsScript.OPENING_NARRATION_ADVANCED:
			_advance_opening_narration()
		UiIntentsScript.CRT_FOCUS_ADVANCED:
			_advance_crt_focus()
		UiIntentsScript.ENDING_LANGUAGE_SELECTED:
			_on_ending_language_selected(str(payload.get(UiIntentsScript.KEY_CHOICE_ID, "")))
		UiIntentsScript.RESTART_REQUESTED:
			new_game()
		UiIntentsScript.APP_ICON_PRESSED:
			_on_app_pressed(str(payload.get(UiIntentsScript.KEY_APP_ID, "")))
		UiIntentsScript.PHONE_CLOSE_REQUESTED:
			set_view_state("npc_up")
		UiIntentsScript.PHONE_TOGGLE_REQUESTED:
			_toggle_view_state()
		UiIntentsScript.PHONE_HOME_REQUESTED:
			_phone_go_home()
		UiIntentsScript.APP_WINDOW_CLOSE_REQUESTED:
			_close_app_window(str(payload.get(UiIntentsScript.KEY_APP_ID, "")))
		UiIntentsScript.CAMERA_CONSENT_RESOLVED:
			_resolve_camera_consent(bool(payload.get(UiIntentsScript.KEY_ALLOWED, false)))
		UiIntentsScript.CAMERA_SOURCE_SELECTED:
			_on_camera_consent_source_selected(int(payload.get(UiIntentsScript.KEY_INDEX, -1)))
		UiIntentsScript.PHONE_CAMERA_RETRY:
			_retry_phone_camera_connection()
		UiIntentsScript.PHONE_CAMERA_CONTINUE:
			_hide_phone_camera_connection_overlay()
		UiIntentsScript.PHONE_CAMERA_DISABLE:
			_disable_phone_camera_from_connection()
		UiIntentsScript.CONVERSATION_CHOICE_PRESSED:
			_on_reality_choice_selected(str(payload.get(UiIntentsScript.KEY_CHOICE_ID, "")))
		UiIntentsScript.CONVERSATION_CONTINUE_PRESSED:
			_on_reality_continue_pressed()
		UiIntentsScript.TERMINAL_EXIT_REQUESTED:
			# The exit button is pressed while the terminal's display is still dispatching that click.
			_exit_terminal.call_deferred()
		UiIntentsScript.CHAPTER_ROUND_JUMP_REQUESTED:
			_jump_to_basement_round(int(payload.get(UiIntentsScript.KEY_INDEX, 0)))
		UiIntentsScript.DREAM_JUMP_REQUESTED:
			_jump_to_last_lift()
		UiIntentsScript.FLOOR_TWO_JUMP_REQUESTED:
			if _dialog_debug_enabled and _reality_scene_adapter != null:
				_reality_scene_adapter.start_on_floor_two(str(payload.get(UiIntentsScript.KEY_PLACE, "")))
		UiIntentsScript.HIDDEN_FLOOR_PREVIEW_TOGGLED:
			_debug_hidden_floor = bool(payload.get(UiIntentsScript.KEY_ALLOWED, false)) and _dialog_debug_enabled


func _ensure_language_selection_panel() -> void:
	if _language_selection_panel != null and is_instance_valid(_language_selection_panel):
		return
	_language_selection_panel = LanguageSelectionPanelScript.new()
	_language_selection_panel.name = "LanguageSelectionPanel"
	add_child(_language_selection_panel)


func _language_selection_mount_deps() -> Dictionary:
	var locales: Array = []
	for locale_code in GameLocaleScript.SUPPORTED_LOCALES:
		locales.append({
			"code": str(locale_code),
			"name": _locale.native_language_name(str(locale_code)),
		})
	return {
		"locales": locales,
		"language_selected": func() -> bool: return _locale.language_selected,
		"refresh_localized_ui": func() -> void:
			_ui_theme_helper.refresh_localized_ui(_ui_root),
	}


func _ensure_camera_consent_panel() -> void:
	if _camera_consent_panel != null and is_instance_valid(_camera_consent_panel):
		return
	_camera_consent_panel = CameraConsentPanelScript.new()
	_camera_consent_panel.name = "CameraConsentPanel"
	add_child(_camera_consent_panel)


func _camera_consent_mount_deps() -> Dictionary:
	return {
		"populate_camera_source_option": _populate_camera_source_option,
		"camera_enabled": _camera_session.enabled if _camera_session != null else false,
		"apply_ui_theme": _apply_ui_theme,
		"refresh_localized_ui": func() -> void:
			_ui_theme_helper.refresh_localized_ui(_ui_root),
	}


func _ensure_phone_camera_connection_panel() -> void:
	if _phone_camera_connection_panel != null and is_instance_valid(_phone_camera_connection_panel):
		return
	_phone_camera_connection_panel = PhoneCameraConnectionPanelScript.new()
	_phone_camera_connection_panel.name = "PhoneCameraConnectionPanelHost"
	add_child(_phone_camera_connection_panel)


func _phone_camera_connection_mount_deps() -> Dictionary:
	return {
		"set_localized_property": _ui_theme_helper.set_localized_property,
	}


func _on_camera_consent_source_selected(index: int) -> void:
	if _camera_consent_source_option == null:
		return
	_on_camera_source_selected(index, _camera_consent_source_option)


func _ensure_settings_history_panel() -> void:
	if _settings_history_panel != null and is_instance_valid(_settings_history_panel):
		return
	_settings_history_panel = SettingsHistoryPanelScript.new()
	_settings_history_panel.name = "SettingsHistoryPanel"
	add_child(_settings_history_panel)


func _settings_history_mount_deps() -> Dictionary:
	_ensure_window_manager()
	var locales: Array = []
	for locale_code in GameLocaleScript.SUPPORTED_LOCALES:
		locales.append({
			"code": str(locale_code),
			"name": _locale.native_language_name(str(locale_code)),
		})
	return {
		"register_draggable": _window_manager.register,
		"vhs_enabled": _vhs_enabled,
		"locales": locales,
	}


func _ensure_social_feed_panel() -> void:
	_ensure_language_material()
	if _social_feed_panel != null and is_instance_valid(_social_feed_panel):
		return
	_ensure_window_manager()
	_social_feed_panel = SocialFeedPanelScript.new()
	_social_feed_panel.name = "SocialFeedPanel"
	add_child(_social_feed_panel)


func _ensure_language_material() -> void:
	if _language_material != null:
		return
	_language_material = LanguageMaterialScript.new()
	_language_material.configure(game, _locale)
	_social_feed_source().configure(game, _locale, _language_material)


## Rebinds the presenter each use: the flight layer is built after the material.
func _presenter() -> LanguagePresenter:
	if _language_presenter == null:
		# Its notebook-home request is left unanswered: inside the docked phone a picked-up word lands on the home bar
		# and the feed stays in front, as on the old phone, instead of the notebook opening over it.
		_language_presenter = LanguagePresenterScript.new()
	_language_presenter.configure(
		_pickup_flight_layer,
		_notebook_flight_target,
		_composer_answer_target,
		_ui_theme_helper.theme_color("flash_text"),
		_ui_theme_helper.theme_color("accent"),
	)
	return _language_presenter


func _ensure_phone_dock() -> void:
	if _phone_dock != null and is_instance_valid(_phone_dock):
		return
	_phone_dock = PhoneDockPanelScript.new()
	_phone_dock.name = "PhoneDockPanel"
	add_child(_phone_dock)


func _ensure_reality_conversation_panel() -> void:
	if _reality_conversation_panel != null and is_instance_valid(_reality_conversation_panel):
		return
	_reality_conversation_panel = RealityConversationPanelScript.new()
	_reality_conversation_panel.name = "RealityConversationPanel"
	add_child(_reality_conversation_panel)


func _reality_conversation_mount_deps() -> Dictionary:
	return {
		"viewport_size": _viewport_size,
		"install_rich_text_effect": _install_rich_text_effect,
		"set_dialogue_text": _set_dialogue_text,
		"set_richer_bbcode": _set_richer_bbcode,
		"clear_children": _clear,
		"day_line": func() -> String: return str(_day_plan()["line"]),
		"fallback_actor_name": func() -> String: return _reality_hud_actor_label(_reality_hud_snapshot()),
		"last_spoken_sentence": func() -> String: return game.last_polluted_sentence,
		"npc_understanding": func() -> int: return game.npc_understanding,
		"choice_preview": func(choice_id: String) -> String: return game.preview_typed_reality_choice(choice_id),
		"typed_bbcode": _typed_reality_bbcode,
	}


func _ensure_notebook_app_panel() -> void:
	if _notebook_app_panel != null and is_instance_valid(_notebook_app_panel):
		return
	_notebook_app_panel = NotebookAppPanelScript.new()
	_notebook_app_panel.name = "NotebookAppPanel"
	add_child(_notebook_app_panel)
	_notebook_app_panel.configure(_notebook_mount_deps())


func _ensure_crt_terminal_panel() -> void:
	if _crt_terminal_panel != null and is_instance_valid(_crt_terminal_panel):
		return
	_crt_terminal_panel = CrtTerminalPanelScript.new()
	_crt_terminal_panel.name = "CrtTerminalPanel"
	add_child(_crt_terminal_panel)
	_crt_terminal_panel.mount(_notebook_mount_deps())


func _notebook_mount_deps() -> Dictionary:
	return {
		"clear_children": _clear,
		"current_locale": func() -> String: return _locale.current_locale,
		"char_canvas_position": func(unit: String, locale_code: String) -> Vector2:
			return game.get_char_canvas_position(unit, locale_code) if game != null else Vector2.ZERO,
	}


func _inject_settings_camera_block() -> void:
	var slot := _settings_history_panel.get_camera_slot() if _settings_history_panel != null else null
	if slot == null or slot.get_child_count() > 0:
		return
	var camera_rule := HSeparator.new()
	slot.add_child(camera_rule)
	_camera_access_toggle = CheckButton.new()
	_camera_access_toggle.name = "SettingsCameraAccessToggle"
	_camera_access_toggle.text = "允许访问摄像头"
	_camera_access_toggle.button_pressed = _camera_session.enabled if _camera_session != null else false
	_camera_access_toggle.custom_minimum_size.y = 48
	_camera_access_toggle.set_meta("privacy_control", true)
	_camera_access_toggle.toggled.connect(_on_camera_access_toggled)
	slot.add_child(_camera_access_toggle)
	var camera_source_label := _ui_theme_helper.label("摄像头来源", 15, _ui_theme_helper.theme_color("ink"))
	camera_source_label.name = "SettingsCameraSourceLabel"
	slot.add_child(camera_source_label)
	_camera_source_button_group = ButtonGroup.new()
	_camera_source_button_group.allow_unpress = false
	_camera_computer_button = Button.new()
	_camera_computer_button.name = "SettingsOpenComputerCameraButton"
	_camera_computer_button.text = "打开电脑摄像头并开启 X-ray"
	_camera_computer_button.tooltip_text = "只会选择电脑内置或 USB 摄像头。"
	_camera_computer_button.toggle_mode = true
	_camera_computer_button.button_group = _camera_source_button_group
	_camera_computer_button.set_meta("camera_source_id", "computer")
	_camera_computer_button.custom_minimum_size.y = 52
	_camera_computer_button.pressed.connect(_activate_camera_source.bind("computer"))
	slot.add_child(_camera_computer_button)
	_camera_phone_button = Button.new()
	_camera_phone_button.name = "SettingsConnectPhoneCameraButton"
	_camera_phone_button.text = "连接手机摄像头并开启 X-ray"
	_camera_phone_button.tooltip_text = "只会选择手机连续互通或虚拟摄像头。"
	_camera_phone_button.toggle_mode = true
	_camera_phone_button.button_group = _camera_source_button_group
	_camera_phone_button.set_meta("camera_source_id", "phone")
	_camera_phone_button.custom_minimum_size.y = 52
	_camera_phone_button.pressed.connect(_activate_camera_source.bind("phone"))
	slot.add_child(_camera_phone_button)
	_refresh_camera_source_buttons()
	var phone_fallback_note := _ui_theme_helper.label("手机备用会优先寻找连续互通相机或虚拟摄像头。", 13, _ui_theme_helper.theme_color("ink"))
	phone_fallback_note.name = "SettingsPhoneCameraFallbackNote"
	phone_fallback_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot.add_child(phone_fallback_note)
	var camera_privacy := _ui_theme_helper.label("镜头仅在启用时由本地 MediaPipe 读取。", 13, _ui_theme_helper.theme_color("ink"))
	camera_privacy.name = "SettingsCameraPrivacyNote"
	camera_privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot.add_child(camera_privacy)
	_camera_status_label = _ui_theme_helper.label(
		HandTrackingStatusScript.display_text(_camera_session.tracking_status) if _camera_session != null else HandTrackingStatusScript.display_text(HandTrackingStatusScript.Status.DISABLED),
		14,
		_ui_theme_helper.theme_color("accent")
	)
	_camera_status_label.name = "SettingsCameraStatus"
	_camera_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot.add_child(_camera_status_label)
	if _camera_session != null:
		_camera_session.access_toggle = _camera_access_toggle
		_camera_session.computer_button = _camera_computer_button
		_camera_session.phone_button = _camera_phone_button
		_camera_session.status_label = _camera_status_label


func _build_history_window() -> void:
	_ensure_settings_history_panel()
	_settings_history_panel.mount(_ui_root, _settings_history_mount_deps())


func _toggle_history_window() -> void:
	if _settings_history_panel == null:
		return
	_settings_history_panel.toggle()


func _model_is_on(property_name: String) -> bool:
	var model := _value_model(property_name)
	return model != null and bool(model.read())


func _toggle_settings_window() -> void:
	if _settings_history_panel == null:
		return
	_settings_history_panel.toggle_settings()


func _close_settings_window() -> void:
	if _settings_history_panel != null:
		_settings_history_panel.close_settings()


func _on_settings_open_changed(_open: Variant) -> void:
	# Registering in _enter_tree delivers the current value before the UI exists.
	if not is_node_ready():
		return
	_hold_world_for_settings_or_focus()
	# Settings need the cursor; closing gives the mouse look back only in the plain world view.
	if _model_is_on(PropertyKeysScript.SETTINGS_OPEN):
		_set_reality_mouse_look(false)
	elif _in_world_view():
		_set_reality_mouse_look(true)
	if _apple_hud_panel != null:
		_apple_hud_panel.hide_tooltip()
	_update_visibility()


## The player walks the world: phone down, no terminal, conversation or transition, the opening narration read.
func _in_world_view() -> bool:
	if not _game_started or game == null or session_mode() != "gameplay" or _reading_opening_narration():
		return false
	if str(_phone_shell_snapshot().get("view_state", "")) != "npc_up":
		return false
	if _riding_elevator_freely():
		return true
	return not _terminal_is_open() and not _reality_interaction_is_active() and not _reality_transition_playing()


## Open settings, or a window out of focus, holds the world: the knock, a door or exit transition, the room's events.
func _hold_world_for_settings_or_focus() -> void:
	if _reality_scene_adapter != null:
		_reality_scene_adapter.set_paused(_model_is_on(PropertyKeysScript.SETTINGS_OPEN) or _focus_lost)
	if _words != null:
		_words.set_paused(_model_is_on(PropertyKeysScript.SETTINGS_OPEN) or _focus_lost)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focus_lost = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		# Another app or a screenshot tool needs the pointer; coming back waits for a click on the street.
		if _focus_lost:
			_free_captured_pointer()
		if is_node_ready():
			_hold_world_for_settings_or_focus()


func _apply_master_volume(value: Variant) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.001, float(value) / 100.0)))


func _master_volume_model() -> ValuePropertyModel:
	return _value_model(PropertyKeysScript.MASTER_VOLUME)


func _value_model(property_name: String) -> ValuePropertyModel:
	return GameModelsScript.value(property_name)


func _on_settings_language_selected(locale_code: String) -> void:
	if locale_code.is_empty():
		return
	# The CRT focus cinematic cannot be left: ending it here did nothing but capture the mouse for its remaining lines.
	if _reality_interaction_is_active() and not _crt_focus_playing():
		_exit_reality_interaction(false)
	if not _locale.select_language(locale_code):
		return
	_save_preferences()
	# 换语言即换字池:清空造句台,避免旧语言的字混进新语言的句子。
	if game != null:
		game.free_sentence_clear()
	_render()
	_ui_theme_helper.refresh_localized_ui(_ui_root)
	# The terminal's display is not under the interface root: it words itself, and draws its feed again in the new language.
	if _crt_terminal_panel != null and is_instance_valid(_crt_terminal_panel):
		_crt_terminal_panel.refresh_language()
	_refresh_camera_source_option_labels()


func _on_manual_save_pressed() -> void:
	var progress_saved := _save_progress()
	var preferences_saved := _save_preferences()
	var save_status := _value_model(PropertyKeysScript.SAVE_STATUS)
	if save_status != null:
		save_status.write("已保存当前进度与设置。" if progress_saved and preferences_saved else "保存失败，请检查本地写入权限。")
	_ui_theme_helper.refresh_localized_ui(_ui_root)


func _on_return_main_menu_pressed() -> void:
	call_deferred("show_main_menu")


func _present_vhs(value: bool) -> void:
	_vhs_enabled = value
	if _vhs_overlay != null:
		_vhs_overlay.visible = value and not _on_security_camera() and not _sight_is_filmed()
	# Saved at once like the terminal VHS, so the switch survives a crash or a closed window.
	_save_preferences()


func _on_camera_access_toggled(value: bool) -> void:
	_camera_session_decided = true
	_set_camera_enabled(value, true)


func _request_quit_game() -> void:
	game.mark_exit_prompt_seen()
	_show_quit_prompt()


func _show_quit_prompt() -> void:
	if _settings_history_panel != null:
		_settings_history_panel.request_quit()


func _confirm_quit_game() -> void:
	if _game_started:
		_save_progress()
	_save_preferences()
	get_tree().quit()


func _apply_reality_layout() -> void:
	var hud_right := 0.0
	var hud_rail := _hud_rail()
	if hud_rail != null:
		hud_right = hud_rail.offset_right
	if _reality_conversation_panel != null:
		_reality_conversation_panel.layout(hud_right)


func _apply_responsive_layouts_if_needed(force: bool = false) -> void:
	var viewport_size := _viewport_size()
	if not force and viewport_size == _last_responsive_layout_size:
		return
	_last_responsive_layout_size = viewport_size
	# The phone scales as a whole and lays its edge tab out itself; its pages fill its screen.
	if _phone_dock != null and is_instance_valid(_phone_dock):
		_phone_dock.relayout(viewport_size)
	_apply_reality_layout()
	_layout_settings_window()
	if _cinematic_bars != null:
		_cinematic_bars.relayout(_viewport_size())
	_layout_hud_rail()


func _refresh_phone_shell() -> void:
	if _ending_screen_installed:
		return
	_render_app()
	_update_phone_shell_visibility()
	_apply_phone_shell_theme()


func _refresh_reality_hud() -> void:
	if _ending_screen_installed:
		return
	_render_world_prompt()
	_render_reality()
	_update_reality_hud_visibility()


func _refresh_reality_hud_in_run() -> void:
	if _session_is_in_run():
		_refresh_reality_hud()


func _refresh_ending() -> void:
	if not _ending_screen_installed:
		return
	_render_ending()
	_update_visibility()
	var ending := _ending_screen_control()
	if ending != null:
		_ui_theme_helper.refresh_localized_ui(ending)


func _refresh_play_surfaces() -> void:
	if _ending_screen_installed:
		return
	_ensure_reality_floor_current()
	if _reality_scene_adapter != null:
		_reality_scene_adapter.sync_world_state(_reality_scene_deps())
	_render_status()
	_refresh_phone_shell()
	_refresh_reality_hud()
	_update_visibility()
	_apply_world_theme()
	_apply_ui_theme()
	_ui_theme_helper.refresh_localized_ui(_ui_root)


func _apply_phone_shell_theme() -> void:
	var targets: Array[Node] = []
	# The phone's body holds every app page and the open post; its edge tab is a sibling.
	if _phone_dock != null and is_instance_valid(_phone_dock):
		targets.append(_phone_dock.get_body())
		targets.append(_phone_dock.get_tab())
	for target in targets:
		_theme_phone_window(target)


func _theme_phone_window(target: Node) -> void:
	if target == null or not is_instance_valid(target):
		return
	_apply_ui_theme(target)
	_ui_theme_helper.localize_control_tree(target)


func _render() -> void:
	if _world_hotkeys_installed:
		_request_ending_if_unlocked()
	if _ending_screen_installed:
		_refresh_ending()
		return
	_refresh_play_surfaces()


func _render_status() -> void:
	if _reality_scene_adapter != null:
		_reality_scene_adapter.sync_ultimate_task_props(_reality_scene_deps())


func _render_world_prompt() -> void:
	if _world_prompt == null:
		return
	var hud := _reality_hud_snapshot()
	var plan := _day_plan()
	if str(hud.get("view_state", "")) == "phone_down":
		_world_prompt.text = "%s\n路面在脚下滑动。手机 App 的窗口浮在屏幕旁边。" % plan["title"]
	elif _reality_transition_playing():
		_world_prompt.text = ""
	elif bool(hud.get("interaction_active", false)):
		var conversation: Dictionary = hud.get("conversation", {})
		_world_prompt.text = "%s：%s" % [_reality_hud_actor_label(hud), _corrupt(str(conversation.get("prompt", "")))]
	else:
		var nearby: Dictionary = hud.get("nearby", {})
		match str(nearby.get("kind", "none")):
			"item":
				var item_data: Dictionary = nearby.get("item_data", {})
				_world_prompt.text = "F  拾取 · %s\n%s" % [
					str(item_data.get("label", "街区遗物")),
					str(item_data.get("description", "信号已经写入。")),
				]
			"actor":
				_world_prompt.text = "F  交谈 · %s" % str(nearby.get("actor_label", "对方"))
			"terminal":
				# Chapter one's prompts use the old version's wording (planner, 2026-11-16).
				_world_prompt.text = "F  使用终端"
			"phone":
				_world_prompt.text = "F  拾取手机"
			"exit":
				_world_prompt.text = "F  离开"
			"switch":
				_world_prompt.text = "F  灯开关"
			_:
				_world_prompt.text = ""
	# The prompt is worded in the current language each time it is set, not only when the whole interface is redrawn:
	# walking up to something sets it between two redraws.
	_ui_theme_helper.set_localized_property(_world_prompt, "text")


func _render_app() -> void:
	for app_id in ["social", "notebook"]:
		if not _app_bodies.has(app_id):
			continue
		_app_body = _app_bodies[app_id] as VBoxContainer
		_app_title = _app_titles[app_id] as Label
		match app_id:
			"notebook":
				_app_title.text = "笔记本 App"
				_render_notebook_app()
			"social":
				_render_social_app()


func _render_social_app() -> void:
	_app_title.text = "社交媒体 App"
	if _social_feed_panel == null:
		return
	_social_feed_panel.render_app()
	_social_feed_panel.render_companion()


## The social panel already repainted its new page; only the shell around it needs the theme and visibility.
func _on_social_page_changed() -> void:
	if _ending_screen_installed:
		return
	_update_phone_shell_visibility()
	_apply_phone_shell_theme()


## Points the handler about to handle an intent at the current run; only the social feed and the notebook need
## the language material, so only they build it.
func _configure_intent_handler(handler: IntentHandler) -> void:
	if handler == _settings_intent_handler:
		_settings_intent_handler.configure(game)
	else:
		_ensure_language_material()
		_social_intent_handler.configure(game, _language_material, _social_feed_source())
		_notebook_intent_handler.configure(game, _language_material, _locale, _composer_answer_panel)


## The publish page's answer area a notebook tile can be dropped on, or null while it is not built.
func _composer_answer_panel() -> Control:
	return _find_control_by_name(_ui_root, "ComposerAnswerPanel")


## A handler already changed the state and wrote its feedback; the host only presents what it asks for.
func _present_intent_result(result: IntentResult) -> void:
	match result.presentation:
		IntentResultScript.SUBMIT:
			_present_submit_outcome(result.outcome)
		SocialIntentHandlerScript.PAGE_CHANGED:
			_on_social_page_changed()
		SocialIntentHandlerScript.WINDOW_CLOSED:
			_present_app_window_closed("social")
		SocialIntentHandlerScript.PICKUP:
			_presenter().present_pickup(result.outcome, result.unit, get_viewport().get_mouse_position())
			_present_pickup_outcome(result.outcome)
		NotebookIntentHandlerScript.PLACE:
			_presenter().present_place(bool(result.value), result.unit, get_viewport().get_mouse_position())
		SettingsIntentHandlerScript.VHS_TOGGLED:
			_present_vhs(bool(result.value))
		SettingsIntentHandlerScript.PREFERENCES_CHANGED:
			_save_preferences()
		SettingsIntentHandlerScript.SAVE_REQUESTED:
			_on_manual_save_pressed()
		SettingsIntentHandlerScript.MAIN_MENU_REQUESTED:
			_on_return_main_menu_pressed()
		SettingsIntentHandlerScript.QUIT_PROMPTED:
			_show_quit_prompt()
		SettingsIntentHandlerScript.QUIT_CONFIRMED:
			_confirm_quit_game()
		SettingsIntentHandlerScript.HISTORY_TOGGLED:
			_toggle_history_window()
		SettingsIntentHandlerScript.SETTINGS_TOGGLED:
			_toggle_settings_window()


func _render_notebook_app() -> void:
	if _notebook_app_panel == null:
		return
	_notebook_app_panel.render(_app_body)


func _render_reality() -> void:
	if _reality_conversation_panel != null:
		_reality_conversation_panel.render()


func _typed_reality_bbcode() -> String:
	var normal_color := _ui_theme_helper.theme_color("surface").to_html(false)
	var pending_color := _ui_theme_helper.theme_color("pending").to_html(false)
	var corrupted_color := _ui_theme_helper.theme_color("error").to_html(false)
	var parts: Array[String] = []
	var conversation: Dictionary = _reality_conversation_snapshot()
	for unit in conversation.get("revealed_units", []):
		var color := corrupted_color if bool(unit.get("corrupted", false)) else normal_color
		var display := _escape_bbcode(str(unit.get("display", "")))
		if bool(unit.get("corrupted", false)):
			parts.append("[color=#%s][cuss]%s[][]" % [color, display])
		else:
			parts.append("[color=#%s]%s[]" % [color, display])
	var suffix := game.get_typed_reality_unrevealed_suffix()
	if not suffix.is_empty():
		parts.append("[color=#%s]%s[]" % [pending_color, _escape_bbcode(suffix)])
	return "[curspull pull=0.18]%s[]" % "".join(parts)


func _set_dialogue_text(label: RichTextLabel, value: String) -> void:
	if value.is_empty():
		_set_richer_bbcode(label, "")
		return
	_set_richer_bbcode(label, "[curspull pull=0.12]%s[]" % _escape_bbcode(_locale.translate(value)))


func _set_richer_bbcode(label: RichTextLabel, value: String) -> void:
	label.call("set_bbcode", value)


func _install_rich_text_effect(label: RichTextLabel, effect_name: String) -> void:
	label.call("_install_effect", effect_name)


func _escape_bbcode(value: String) -> String:
	# 先把左括号替换成不含括号的哨兵,避免替换级联("[" 变成 "[lb[rb]")。
	var sentinel := String.chr(1)
	return value.replace("[", sentinel).replace("]", "[rb]").replace(sentinel, "[lb]")


func _on_reality_choice_selected(choice_id: String) -> void:
	if game.select_typed_reality_choice(choice_id):
		_refresh_reality_hud_in_run()
		_sync_audio_state(false)


func _on_reality_continue_pressed() -> void:
	if str(_reality_conversation_snapshot().get("phase", "")) == "result" and game.continue_typed_reality_conversation():
		_localize_active_conversation()
		_refresh_reality_hud_in_run()
		_sync_audio_state(false)
		return
	_exit_reality_interaction()


## While the player types a line, and for a whole linear conversation, every key but Escape stays in the
## conversation, so typing F or Tab neither leaves it nor raises the phone.
func _conversation_takes_keys(event: InputEvent) -> bool:
	if not event is InputEventKey or (event as InputEventKey).keycode == KEY_ESCAPE or not _reality_interaction_is_active():
		return false
	return _conversation_phase() == "typing" or str(_reality_conversation_snapshot().get("mode", "")) == ChapterOneProgressScript.LINEAR_CONVERSATION_MODE


func _conversation_phase() -> String:
	return str(_reality_conversation_snapshot().get("phase", ""))


## A linear conversation's reply plays out by itself: once it was read the next turn follows, and after the last
## one the conversation ends. Open settings holds it.
func _advance_linear_reply(delta: float) -> void:
	if not _reply_clock.is_running():
		return
	if not _reality_interaction_is_active() or _conversation_phase() != "result":
		_reply_clock.cancel()
		return
	if not _reply_clock.advance(delta, _model_is_on(PropertyKeysScript.SETTINGS_OPEN)):
		return
	if game.continue_typed_reality_conversation():
		_localize_active_conversation()
		_refresh_reality_hud_in_run()
		_sync_audio_state(false)
	else:
		_exit_reality_interaction()


func _advance_typed_reality_character() -> bool:
	if not _reality_interaction_is_active():
		return false
	var result: Dictionary = game.advance_typed_reality_character()
	if not bool(result.get("advanced", false)):
		return false
	if bool(result.get("completed", false)) and game.conversation_mode == ChapterOneProgressScript.LINEAR_CONVERSATION_MODE:
		_reply_clock.begin(game.conversation_feedback)
	_refresh_reality_hud_in_run()
	_sync_audio_state(false)
	if str(_reality_conversation_snapshot().get("actor_type", "")) == "doll" and _reality_scene_adapter != null:
		_reality_scene_adapter.sync_world_state(_reality_scene_deps())
	return true


func _update_visibility() -> void:
	_update_phone_shell_visibility()
	_update_world_for_phone_view()
	var in_phone := _phone_view_is_down()
	var show_play := _session_shows_play_chrome()
	if _camera_session != null and _camera_session.hand_xray_overlay != null:
		_camera_session.hand_xray_overlay.visible = _camera_session.enabled and show_play and not in_phone
	if _settings_window != null:
		_settings_window.visible = _model_is_on(PropertyKeysScript.SETTINGS_OPEN) and show_play
	if _desk_log != null:
		# It was the status line under the full-screen phone; with the phone docked over the live room the old
		# version kept it hidden, so no line floats over the world.
		_desk_log.visible = false
	_sync_own_picture()
	if _apple_hud_panel != null:
		# The left HUD rail is retired (old version hid it once settings moved to Esc / F10): it and its reveal
		# strip stay hidden in play. The class is kept.
		_apple_hud_panel.set_shown(show_play and not HUD_RAIL_RETIRED)
	_update_reality_hud_visibility()
	_layout_hud_rail()


func _ending_screen_control() -> Control:
	if _ui_root == null:
		return null
	return _ui_root.get_node_or_null("EndingScreen") as Control


func _update_reality_hud_visibility() -> void:
	if not _session_shows_play_chrome():
		if _world_prompt != null:
			_world_prompt.visible = false
		if _reality_conversation_panel != null:
			_reality_conversation_panel.set_shown(false)
		if _crt_terminal_panel != null:
			_crt_terminal_panel.set_shown(false)
		return
	var hud := _reality_hud_snapshot()
	var in_phone := str(hud.get("view_state", "phone_down")) == "phone_down"
	var interaction_active := bool(hud.get("interaction_active", false))
	if _world_prompt != null:
		var nearby_kind := str((hud.get("nearby", {}) as Dictionary).get("kind", "none"))
		_world_prompt.visible = (not in_phone) and (not interaction_active) and nearby_kind != "none"
	var terminal_open := _terminal_is_open()
	var interaction_visible := (not in_phone) and interaction_active and not _reality_transition_playing() and not terminal_open and not _crt_focus_playing()
	if _reality_conversation_panel != null:
		_reality_conversation_panel.set_shown(interaction_visible)
	if _crt_terminal_panel != null:
		_crt_terminal_panel.set_shown(terminal_open)


func _phone_view_is_down() -> bool:
	return str(_phone_shell_snapshot().get("view_state", "phone_down")) == "phone_down"


func _update_phone_shell_visibility() -> void:
	var dock_shown := _phone_dock_available()
	if _phone_dock != null and is_instance_valid(_phone_dock):
		_phone_dock.set_shown(dock_shown)
	# The phone shows one app at a time inside its screen: the one in front. The dock shows and hides the pages; the
	# apps watch their models only while they are that page.
	var front := game.active_app_window if dock_shown and _phone_view_is_down() and game != null else ""
	if _social_feed_panel != null:
		_social_feed_panel.update_visibility(front == "social", front == "social")
	if _notebook_app_panel != null and is_instance_valid(_notebook_app_panel):
		_notebook_app_panel.set_shown(front == "notebook")


## The docked phone (body and edge tab) may show: the play chrome is up, the phone is owned and not locked, and
## nothing stands in front of it (settings open, a conversation), as the old version hid it then.
func _phone_dock_available() -> bool:
	return (
		_session_shows_play_chrome()
		and not _phone_locked()
		and not _model_is_on(PropertyKeysScript.SETTINGS_OPEN)
		and (_phone_view_is_down() or not _reality_interaction_is_active())
	)


func _update_world_for_phone_view() -> void:
	# The room stays visible and lit behind the docked phone (the old version never hid the world for it).
	if _reality_scene_adapter != null:
		_reality_scene_adapter.set_street_shown(true)
	# The room's F prompt is no longer covered by a picture: it hides itself while the phone is up.
	_update_reality_hud_visibility()
	# The frame around the world does not change when the phone slides in, as in the old version.
	if _cinematic_bars != null:
		_cinematic_bars.set_bars_visible(_session_shows_play_chrome())


func _animate_world(delta: float) -> void:
	if not _game_started:
		if _camera != null:
			_camera.position = _camera.position.lerp(Vector3(0.0, 1.54, 2.55), minf(1.0, delta * 3.0))
			_camera.rotation_degrees = _camera.rotation_degrees.lerp(Vector3(-18.0, 0.0, 0.0), minf(1.0, delta * 3.0))
		_animate_vhs(delta)
		return
	if _sight_is_filmed():
		# Floor two moves the camera itself, and has the look from the adapter.
		return
	var camera_target_pos := Vector3(0.0, 1.45, 2.2)
	var camera_target_rot := Vector3(-54.0, 0.0, 0.0)
	var look_pose: Dictionary = _reality_scene_adapter.pose() if _reality_scene_adapter != null else {}
	# The view stays at the player's eyes with the phone up too: the phone is docked over the live room.
	if bool(look_pose.get("has_player", false)):
		var feet: Vector3 = look_pose.get("player_position", Vector3.ZERO)
		camera_target_pos = _eye_place(feet)
		# Inside the CRT's screen the view pushes in to its glass.
		if look_pose.has("view_position"):
			camera_target_pos = look_pose["view_position"]
		camera_target_rot = Vector3(float(look_pose.get("pitch", 0.0)), float(look_pose.get("yaw", 0.0)), 0.0)
	var camera_lerp := minf(1.0, delta * (7.0 if str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" else 5.0))
	_camera.position = _camera.position.lerp(camera_target_pos, camera_lerp)
	var current_rotation := _camera.rotation_degrees
	current_rotation.x = lerpf(current_rotation.x - _walk_turn.x - _shake_turn.x, camera_target_rot.x, camera_lerp)
	current_rotation.y = rad_to_deg(lerp_angle(deg_to_rad(current_rotation.y - _walk_swing - _shake_turn.y), deg_to_rad(camera_target_rot.y), camera_lerp))
	current_rotation.z = lerpf(current_rotation.z - _walk_turn.y - _shake_turn.z, _words.roll() if _words != null else 0.0, camera_lerp)
	# The walking shake lies over the view, outside what trails the player, so it neither lags nor builds up.
	var sway_lerp := 1.0 - exp(-WALK_SWAY_FOLLOW * delta)
	MotionBlurScript.frame_seconds = delta
	_walk_turn = _walk_turn.lerp(look_pose.get("sway_turn", Vector2.ZERO), sway_lerp)
	_walk_swing = lerpf(_walk_swing, float(look_pose.get("sway_swing", 0.0)), sway_lerp)
	_walk_offset = _walk_offset.lerp(look_pose.get("sway_offset", Vector2.ZERO), sway_lerp)
	# The dream's own shaking lies over that as it is.
	_shake_turn = look_pose.get("shake_turn", Vector3.ZERO)
	var offset: Vector2 = _walk_offset + (look_pose.get("shake_offset", Vector2.ZERO) as Vector2)
	_camera.h_offset = offset.x
	_camera.v_offset = offset.y
	_camera.rotation_degrees = current_rotation + Vector3(_walk_turn.x, _walk_swing, _walk_turn.y) + _shake_turn
	# Round one's CRT focus cinematic narrows the view and, while the room is isolated, sees only the CRT's layer.
	_camera.fov = _words.lens(float(look_pose.get("fov", 58.0))) if _words != null else float(look_pose.get("fov", 58.0))
	_camera.cull_mask = int(look_pose.get("cull_mask", CAMERA_CULL_ALL))
	if str(_phone_shell_snapshot().get("view_state", "")) == "npc_up" and bool(look_pose.get("has_player", false)):
		_reality_scene_adapter.update_authored_events(delta, -_camera.global_basis.z)
	_animate_vhs(delta)


func _animate_vhs(_delta: float) -> void:
	if _vhs_overlay == null or not _vhs_enabled:
		return
	if _in_dream():
		# The dream is nobody's pollution: the tape runs as it does on a clean run.
		_vhs_overlay.configure(VhsOverlayScript.DEFAULT_INTENSITY, 0.0)
		return
	var snapshot := _pollution_stage_snapshot()
	_vhs_overlay.configure(
		float(snapshot.get("vhs_intensity", 0.58)),
		float(snapshot.get("vhs_pollution", 0.0))
	)


func _viewport_size() -> Vector2:
	if get_viewport() != null:
		return get_viewport().get_visible_rect().size
	return Vector2(
		float(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)),
		float(ProjectSettings.get_setting("display/window/size/viewport_height", 900))
	)


func _load_runtime_texture(path: String) -> Texture2D:
	return _textures.load_texture(path)


func _close_app_window(app_id: String) -> void:
	game.close_app_window(app_id)
	_write_feedback_text("关闭 %s 窗口。" % app_id)
	_present_app_window_closed(app_id)


## The window model is already closed; shut the social post with it and repaint the shell.
func _present_app_window_closed(app_id: String) -> void:
	if app_id == "social" and _social_feed_panel != null:
		_social_feed_panel.close_detail()
	_refresh_phone_shell()


## The phone's home bar: every app is put away and the home shows again (the old phone's home control).
func _phone_go_home() -> void:
	if game == null or not _phone_view_is_down():
		return
	game.go_phone_home()
	if _social_feed_panel != null:
		_social_feed_panel.close_detail()
	_write_feedback_text("回到手机主页。")
	_refresh_phone_shell()


func _open_phone_launcher() -> void:
	game.set_view_state("phone_down")
	_set_reality_mouse_look(false)
	_write_feedback_text("展开手机主页。")
	_refresh_phone_shell()
	_update_world_for_phone_view()


func _ensure_window_manager() -> void:
	if _window_manager != null:
		return
	_window_manager = DraggableWindowManagerScript.new()
	_window_manager.name = "DraggableWindowManager"
	add_child(_window_manager)
	_window_manager.set_clamp_bounds(
		-1.0e6,
		DraggableWindowManager.DEFAULT_VISIBLE_EDGE,
		DraggableWindowManager.DEFAULT_BOTTOM_INSET
	)
	_bind_window_manager()
	_sync_window_manager_enabled()


## Binds this host's window manager as a service so panels can register their own drag handles.
## A manager left by an earlier host is replaced, like the UI theme.
func _bind_window_manager() -> void:
	_rebind_service(ServiceKeysScript.WINDOW_MANAGER, _window_manager)


func _sync_window_manager_enabled() -> void:
	if _window_manager != null:
		_window_manager.enabled = _world_hotkeys_installed
	_sync_edge_drawer_enabled()


func _move_window_for_test(window_id: String, delta: Vector2) -> bool:
	_ensure_window_manager()
	return _window_manager.move_window(window_id, delta)


func _window_position_for_test(window_id: String) -> Vector2:
	_ensure_window_manager()
	return _window_manager.get_window_position(window_id)


func _find_control_by_name(node: Node, node_name: String) -> Control:
	if node == null:
		return null
	if node.name == node_name and node is Control:
		return node as Control
	for child in node.get_children():
		var found := _find_control_by_name(child, node_name)
		if found != null:
			return found
	return null


func _apply_world_theme() -> void:
	if _reality_scene_adapter != null:
		_reality_scene_adapter.apply_palette(_ui_theme_helper.active_palette())


func _apply_ui_theme(node: Node = null) -> void:
	if node == null:
		node = _ui_root
	if node == null:
		return
	_ui_theme_helper.apply_ui_theme(node)


func _bind_narrative_director() -> void:
	_ensure_narrative_director()
	_narrative_director.apply_deps(_narrative_overlay_deps())


func _capture_frozen_frame_texture() -> Texture2D:
	var viewport := get_viewport()
	if viewport == null or DisplayServer.get_name().to_lower() == "headless":
		return null
	var viewport_texture := viewport.get_texture()
	if viewport_texture == null:
		return null
	var frozen_image := viewport_texture.get_image()
	if frozen_image == null or frozen_image.is_empty():
		return null
	return ImageTexture.create_from_image(frozen_image)


func session_mode() -> String:
	_ensure_flow_manager()
	return _flow.current_id()


func has_session_state(id: String) -> bool:
	_ensure_flow_manager()
	return _flow.has(id)


func _session_is_in_run() -> bool:
	return session_mode() in ["prologue", "gameplay", "narrative", "ending"]


func _session_shows_play_chrome() -> bool:
	return _play_screen_installed


func session_screen_set() -> PackedStringArray:
	_ensure_flow_manager()
	var state: FlowState = _flow.current_state()
	if state != null and state.has_method("screen_set"):
		return state.screen_set()
	return PackedStringArray()


func _ensure_flow_manager() -> void:
	if _flow != null:
		return
	_flow = FlowManagerScript.new()
	_flow.register(MainMenuFlowStateScript.new(self))
	_flow.register(PrologueFlowStateScript.new(self))
	_flow.register(GameplayFlowStateScript.new(self))
	_flow.register(NarrativeFlowStateScript.new(self))
	_flow.register(EndingFlowStateScript.new(self))


func _request_session_mode(id: String) -> bool:
	_ensure_flow_manager()
	if _flow.current_id() == id:
		return true
	var changed := _flow.transition_to(id)
	if changed:
		_sync_window_manager_enabled()
	return changed


## The tower's ending, or the demo's end once the light has covered the screen.
func _ending_is_unlocked() -> bool:
	return game != null and (game.ending_unlocked or (_demo_ended() and not _reality_transition_playing()))


func _demo_ended() -> bool:
	return game != null and ChapterOneProgressScript.demo_ended(game.chapter_one_progress)


## The progress check after a valid interaction can unlock the ending; the host asks right after it ran.
func _present_ending_if_unlocked() -> bool:
	if not _session_is_in_run() or not _request_ending_if_unlocked():
		return false
	_refresh_ending()
	return true


func _request_ending_if_unlocked() -> bool:
	if not _ending_is_unlocked():
		return false
	_request_session_mode("ending")
	return true


func _complete_narrative_beat(exit_mode: String) -> void:
	_sync_audio_state(false)
	if exit_mode == "ending":
		_request_session_mode("ending")
		_refresh_ending()
		return
	if exit_mode == "gameplay":
		_request_session_mode("gameplay")
	_refresh_play_surfaces()


func _render_ending() -> void:
	if _canvas == null:
		_build_world(not _ending_is_unlocked())
	if _demo_ended():
		_mount_demo_end()
		return
	_ensure_ending_screen_panel()
	_ending_screen_panel.mount(_ui_root, _ending_screen_mount_deps())
	_ending_screen_panel.render()


func _mount_demo_end() -> void:
	if _demo_end_panel != null and is_instance_valid(_demo_end_panel) and _demo_end_panel.get_parent() == _ui_root:
		return
	_unmount_demo_end()
	_set_reality_mouse_look(false)
	_demo_end_panel = DemoEndScene.instantiate() as DemoEndPanel
	_ui_root.add_child(_demo_end_panel)


func _unmount_demo_end() -> void:
	if _demo_end_panel != null and is_instance_valid(_demo_end_panel):
		_demo_end_panel.get_parent().remove_child(_demo_end_panel)
		_demo_end_panel.queue_free()
	_demo_end_panel = null


func _ensure_ending_screen_panel() -> void:
	if _ending_screen_panel != null and is_instance_valid(_ending_screen_panel):
		return
	_ending_screen_panel = EndingScreenPanelScript.new()
	_ending_screen_panel.name = "EndingScreenPanel"
	add_child(_ending_screen_panel)


func _ending_screen_mount_deps() -> Dictionary:
	return {
		"translate": func(text: String) -> String: return _locale.translate(text),
		"set_localized_property": _ui_theme_helper.set_localized_property,
		"refresh_localized": _ui_theme_helper.refresh_localized_ui,
		"epilogue_lines": func() -> Array: return NarrativeSessionCatalogScript.epilogue_lines(_locale.current_locale),
		"language_choices": func() -> Array: return game.get_ending_language_choices(_locale.current_locale),
		"language_output": func() -> String: return game.get_ending_language_output(_locale.current_locale),
		"relationship_residue": func() -> int: return game.relationship_residue,
		"relationship_state_label": func() -> String: return game.get_relationship_state_label(),
	}


func _on_ending_language_selected(choice_id: String) -> void:
	game.choose_ending_language(choice_id)


## A locked app's icon does nothing.
func _on_app_pressed(app_id: String) -> void:
	if not game.is_app_unlocked(app_id):
		return
	game.set_view_state("phone_down")
	_set_reality_mouse_look(false)
	game.set_active_app(app_id)
	_write_feedback_text("打开 %s。" % app_id)
	_refresh_phone_shell()
	_update_world_for_phone_view()


## ============ 自由造句台(多邻国式:tap 入句、tap 撤回、随时投稿)============

## 多邻国 U1 质感:圆角约为高度 1/4、浅底细描边、底部厚边模拟浮起阴影;
## 按下时下沉 2px(上边距+2/下边距-2,底厚边收薄);ghost 为凹陷灰。

func _commit_notebook_canvas_positions() -> void:
	if _notebook_app_panel == null or not is_instance_valid(_notebook_app_panel):
		return
	_notebook_app_panel.commit_canvas_positions()


func _composer_answer_target() -> Vector2:
	var answer_flow := _find_control_by_name(_ui_root, "ComposerAnswerFlow")
	if answer_flow != null and is_instance_valid(answer_flow):
		return LanguageMaterialScript.composer_answer_target(answer_flow)
	return _notebook_flight_target()


func _build_pickup_flight_layer() -> void:
	_pickup_flight_layer = FlyToTargetLayer.new()
	_pickup_flight_layer.name = "PickupFlightLayer"
	_pickup_flight_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 低于闪回(100):闪回黑幕之下,仍在飞行的字不被其他覆盖层吞掉。
	_pickup_flight_layer.z_index = 97
	_ui_root.add_child(_pickup_flight_layer)
	_pickup_flight_layer.flight_landed.connect(_on_pickup_flight_landed)


## A pickup already shows through the models; the host presents it only when it changed more than the notebook.
func _present_pickup_outcome(outcome: ActionOutcomeScript) -> void:
	if _interaction_changed_the_run(outcome):
		_present_interaction_outcome(outcome)


## Whether a valid interaction left a flashback to play, a new floor or an open ending.
func _interaction_changed_the_run(outcome: ActionOutcomeScript) -> bool:
	return outcome.succeeded and (outcome.flashback or outcome.floor_changed or _ending_is_unlocked())


func _present_submit_outcome(outcome: ActionOutcomeScript) -> void:
	if outcome.succeeded:
		_present_interaction_outcome(outcome)


func _on_pickup_flight_landed(_unit: String) -> void:
	GameEventBusScript.raise_event(GameEventsScript.SFX_REQUESTED, {GameEventsScript.KEY_CUE: GameEventsScript.CUE_PICKUP_LAND})
	GameEventBusScript.raise_event(GameEventsScript.SFX_REQUESTED, {GameEventsScript.KEY_CUE: GameEventsScript.CUE_NOTEBOOK_HINGE})
	_squash_notebook_window()


func _notebook_window_control() -> Control:
	var window := _app_windows.get("notebook") as Control
	if window != null and is_instance_valid(window):
		return window
	return null


## A picked-up word flies into the notebook when it is in front; otherwise to the docked phone's home bar, the way
## back to it (old phone).
func _notebook_flight_target() -> Vector2:
	var window := _notebook_window_control()
	if window != null and window.is_visible_in_tree():
		return LanguageMaterialScript.notebook_flight_target(window)
	if _phone_dock != null and is_instance_valid(_phone_dock) and _phone_dock.get_body() != null and _phone_dock.get_body().is_visible_in_tree():
		return _phone_dock.home_point()
	return LanguageMaterialScript.notebook_flight_target(null)


func _squash_notebook_window() -> void:
	var window := _notebook_window_control()
	if window == null or not window.is_visible_in_tree():
		return
	if _notebook_squash_tween != null and _notebook_squash_tween.is_valid():
		_notebook_squash_tween.kill()
	window.pivot_offset = window.size * 0.5
	window.scale = Vector2.ONE
	_notebook_squash_tween = create_tween()
	_notebook_squash_tween.tween_property(window, "scale", Vector2(1.05, 0.96), 0.07).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_notebook_squash_tween.tween_property(window, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _write_feedback_text(text: String) -> void:
	GameModelsScript.write_feedback(text)


## A valid interaction completed. A flashback it crossed plays as a narrative beat; otherwise the host presents the
## new floor or the ending the progress check left.
func _present_interaction_outcome(outcome: ActionOutcomeScript) -> void:
	var settlement := outcome.settlement()
	if settlement.is_empty():
		_present_progress()
		return
	_refresh_play_surfaces()
	_sync_audio_state(false)
	_bind_narrative_director()
	_narrative_director.play_beat(settlement, _ending_is_unlocked())


## Shows the ending when the progress check unlocked it; otherwise redraws the play surfaces, which rebuild the floor
## when it moved.
func _present_progress() -> void:
	_sync_audio_state(false)
	if _present_ending_if_unlocked():
		return
	_refresh_play_surfaces()


func _day_plan() -> Dictionary:
	var current_day := 1 if game == null else game.day
	return SocialFeedCatalogScript.day_plan_for_day(current_day)


func _corrupt(text: String) -> String:
	return _social_feed_source().corrupt_text(text)


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
