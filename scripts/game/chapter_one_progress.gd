class_name ChapterOneProgress
extends RefCounted
## Chapter one's progress rules on one progress dictionary: the opening narration is read one line at a time, the
## knock sounds on its line, and the door opens into the basement only once the narration is read and the knock heard.
## The basement is played in three rounds (five before the planner's 2026-12-16 cut, four before that of 2026-12-17): a round is delivered when one of its room's escapes holds
## (`RoomRules.open_exits`), which makes an object of the room its exit (`exits`); leaving by one starts the next round,
## and the last round's exit leads to the last passage, the dream. Crossing it reaches the next level: the demo's end
## (`LEVEL_ORDER`), or in the full version floor two (`FULL_LEVEL_ORDER`).
## A round also records which of its room's one-shot events have started (`events`) and which of them the light switch
## ended (`ended`), so neither a save nor walking back replays one (#114); the next round starts with none.
## It records too whether the player has talked to the round's NPC behind the door (`talked`), who knocks until then (#129).
## Every rule returns the next progress; a refused step returns the progress unchanged. `MemeGameState` keeps the
## dictionary in the `chapter_one_progress` model and saves it with the run.

const PHASE_OPENING := "opening"
const PHASE_BASEMENT := "basement"
## The black water and the white door between two levels, without narration or knock.
const PHASE_PASSAGE := "passage"
## The demo's last level: its end screen.
const PHASE_DEMO_END := "demo_end"
## Where the dream's elevator goes in the full version.
const PHASE_FLOOR_TWO := "floor_two"
## A run that skipped chapter one, or a save made before chapter one existed: the tower street.
const PHASE_TOWER := "tower"
const PHASES := [PHASE_OPENING, PHASE_BASEMENT, PHASE_PASSAGE, PHASE_DEMO_END, PHASE_FLOOR_TWO, PHASE_TOWER]
## The order the levels are played in, the only place that says which level follows which: the demo's, and the full
## version's. A new level also brings its own phase and stage; the passage leads to it from here.
const LEVEL_ORDER := [PHASE_OPENING, PHASE_BASEMENT, PHASE_DEMO_END]
const FULL_LEVEL_ORDER := [PHASE_OPENING, PHASE_BASEMENT, PHASE_FLOOR_TWO]
## Spoken lines in the opening narration (the catalog's `opening` list): the planner cut the manuscript's 29 to five
## clicks on 2026-12-17, so a slow player still reaches the dream.
const OPENING_LINE_COUNT := 5
## The line shown when the knock sounds: the last one, which says the subconscious is ready.
const KNOCK_LINE_INDEX := 4
const BASEMENT_ROUND_COUNT := 3
## A basement round's NPC, and the one-route conversation it holds (no choices, no button).
const BASEMENT_NPC_ACTOR_TYPE := "basement_npc"
const LINEAR_CONVERSATION_MODE := "linear"

## A new run's progress. `PropertyKeys` uses it as the model's initial value. `passage_round` is the basement round a
## passage leads back into when it was entered through the portal (zero: the passage leads on to `passage_to`). `arrived`: the ride to floor two was taken to
## its end, so that whoever comes back to the run need not take all of it again.
const INITIAL := {
	"phase": PHASE_OPENING,
	"line_index": 0,
	"narration_complete": false,
	"knock_complete": false,
	"round": 0,
	"delivered": false,
	"exits": [],
	"events": [],
	"ended": [],
	"talked": false,
	"passage_to": "",
	"passage_round": 0,
	"arrived": false,
}
## The things of a basement room a rule can make the way out (#144); `RoomContent` checks the room data against it and
## the chapter stage answers F at every place of each.
const EXIT_OBJECTS := ["door", "stairs", "tv", "table", "chair", "clock", "light"]
## The way out words made of anything else (`BasementWords`): the stage knows where it is.
const WORD_EXIT := "words"
## The exit door behind the NPC: what the NPC's help opens, and all a delivery saved before exit objects opened.
const DOOR_EXIT := "door"


static func initial() -> Dictionary:
	return INITIAL.duplicate(true)


static func tower() -> Dictionary:
	var progress := initial()
	progress["phase"] = PHASE_TOWER
	return progress


## Reads any saved value back into a progress the rules accept. Unknown or broken values start the opening over;
## a step that was never earned (a knock before its line, a basement without the door) is dropped.
static func normalize(raw: Variant) -> Dictionary:
	var progress := initial()
	if not raw is Dictionary:
		return progress
	var source: Dictionary = raw
	var phase: Variant = source.get("phase", PHASE_OPENING)
	if not phase is String or phase not in PHASES:
		return progress
	if phase == PHASE_TOWER:
		return tower()
	progress["line_index"] = clampi(_integer_or(source.get("line_index", 0), 0), 0, OPENING_LINE_COUNT - 1)
	progress["narration_complete"] = _is_true(source.get("narration_complete", false))
	if progress["narration_complete"]:
		progress["line_index"] = OPENING_LINE_COUNT - 1
	progress["knock_complete"] = _is_true(source.get("knock_complete", false)) and int(progress["line_index"]) >= KNOCK_LINE_INDEX
	if phase == PHASE_OPENING or not door_ready(progress):
		return progress
	progress["phase"] = phase
	if phase == PHASE_BASEMENT:
		progress["round"] = clampi(_integer_or(source.get("round", 1), 1), 1, BASEMENT_ROUND_COUNT)
		progress["exits"] = _exit_names(source.get("exits", []))
		if progress["exits"].is_empty() and _is_true(source.get("delivered", false)):
			progress["exits"] = [DOOR_EXIT]
		progress["delivered"] = not progress["exits"].is_empty()
		progress["events"] = _names(source.get("events", []))
		progress["ended"] = _names(source.get("ended", [])).filter(func(event_id: String) -> bool: return event_id in progress["events"])
		progress["talked"] = _is_true(source.get("talked", false))
	elif phase == PHASE_PASSAGE:
		# A passage entered through the portal leads back into the basement, at the round after the one left.
		var back_to := _integer_or(source.get("passage_round", 0), 0)
		var passage_to: Variant = source.get("passage_to", "")
		if passage_to is String and passage_to == PHASE_BASEMENT and back_to >= 2 and back_to <= BASEMENT_ROUND_COUNT:
			progress["passage_to"] = PHASE_BASEMENT
			progress["passage_round"] = back_to
			return progress
		progress["passage_to"] = passage_to if _follows_basement(passage_to) else next_level(PHASE_BASEMENT)
	elif phase == PHASE_FLOOR_TWO:
		progress["arrived"] = _is_true(source.get("arrived", false))
	return progress


## The same run in the version of the game that plays its levels in `order`. The demo and the full version share one save:
## whoever has left the basement for good finds behind the dream what this version has there.
static func in_order(progress: Dictionary, order: Array) -> Dictionary:
	var next := progress.duplicate(true)
	if leads_past_basement(progress):
		next["passage_to"] = next_level(PHASE_BASEMENT, order)
	elif _follows_basement(phase_of(progress)) and phase_of(progress) not in order:
		next["phase"] = next_level(PHASE_BASEMENT, order)
	return next


static func phase_of(progress: Dictionary) -> String:
	return str(progress.get("phase", PHASE_OPENING))


## The level after `level` in `order`, or empty after the last one or for a level off the table.
static func next_level(level: String, order: Array = LEVEL_ORDER) -> String:
	var index := order.find(level)
	if index < 0 or index + 1 >= order.size():
		return ""
	return str(order[index + 1])


## The demo's end has been reached.
static func demo_ended(progress: Dictionary) -> bool:
	return phase_of(progress) == PHASE_DEMO_END


## The passage being walked is the last one: the dream after the last round, whose elevator ends the demo or goes on to
## floor two.
static func leads_past_basement(progress: Dictionary) -> bool:
	return phase_of(progress) == PHASE_PASSAGE and _follows_basement(progress.get("passage_to", ""))


## The dream's elevator goes on to floor two.
static func leads_to_floor_two(progress: Dictionary) -> bool:
	return phase_of(progress) == PHASE_PASSAGE and progress.get("passage_to", "") == PHASE_FLOOR_TWO


## The player has stood on floor two: the ride there was not broken off.
static func has_arrived(progress: Dictionary) -> bool:
	return phase_of(progress) == PHASE_FLOOR_TWO and bool(progress.get("arrived", false))


## The player steps out of the elevator on floor two.
static func arrive(progress: Dictionary) -> Dictionary:
	var next := progress.duplicate(true)
	next["arrived"] = phase_of(progress) == PHASE_FLOOR_TWO
	return next


## The run has left the basement behind, so nothing it earned there can be missing.
static func past_basement(progress: Dictionary) -> bool:
	return phase_of(progress) not in [PHASE_OPENING, PHASE_BASEMENT]


## The basement round being played, or zero outside the basement (the opening and the tower).
static func round_of(progress: Dictionary) -> int:
	if phase_of(progress) != PHASE_BASEMENT:
		return 0
	return int(progress.get("round", 0))


## The opening narration is on screen: movement, look and the phone stay locked.
static func is_reading_narration(progress: Dictionary) -> bool:
	return phase_of(progress) == PHASE_OPENING and not bool(progress.get("narration_complete", false))


## The knock should sound now: its line is shown (or already read) and it has not been heard to the end.
static func knock_due(progress: Dictionary) -> bool:
	if phase_of(progress) != PHASE_OPENING or bool(progress.get("knock_complete", false)):
		return false
	return bool(progress.get("narration_complete", false)) or int(progress.get("line_index", 0)) >= KNOCK_LINE_INDEX


static func door_ready(progress: Dictionary) -> bool:
	return (
		phase_of(progress) == PHASE_OPENING
		and bool(progress.get("narration_complete", false))
		and bool(progress.get("knock_complete", false))
	)


## Shows the next line, or completes the narration after the last one.
static func advance_narration(progress: Dictionary) -> Dictionary:
	if not is_reading_narration(progress):
		return progress
	var next := progress.duplicate(true)
	var line_index := int(progress.get("line_index", 0))
	if line_index >= OPENING_LINE_COUNT - 1:
		next["narration_complete"] = true
	else:
		next["line_index"] = line_index + 1
	return next


## The knock played to its end.
static func complete_knock(progress: Dictionary) -> Dictionary:
	if not knock_due(progress):
		return progress
	var next := progress.duplicate(true)
	next["knock_complete"] = true
	return next


## The player opened the white door: the basement's first round begins.
static func open_door(progress: Dictionary) -> Dictionary:
	if not door_ready(progress):
		return progress
	return _enter_level(progress, next_level(PHASE_OPENING))


## The room's escapes that hold made `objects` exits: the round is delivered, and each object stays an exit until the
## player leaves the round. Objects already open are kept; nothing new to open changes nothing.
static func deliver(progress: Dictionary, objects: Array) -> Dictionary:
	if phase_of(progress) != PHASE_BASEMENT:
		return progress
	var open := exits(progress)
	for object_name: String in _exit_names(objects):
		if object_name not in open:
			open.append(object_name)
	if open == exits(progress):
		return progress
	var next := progress.duplicate(true)
	next["exits"] = open
	next["delivered"] = true
	return next


## The exits of the round are exactly these now: what words made a way out they can take back again.
static func set_exits(progress: Dictionary, objects: Array) -> Dictionary:
	if phase_of(progress) != PHASE_BASEMENT:
		return progress
	var open := _exit_names(objects)
	if open == exits(progress):
		return progress
	var next := progress.duplicate(true)
	next["exits"] = open
	next["delivered"] = not open.is_empty()
	return next


## The room objects this round has made its exits, in the order they opened; empty outside the basement.
static func exits(progress: Dictionary) -> Array:
	if phase_of(progress) != PHASE_BASEMENT:
		return []
	return _exit_names(progress.get("exits", []))


## The basement has a way out once this round is delivered.
static func exit_open(progress: Dictionary) -> bool:
	return not exits(progress).is_empty()


## The exit door is locked until the door is one of this round's exits.
static func door_open(progress: Dictionary) -> bool:
	return DOOR_EXIT in exits(progress)


## The room's one-shot event `event_id` started this round. An event starts once; outside the basement nothing does.
static func start_event(progress: Dictionary, event_id: String) -> Dictionary:
	if phase_of(progress) != PHASE_BASEMENT or event_id.is_empty() or event_id in started_events(progress):
		return progress
	var next := progress.duplicate(true)
	(next["events"] as Array).append(event_id)
	return next


## The light switch ended `event_ids`, events of this round that had started. Each is ended once.
static func end_events(progress: Dictionary, event_ids: Array) -> Dictionary:
	var ended := ended_events(progress)
	for event_id: Variant in event_ids:
		if event_id is String and event_id in started_events(progress) and event_id not in ended:
			ended.append(event_id)
	if ended == ended_events(progress):
		return progress
	var next := progress.duplicate(true)
	next["ended"] = ended
	return next


## The ids of this round's one-shot events that have started, in the order they started; empty outside the basement.
static func started_events(progress: Dictionary) -> Array:
	if phase_of(progress) != PHASE_BASEMENT:
		return []
	return _names(progress.get("events", []))


## The ids of this round's started events the light switch has ended.
static func ended_events(progress: Dictionary) -> Array:
	if phase_of(progress) != PHASE_BASEMENT:
		return []
	return _names(progress.get("ended", []))


## The player started talking to this round's NPC behind the door: from now on it no longer knocks. Outside the
## basement nobody is there.
static func talk_to_npc(progress: Dictionary) -> Dictionary:
	if phase_of(progress) != PHASE_BASEMENT or talked_to_npc(progress):
		return progress
	var next := progress.duplicate(true)
	next["talked"] = true
	return next


## Whether the player has talked to this round's NPC; false outside the basement.
static func talked_to_npc(progress: Dictionary) -> bool:
	return phase_of(progress) == PHASE_BASEMENT and _is_true(progress.get("talked", false))


## The player left by `exit_object`, one of this round's exits: the next round begins, or after the last the
## passage to the level `order` puts after the basement. Any other object, or no next level, holds.
static func leave_round(progress: Dictionary, exit_object: String, order: Array = LEVEL_ORDER) -> Dictionary:
	if exit_object not in exits(progress):
		return progress
	var next := progress.duplicate(true)
	next["delivered"] = false
	next["exits"] = []
	next["events"] = []
	next["ended"] = []
	next["talked"] = false
	if round_of(progress) < BASEMENT_ROUND_COUNT:
		next["round"] = round_of(progress) + 1
		return next
	var passage_to := next_level(PHASE_BASEMENT, order)
	if passage_to.is_empty():
		return progress
	next["phase"] = PHASE_PASSAGE
	next["round"] = 0
	next["passage_to"] = passage_to
	return next


## The player walked into the portal they fixed in the room: the round is left for the white door's passage without an
## exit of its own (planner's design, 2026-10-31). The passage leads to the next round; after the last, to the level
## `order` puts after the basement, as its own passage does. Outside the basement, or with no next level, it holds.
static func leave_round_by_portal(progress: Dictionary, order: Array = LEVEL_ORDER) -> Dictionary:
	if phase_of(progress) != PHASE_BASEMENT:
		return progress
	var next := progress.duplicate(true)
	next["delivered"] = false
	next["exits"] = []
	next["events"] = []
	next["ended"] = []
	next["talked"] = false
	next["phase"] = PHASE_PASSAGE
	next["round"] = 0
	if round_of(progress) < BASEMENT_ROUND_COUNT:
		next["passage_to"] = PHASE_BASEMENT
		next["passage_round"] = round_of(progress) + 1
		return next
	var passage_to := next_level(PHASE_BASEMENT, order)
	if passage_to.is_empty():
		return progress
	next["passage_to"] = passage_to
	next["passage_round"] = 0
	return next


## The basement round the passage leads back into (it was entered through the portal), or zero for a passage that leads on.
static func passage_round(progress: Dictionary) -> int:
	if phase_of(progress) != PHASE_PASSAGE or progress.get("passage_to", "") != PHASE_BASEMENT:
		return 0
	var back_to := _integer_or(progress.get("passage_round", 0), 0)
	return back_to if back_to >= 2 and back_to <= BASEMENT_ROUND_COUNT else 0


## The player walked into the white door's light: the level the passage leads to begins, or the basement round it leads
## back into.
static func cross_passage(progress: Dictionary) -> Dictionary:
	if phase_of(progress) != PHASE_PASSAGE:
		return progress
	var back_to := passage_round(progress)
	var next := _enter_level(progress, str(progress.get("passage_to", "")))
	if back_to > 0:
		next["round"] = back_to
	return next


## Whether a run that got this far must already carry the phone: it lies on the basement's table in round one, so
## any later round or anything past the basement has it. Used where nobody saw it picked up (a jump, a save made
## before it existed).
static func phone_earned(progress: Dictionary) -> bool:
	return past_basement(progress) or round_of(progress) > 1


## Development seam: starts a basement round fresh, as if the opening had been played. Out-of-range rounds are refused.
static func jump_to_round(progress: Dictionary, round_number: int) -> Dictionary:
	if round_number < 1 or round_number > BASEMENT_ROUND_COUNT:
		return progress
	var next := initial()
	next["line_index"] = OPENING_LINE_COUNT - 1
	next["narration_complete"] = true
	next["knock_complete"] = true
	next["phase"] = PHASE_BASEMENT
	next["round"] = round_number
	return next


## Development seam: starts floor two fresh, as if everything before it had been played, the ride there too.
static func jump_to_floor_two() -> Dictionary:
	return arrive(_enter_level(jump_to_round(initial(), BASEMENT_ROUND_COUNT), PHASE_FLOOR_TWO))


## Development seam: stands in the dream that leads there, as if everything before it had been played.
static func jump_to_dream() -> Dictionary:
	var next := _enter_level(jump_to_round(initial(), BASEMENT_ROUND_COUNT), PHASE_PASSAGE)
	next["passage_to"] = PHASE_FLOOR_TWO
	return next


## Starts `level` from its beginning; only the basement has rounds.
static func _enter_level(progress: Dictionary, level: String) -> Dictionary:
	var next := progress.duplicate(true)
	next["phase"] = level
	next["round"] = 1 if level == PHASE_BASEMENT else 0
	next["delivered"] = false
	next["exits"] = []
	next["events"] = []
	next["ended"] = []
	next["talked"] = false
	next["passage_to"] = ""
	next["arrived"] = false
	next["passage_round"] = 0
	return next


## `level` is played after the basement, in the demo or in the full version.
static func _follows_basement(level: Variant) -> bool:
	return [LEVEL_ORDER, FULL_LEVEL_ORDER].any(func(order: Array) -> bool: return order.find(level) > order.find(PHASE_BASEMENT))


static func _integer_or(raw: Variant, fallback: int) -> int:
	if raw is int:
		return raw
	# A JSON number reads back as a float; accept whole numbers only, never text.
	if raw is float and is_finite(raw) and raw == floorf(raw):
		return int(raw)
	return fallback


## The distinct exit objects of a saved list, in order; anything that is not one of `EXIT_OBJECTS` is dropped.
static func _exit_names(raw: Variant) -> Array:
	var names: Array = []
	for entry: Variant in raw if raw is Array else []:
		if entry is String and (entry in EXIT_OBJECTS or entry == WORD_EXIT) and entry not in names:
			names.append(entry)
	return names


## The distinct non-empty names of a saved list, in order; anything that is not a name is dropped.
static func _names(raw: Variant) -> Array:
	var names: Array = []
	for entry: Variant in raw if raw is Array else []:
		if entry is String and not entry.is_empty() and entry not in names:
			names.append(entry)
	return names


static func _is_true(raw: Variant) -> bool:
	return raw is bool and raw
