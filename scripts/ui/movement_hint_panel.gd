class_name MovementHintPanel
extends Control
## The opening's movement hint: grey, half see-through keycaps (W, S, A and D, Shift) on a dark backing once the
## player has stood still for ten seconds after the narration, until they walk. Standing still again brings it back.
## It mounts the Layout scene `scenes/ui/movement_hint.tscn`; the keycaps are Kenney's (assets/ui/input_prompts/SOURCE.md).
## While in the tree it watches the chapter progress, the language and whether settings is open. Reading the narration,
## open settings and every stage but the opening keep it away.

const ChapterOneProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const NarrativeSessionCatalogScript = preload("res://scripts/game/narrative_session_catalog.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const PropertyWatchScript = preload("res://scripts/game/property_watch.gd")

const STILL_SECONDS := 10.0
const FADE_IN_SECONDS := 1.2
const FADE_OUT_SECONDS := 0.35
const OPACITY := 0.72
const MOVES := ["reality_forward", "reality_back", "reality_left", "reality_right"]
## The catalog's word under each column of keys.
const WORDS := {"Forward": "forward", "Back": "back", "Sides": "sides", "Sprint": "sprint"}

var _waits := false
var _settings_open := false
var _still := 0.0
var _watch: PropertyWatchScript = PropertyWatchScript.new(self, {
	PropertyKeysScript.CHAPTER_ONE_PROGRESS: _on_progress,
	PropertyKeysScript.LOCALE: _on_locale,
	PropertyKeysScript.SETTINGS_OPEN: _on_settings_open,
})
@onready var _keys := $MovementHintKeys as Control


func _ready() -> void:
	_keys.modulate.a = 0.0
	_watch.start()


func _process(delta: float) -> void:
	advance(delta, _player_walks())


## Counts how long the player has stood still and fades the keys in or out.
func advance(delta: float, walks: bool) -> void:
	if _settings_open:
		return
	_still = 0.0 if walks or not _waits else _still + maxf(delta, 0.0)
	var target := OPACITY if is_hint_shown() else 0.0
	var seconds := FADE_IN_SECONDS if target > 0.0 else FADE_OUT_SECONDS
	_keys.modulate.a = move_toward(_keys.modulate.a, target, OPACITY * maxf(delta, 0.0) / seconds)


## The player has stood still long enough to be shown the keys.
func is_hint_shown() -> bool:
	return _waits and _still >= STILL_SECONDS


func _player_walks() -> bool:
	for action: String in MOVES:
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			return true
	return false


func _on_progress(value: Variant) -> void:
	var progress := ChapterOneProgressScript.normalize(value)
	_waits = (
		ChapterOneProgressScript.phase_of(progress) == ChapterOneProgressScript.PHASE_OPENING
		and not ChapterOneProgressScript.is_reading_narration(progress)
	)


func _on_locale(value: Variant) -> void:
	var font := LocaleFont.font(str(value))
	for column: String in WORDS:
		var word := _keys.get_node("Columns/%s/Word" % column) as Label
		word.text = NarrativeSessionCatalogScript.movement_hint(WORDS[column], str(value))
		word.add_theme_font_override("font", font)


func _on_settings_open(value: Variant) -> void:
	_settings_open = bool(value)
	if _keys != null:
		_keys.visible = not _settings_open
