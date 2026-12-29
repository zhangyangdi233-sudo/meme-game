class_name MemeGameState
extends RefCounted

## The phone's apps, in the order a closed foreground window falls back to.
## The apps that come with the phone. The map is not one of them: its icon shows on the phone, locked, and nothing in the demo unlocks it.
const PHONE_APPS := ["social", "notebook"]

const GameLocaleScript = preload("res://scripts/localization/game_locale.gd")
const PollutionPolicyScript = preload("res://scripts/game/pollution_policy.gd")
const PollutionStageScript = preload("res://scripts/world/pollution_stage.gd")
const LanguageCorruptionContentScript = preload("res://scripts/narrative/language_corruption_content.gd")
const LanguageBridgeScript = preload("res://scripts/narrative/language_bridge.gd")
const PickupCharPoolScript = preload("res://scripts/narrative/pickup_char_pool.gd")
const RuleEngineScript = preload("res://scripts/narrative/rule_engine.gd")
const RoomContentScript = preload("res://scripts/game/room_content.gd")
const RoomRulesScript = preload("res://scripts/game/room_rules.gd")
const EchoQuoteContentScript = preload("res://scripts/narrative/echo_quote_content.gd")
const NarrativeSessionCatalogScript = preload("res://scripts/game/narrative_session_catalog.gd")
const PropertyBootScript = preload("res://scripts/game/property_boot.gd")
const PropertyKeysScript = preload("res://scripts/property_keys.gd")
const ServiceKeysScript = preload("res://scripts/service_keys.gd")
const ServiceRegistryScript = preload("res://framework/service_registry.gd")
const ActionOutcomeScript = preload("res://scripts/game/action_outcome.gd")
const ChapterOneProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const HiddenItemsScript = preload("res://scripts/game/hidden_items.gd")
const MAX_TOWER_FLOOR := PropertyKeysScript.MAX_TOWER_FLOOR
const POLLUTION_FLOOR_THRESHOLDS := {1: 25, 2: 60, 3: 80}
const HISTORY_FIELD_NAMES := [
	"lineId", "originalSpeaker", "currentSpeaker", "originalText",
	"displayText", "revisionStage", "revisionMarkup",
]
const POLLUTION_FLASHBACK_THRESHOLD := 60
const LANGUAGE_RECIPE_SLOTS := [
	{"id": "subject", "label": "谁 / 什么", "placeholder": "放入主语", "accepted_role": "subject"},
	{"id": "action", "label": "发生了什么", "placeholder": "放入动作", "accepted_role": "action"},
	{"id": "object", "label": "对谁 / 在哪里", "placeholder": "放入落点", "accepted_role": "object"},
]
const REALITY_CORRUPTION_GLYPHS := ["■", "▦", "∴", "//", "□", "▧", "≠", "…"]
const PROTECTED_PUNCTUATION := ["，", "。", "！", "？", "；", "：", "、", "…", ",", ".", "!", "?", ";", ":", "\"", "'", "（", "）", "(", ")"]
## Version 6 dropped daily actions, funds and the day settlement. An older save is refused and the host starts a new run.
## What a basement NPC says when the player finished the conversation without posting this round.
const BASEMENT_NO_POST_LINE := "去电脑上拾字并投稿一句话，再回来告诉我。"
## What the NPC behind the door says once its help opened the exit door (#129; an AI draft for the planner).
const BASEMENT_HELPED_LINE := "我帮你离开这里。出口的门已经开了。"
## What a basement round's NPC says handing over its hidden item once helped (#130): the item's name, then its line.
const HIDDEN_ITEM_GIVEN_LINE := "这个给你：「%s」。%s"
const SAVE_DATA_VERSION := 6
## Run fields that still live on this object. Fields kept in models are saved from the PropertyKeys fact table instead.
const SAVE_FIELD_NAMES := [
	"exit_prompt_seen",
	"pollution_flashback_seen",
	"owned_meme_frame_ids",
	"claimed_doll_ids", "doll_choice_results",
	"collected_world_item_ids",
	"cover_watcher_seen_floors",
	"revealed_prerequisite_item_ids", "collected_prerequisite_item_ids", "key_clue_progress",
	"sentence_records",
	"last_clean_sentence", "last_polluted_sentence",
	"npc_understanding", "reality_phase", "relationship_residue", "last_relationship_residue_gain",
	"reality_dialogue_count",
]

var day: int:
	get:
		return _read_run_int(PropertyKeysScript.DAY)
	set(value):
		_write_run_field(PropertyKeysScript.DAY, value)
var pollution: int:
	get:
		return _read_pollution()
	set(value):
		_write_pollution(value)
var tower_floor: int:
	get:
		return _read_run_int(PropertyKeysScript.TOWER_FLOOR)
	set(value):
		_write_run_field(PropertyKeysScript.TOWER_FLOOR, value)
var ending_unlocked: bool:
	get:
		return _read_run_bool(PropertyKeysScript.ENDING_UNLOCKED)
	set(value):
		_write_run_field(PropertyKeysScript.ENDING_UNLOCKED, value)
var ending_language_choice: String:
	get:
		return _read_run_string(PropertyKeysScript.ENDING_LANGUAGE_CHOICE)
	set(value):
		_write_run_field(PropertyKeysScript.ENDING_LANGUAGE_CHOICE, value)
var ending_route: String:
	get:
		return _read_run_string(PropertyKeysScript.ENDING_ROUTE)
	set(value):
		_write_run_field(PropertyKeysScript.ENDING_ROUTE, value)
var formal_floor_three_complete: bool:
	get:
		return _read_run_bool(PropertyKeysScript.FORMAL_FLOOR_THREE_COMPLETE)
	set(value):
		_write_run_field(PropertyKeysScript.FORMAL_FLOOR_THREE_COMPLETE, value)
var pending_floor_transition: int:
	get:
		return _read_run_int(PropertyKeysScript.PENDING_FLOOR_TRANSITION)
	set(value):
		_write_run_field(PropertyKeysScript.PENDING_FLOOR_TRANSITION, value)
var exit_prompt_seen: bool = false
var pollution_flashback_seen: bool = false
## Set when pollution crosses the flashback threshold; the outcome of the interaction that crossed it takes it.
var pollution_flashback_pending: bool = false
## Legacy, waiting on floor three's redesign (#145 Q3): the flashback's doll and doctor predate it, so the demo never
## lets pollution trigger it. Its code and assets stay; the "a pollution threshold plays a beat" frame is to be reused
## once the new content and its place are decided. Not saved. Test seam: a test turns it on to drive the beat.
var pollution_flashback_enabled: bool = false

var view_state: String:
	get:
		return _read_run_string(PropertyKeysScript.VIEW_STATE)
	set(value):
		_write_run_field(PropertyKeysScript.VIEW_STATE, value)
var phone_open: bool:
	get:
		return _read_run_bool(PropertyKeysScript.PHONE_OPEN)
	set(value):
		_write_run_field(PropertyKeysScript.PHONE_OPEN, value)
var active_app: String:
	get:
		return _read_run_string(PropertyKeysScript.ACTIVE_APP)
	set(value):
		_write_run_field(PropertyKeysScript.ACTIVE_APP, value)
var active_app_window: String:
	get:
		return _read_run_string(PropertyKeysScript.ACTIVE_APP_WINDOW)
	set(value):
		_write_run_field(PropertyKeysScript.ACTIVE_APP_WINDOW, value)
var open_app_windows: Array:
	get:
		return _read_run_array(PropertyKeysScript.OPEN_APP_WINDOWS)

var notebook_tokens: Array:
	get:
		return _read_run_array(PropertyKeysScript.NOTEBOOK_TOKENS)
	set(value):
		_write_run_list(PropertyKeysScript.NOTEBOOK_TOKENS, value)
## Recipe slot id -> token id. A read is a copy.
var draft_slots: Dictionary:
	get:
		return _read_run_map(PropertyKeysScript.DRAFT_SLOTS)
	set(value):
		_write_run_map(PropertyKeysScript.DRAFT_SLOTS, value)
var completed_memes: Array:
	get:
		return _read_run_array(PropertyKeysScript.COMPLETED_MEMES)
	set(value):
		_write_run_list(PropertyKeysScript.COMPLETED_MEMES, value)
var owned_meme_frames: int:
	get:
		return _read_run_int(PropertyKeysScript.OWNED_MEME_FRAMES)
	set(value):
		_write_run_field(PropertyKeysScript.OWNED_MEME_FRAMES, value)
var owned_meme_frame_ids: Array[String] = []
var claimed_doll_ids: Array[String] = []
var doll_choice_results: Dictionary = {}
## Newest first. A read is a copy.
var published_memes: Array:
	get:
		return _read_run_array(PropertyKeysScript.PUBLISHED_MEMES)
	set(value):
		_write_run_list(PropertyKeysScript.PUBLISHED_MEMES, value)
## Newest first. A read is a copy; add through record_event().
var event_log: Array:
	get:
		return _read_run_array(PropertyKeysScript.EVENT_LOG)
	set(value):
		_write_run_list(PropertyKeysScript.EVENT_LOG, value)

var collected_world_item_ids: Array[String] = []
var cover_watcher_seen_floors: Array[int] = []
var revealed_prerequisite_item_ids: Array[String] = []
var collected_prerequisite_item_ids: Array[String] = []
var key_clue_progress: Dictionary = {}
var history_entries: Array:
	get:
		return _read_run_array(PropertyKeysScript.HISTORY_ENTRIES)

var sentence_records: Array = []
## Where the basement's rooms are read from. Test seam: the authored rooms unless a test hands in its own.
var room_data_path: String = RoomContentScript.ROOMS_PATH
## Read once per state; a test replaces it to change one setting.
var pollution_policy: Dictionary = PollutionPolicyScript.settings()
## The order this run's levels are played in: the demo's, unless the host plays another version (`play_levels`).
var level_order: Array = ChapterOneProgressScript.LEVEL_ORDER
var collected_char_units: Array:
	get:
		return _read_run_array(PropertyKeysScript.COLLECTED_CHAR_UNITS)
	set(value):
		_write_run_list(PropertyKeysScript.COLLECTED_CHAR_UNITS, value)
var char_canvas_positions: Dictionary:
	get:
		return _read_run_map(PropertyKeysScript.CHAR_CANVAS_POSITIONS)
## The sentence being composed, in order. A read is a copy.
var free_sentence_units: Array:
	get:
		return _read_run_array(PropertyKeysScript.FREE_SENTENCE_UNITS)
	set(value):
		_write_run_list(PropertyKeysScript.FREE_SENTENCE_UNITS, value)
## Rule key -> the sentence that set it. A read is a copy.
var world_rules: Dictionary:
	get:
		return _read_run_map(PropertyKeysScript.WORLD_RULES)
	set(value):
		_write_run_map(PropertyKeysScript.WORLD_RULES, value)
## What red posts polluted (`PollutionPolicy`). A read is a copy.
var polluted_words: Dictionary:
	get:
		return _read_run_map(PropertyKeysScript.POLLUTED_WORDS)
	set(value):
		_write_run_map(PropertyKeysScript.POLLUTED_WORDS, value)
## Chapter one's progress (`ChapterOneProgress`): the opening narration, the knock, the basement round. A read is a copy.
var chapter_one_progress: Dictionary:
	get:
		return ChapterOneProgressScript.normalize(_read_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS))
## The first-time typing hint was seen: the player typed a whole conversation line once.
var typing_hint_seen: bool:
	get:
		return _read_run_bool(PropertyKeysScript.TYPING_HINT_SEEN)
	set(value):
		_write_run_field(PropertyKeysScript.TYPING_HINT_SEEN, value)
## The run's seed (#114): the basement's run-to-run look, such as the exit table's vase or book. A new run draws one; a
## save made before it existed gets a fresh one when it loads, kept from its next save on.
var run_seed: int:
	get:
		return _read_run_int(PropertyKeysScript.RUN_SEED)
	set(value):
		_write_run_field(PropertyKeysScript.RUN_SEED, value)
## The player picked up the phone from the basement's table; until then it cannot be raised.
var phone_owned: bool:
	get:
		return _read_run_bool(PropertyKeysScript.PHONE_OWNED)
	set(value):
		_write_run_field(PropertyKeysScript.PHONE_OWNED, value)
## The run is in, or on its way out of, a passage it entered by the portal. Every basement round gives the portal back
## (planner, 2026-12-16); it was once a run before.
var portal_used: bool:
	get:
		return _read_run_bool(PropertyKeysScript.PORTAL_USED)
	set(value):
		_write_run_field(PropertyKeysScript.PORTAL_USED, value)
## The hidden items the run holds, each once, in the order given (`HiddenItems` ids). A read is a copy.
var hidden_items: Array:
	get:
		return _read_run_array(PropertyKeysScript.HIDDEN_ITEMS)
## Emida's words and what they have made of the level (`WordPlay.to_save`); empty in the demo. A read is a copy.
var words: Dictionary:
	get:
		return _read_run_map(PropertyKeysScript.WORDS)
	set(value):
		_write_run_map(PropertyKeysScript.WORDS, value)
## The phone apps this run can open: the ones that came with the phone. A read is a copy.
var unlocked_apps: Array:
	get:
		return _read_run_array(PropertyKeysScript.UNLOCKED_APPS)
var floor3_task_complete: bool:
	get:
		return _read_run_bool(PropertyKeysScript.FLOOR3_TASK_COMPLETE)
	set(value):
		_write_run_field(PropertyKeysScript.FLOOR3_TASK_COMPLETE, value)
var floor4_task_complete: bool:
	get:
		return _read_run_bool(PropertyKeysScript.FLOOR4_TASK_COMPLETE)
	set(value):
		_write_run_field(PropertyKeysScript.FLOOR4_TASK_COMPLETE, value)
var last_clean_sentence: String = ""
var last_polluted_sentence: String = ""
var npc_understanding: int = 100
var reality_phase: String = "npc_speaking"
var relationship_residue: int = 0
var last_relationship_residue_gain: int = 0
var reality_dialogue_count: int = 0
var conversation_phase: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_PHASE)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_PHASE, value)
var conversation_actor_id: String = ""
var conversation_actor_type: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_ACTOR_TYPE)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_ACTOR_TYPE, value)
var conversation_actor_label: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_ACTOR_LABEL)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_ACTOR_LABEL, value)
var conversation_prompt: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_PROMPT)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_PROMPT, value)
var conversation_result_line: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_RESULT_LINE)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_RESULT_LINE, value)
var conversation_choices: Array:
	get:
		return _read_run_array(PropertyKeysScript.CONVERSATION_CHOICES)
	set(value):
		_write_run_list(PropertyKeysScript.CONVERSATION_CHOICES, value)
var conversation_selected_choice_id: String = ""
var conversation_clean_sentence: String = ""
var conversation_revealed_units: Array:
	get:
		return _read_run_array(PropertyKeysScript.CONVERSATION_REVEALED_UNITS)
	set(value):
		_write_run_list(PropertyKeysScript.CONVERSATION_REVEALED_UNITS, value)
var conversation_reveal_index: int:
	get:
		return _read_run_int(PropertyKeysScript.CONVERSATION_REVEAL_INDEX)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_REVEAL_INDEX, value)
var conversation_attempts: int = 0
var conversation_understood: bool = false
var conversation_understanding_rolls: Array[int] = []
var conversation_feedback: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_FEEDBACK)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_FEEDBACK, value)
var conversation_locale: String = "zh"
var conversation_clean_units: Array[String] = []
var conversation_mode: String:
	get:
		return _read_run_string(PropertyKeysScript.CONVERSATION_MODE)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_MODE, value)
var conversation_world: String = "reality"
var conversation_turns: Array = []
var conversation_turn_index: int = 0
var conversation_history: Array = []
var conversation_can_continue: bool:
	get:
		return _read_run_bool(PropertyKeysScript.CONVERSATION_CAN_CONTINUE)
	set(value):
		_write_run_field(PropertyKeysScript.CONVERSATION_CAN_CONTINUE, value)
var conversation_completed: bool = false
var conversation_interrupted: bool = false
var conversation_interrupt_line: String = ""
## Whether this conversation already counted toward the dialogue count.
var conversation_counted: bool = false
var conversation_reward: Dictionary = {}


func new_run() -> void:
	PropertyBootScript.reset_run()
	run_seed = randi_range(1, 2147483646)
	exit_prompt_seen = false
	pollution_flashback_seen = false
	pollution_flashback_pending = false
	open_app_window(active_app_window)
	owned_meme_frame_ids = []
	claimed_doll_ids = []
	doll_choice_results = {}
	collected_world_item_ids = []
	cover_watcher_seen_floors = []
	revealed_prerequisite_item_ids = []
	collected_prerequisite_item_ids = []
	key_clue_progress = {}
	sentence_records = []
	last_clean_sentence = ""
	last_polluted_sentence = ""
	npc_understanding = 100
	reality_phase = "npc_speaking"
	relationship_residue = 0
	last_relationship_residue_gain = 0
	reality_dialogue_count = 0
	reset_typed_reality_conversation()


func _read_save_field(field_name: String) -> Variant:
	if PropertyKeysScript.is_run(field_name):
		var model: PropertyModel = _run_model(field_name)
		if model == null:
			return null
		return model.read()
	return get(field_name)


func _write_run_field(field_name: String, value: Variant) -> void:
	var model: ValuePropertyModel = _run_model(field_name) as ValuePropertyModel
	if model == null:
		return
	model.write(value)


func _read_pollution() -> int:
	var model: ValuePropertyModel = _pollution_model()
	if model == null:
		return 0
	return int(model.read())


func _write_pollution(value: int) -> void:
	var model: ValuePropertyModel = _pollution_model()
	if model == null:
		return
	model.write(value)


func _pollution_model() -> ValuePropertyModel:
	return _run_model(PropertyKeysScript.POLLUTION) as ValuePropertyModel


func _read_run_int(property_name: String) -> int:
	var model: ValuePropertyModel = _run_model(property_name) as ValuePropertyModel
	if model == null:
		return 0
	return int(model.read())


func _read_run_bool(property_name: String) -> bool:
	var model: ValuePropertyModel = _run_model(property_name) as ValuePropertyModel
	if model == null:
		return false
	return bool(model.read())


func _read_run_string(property_name: String) -> String:
	var model: ValuePropertyModel = _run_model(property_name) as ValuePropertyModel
	if model == null:
		return ""
	return str(model.read())


func _read_run_array(property_name: String) -> Array:
	var model: ListPropertyModel = _run_model(property_name) as ListPropertyModel
	if model == null:
		return []
	return model.read() as Array


func _write_run_list(property_name: String, items: Array) -> void:
	var model: ListPropertyModel = _run_model(property_name) as ListPropertyModel
	if model == null:
		return
	model.replace_all(items)


func _run_list(property_name: String) -> ListPropertyModel:
	return _run_model(property_name) as ListPropertyModel


func _read_run_map(property_name: String) -> Dictionary:
	var model: MapPropertyModel = _run_model(property_name) as MapPropertyModel
	if model == null:
		return {}
	return model.read() as Dictionary


func _write_run_map(property_name: String, entries: Dictionary) -> void:
	var model: MapPropertyModel = _run_model(property_name) as MapPropertyModel
	if model == null:
		return
	model.replace_all(entries)


## Adds the key or replaces what it holds.
func _put_run_map_entry(property_name: String, key: Variant, value: Variant) -> void:
	var model: MapPropertyModel = _run_model(property_name) as MapPropertyModel
	if model == null:
		return
	if (model.read() as Dictionary).has(key):
		model.replace(key, value)
	else:
		model.add(key, value)


## A save writes each run field back through its model. A list or map of the wrong shape is refused and keeps the reset value.
func _load_run_field(field_name: String, value: Variant) -> void:
	var model: PropertyModel = _run_model(field_name)
	if model is ListPropertyModel:
		if value is Array:
			(model as ListPropertyModel).replace_all(value)
		else:
			push_error("Save field '%s' is not a list and was skipped" % field_name)
		return
	if model is MapPropertyModel:
		if value is Dictionary:
			(model as MapPropertyModel).replace_all(value)
		else:
			push_error("Save field '%s' is not a map and was skipped" % field_name)
		return
	_write_run_field(field_name, value)


func _run_model(property_name: String) -> PropertyModel:
	PropertyBootScript.install()
	var manager: PropertyManager = ServiceRegistryScript.resolve(ServiceKeysScript.PROPERTY_MANAGER) as PropertyManager
	if manager == null:
		return null
	return manager.model(property_name)


func to_save_data() -> Dictionary:
	var state_data := {}
	for field_name in _save_field_names():
		var value: Variant = _read_save_field(field_name)
		state_data[field_name] = value.duplicate(true) if value is Array or value is Dictionary else value
	return {
		"version": SAVE_DATA_VERSION,
		"state": state_data,
	}


## Every saved run model, then the fields this object still holds.
func _save_field_names() -> Array[String]:
	var names: Array[String] = []
	names.append_array(PropertyKeysScript.names_saved_as(PropertyKeysScript.SAVED_WITH_RUN))
	for field_name in SAVE_FIELD_NAMES:
		names.append(str(field_name))
	return names


func load_save_data(save_data: Dictionary) -> bool:
	if int(save_data.get("version", -1)) != SAVE_DATA_VERSION:
		return false
	var state_data: Variant = save_data.get("state", {})
	if not state_data is Dictionary:
		return false
	new_run()
	for field_name in _save_field_names():
		if not state_data.has(field_name):
			continue
		var value: Variant = state_data[field_name]
		if PropertyKeysScript.is_run(field_name):
			_load_run_field(field_name, value)
			continue
		set(field_name, value.duplicate(true) if value is Array or value is Dictionary else value)
	pollution = clampi(pollution, 0, 100)
	# A save made before chapter one existed was already on the tower street.
	if state_data.has(PropertyKeysScript.CHAPTER_ONE_PROGRESS):
		_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, chapter_one_progress)
	else:
		_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, ChapterOneProgressScript.tower())
	var normalized_watcher_floors: Array[int] = []
	for floor_value in cover_watcher_seen_floors:
		var floor_number := clampi(int(floor_value), 1, MAX_TOWER_FLOOR)
		if floor_number not in normalized_watcher_floors:
			normalized_watcher_floors.append(floor_number)
	cover_watcher_seen_floors = normalized_watcher_floors
	_normalize_doll_state()
	_normalize_notebook_tokens()
	_drop_retired_apps()
	_normalize_phone(state_data)
	if ChapterOneProgressScript.round_of(chapter_one_progress) > 0:
		# A save from when the portal was once a run.
		portal_used = false
	_normalize_hidden_items()
	if view_state != "phone_down" and view_state != "npc_up":
		view_state = "phone_down"
	if view_state == "npc_up":
		phone_open = false
		active_app_window = ""
	else:
		_bring_active_app_forward()
	reset_typed_reality_conversation()
	# 读档防御:规则已活而任务旗标缺失的异常档,按当前楼层重扫一次锁存。
	_latch_ultimate_tasks_for_current_floor()
	return true


## Past the basement the run has the phone. A save made before the phone was a thing to pick up gets what its chapter
## progress earned, and whatever apps a save names the phone comes with its own. A run without the phone looks at the room.
func _normalize_phone(state_data: Dictionary) -> void:
	var progress := chapter_one_progress
	var past_basement := ChapterOneProgressScript.past_basement(progress)
	if past_basement or not state_data.has(PropertyKeysScript.PHONE_OWNED):
		phone_owned = phone_owned or ChapterOneProgressScript.phone_earned(progress)
	_grant_phone_apps()
	if not phone_owned:
		view_state = "npc_up"


func _normalize_notebook_tokens() -> void:
	var normalized_tokens: Array = []
	var saved_tokens := notebook_tokens
	for token_index in saved_tokens.size():
		var token_value: Variant = saved_tokens[token_index]
		if token_value is Dictionary:
			var token: Dictionary = (token_value as Dictionary).duplicate(true)
			if not token.get("grammar_roles", null) is Array or (token.get("grammar_roles", []) as Array).is_empty():
				token["grammar_roles"] = [str(LANGUAGE_RECIPE_SLOTS[token_index % LANGUAGE_RECIPE_SLOTS.size()].get("accepted_role", "subject"))]
			if str(token.get("lexeme_id", "")).is_empty():
				token["lexeme_id"] = str(token.get("id", "token-%d" % token_index))
			normalized_tokens.append(LanguageBridgeScript.normalized_token(token))
	notebook_tokens = normalized_tokens


func _normalize_doll_state() -> void:
	var known_doll_ids: Array[String] = LanguageCorruptionContentScript.get_doll_ids()
	var normalized_claims: Array[String] = []
	for doll_id in claimed_doll_ids:
		var normalized_id := str(doll_id)
		if normalized_id in known_doll_ids and normalized_id not in normalized_claims:
			normalized_claims.append(normalized_id)
	claimed_doll_ids = normalized_claims

	var normalized_results := {}
	for doll_id in claimed_doll_ids:
		var result: Variant = doll_choice_results.get(doll_id, {})
		if not result is Dictionary:
			continue
		var encounter: Dictionary = LanguageCorruptionContentScript.get_doll_encounter_by_id(doll_id)
		var choice_id := str((result as Dictionary).get("choice_id", ""))
		var choice: Dictionary = _doll_choice_by_id(encounter, choice_id)
		if choice.is_empty():
			continue
		normalized_results[doll_id] = {
			"choice_id": choice_id,
			"day": maxi(1, int((result as Dictionary).get("day", 1))),
			"floor": clampi(int((result as Dictionary).get("floor", 1)), 1, 3),
		}
	doll_choice_results = normalized_results

	var normalized_frame_ids: Array[String] = []
	for frame_id in owned_meme_frame_ids:
		var normalized_id := str(frame_id).strip_edges()
		if not normalized_id.is_empty():
			normalized_frame_ids.append(normalized_id)
	owned_meme_frame_ids = normalized_frame_ids
	owned_meme_frames = maxi(0, owned_meme_frames)
	while owned_meme_frame_ids.size() < owned_meme_frames:
		owned_meme_frame_ids.append("legacy_frame_%d" % (owned_meme_frame_ids.size() + 1))
	if owned_meme_frame_ids.size() > owned_meme_frames:
		owned_meme_frames = owned_meme_frame_ids.size()


func set_phone_open(value: bool) -> void:
	phone_open = value
	if not value:
		active_app_window = ""


## Raising the phone needs the phone; it brings the last app to the front only once that app is unlocked.
func set_view_state(value: String) -> bool:
	if value != "phone_down" and value != "npc_up":
		return false
	if value == "phone_down" and not phone_owned:
		return false
	if view_state == value:
		return true
	view_state = value
	if view_state == "phone_down":
		phone_open = true
		_bring_active_app_forward()
	else:
		phone_open = false
		active_app_window = ""
		reset_reality_phase()
	return true


## Shows the next opening line, or completes the narration after the last one. False when nothing moved.
func advance_opening_narration() -> bool:
	return _step_chapter_one(ChapterOneProgressScript.advance_narration(chapter_one_progress))


## The opening knock played to its end. False before its line or once it was heard.
func complete_opening_knock() -> bool:
	return _step_chapter_one(ChapterOneProgressScript.complete_knock(chapter_one_progress))


## The white door opens into the basement once the narration is read and the knock heard.
func open_opening_door() -> bool:
	return _step_chapter_one(ChapterOneProgressScript.open_door(chapter_one_progress))


## The run is played in the version of the game whose levels come in `order`; a save made in another one goes on where this
## one does (`ChapterOneProgress.in_order`).
func play_levels(order: Array) -> void:
	level_order = order
	_step_chapter_one(ChapterOneProgressScript.in_order(chapter_one_progress, order))


## The player left the basement round by `exit_object`, one of the objects its escapes made the exit: the next round, or
## after the last the passage into the dream, which is walked with the phone and its apps. False for any other object.
func leave_basement_round(exit_object: String) -> bool:
	if not _step_chapter_one(ChapterOneProgressScript.leave_round(chapter_one_progress, exit_object, level_order)):
		return false
	_forget_room_rules()
	if ChapterOneProgressScript.past_basement(chapter_one_progress):
		_hand_over_earned_phone()
	return true


## The player walked into the portal they fixed in the basement round: the round is left for the white door's passage,
## which leads to the next round (after the last, on as its own passage does) and gives the portal back there. False in a
## passage already entered by it, outside the basement and in a round the X-ray does not work in.
func leave_basement_round_by_portal() -> bool:
	if portal_used or not basement_xray_works():
		return false
	if not _step_chapter_one(ChapterOneProgressScript.leave_round_by_portal(chapter_one_progress, level_order)):
		return false
	portal_used = true
	_forget_room_rules()
	if ChapterOneProgressScript.past_basement(chapter_one_progress):
		_hand_over_earned_phone()
	return true


## The player walked into the white door's light: the next level begins, or the basement round the portal's passage leads
## back into, where the portal can be tried again. False outside the passage.
func cross_passage() -> bool:
	if not _step_chapter_one(ChapterOneProgressScript.cross_passage(chapter_one_progress)):
		return false
	if ChapterOneProgressScript.round_of(chapter_one_progress) > 0:
		portal_used = false
	return true


## Development seam: starts basement round `round_number` fresh, with the phone if an earlier round earned it.
## False for a round that does not exist.
func jump_to_basement_round(round_number: int) -> bool:
	if not _step_chapter_one(ChapterOneProgressScript.jump_to_round(chapter_one_progress, round_number)):
		return false
	_forget_room_rules()
	polluted_words = {}
	# A jump starts the round as a fresh run would reach it: the portal can be tried again.
	portal_used = false
	_hand_over_earned_phone()
	return true


## The player has stepped out of the elevator on floor two.
func arrive_on_floor_two() -> void:
	if not ChapterOneProgressScript.has_arrived(chapter_one_progress):
		_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, ChapterOneProgressScript.arrive(chapter_one_progress))


## Development seam: goes to floor two as a run comes back to it, by its elevator, with the phone and its apps.
func jump_to_floor_two() -> void:
	_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, ChapterOneProgressScript.jump_to_floor_two())
	_forget_room_rules()
	polluted_words = {}
	_hand_over_earned_phone()


## Development seam: goes into the dream that leads to floor two, with the phone and its apps.
func jump_to_dream() -> void:
	_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, ChapterOneProgressScript.jump_to_dream())
	_forget_room_rules()
	polluted_words = {}
	_hand_over_earned_phone()


## Development and test seam: leaves chapter one for the tower street, with the phone and its apps.
func skip_chapter_one() -> void:
	_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, ChapterOneProgressScript.tower())
	_hand_over_earned_phone()


## Picks up the phone from the basement's table. False outside the basement or once it is owned.
func pick_up_phone() -> bool:
	if phone_owned or ChapterOneProgressScript.phase_of(chapter_one_progress) != ChapterOneProgressScript.PHASE_BASEMENT:
		return false
	phone_owned = true
	_grant_phone_apps()
	return true


func is_app_unlocked(app_id: String) -> bool:
	return unlocked_apps.has(app_id)


## The apps follow the phone: it comes with them and a run without it has none.
func _grant_phone_apps() -> void:
	_write_run_list(PropertyKeysScript.UNLOCKED_APPS, PHONE_APPS.duplicate() if phone_owned else [])


## Sets the phone to what the chapter progress earned; a run without the phone puts it away, a raised phone brings its
## last app back.
func _hand_over_earned_phone() -> void:
	phone_owned = ChapterOneProgressScript.phone_earned(chapter_one_progress)
	_grant_phone_apps()
	for app_id in open_app_windows:
		if not is_app_unlocked(str(app_id)):
			close_app_window(str(app_id))
	if not phone_owned:
		set_view_state("npc_up")
	elif view_state == "phone_down":
		_bring_active_app_forward()


## A raised phone brings the last chosen app to the front; a locked app is never in front.
func _bring_active_app_forward() -> void:
	if not active_app_window.is_empty() and not is_app_unlocked(active_app_window):
		active_app_window = ""
	if active_app_window.is_empty() and is_app_unlocked(active_app):
		active_app_window = active_app
	open_app_window(active_app_window)


func _step_chapter_one(next: Dictionary) -> bool:
	if next == chapter_one_progress:
		return false
	_write_run_map(PropertyKeysScript.CHAPTER_ONE_PROGRESS, next)
	return true


func get_phone_shell_snapshot() -> Dictionary:
	return {"view_state": view_state}


## A save may still name an app the phone no longer has (the tower app); the phone comes back on one it has.
func _drop_retired_apps() -> void:
	for app_id in open_app_windows:
		if str(app_id) not in PHONE_APPS:
			close_app_window(str(app_id))
	if active_app not in PHONE_APPS:
		active_app = PropertyKeysScript.DEFAULT_APP
	if not active_app_window.is_empty() and active_app_window not in PHONE_APPS:
		active_app_window = active_app


func is_app_window_open(app_id: String) -> bool:
	return open_app_windows.has(app_id)


## A locked app's window does not open.
func open_app_window(app_id: String) -> void:
	var normalized := app_id.strip_edges()
	var model: ListPropertyModel = _run_list(PropertyKeysScript.OPEN_APP_WINDOWS)
	if normalized.is_empty() or model == null or is_app_window_open(normalized) or not is_app_unlocked(normalized):
		return
	model.add(normalized)


## The phone's home: every app is put away and none is in front. Raising the phone again brings the last app back.
func go_phone_home() -> void:
	for app_id in open_app_windows:
		close_app_window(str(app_id))
	active_app_window = ""


func close_app_window(app_id: String) -> void:
	var normalized := app_id.strip_edges()
	if normalized.is_empty():
		return
	var model: ListPropertyModel = _run_list(PropertyKeysScript.OPEN_APP_WINDOWS)
	var open_index := open_app_windows.find(normalized)
	if model != null and open_index >= 0:
		model.remove_at(open_index)
	if active_app_window == normalized:
		active_app_window = ""
		for candidate in PHONE_APPS:
			if is_app_window_open(candidate):
				active_app = candidate
				if view_state == "phone_down":
					active_app_window = candidate
				break


func get_prerequisite_item_ids() -> Array[String]:
	return NarrativeSessionCatalogScript.prerequisite_item_ids()


func get_prerequisite_item_for_floor(floor_number: int, locale_code: String = "zh") -> Dictionary:
	return NarrativeSessionCatalogScript.prerequisite_item(floor_number, locale_code)


func get_key_clue_progress(floor_number: int) -> Dictionary:
	return (key_clue_progress.get(str(clampi(floor_number, 1, 3)), {}) as Dictionary).duplicate(true)


func reveal_prerequisite_item_for_floor(floor_number: int) -> bool:
	var item := get_prerequisite_item_for_floor(floor_number, "zh")
	var item_id := str(item.get("id", ""))
	if item_id.is_empty() or item_id in revealed_prerequisite_item_ids:
		return false
	revealed_prerequisite_item_ids.append(item_id)
	record_event(str(item.get("location_hint", "这一层有一件东西正等着被找到。")))
	return true


func is_prerequisite_item_revealed(item_id: String) -> bool:
	return item_id in revealed_prerequisite_item_ids


func collect_prerequisite_item(item_id: String) -> bool:
	var normalized_id := item_id.strip_edges()
	if normalized_id not in get_prerequisite_item_ids():
		return false
	if normalized_id not in revealed_prerequisite_item_ids or normalized_id in collected_prerequisite_item_ids:
		return false
	collected_prerequisite_item_ids.append(normalized_id)
	if normalized_id not in collected_world_item_ids:
		collected_world_item_ids.append(normalized_id)
	record_event("你收起了这一层不该留下的东西。")
	return true


func is_hidden_layer_unlocked() -> bool:
	return _contains_all_ids(collected_prerequisite_item_ids, get_prerequisite_item_ids())


## The hidden floor may be travelled to: every prerequisite item found, and the pollution high enough.
func hidden_floor_reachable() -> bool:
	return pollution >= int(POLLUTION_FLOOR_THRESHOLDS[3]) and is_hidden_layer_unlocked()


func record_history_line(line_data: Dictionary) -> bool:
	var line_id := str(line_data.get("lineId", "")).strip_edges()
	if line_id.is_empty():
		return false
	var normalized := {}
	for field_name in HISTORY_FIELD_NAMES:
		normalized[field_name] = line_data.get(field_name, 0 if field_name == "revisionStage" else "")
	normalized["lineId"] = line_id
	normalized["revisionStage"] = clampi(int(normalized["revisionStage"]), 0, 3)
	var model: ListPropertyModel = _run_list(PropertyKeysScript.HISTORY_ENTRIES)
	if model == null:
		return false
	var saved: Array = model.read()
	for index in saved.size():
		if str(saved[index].get("lineId", "")) == line_id:
			model.replace_at(index, normalized)
			return true
	model.add(normalized)
	return true


func get_history_entries() -> Array:
	return history_entries


## Puts a line at the front of the event log.
func record_event(text: String) -> void:
	var model: ListPropertyModel = _run_list(PropertyKeysScript.EVENT_LOG)
	if model != null:
		model.insert_at(0, text)


func complete_floor_three() -> String:
	if tower_floor != 3:
		return ""
	# 第三层终极任务:必须先让「门可以打开」成为世界规则,任何结局才会开门。
	if not floor3_task_complete:
		return "floor-three-task-incomplete"
	formal_floor_three_complete = true
	if hidden_floor_reachable():
		tower_floor = 4
		pending_floor_transition = 0
		ending_route = "hidden"
		ending_unlocked = false
		record_event("第四层没有登记记录。")
		_latch_ultimate_tasks_for_current_floor()
		return "hidden-floor"
	ending_route = "normal"
	ending_unlocked = true
	pending_floor_transition = 0
	return "normal-ending"


func request_floor_transition_for_pollution() -> int:
	if pending_floor_transition > tower_floor:
		return pending_floor_transition
	if tower_floor == 1 and pollution >= int(POLLUTION_FLOOR_THRESHOLDS[1]):
		pending_floor_transition = 2
	elif tower_floor == 2 and pollution >= int(POLLUTION_FLOOR_THRESHOLDS[2]):
		pending_floor_transition = 3
	return pending_floor_transition


func resolve_floor_transition_at_boundary() -> int:
	request_floor_transition_for_pollution()
	if pending_floor_transition != tower_floor + 1 or pending_floor_transition > 3:
		return tower_floor
	tower_floor = pending_floor_transition
	pending_floor_transition = 0
	record_event("你抵达了第 %d 层。" % tower_floor)
	_latch_ultimate_tasks_for_current_floor()
	return tower_floor


func has_seen_cover_watcher(floor_number: int) -> bool:
	return clampi(floor_number, 1, MAX_TOWER_FLOOR) in cover_watcher_seen_floors


func mark_cover_watcher_seen(floor_number: int) -> bool:
	var safe_floor := clampi(floor_number, 1, MAX_TOWER_FLOOR)
	if safe_floor in cover_watcher_seen_floors:
		return false
	cover_watcher_seen_floors.append(safe_floor)
	return true


## A world item pickup is a valid interaction: once the item is taken the progress check runs.
func collect_world_item(item_data: Dictionary) -> bool:
	var item_id := str(item_data.get("id", "")).strip_edges()
	if not collect_prerequisite_item(item_id):
		return false
	_finish_interaction()
	return true


func get_ending_language_choices(locale_code: String = "zh") -> Array:
	return NarrativeSessionCatalogScript.ending_language_choices(locale_code)


func choose_ending_language(choice_id: String) -> bool:
	if not ending_unlocked or not ending_language_choice.is_empty():
		return false
	if not NarrativeSessionCatalogScript.has_ending_language_choice(choice_id):
		return false
	ending_language_choice = choice_id
	return true


func get_ending_language_output(locale_code: String = "zh") -> String:
	return str(NarrativeSessionCatalogScript.ending_language_choice(ending_language_choice, locale_code).get("output", ""))


## A locked app cannot be chosen.
func set_active_app(app_id: String) -> void:
	if not is_app_unlocked(app_id):
		return
	active_app = app_id
	if view_state == "phone_down":
		active_app_window = app_id
		open_app_window(app_id)


func set_autoplay_enabled(value: bool) -> void:
	_write_run_field(PropertyKeysScript.AUTOPLAY_ENABLED, value)


func mark_exit_prompt_seen() -> void:
	exit_prompt_seen = true


## The followed authors, a copy. They change only through the follow methods below.
func get_social_followed_handles() -> Array[String]:
	var result: Array[String] = []
	for handle in _read_run_array(PropertyKeysScript.SOCIAL_FOLLOWED_HANDLES):
		result.append(str(handle))
	return result


func replace_social_followed_handles(handles: Array[String]) -> void:
	_write_run_list(PropertyKeysScript.SOCIAL_FOLLOWED_HANDLES, handles)


func is_social_following(handle: String) -> bool:
	return handle in _read_run_array(PropertyKeysScript.SOCIAL_FOLLOWED_HANDLES)


func toggle_social_follow(handle: String) -> bool:
	return _toggle_in_run_list(PropertyKeysScript.SOCIAL_FOLLOWED_HANDLES, handle)


func is_social_post_liked(post_id: String) -> bool:
	return post_id in _read_run_array(PropertyKeysScript.SOCIAL_LIKED_POST_IDS)


func toggle_social_like(post_id: String) -> bool:
	return _toggle_in_run_list(PropertyKeysScript.SOCIAL_LIKED_POST_IDS, post_id)


## Adds the entry when absent and removes it when present. Returns whether it is in the list afterwards.
func _toggle_in_run_list(property_name: String, entry: String) -> bool:
	var normalized := entry.strip_edges()
	var model := _run_list(property_name)
	if normalized.is_empty() or model == null:
		return false
	var index := (model.read() as Array).find(normalized)
	if index >= 0:
		model.remove_at(index)
		return false
	model.add(normalized)
	return true


func check_pollution_flashback(previous_pollution: int) -> bool:
	if pollution_flashback_seen:
		return false
	if previous_pollution >= POLLUTION_FLASHBACK_THRESHOLD:
		return false
	if pollution < POLLUTION_FLASHBACK_THRESHOLD:
		return false
	pollution_flashback_seen = true
	pollution_flashback_pending = true
	return true


func get_day_progress_snapshot() -> Dictionary:
	return {
		"day": day,
		"pollution": pollution,
		"tower_floor": tower_floor,
		"pending_floor_transition": pending_floor_transition,
	}


func change_pollution(amount: int) -> int:
	var previous_pollution := pollution
	pollution = clampi(pollution + amount, 0, 100)
	request_floor_transition_for_pollution()
	if pollution_flashback_enabled:
		check_pollution_flashback(previous_pollution)
	return pollution - previous_pollution


func consume_pollution_flashback() -> bool:
	if not pollution_flashback_pending:
		return false
	pollution_flashback_pending = false
	return true


func reset_reality_phase() -> void:
	reality_phase = "npc_speaking"


func start_typed_reality_conversation(actor_id: String, actor_type: String, actor_label: String) -> bool:
	conversation_actor_id = actor_id
	conversation_actor_type = actor_type if actor_type in ["npc", "key_npc", "doll", ChapterOneProgressScript.BASEMENT_NPC_ACTOR_TYPE] else "npc"
	conversation_actor_label = actor_label
	conversation_world = "reality"
	conversation_interrupt_line = ""
	if conversation_actor_type == ChapterOneProgressScript.BASEMENT_NPC_ACTOR_TYPE:
		var route: Dictionary = LanguageCorruptionContentScript.get_basement_route(ChapterOneProgressScript.round_of(chapter_one_progress))
		if route.is_empty():
			reset_typed_reality_conversation()
			return false
		conversation_mode = ChapterOneProgressScript.LINEAR_CONVERSATION_MODE
		conversation_turns = (route.get("turns", []) as Array).duplicate(true)
		# The first word through the door quiets the knocking for the rest of the round (#129).
		_step_chapter_one(ChapterOneProgressScript.talk_to_npc(chapter_one_progress))
	else:
		conversation_mode = "authored"
		var dialogue := _reality_dialogue_for_actor(actor_id, conversation_actor_type)
		conversation_turns = [{
			"line": str(dialogue.get("line", "你打算说什么？")),
			"result": str(dialogue.get("result", "%s移开了视线。" % actor_label)),
			"choices": (dialogue.get("choices", []) as Array).duplicate(true),
		}]
		for followup in dialogue.get("continuation_turns", []):
			conversation_turns.append((followup as Dictionary).duplicate(true))
		conversation_interrupt_line = str(dialogue.get("interrupt", ""))
	conversation_turn_index = 0
	conversation_history = []
	conversation_can_continue = false
	conversation_completed = false
	conversation_interrupted = false
	conversation_counted = false
	conversation_reward = {}
	conversation_attempts = 0
	conversation_locale = "zh"
	_load_typed_reality_turn(0)
	conversation_phase = "choosing"
	_begin_linear_turn()
	return true


## A linear conversation offers no choice: the player's turn starts at once on the turn's authored line.
func _begin_linear_turn() -> void:
	if conversation_mode != ChapterOneProgressScript.LINEAR_CONVERSATION_MODE or conversation_phase != "choosing":
		return
	conversation_selected_choice_id = "turn_%d" % conversation_turn_index
	conversation_clean_sentence = _linear_line()
	conversation_clean_units = _conversation_units(conversation_clean_sentence)
	conversation_phase = "typing"


## The line the player types out in the linear conversation's current turn, in the conversation's language like the
## lines around it.
func _linear_line() -> String:
	var turn: Dictionary = conversation_turns[conversation_turn_index]
	var sentence := str(turn.get("sentence", "")).strip_edges()
	if conversation_locale == "zh":
		return sentence
	return GameLocaleScript.for_locale(conversation_locale).translate(sentence)


## The player leaves the conversation. One in which they spoke at least once was a valid interaction, so the
## progress check runs after it; leaving before speaking checks nothing.
func end_typed_reality_conversation() -> ActionOutcomeScript:
	var spoken := not conversation_history.is_empty()
	reset_typed_reality_conversation()
	if not spoken:
		return _refused_outcome()
	return _finish_interaction()


func reset_typed_reality_conversation() -> void:
	conversation_phase = "idle"
	conversation_actor_id = ""
	conversation_actor_type = "npc"
	conversation_actor_label = ""
	conversation_prompt = ""
	conversation_result_line = ""
	conversation_choices = []
	conversation_selected_choice_id = ""
	conversation_clean_sentence = ""
	conversation_revealed_units = []
	conversation_reveal_index = 0
	conversation_attempts = 0
	conversation_understood = false
	conversation_understanding_rolls = []
	conversation_feedback = ""
	conversation_locale = "zh"
	conversation_clean_units = []
	conversation_mode = "authored"
	conversation_world = "reality"
	conversation_turns = []
	conversation_turn_index = 0
	conversation_history = []
	conversation_can_continue = false
	conversation_completed = false
	conversation_interrupted = false
	conversation_interrupt_line = ""
	conversation_counted = false
	conversation_reward = {}


func get_reality_conversation_snapshot() -> Dictionary:
	return {
		"phase": conversation_phase,
		"mode": conversation_mode,
		"actor_type": conversation_actor_type,
		"actor_label": conversation_actor_label,
		"prompt": conversation_prompt,
		"result_line": conversation_result_line,
		"choices": conversation_choices.duplicate(true),
		"can_continue": conversation_can_continue,
		"feedback": conversation_feedback,
		"reveal_index": conversation_reveal_index,
		"revealed_units": conversation_revealed_units.duplicate(true),
	}


func get_typed_reality_choices() -> Array:
	return conversation_choices.duplicate(true)


func continue_typed_reality_conversation() -> bool:
	if conversation_phase != "result" or not conversation_can_continue:
		return false
	var next_turn := conversation_turn_index + 1
	if next_turn >= conversation_turns.size():
		return false
	conversation_can_continue = false
	_load_typed_reality_turn(next_turn)
	conversation_phase = "choosing"
	_begin_linear_turn()
	return true


func _load_typed_reality_turn(turn_index: int) -> void:
	if turn_index < 0 or turn_index >= conversation_turns.size():
		return
	var turn: Dictionary = conversation_turns[turn_index]
	conversation_turn_index = turn_index
	conversation_prompt = str(turn.get("line", "你打算说什么？"))
	conversation_result_line = str(turn.get("result", "%s移开了视线。" % conversation_actor_label))
	var turn_choices: Array = (turn.get("choices", []) as Array).duplicate(true)
	if conversation_actor_type == "doll":
		for choice_index in turn_choices.size():
			var choice: Dictionary = (turn_choices[choice_index] as Dictionary).duplicate(true)
			choice["locked"] = _doll_choice_is_locked(choice)
			if bool(choice["locked"]) and not str(choice.get("locked_summary", "")).is_empty():
				choice["summary"] = str(choice.get("locked_summary", ""))
			turn_choices[choice_index] = choice
	conversation_choices = turn_choices
	conversation_selected_choice_id = ""
	conversation_clean_sentence = ""
	conversation_revealed_units = []
	conversation_reveal_index = 0
	conversation_understood = false
	conversation_understanding_rolls = []
	conversation_feedback = ""
	conversation_clean_units = []


func configure_conversation_locale(locale_code: String, _unused_legacy_texts: Array[String] = []) -> void:
	conversation_locale = locale_code if locale_code in ["zh", "ja", "en"] else "zh"
	_localize_conversation_display()
	# A linear turn began on its source line before the host said which language the talk is in.
	if conversation_mode == ChapterOneProgressScript.LINEAR_CONVERSATION_MODE and conversation_phase == "typing" and conversation_reveal_index == 0 and conversation_turn_index < conversation_turns.size():
		conversation_clean_sentence = _linear_line()
	if not conversation_clean_sentence.is_empty():
		conversation_clean_units = _conversation_units(conversation_clean_sentence)


func _localize_conversation_display() -> void:
	if conversation_locale == "zh":
		return
	var locale: BabelGameLocale = GameLocaleScript.for_locale(conversation_locale)
	conversation_actor_label = locale.translate(conversation_actor_label)
	conversation_prompt = locale.translate(conversation_prompt)
	conversation_result_line = locale.translate(conversation_result_line)
	var localized_choices: Array = []
	for choice in conversation_choices:
		var localized_choice: Dictionary = (choice as Dictionary).duplicate(true)
		localized_choice["summary"] = locale.translate(str(localized_choice.get("summary", "")))
		localized_choice["sentence"] = locale.translate(str(localized_choice.get("sentence", "")))
		localized_choices.append(localized_choice)
	conversation_choices = localized_choices


func _reality_dialogue_for_actor(actor_id: String, actor_type: String) -> Dictionary:
	var floor_number := clampi(tower_floor, 1, 3)
	if actor_type == "doll":
		var encounter: Dictionary = LanguageCorruptionContentScript.get_doll_encounter_by_id(actor_id)
		if encounter.is_empty():
			encounter = LanguageCorruptionContentScript.get_doll_encounter_for_floor(floor_number)
		var doll_turns: Array = encounter.get("turns", [])
		if doll_turns.is_empty():
			return {"line": "布偶的缝线动了一下。", "result": "它没有留下任何东西。", "choices": []}
		var first_doll_turn: Dictionary = (doll_turns[0] as Dictionary).duplicate(true)
		first_doll_turn["continuation_turns"] = doll_turns.slice(1).duplicate(true)
		return first_doll_turn
	if actor_type == "key_npc":
		var key_dialogue: Dictionary = LanguageCorruptionContentScript.get_key_npc_dialogue_for_floor(floor_number)
		var key_turns: Array = key_dialogue.get("turns", [])
		if key_turns.is_empty():
			return {"line": "你来得太早了。", "result": "对方没有再开口。", "choices": []}
		var first_turn: Dictionary = (key_turns[0] as Dictionary).duplicate(true)
		first_turn["continuation_turns"] = key_turns.slice(1).duplicate(true)
		return first_turn
	var entries: Array = LanguageCorruptionContentScript.get_dialogues_for_floor(floor_number)
	var actor_index := _reality_actor_index(actor_id)
	if entries.is_empty():
		return {"line_id": "fallback", "speaker": "", "line": "你打算说什么？", "result": "对方没有马上回答。", "choices": []}
	var dialogue: Dictionary = (entries[actor_index % entries.size()] as Dictionary).duplicate(true)
	var arc: Dictionary = LanguageCorruptionContentScript.get_followups_for_archetype(actor_index)
	dialogue["continuation_turns"] = (arc.get("turns", []) as Array).duplicate(true)
	dialogue["interrupt"] = str(arc.get("interrupt", ""))
	return dialogue


func _reality_actor_index(actor_id: String) -> int:
	for index in 8:
		if actor_id.ends_with("npc%d" % index):
			return index
	return 0


func preview_typed_reality_choice(choice_id: String) -> String:
	for choice in conversation_choices:
		if str(choice.get("id", "")) == choice_id:
			if bool(choice.get("locked", false)):
				return ""
			return str(choice.get("sentence", "")).strip_edges()
	return ""


func select_typed_reality_choice(choice_id: String) -> bool:
	if conversation_phase != "choosing":
		return false
	for choice: Dictionary in conversation_choices:
		if str(choice.get("id", "")) == choice_id and bool(choice.get("locked", false)):
			return false
	var sentence := preview_typed_reality_choice(choice_id)
	if sentence.is_empty():
		return false
	conversation_selected_choice_id = choice_id
	conversation_clean_sentence = sentence
	conversation_clean_units = _conversation_units(sentence)
	conversation_revealed_units = []
	conversation_reveal_index = 0
	conversation_understood = false
	conversation_understanding_rolls = []
	conversation_phase = "typing"
	return true


func advance_typed_reality_character() -> Dictionary:
	var result := {
		"advanced": false,
		"completed": false,
		"understood": false,
		"conversation_completed": false,
		"can_continue": false,
		"interrupted": false,
		"reward": {},
	}
	if conversation_phase != "typing":
		return result
	if conversation_reveal_index >= conversation_clean_units.size():
		return result
	var clean_character := conversation_clean_units[conversation_reveal_index]
	var roll := _conversation_roll("character", conversation_reveal_index, 0)
	var garble_percent := mini(pollution, 65)
	var corrupted := roll < garble_percent and clean_character not in PROTECTED_PUNCTUATION
	var display_character := clean_character
	if corrupted:
		display_character = _conversation_corruption_text(roll, conversation_reveal_index)
	var revealed_units := conversation_revealed_units
	revealed_units.append({
		"clean": clean_character,
		"display": display_character,
		"corrupted": corrupted,
		"roll": roll,
	})
	conversation_revealed_units = revealed_units
	conversation_reveal_index += 1
	result["advanced"] = true
	if conversation_reveal_index < conversation_clean_units.size():
		return result

	result["completed"] = true
	typing_hint_seen = true
	var is_key_npc_final_turn := conversation_actor_type == "key_npc" and conversation_turn_index + 1 >= conversation_turns.size()
	var is_claimed_doll_repeat := conversation_actor_type == "doll" and is_doll_claimed(conversation_actor_id)
	var should_count_now := conversation_actor_type != "doll" and (conversation_actor_type != "key_npc" or is_key_npc_final_turn) and not is_claimed_doll_repeat
	if not conversation_counted and should_count_now:
		conversation_counted = true
		reality_dialogue_count += 1
	conversation_attempts += 1
	last_clean_sentence = conversation_clean_sentence
	last_polluted_sentence = get_typed_reality_spoken_sentence()
	var understood := true
	# Key residents, dolls and the basement NPCs always understand: pollution garbles the line, never the turn.
	if conversation_actor_type in ["key_npc", "doll", ChapterOneProgressScript.BASEMENT_NPC_ACTOR_TYPE]:
		conversation_understanding_rolls = []
		npc_understanding = 100
	else:
		understood = _resolve_typed_reality_understanding()
	conversation_understood = understood
	result["understood"] = understood
	if not understood:
		last_relationship_residue_gain = clampi(1 + int(pollution / 18.0), 1, 14)
		relationship_residue = clampi(relationship_residue + last_relationship_residue_gain, 0, 100)
	conversation_feedback = conversation_result_line
	conversation_history.append({
		"turn_index": conversation_turn_index,
		"prompt": conversation_prompt,
		"choice_id": conversation_selected_choice_id,
		"clean_sentence": conversation_clean_sentence,
		"spoken_sentence": last_polluted_sentence,
		"understood": understood,
		"understanding_rolls": conversation_understanding_rolls.duplicate(),
		"result": conversation_result_line,
	})
	conversation_phase = "result"
	if not understood:
		conversation_can_continue = false
		conversation_interrupted = true
		if not conversation_interrupt_line.is_empty():
			conversation_feedback += "\n" + conversation_interrupt_line
		result["interrupted"] = true
		return result

	if conversation_turn_index + 1 < conversation_turns.size():
		conversation_can_continue = true
		result["can_continue"] = true
		return result

	conversation_can_continue = false
	conversation_completed = true
	result["conversation_completed"] = true
	if conversation_actor_type == "key_npc":
		conversation_reward = _resolve_key_npc_clue_attempt()
		result["reward"] = conversation_reward.duplicate(true)
		conversation_feedback += "\n" + str(conversation_reward.get("feedback", ""))
	elif conversation_actor_type == "doll":
		conversation_reward = _resolve_doll_choice_attempt()
		result["reward"] = conversation_reward.duplicate(true)
		conversation_feedback += "\n" + str(conversation_reward.get("feedback", ""))
	elif conversation_actor_type == ChapterOneProgressScript.BASEMENT_NPC_ACTOR_TYPE:
		_deliver_basement_round()
	return result


## The basement NPC's conversation was finished: an escape of the room may hold now. Once its help opened the exit
## door the NPC says so; without this round's post and with the exit shut it sends the player back to the computer.
func _deliver_basement_round() -> void:
	var posted := has_posted_this_round()
	# A door a rule already opened is not the NPC's doing, so it says nothing of helping.
	var door_was_open := ChapterOneProgressScript.door_open(chapter_one_progress)
	_open_exit_if_escaped(posted)
	var locale := GameLocaleScript.for_locale(conversation_locale)
	if posted and not door_was_open and ChapterOneProgressScript.door_open(chapter_one_progress):
		conversation_feedback += "\n" + locale.translate(BASEMENT_HELPED_LINE)
	elif not posted and not ChapterOneProgressScript.exit_open(chapter_one_progress):
		conversation_feedback += "\n" + locale.translate(BASEMENT_NO_POST_LINE)
	if posted:
		_give_hidden_item(RoomRulesScript.gift(_current_room()), locale)


## A save hands back only known items, each once.
func _normalize_hidden_items() -> void:
	_write_run_list(PropertyKeysScript.HIDDEN_ITEMS, HiddenItemsScript.known_ids(hidden_items))


func has_hidden_item(item_id: String) -> bool:
	return hidden_items.has(item_id)


## The helped NPC hands over its room's gift once (#130), naming it and its line in the conversation's language.
func _give_hidden_item(item_id: String, locale: BabelGameLocale) -> void:
	if item_id.is_empty() or has_hidden_item(item_id) or not HiddenItemsScript.is_known(item_id):
		return
	_run_list(PropertyKeysScript.HIDDEN_ITEMS).add(item_id)
	var line := locale.translate(HIDDEN_ITEM_GIVEN_LINE) % [
		HiddenItemsScript.item_name(item_id, conversation_locale),
		HiddenItemsScript.description(item_id, conversation_locale),
	]
	conversation_feedback += "\n" + line


## Makes the objects of the room's escapes that hold its exits. Once open an exit stays open, whatever is posted later.
func _open_exit_if_escaped(talked_with_post: bool = false) -> void:
	var current_round := ChapterOneProgressScript.round_of(chapter_one_progress)
	var objects := RoomRulesScript.open_exits(_current_room(), world_rules, current_round, talked_with_post)
	_step_chapter_one(ChapterOneProgressScript.deliver(chapter_one_progress, objects))


func _resolve_key_npc_clue_attempt() -> Dictionary:
	var floor_number := clampi(tower_floor, 1, 3)
	var key_dialogue: Dictionary = LanguageCorruptionContentScript.get_key_npc_dialogue_for_floor(floor_number)
	var turns: Array = key_dialogue.get("turns", [])
	var selected_ids: Array[String] = []
	for history_entry: Dictionary in conversation_history:
		selected_ids.append(str(history_entry.get("choice_id", "")))
	var correct_count := 0
	for turn_index in mini(turns.size(), selected_ids.size()):
		var turn: Dictionary = turns[turn_index]
		for choice: Dictionary in turn.get("choices", []):
			if bool(choice.get("correct", false)) and str(choice.get("id", "")) == selected_ids[turn_index]:
				correct_count += 1
				break
	var solved := turns.size() == 2 and correct_count == turns.size()
	var progress_key := str(floor_number)
	var previous: Dictionary = (key_clue_progress.get(progress_key, {}) as Dictionary).duplicate(true)
	var progress := {
		"attempts": int(previous.get("attempts", 0)) + 1,
		"correct_answers": correct_count,
		"last_answers": selected_ids.duplicate(),
		"solved": bool(previous.get("solved", false)) or solved,
	}
	key_clue_progress[progress_key] = progress
	var item := get_prerequisite_item_for_floor(floor_number, "zh")
	var item_id := str(item.get("id", ""))
	var newly_revealed := false
	var feedback := str(key_dialogue.get("failure_line", "对方没有说出地点。"))
	if solved:
		newly_revealed = reveal_prerequisite_item_for_floor(floor_number)
		feedback = "%s\n%s" % [
			str(key_dialogue.get("success_line", "对方终于说出了地点。")),
			str(item.get("location_hint", "这一层有一件东西正等着被找到。")),
		]
	# 第三层的门规则叙事:由现有 key NPC 对话尾部立起(不新增 NPC、不新增对话节点)。
	if floor_number == 3 and not floor3_task_complete:
		feedback += "\n这扇门是下一层的入口。它现在还打不开。"
	return {
		"kind": "prerequisite_clue",
		"floor": floor_number,
		"item_id": item_id,
		"correct_answers": correct_count,
		"solved": solved,
		"newly_revealed": newly_revealed,
		"feedback": feedback,
	}


func is_doll_claimed(doll_id: String) -> bool:
	return doll_id in claimed_doll_ids


func _doll_choice_by_id(encounter: Dictionary, choice_id: String) -> Dictionary:
	for turn: Dictionary in encounter.get("turns", []):
		for choice: Dictionary in turn.get("choices", []):
			if str(choice.get("id", "")) == choice_id:
				return choice.duplicate(true)
	return {}


func _doll_choice_is_locked(choice: Dictionary) -> bool:
	var minimum_pollution := int(choice.get("required_pollution_min", 0))
	var maximum_pollution := int(choice.get("required_pollution_max", 100))
	return pollution < minimum_pollution or pollution > maximum_pollution


func _resolve_doll_choice_attempt() -> Dictionary:
	var encounter: Dictionary = LanguageCorruptionContentScript.get_doll_encounter_by_id(conversation_actor_id)
	var choice: Dictionary = _doll_choice_by_id(encounter, conversation_selected_choice_id)
	var reward := {
		"kind": "doll_guidance",
		"doll_id": conversation_actor_id,
		"choice_id": conversation_selected_choice_id,
		"guided": false,
		"duplicate": false,
		"locked": false,
		"feedback": "布偶把缝线朝向了下一步。",
	}
	if encounter.is_empty() or choice.is_empty():
		return reward
	if is_doll_claimed(conversation_actor_id):
		reward["duplicate"] = true
		reward["feedback"] = str(encounter.get("repeat_line", "布偶重复了一遍刚才的方向。"))
		return reward
	if _doll_choice_is_locked(choice):
		reward["locked"] = true
		reward["feedback"] = "那一段话还没有长到你能听见的位置。"
		return reward

	var result_record := {
		"choice_id": conversation_selected_choice_id,
		"day": day,
		"floor": clampi(tower_floor, 1, 3),
	}
	claimed_doll_ids.append(conversation_actor_id)
	doll_choice_results[conversation_actor_id] = result_record
	reward["guided"] = true
	reward["feedback"] = str(choice.get("guide_feedback", "它让你先照做，理由可以晚一点再问。"))
	record_event("缝线布偶指向了下一步。")
	return reward


func get_typed_reality_spoken_sentence() -> String:
	var pieces: Array[String] = []
	for unit in conversation_revealed_units:
		pieces.append(str(unit.get("display", "")))
	return "".join(pieces)


func get_typed_reality_unrevealed_suffix() -> String:
	if conversation_clean_units.is_empty() or conversation_reveal_index >= conversation_clean_units.size():
		return ""
	var suffix := ""
	for index in range(conversation_reveal_index, conversation_clean_units.size()):
		suffix += conversation_clean_units[index]
	return suffix


func _conversation_units(sentence: String) -> Array[String]:
	return GameLocaleScript.split_dialogue_units(sentence, conversation_locale)


func _conversation_corruption_text(roll: int, character_index: int) -> String:
	var memes := completed_memes
	if not memes.is_empty() and posmod(roll + character_index, 3) == 0:
		var meme_index := posmod(roll + conversation_attempts + character_index, memes.size())
		var meme: Dictionary = memes[meme_index]
		var meme_text := str(meme.get("title", meme.get("text", ""))).strip_edges()
		if not meme_text.is_empty():
			return meme_text.substr(0, mini(4, meme_text.length()))
	return REALITY_CORRUPTION_GLYPHS[posmod(roll + character_index, REALITY_CORRUPTION_GLYPHS.size())]


func _resolve_typed_reality_understanding() -> bool:
	conversation_understanding_rolls = []
	var base_clear_chance := clampi(100 - pollution, 5, 96)
	var check_count := 1
	var understood := false
	for check_index in check_count:
		var roll := _conversation_roll("understanding", 0, check_index)
		conversation_understanding_rolls.append(roll)
		if roll < base_clear_chance:
			understood = true
	npc_understanding = base_clear_chance
	return understood


func _conversation_roll(channel: String, character_index: int, check_index: int) -> int:
	var key := "%s|%s|%d|%d|%d|%d|%s" % [
		conversation_actor_id,
		conversation_selected_choice_id,
		day,
		conversation_attempts,
		character_index,
		check_index,
		channel,
	]
	return posmod(int(hash(key)), 100)


func pick_token(post_id: String, token: Dictionary) -> bool:
	var content_locale := str(token.get("content_locale", "zh"))
	var picked_text := str(token.get("text", "")).strip_edges()
	if picked_text.is_empty():
		return false
	var note := {
		"id": "%s-%s-%d" % [post_id, token.get("id", "token"), day],
		"text": picked_text,
		"lexeme_id": str(token.get("lexeme_id", token.get("id", "token"))),
		"grammar_roles": (token.get("grammar_roles", [str(token.get("grammar_role", "subject"))]) as Array).duplicate(),
		"phone_surface": str(token.get("phone_surface", picked_text)),
		"doctor_surface": str(token.get("doctor_surface", picked_text)),
		"doll_surface": str(token.get("doll_surface", picked_text)),
		"source_text": str(token.get("source_text", token.get("text", ""))),
		"content_locale": content_locale,
		"source_post_id": post_id,
		"tags": token.get("tags", []),
		"rarity": int(token.get("rarity", 1)),
		"picked_day": day,
		"source_card_id": str(token.get("source_card_id", "")),
		"pollution_stage": 0,
		"used_worlds": [],
	}
	note = LanguageBridgeScript.normalized_token(note)
	for existing in notebook_tokens:
		if existing.get("id", "") == note["id"]:
			return false
	_run_list(PropertyKeysScript.NOTEBOOK_TOKENS).add(note)
	return true


## The words the posts drop now: the round's room with the pollution so far (`WordDrop`), or the whole pool off the basement.
func get_pickup_unit_pool(locale_code: String = "zh") -> Array:
	return RoomContentScript.words(ChapterOneProgressScript.round_of(chapter_one_progress), locale_code, room_data_path, polluted_words, pollution_policy)


func is_social_char_collected(unit: String, locale_code: String = "zh") -> bool:
	for entry in collected_char_units:
		if entry is Dictionary and str((entry as Dictionary).get("unit", "")) == unit and str((entry as Dictionary).get("locale", "zh")) == locale_code:
			return true
	return false


func get_collected_char_units(locale_code: String = "zh") -> Array[String]:
	return char_units_for_locale(collected_char_units, locale_code)


## The held words of one language, in pick order, from the entries the held-word model stores.
static func char_units_for_locale(entries: Array, locale_code: String) -> Array[String]:
	var result: Array[String] = []
	for entry in entries:
		if entry is Dictionary and str((entry as Dictionary).get("locale", "zh")) == locale_code:
			var unit := str((entry as Dictionary).get("unit", ""))
			if not unit.is_empty() and unit not in result:
				result.append(unit)
	return result


## 拾取帖文中的单个语言单位(中文单字/日文单词/英文单词)。拾取不限次数;成功的拾取是一次有效互动,之后检查进度。
func pick_social_char(post_id: String, unit: String, locale_code: String = "zh") -> Dictionary:
	var result := _pick_social_char(post_id, unit, locale_code)
	result["outcome"] = _finish_interaction() if bool(result.get("picked", false)) else _refused_outcome()
	return result


func _pick_social_char(post_id: String, unit: String, locale_code: String) -> Dictionary:
	var result := {"picked": false, "reason": ""}
	var normalized_unit := unit.strip_edges()
	if normalized_unit.is_empty() or normalized_unit not in get_pickup_unit_pool(locale_code):
		result["reason"] = "not-in-pool"
		return result
	if not PickupCharPoolScript.is_unit_seeded_in_post(post_id, normalized_unit, locale_code):
		result["reason"] = "not-in-post"
		return result
	if is_social_char_collected(normalized_unit, locale_code):
		result["reason"] = "duplicate"
		return result
	_run_list(PropertyKeysScript.COLLECTED_CHAR_UNITS).add({
		"unit": normalized_unit,
		"locale": locale_code,
		"source_post_id": post_id,
		"day": day,
	})
	result["picked"] = true
	return result


## ============ 自由造句(多邻国式词库,无固定主谓宾)与世界规则 ============

func get_free_sentence_units() -> Array:
	return free_sentence_units


func free_sentence_place(unit: String, locale_code: String = "zh") -> bool:
	var normalized_unit := unit.strip_edges()
	if normalized_unit.is_empty():
		return false
	if not is_social_char_collected(normalized_unit, locale_code):
		return false
	if normalized_unit in free_sentence_units:
		return false
	_run_list(PropertyKeysScript.FREE_SENTENCE_UNITS).add(normalized_unit)
	return true


func free_sentence_remove(unit_index: int) -> bool:
	if unit_index < 0 or unit_index >= free_sentence_units.size():
		return false
	_run_list(PropertyKeysScript.FREE_SENTENCE_UNITS).remove_at(unit_index)
	return true


## 拖拽支持:把词库单位放到指定位置(index 越界即追加句尾)。
func free_sentence_place_at(unit: String, insert_index: int, locale_code: String = "zh") -> bool:
	var normalized_unit := unit.strip_edges()
	if normalized_unit.is_empty() or not is_social_char_collected(normalized_unit, locale_code):
		return false
	var units := free_sentence_units
	if normalized_unit in units:
		return false
	_run_list(PropertyKeysScript.FREE_SENTENCE_UNITS).insert_at(clampi(insert_index, 0, units.size()), normalized_unit)
	return true


## 拖拽支持:答案区内重排。to_index 是移除后的目标位置(越界即句尾)。
func free_sentence_move(from_index: int, to_index: int) -> bool:
	var units := free_sentence_units
	if from_index < 0 or from_index >= units.size():
		return false
	var moved_unit: Variant = units[from_index]
	units.remove_at(from_index)
	units.insert(clampi(to_index, 0, units.size()), moved_unit)
	free_sentence_units = units
	return true


func free_sentence_clear() -> void:
	free_sentence_units = []


## The units of a language that show as red garble here.
func get_polluted_units(locale_code: String = "zh") -> Array:
	return PollutionPolicyScript.polluted_units(polluted_words, locale_code, _current_room(), pollution_policy)


func get_free_sentence_text(locale_code: String = "zh") -> String:
	return sentence_text(free_sentence_units, locale_code)


## English words are spaced; the other locales join units directly.
static func sentence_text(units: Array, locale_code: String) -> String:
	var separator := " " if locale_code == "en" else ""
	var pieces: Array[String] = []
	for unit in units:
		pieces.append(str(unit))
	return separator.join(pieces)


func is_world_rule_active(rule_key: String) -> bool:
	var rules := world_rules
	if not rules.has(rule_key):
		return false
	return not bool((rules[rule_key] as Dictionary).get("negated", false))


func get_world_rules() -> Array:
	return world_rule_list(world_rules)


## The basement room as its one-shot events and rules in force left it: brightness, hum, lights and objects. Empty
## outside the basement.
func room_world_state() -> Dictionary:
	var progress := chapter_one_progress
	var current_round := ChapterOneProgressScript.round_of(progress)
	return RoomRulesScript.world_state(_current_room(), world_rules, current_round, ChapterOneProgressScript.started_events(progress), ChapterOneProgressScript.ended_events(progress))


## The one-shot events of the basement round being played, as its room lists them (#114); empty outside the basement.
func basement_room_events() -> Array:
	return RoomContentScript.events(ChapterOneProgressScript.round_of(chapter_one_progress), room_data_path)


## The ids of this round's events that have started, so the stage never plays one twice.
func basement_started_events() -> Array:
	return ChapterOneProgressScript.started_events(chapter_one_progress)


## The ids of this round's events the light switch ended.
func basement_ended_events() -> Array:
	return ChapterOneProgressScript.ended_events(chapter_one_progress)


## The stage started the room's one-shot event `event_id`: it is saved at once, so a save never replays it. False for an
## event the room lacks or one that already started.
func start_room_event(event_id: String) -> bool:
	if not basement_room_events().any(func(event: Dictionary) -> bool: return event.get("id") == event_id):
		return false
	return _step_chapter_one(ChapterOneProgressScript.start_event(chapter_one_progress, event_id))


## The player pressed the light switch while `event_ids` went on: those of them the switch can end are over. False when
## the switch ended nothing.
func end_room_events(event_ids: Array) -> bool:
	var endable: Array = []
	for event: Dictionary in basement_room_events():
		var ends: Variant = event.get("switch_ends", false)
		if event.get("id") in event_ids and ends is bool and ends:
			endable.append(event["id"])
	return _step_chapter_one(ChapterOneProgressScript.end_events(chapter_one_progress, endable))


## Words made these objects of the round its ways out, and `before` is what they had made so until now: those close again
## (the full version). What opened otherwise stays open.
func set_word_exits(now: Array, before: Array) -> bool:
	var open := basement_exits().filter(func(object_name: Variant) -> bool: return object_name not in before)
	for object_name: Variant in now:
		if object_name not in open:
			open.append(object_name)
	return _step_chapter_one(ChapterOneProgressScript.set_exits(chapter_one_progress, open))


## The objects this basement round has made its exits (#144), in the order they opened; empty outside the basement.
func basement_exits() -> Array:
	return ChapterOneProgressScript.exits(chapter_one_progress)


## Whether the X-ray works where the player is: in a basement round only if its room says so (`RoomRules.xray_works`);
## outside the basement it is the host that decides.
func basement_xray_works() -> bool:
	return ChapterOneProgressScript.round_of(chapter_one_progress) == 0 or RoomRulesScript.xray_works(_current_room())


## The objects the basement round being played hides a way out at, shown only through the X-ray (#127); empty outside
## the basement.
func basement_xray_objects() -> Array:
	return RoomRulesScript.xray_objects(_current_room())


## The player looked at `objects` through the X-ray: any of them the round hides a way out at becomes its exit, with no
## post. False when nothing new opened.
func see_through_xray(objects: Array) -> bool:
	var current_round := ChapterOneProgressScript.round_of(chapter_one_progress)
	var opened := RoomRulesScript.open_exits(_current_room(), {}, current_round, false, objects)
	return _step_chapter_one(ChapterOneProgressScript.deliver(chapter_one_progress, opened))


## Whether the basement round being played stands its NPC: a room that opens by the NPC's conversation, or one that
## only puts someone behind the door to talk to (`door_npc`, planner 2026-11-20). False outside the basement.
func basement_npc_stands() -> bool:
	var room := _current_room()
	return RoomRulesScript.stands_npc(room) or RoomRulesScript.door_npc(room)


## The room of the basement round being played, or empty outside the basement.
func _current_room() -> Dictionary:
	return RoomContentScript.room(ChapterOneProgressScript.round_of(chapter_one_progress), room_data_path)


## A room's rules hold in that room only. The tower's rules carry no round and stay.
func _forget_room_rules() -> void:
	var kept := {}
	var rules := world_rules
	for rule_key in rules:
		var rule: Variant = rules[rule_key]
		if not rule is Dictionary or int(rule.get("round", 0)) == 0:
			kept[rule_key] = rule
	world_rules = kept


## The rules map as a list, each rule carrying its own key.
static func world_rule_list(rules: Dictionary) -> Array:
	var result: Array = []
	for rule_key in rules.keys():
		var rule: Dictionary = (rules[rule_key] as Dictionary).duplicate(true)
		rule["key"] = str(rule_key)
		result.append(rule)
	return result


## 投稿:随时可结束造句(≥1 个单位即可),不限次数;成功的投稿是一次有效互动,之后检查进度。
## 三层响应:rule(规则生效,世界异变)/ misread(世界误读)/ noise(噪声回应)。
func submit_free_sentence(locale_code: String = "zh") -> Dictionary:
	var result := _submit_free_sentence(locale_code)
	if not bool(result.get("submitted", false)):
		result["outcome"] = _refused_outcome()
		return result
	# 刚让出口存在的这一句不立即进入结局:玩家先看见出口,下一次有效互动完成时才结算。
	result["outcome"] = _finish_interaction(bool(result.get("floor4_task_completed", false)))
	return result


## Whether a post was made in the basement round being played. Outside the basement there is no round to ask about.
func has_posted_this_round() -> bool:
	var current_round := ChapterOneProgressScript.round_of(chapter_one_progress)
	if current_round <= 0:
		return false
	for record in published_memes:
		if record is Dictionary and str(record.get("kind", "")) == "free_sentence" and int(record.get("round", 0)) == current_round:
			return true
	return false


func _submit_free_sentence(locale_code: String) -> Dictionary:
	var result := {
		"submitted": false, "reason": "", "tier": "", "rule_key": "", "negated": false,
		"sentence": "", "pollution_gain": 0,
		"floor3_task_completed": false, "floor4_task_completed": false, "voided": false,
	}
	var units := free_sentence_units
	if units.is_empty():
		result["reason"] = "empty"
		return result
	var sentence := sentence_text(units, locale_code)
	var parsed := _judge_sentence(units, locale_code)
	var unit_count := units.size()
	var tier := str(parsed.get("tier", "noise"))
	var pollution_gain := clampi(2 + unit_count + (2 if tier == "rule" else 0), 2, 12)
	var record := {
		"id": "free-%d-%d" % [day, published_memes.size() + 1],
		"kind": "free_sentence",
		"title": "投稿「%s」" % sentence,
		"text": sentence,
		"shown_text": sentence_text(PollutionPolicyScript.shown_units(units, get_polluted_units(locale_code)), locale_code),
		"units": units,
		"tier": tier,
		"rule_key": str(parsed.get("rule_key", "")),
		"negated": bool(parsed.get("negated", false)),
		"voided": bool(parsed.get("voided", false)),
		"floor": tower_floor,
		"published_day": day,
		"round": ChapterOneProgressScript.round_of(chapter_one_progress),
		"pollution_gain": pollution_gain,
		"content_locale": locale_code,
	}
	_run_list(PropertyKeysScript.PUBLISHED_MEMES).insert_at(0, record)
	sentence_records.append(record.duplicate(true))
	last_clean_sentence = sentence
	if tier == "rule":
		var floor3_before := floor3_task_complete
		var floor4_before := floor4_task_complete
		_apply_world_rule(parsed, sentence, locale_code)
		_pollute_subject(parsed, units, locale_code)
		_open_exit_if_escaped()
		result["floor3_task_completed"] = floor3_task_complete and not floor3_before
		result["floor4_task_completed"] = floor4_task_complete and not floor4_before
	change_pollution(pollution_gain)
	free_sentence_units = []
	result["submitted"] = true
	result["tier"] = tier
	result["rule_key"] = str(parsed.get("rule_key", ""))
	result["negated"] = bool(parsed.get("negated", false))
	result["voided"] = bool(parsed.get("voided", false))
	result["sentence"] = sentence
	result["pollution_gain"] = pollution_gain
	return result


## In a basement round the round's room judges the sentence; elsewhere the rule engine's own table does.
func _judge_sentence(units: Array, locale_code: String) -> Dictionary:
	var current_round := ChapterOneProgressScript.round_of(chapter_one_progress)
	if current_round <= 0:
		return RuleEngineScript.parse(units, locale_code)
	var judged := RoomRulesScript.judge(units, locale_code, _current_room())
	if PollutionPolicyScript.voids(judged, units, locale_code, _current_room(), polluted_words, pollution_policy):
		return PollutionPolicyScript.voided(judged)
	return judged


## A red post of a basement round uses up its subject, unless this round's exit already stands open. The tower pollutes no word.
func _pollute_subject(parsed: Dictionary, units: Array, locale_code: String) -> void:
	var progress := chapter_one_progress
	if ChapterOneProgressScript.round_of(progress) <= 0:
		return
	if PollutionPolicyScript.may_pollute(ChapterOneProgressScript.exit_open(progress), pollution_policy):
		polluted_words = PollutionPolicyScript.pollute(polluted_words, units, str(parsed.get("subject", "")), locale_code, _current_room(), pollution_policy)


func _apply_world_rule(parsed: Dictionary, sentence: String, locale_code: String) -> void:
	var rule_key := str(parsed.get("rule_key", ""))
	if rule_key.is_empty():
		return
	# Baba 式冲突消解:同键新规则覆盖旧规则;否定即压制既有正例。
	_put_run_map_entry(PropertyKeysScript.WORLD_RULES, rule_key, {
		"negated": bool(parsed.get("negated", false)),
		"source_text": sentence,
		"locale": locale_code,
		"day": day,
		"floor": tower_floor,
		"round": ChapterOneProgressScript.round_of(chapter_one_progress),
	})
	if not bool(parsed.get("negated", false)):
		match rule_key:
			"door|can_open":
				record_event("有一句话贴上了门。")
			"exit|exists":
				record_event("有一句话在找它的出口。")
			"light|lit":
				record_event("有一盏灯听懂了。")
	_latch_ultimate_tasks_for_current_floor()


## 终极任务在规则生效、抵达楼层与读档三个时机都会重扫:
## 早于楼层写下的规则,到层后依然兑现;任务一旦达成即锁存,不被后续否定收回。
## 第四层的隐藏结局不在此立即解锁——只在有效互动完成后的进度检查结算(见 _resolve_tower_step),
## 玩家先看见出口出现,下一次有效互动完成时才进入结局。
func _latch_ultimate_tasks_for_current_floor() -> void:
	if tower_floor == 3 and not floor3_task_complete and is_world_rule_active("door|can_open"):
		floor3_task_complete = true
		record_event("第三层的门开了。")
	if tower_floor == 4 and not floor4_task_complete and is_world_rule_active("exit|exists"):
		floor4_task_complete = true
		record_event("出口开始存在。")


## ============ 笔记本字词画布:字被拾取后一直留在画布上,位置可自由拖动 ============

const CHAR_CANVAS_SIZE := Vector2(520.0, 300.0)
const CHAR_CANVAS_TILE := Vector2(44.0, 40.0)


func get_char_canvas_position(unit: String, locale_code: String = "zh") -> Vector2:
	var key := "%s|%s" % [locale_code, unit]
	var positions := char_canvas_positions
	if positions.has(key):
		var stored: Variant = positions[key]
		if stored is Vector2:
			return stored
		if stored is Array and (stored as Array).size() == 2:
			return Vector2(float(stored[0]), float(stored[1]))
	return _default_char_canvas_position(unit, locale_code)


## The canvas hands over every resting tile at once (before it closes, redraws, or saves).
## The map model is written once, and not at all when nothing moved.
func set_char_canvas_positions(tile_positions: Dictionary, locale_code: String = "zh") -> void:
	var positions := char_canvas_positions
	var moved := false
	for unit in tile_positions.keys():
		var position: Vector2 = tile_positions[unit]
		var clamped := Vector2(
			clampf(position.x, 0.0, CHAR_CANVAS_SIZE.x - CHAR_CANVAS_TILE.x),
			clampf(position.y, 0.0, CHAR_CANVAS_SIZE.y - CHAR_CANVAS_TILE.y)
		)
		var key := "%s|%s" % [locale_code, str(unit)]
		var stored: Variant = positions.get(key, null)
		if stored is Array and (stored as Array).size() == 2:
			if Vector2(float(stored[0]), float(stored[1])).is_equal_approx(clamped):
				continue
		positions[key] = [clamped.x, clamped.y]
		moved = true
	if not moved:
		return
	var model: MapPropertyModel = _run_model(PropertyKeysScript.CHAR_CANVAS_POSITIONS) as MapPropertyModel
	if model != null:
		model.replace_all(positions)


## 新拾取的字从画布上方落下:横向按顺序错开,纵向给一点高度差,
## 落地后由物理决定它堆在哪里(像积木一样越堆越高)。
func _default_char_canvas_position(unit: String, locale_code: String) -> Vector2:
	var units: Array[String] = get_collected_char_units(locale_code)
	var index := maxi(0, units.find(unit))
	var columns := maxi(1, int(CHAR_CANVAS_SIZE.x / (CHAR_CANVAS_TILE.x + 12.0)))
	var column := index % columns
	var drop_row := int(index / float(columns))
	return Vector2(
		clampf(float(column) * (CHAR_CANVAS_TILE.x + 12.0) + 10.0, 0.0, CHAR_CANVAS_SIZE.x - CHAR_CANVAS_TILE.x),
		clampf(18.0 + float(drop_row) * 6.0, 0.0, CHAR_CANVAS_SIZE.y - CHAR_CANVAS_TILE.y)
	)


## ============ 玩家投稿回流:论坛开始引用你写过的句子 ============
##
## 依据 docs/plans/2026-08-17-horror-atmosphere-and-mechanics-plan.md 的 M 系机制:
## 玩家自己的行为是最贵的恐怖素材。三阶递进,污染值越高走得越远:
##   stage 1 原样引用 → stage 2 截断引用(砍掉的正是安全阀)→ stage 3 换主语当旁证。
## 系统永远不提示这句话出自玩家自己。

const ECHO_QUOTE_STAGE_THRESHOLDS := [0, 30, 60]


func get_player_quote_stage() -> int:
	var stage := 0
	for index in ECHO_QUOTE_STAGE_THRESHOLDS.size():
		if pollution >= int(ECHO_QUOTE_STAGE_THRESHOLDS[index]):
			stage = index + 1
	return stage


## 返回一条玩家投稿回流,没有可引用的投稿时返回空串。
## 引用对象取最近一条投稿,与投稿日一起决定表现,不使用随机。
func get_player_echo_quote(locale_code: String = "zh") -> String:
	var source := ""
	for record in published_memes:
		# Only a post written in the language shown now is quoted (no `content_locale` means zh), so a language switch
		# never puts the old language into the feed (planner, 2026-11-20).
		if record is Dictionary and str((record as Dictionary).get("kind", "")) == "free_sentence" and str((record as Dictionary).get("content_locale", "zh")) == locale_code:
			source = str((record as Dictionary).get("text", "")).strip_edges()
			if not source.is_empty():
				break
	if source.is_empty():
		return ""
	var stage := get_player_quote_stage()
	if stage <= 1:
		return source
	var units: Array = []
	for record in published_memes:
		if record is Dictionary and str((record as Dictionary).get("kind", "")) == "free_sentence" and str((record as Dictionary).get("content_locale", "zh")) == locale_code:
			units = (record as Dictionary).get("units", [])
			break
	if stage == 2:
		# 截断引用:砍掉最后一个单位 —— 被砍掉的往往正是那句话的限定与保证。
		if units.size() >= 2:
			var kept: Array = units.slice(0, units.size() - 1)
			var separator := " " if locale_code == "en" else ""
			var pieces: Array[String] = []
			for unit in kept:
				pieces.append(str(unit))
			return separator.join(pieces)
		return source
	# stage 3:换主语当旁证 —— 你的句子被安到别人头上(措辞见 echo_quote_content.gd)。
	return EchoQuoteContentScript.reattribute(source, locale_code)


func get_inventory_snapshot() -> Dictionary:
	var craft_slot_fills := {}
	var drafts := draft_slots
	for slot_def: Dictionary in LANGUAGE_RECIPE_SLOTS:
		var slot_id := str(slot_def.get("id", ""))
		if not drafts.has(slot_id):
			continue
		var token := _find_token(str(drafts[slot_id]))
		if not token.is_empty():
			craft_slot_fills[slot_id] = str(token.get("text", ""))
	return {
		"completed_memes": completed_memes,
		"notebook_token_count": notebook_tokens.size(),
		"draft_slots": drafts,
		"craft_slot_fills": craft_slot_fills,
	}


func get_craft_slots() -> Array:
	return LANGUAGE_RECIPE_SLOTS.duplicate(true)


func get_craft_sentence_preview(world: String = "phone") -> Dictionary:
	return LanguageBridgeScript.compose_sentence(draft_slots, notebook_tokens, world, conversation_locale)


func place_token_in_slot(slot_id: String, token_id: String) -> bool:
	var token := _find_token(token_id)
	if token.is_empty():
		return false
	var accepted_role := ""
	for slot: Dictionary in LANGUAGE_RECIPE_SLOTS:
		if str(slot.get("id", "")) == slot_id:
			accepted_role = str(slot.get("accepted_role", ""))
			break
	if accepted_role.is_empty():
		return false
	var token_roles: Array = token.get("grammar_roles", [])
	if accepted_role not in token_roles:
		return false
	_put_run_map_entry(PropertyKeysScript.DRAFT_SLOTS, slot_id, token_id)
	return true


func confirm_craft() -> bool:
	var validation: Dictionary = LanguageBridgeScript.validate_recipe(draft_slots, notebook_tokens)
	if not bool(validation.get("valid", false)):
		return false
	var composition: Dictionary = LanguageBridgeScript.compose_sentence(draft_slots, notebook_tokens, "phone", conversation_locale)
	if not bool(composition.get("valid", false)):
		return false
	var token_ids: Array = composition.get("token_ids", [])
	var tags: Array = []
	var rarity_total := 0
	for token_id_value in token_ids:
		var token := _find_token(str(token_id_value))
		tags.append_array(token.get("tags", []))
		rarity_total += int(token.get("rarity", 1))
	tags = _unique(tags)
	var sentence_text := str(composition.get("world_sentence", composition.get("clean_sentence", "")))
	var meme := {
		"id": "meme-%d-%d" % [day, completed_memes.size() + 1],
		"title": "句子「%s」" % sentence_text,
		"text": sentence_text,
		"clean_text": str(composition.get("clean_sentence", sentence_text)),
		"token_ids": token_ids.duplicate(),
		"lexeme_ids": (composition.get("lexeme_ids", []) as Array).duplicate(),
		"tags": tags,
		"rarity": _meme_rarity_from_tags(tags),
		"pollution_bias": maxi(1, rarity_total - token_ids.size()),
		"unit_count": token_ids.size(),
		"created_day": day,
	}
	_run_list(PropertyKeysScript.COMPLETED_MEMES).insert_at(0, meme)
	draft_slots = {}
	return true


func get_progression_snapshot() -> Dictionary:
	return {
		"ending_unlocked": ending_unlocked,
		"ending_route": ending_route,
		"formal_floor_three_complete": formal_floor_three_complete,
		"floor3_task_complete": floor3_task_complete,
		"floor4_task_complete": floor4_task_complete,
	}


## A valid interaction (a post, a finished conversation, a pickup) completed: the progress check runs, and the
## outcome takes the pending flashback and says whether the floor moved. A post that just made the exit exist
## holds the hidden ending back for the next interaction.
func _finish_interaction(exit_just_appeared: bool = false) -> ActionOutcomeScript:
	var floor_before := tower_floor
	_resolve_tower_step(not exit_just_appeared)
	var outcome := ActionOutcomeScript.new()
	outcome.succeeded = true
	outcome.flashback = consume_pollution_flashback()
	outcome.floor_changed = tower_floor != floor_before
	return outcome


## An attempt that did not count as an interaction checks nothing.
func _refused_outcome() -> ActionOutcomeScript:
	return ActionOutcomeScript.new()


func get_relationship_state_label() -> String:
	if relationship_residue < 20:
		return "仍能认出你"
	if relationship_residue < 45:
		return "句子留下裂痕"
	if relationship_residue < 70:
		return "只剩熟悉的语气"
	return "彼此已无法确认"


func _find_token(token_id: String) -> Dictionary:
	for token_value in notebook_tokens:
		if token_value is Dictionary and str((token_value as Dictionary).get("id", "")) == token_id:
			return (token_value as Dictionary).duplicate(true)
	return {}


## The progress check after a valid interaction: the pollution floor step, the floor-three finish and the hidden ending.
func _resolve_tower_step(may_unlock_hidden_ending: bool = true) -> void:
	# Chapter one is not on the tower yet: its posts and conversations climb nothing until the crossroads.
	if ChapterOneProgressScript.phase_of(chapter_one_progress) != ChapterOneProgressScript.PHASE_TOWER:
		return
	resolve_floor_transition_at_boundary()
	if tower_floor == 3 and pollution >= int(POLLUTION_FLOOR_THRESHOLDS[3]) and not formal_floor_three_complete:
		complete_floor_three()
	# 第四层终极任务完成后,隐藏结局只在下一次有效互动完成时解锁,不打断出口出现的当下。
	if may_unlock_hidden_ending and tower_floor == 4 and ending_route == "hidden" and floor4_task_complete and not ending_unlocked:
		ending_unlocked = true
		record_event("出口承认了你。")


func _meme_rarity_from_tags(tags: Array) -> int:
	return clampi(1 + int(floor(float(tags.size()) / 2.0)), 1, 5)


func _contains_all_ids(values: Array, required_ids: Array) -> bool:
	for required_id in required_ids:
		if required_id not in values:
			return false
	return true


func _unique(values: Array) -> Array:
	var result: Array = []
	for value in values:
		if value not in result:
			result.append(value)
	return result

