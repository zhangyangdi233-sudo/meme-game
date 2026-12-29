@tool
class_name ChapterDebugPanel
extends PaletteSceneRoot
## Debug-build panel F9 shows during a run: the chapter's phase, basement round and exit, and one button per round
## that asks the host to jump there, one for the dream before the elevator to floor two, and whether the next elevator ride
## reveals the hidden floor's button; on floor two one button per place of it. A jump is a request like any other UI intent;
## the host changes the run.

const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const PropertyWatchScript = preload("res://scripts/game/property_watch.gd")
const ChapterOneProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const GameUiThemeScript = preload("res://scripts/ui/game_ui_theme.gd")
const UiIntentsScript = preload("res://scripts/ui_intents.gd")

## The places of floor two (`FloorTwoWay.PLACES`), as they are called here.
const FLOOR_TWO_PLACES := {
	"lobby": "前室", "crooked": "歪走廊", "narrow": "窄走廊", "stretched": "变长的客房", "road": "消失的路", "upside": "倒过来的走廊",
	"maze": "大迷宫", "first_wall": "挡路的墙", "sunk": "沉下去的门", "giant": "巨大的客房", "second_wall": "两道墙", "doors": "一整排门", "turning": "转动的走廊", "exit": "出口大厅", "church": "教堂",
}
## How much taller the panel is with them (pixels).
const FLOOR_TWO_TALL := 250.0

var _floor_two: VBoxContainer
var _watch: PropertyWatchScript = PropertyWatchScript.new(self, {
	PropertyKeysScript.CHAPTER_ONE_PROGRESS: _on_progress,
})


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	for round_number in range(1, ChapterOneProgressScript.BASEMENT_ROUND_COUNT + 1):
		var button := get_node_or_null("%%ChapterDebugRound%dButton" % round_number) as BaseButton
		if button != null:
			button.pressed.connect(_request_round.bind(round_number))
	var dream := get_node_or_null("%ChapterDebugDreamButton") as BaseButton
	if dream != null:
		dream.pressed.connect(GameEventBus.raise.bind(UiIntentsScript.DREAM_JUMP_REQUESTED))
	var hidden_floor := get_node_or_null("%ChapterDebugHiddenFloorToggle") as BaseButton
	if hidden_floor != null:
		hidden_floor.toggled.connect(_toggle_hidden_floor)
	_build_floor_two()
	_watch.start()
	var theme := GameUiThemeScript.bound()
	if theme != null:
		apply_palette(theme.active_palette())


func _request_round(round_number: int) -> void:
	GameEventBus.raise(UiIntentsScript.CHAPTER_ROUND_JUMP_REQUESTED, {UiIntentsScript.KEY_INDEX: round_number})


func _build_floor_two() -> void:
	_floor_two = VBoxContainer.new()
	_floor_two.visible = false
	var title := get_node("ChapterDebugStack/ChapterDebugJumpTitle").duplicate() as Label
	title.text = "跳到第二层的哪里"
	_floor_two.add_child(title)
	var places := GridContainer.new()
	places.columns = 2
	_floor_two.add_child(places)
	for place: String in FLOOR_TWO_PLACES:
		var button := Button.new()
		button.name = "ChapterDebugPlace_" + place
		button.text = FLOOR_TWO_PLACES[place]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_request_place.bind(place))
		places.add_child(button)
	get_node("ChapterDebugStack").add_child(_floor_two)


func _show_floor_two(shown: bool) -> void:
	if _floor_two.visible != shown:
		_floor_two.visible = shown
		offset_bottom += FLOOR_TWO_TALL if shown else -FLOOR_TWO_TALL


func _request_place(place: String) -> void:
	GameEventBus.raise(UiIntentsScript.FLOOR_TWO_JUMP_REQUESTED, {UiIntentsScript.KEY_PLACE: place})


func _toggle_hidden_floor(revealed: bool) -> void:
	GameEventBus.raise(UiIntentsScript.HIDDEN_FLOOR_PREVIEW_TOGGLED, {UiIntentsScript.KEY_ALLOWED: revealed})


func _on_progress(value: Variant) -> void:
	var status := get_node_or_null("%ChapterDebugStatus") as Label
	if status == null:
		return
	var progress := ChapterOneProgressScript.normalize(value)
	_show_floor_two(ChapterOneProgressScript.phase_of(progress) == ChapterOneProgressScript.PHASE_FLOOR_TWO)
	match ChapterOneProgressScript.phase_of(progress):
		ChapterOneProgressScript.PHASE_OPENING:
			status.text = "开场"
		ChapterOneProgressScript.PHASE_PASSAGE:
			var back_to := ChapterOneProgressScript.passage_round(progress)
			status.text = "白光门（通往第 %d 圈）" % back_to if back_to > 0 else "白光门（通往 %s）" % str(progress.get("passage_to", ""))
		ChapterOneProgressScript.PHASE_DEMO_END:
			status.text = "Demo 结束"
		ChapterOneProgressScript.PHASE_FLOOR_TWO:
			status.text = "第二层"
		ChapterOneProgressScript.PHASE_TOWER:
			status.text = "十字路口（第一章之后）"
		_:
			status.text = "地下室 第 %d / %d 轮\n出口：%s" % [
				ChapterOneProgressScript.round_of(progress),
				ChapterOneProgressScript.BASEMENT_ROUND_COUNT,
				"开" if ChapterOneProgressScript.exit_open(progress) else "关",
			]
