extends RefCounted
## What the narrator has to say: about a thing as it stands now, and on an occasion. A level writes its own lines in
## `content/words/<level id>.json`; for everything else -- and for whatever words have made of a thing -- the lines of
## `content/words/common.json` fit any thing of any level.
##
## A line is one string in each language with "/" between its words. {name} is the thing, {word} what it was made into;
## "*" marks the word a change hangs on.

const Reader = preload("res://scripts/words/word_reader.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const COMMON_PATH := "res://content/words/common.json"
const LEVEL_PATH := "res://content/words/%s.json"
const AXES_SAID := ["there", "roles", "no_exit", "up", "turned", "many", "size", "tall", "near", "moves", "alive", "sound", "light", "open", "right", "colour"]

static var _common := {}

var _level := {}
## The axis each thing was changed on last: that is what he speaks about.
var _last := {}
var _turns := {}


func _init(level_id: String) -> void:
	var path := LEVEL_PATH % level_id
	if FileAccess.file_exists(path):
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_level = read if read is Dictionary else {}


static func common() -> Dictionary:
	if _common.is_empty():
		_common = JSON.parse_string(FileAccess.get_file_as_string(COMMON_PATH))
	return _common


func changed(thing: Thing, axis: StringName) -> void:
	_last[thing.id] = axis


## The line about a thing: {"tokens", "id": its name in the save, "axis": what change it tells of, "loaded": the number of
## the word that change hangs on, or -1}.
func about(thing: Thing, locale: String, setting: Dictionary, taken: Dictionary) -> Dictionary:
	var axis := _axis_to_tell(thing)
	if axis != &"":
		return _about_change(thing, axis, locale)
	var line := _fitting(_entry(thing.line_key()), setting)
	var id := thing.line_key()
	if not line.is_empty():
		id += "#%d" % int(line.get("_number", 0))
		var found := _made(_text(line, locale), thing, "", locale, id, &"")
		var name_at := _name_at(found["tokens"], thing, locale)
		if name_at < 0 or name_at not in (taken.get(id + "/" + locale, []) as Array):
			return found
		var robbed: Dictionary = line.get("robbed", common()["robbed"])
		return _made(_text(robbed, locale), thing, "", locale, id + "?", &"")
	id = "is:" + str(thing.id)
	var plain := _made(_text(common()["plain"], locale), thing, "", locale, id, &"")
	if _name_at(plain["tokens"], thing, locale) in (taken.get(id + "/" + locale, []) as Array):
		return _made(_text(common()["robbed"], locale), thing, "", locale, id + "?", &"")
	return plain


## A line for an occasion ("unknown", "hint_1"...): the level's own before the common ones, one after the other. `kind` is what
## it is about: the kind of thing that is missing, or the word he can make nothing of.
func for_occasion(occasion: String, locale: String, setting: Dictionary, kind := "") -> Dictionary:
	var choice: Array = _all_fitting((_level.get("says", {}) as Dictionary).get(occasion, []), setting)
	if choice.is_empty():
		choice = _all_fitting((common()["says"] as Dictionary).get(occasion, []), setting)
	if choice.is_empty():
		return {"tokens": PackedStringArray(), "id": "", "axis": &"", "loaded": -1}
	var turn := int(_turns.get(occasion, 0))
	_turns[occasion] = turn + 1
	var line: Dictionary = choice[turn % choice.size()]
	var named := Thing.new()
	named.kinds = [StringName(kind if not kind.is_empty() else "exit")]
	var id := "%s#%d" % [occasion, int(line.get("_number", 0))]
	var text := _text(line, locale)
	var found := _made(text, named, kind, locale, id + ":" + kind if text.contains("{word}") else id, &"")
	found["about"] = StringName(str(line.get("about", "")))
	return found


## What he says by himself in a show of the level's, one line after the other, each in every language: what "recites" has in the line file under
## a name, or lines that are given as they are.
func recital(what: Variant) -> Array:
	if what is String or what is StringName:
		return (_level.get("recites", {}) as Dictionary).get(String(what), [])
	return Array(what).map(func(said: Variant) -> Dictionary: return said if said is Dictionary else {"zh": str(said), "ja": str(said), "en": str(said)})


## The words of a line that is about nothing in particular.
static func words_of(line: Dictionary, locale: String) -> PackedStringArray:
	return _made(_text(line, locale), Thing.new(), "", locale, "", &"")["tokens"]


## A key and what it does, for the foot of the picture.
static func hint(name: String, locale: String) -> Array:
	var entry: Dictionary = (common()["hints"] as Dictionary).get(name, {})
	return entry.get(Reader._language(locale), [])


## What the thing is called in a language: the first name of what it is.
static func name_of(kinds: Array, locale: String) -> String:
	for kind: Variant in kinds:
		var names: Array = Reader.kind_entry(StringName(kind)).get(Reader._language(locale), [])
		if not names.is_empty():
			return str(names[0])
	return {"zh": "东西", "ja": "もの", "en": "thing"}[Reader._language(locale)]


# --- choosing -----------------------------------------------------------------------------------------------------------


func _axis_to_tell(thing: Thing) -> StringName:
	if thing.state.is_empty():
		return &""
	var last: StringName = _last.get(thing.id, &"")
	if last != &"" and thing.state.has(last) and _tells(thing, last):
		return last
	for axis: String in AXES_SAID:
		if thing.state.has(StringName(axis)) and _tells(thing, StringName(axis)):
			return StringName(axis)
	return &""


## An axis put back to plain, where the level made it otherwise, has nothing to tell.
func _tells(thing: Thing, axis: StringName) -> bool:
	if axis == &"colour":
		return str(thing.state[axis]) != ""
	return axis in [&"roles", &"no_exit"] or thing.shown(axis) > 1 or axis != &"many" and thing.shown(axis) != 0


func _about_change(thing: Thing, axis: StringName, locale: String) -> Dictionary:
	var value: Variant = thing.state[axis]
	var key := str(axis)
	var word := ""
	match axis:
		&"roles":
			var role := StringName((value as Array)[-1])
			key = "exit" if role == &"exit" else "role"
			word = _person_name(role, locale) if role in [&"me", &"you"] else name_of([role], locale)
		&"no_exit":
			key = "no_exit"
		&"colour":
			word = _colour_word(str(value), locale)
		_:
			if axis == &"tall" and not thing.kinds.is_empty() and str(thing.kinds[0]) in (common()["long_things"] as Array):
				key = "long"
			key += "+" if thing.shown(axis) > 0 else "-"
	# A level may have its own answer to what is done to a thing of its.
	var own: Dictionary = (_level.get("changed", {}) as Dictionary).get(thing.line_key(), {})
	var entry: Dictionary = own.get(key, (common()["changed"] as Dictionary).get(key, {}))
	if entry.is_empty():
		return _made(_text(common()["plain"], locale), thing, "", locale, "is:" + str(thing.id), &"")
	return _made(_text(entry, locale), thing, word, locale, "%s:%s:%s" % [thing.id, key, word], axis)


func _person_name(who: StringName, locale: String) -> String:
	return str((Reader.lexicon()["joints"][str(who)][Reader._language(locale)] as Array)[0])


func _colour_word(colour: String, locale: String) -> String:
	for id: String in Reader.lexicon()["states"]:
		var entry: Dictionary = Reader.lexicon()["states"][id]
		if entry["axis"] == "colour" and entry["to"] is String and entry["to"] == colour:
			var names: Array = entry[Reader._language(locale)]
			return str(names[1] if Reader._language(locale) == "zh" and names.size() > 1 else names[0])
	return ""


func _entry(key: String) -> Array:
	var lines: Dictionary = _level.get("lines", {})
	var entry: Variant = lines.get(key, [])
	return entry if entry is Array else [entry]


func _all_fitting(raw: Variant, setting: Dictionary) -> Array:
	var out := []
	var list: Array = raw if raw is Array else [raw]
	for number in list.size():
		var line: Dictionary = (list[number] as Dictionary).duplicate()
		line["_number"] = number
		var when: Dictionary = line.get("when", {})
		if when.keys().all(func(what: String) -> bool: return _matches(setting.get(what), when[what])):
			out.append(line)
	return out


func _fitting(raw: Array, setting: Dictionary) -> Dictionary:
	var all := _all_fitting(raw, setting)
	# The most particular one: a line for this round before one for any.
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.get("when", {}) as Dictionary).size() > (b.get("when", {}) as Dictionary).size())
	return all[0] if not all.is_empty() else {}


static func _matches(is_now: Variant, asked: Variant) -> bool:
	if asked is Array:
		return (asked as Array).any(func(one: Variant) -> bool: return _matches(is_now, one))
	if asked is float or asked is int:
		return (is_now is int or is_now is float) and is_equal_approx(float(is_now), float(asked))
	return str(is_now) == str(asked)


# --- making -------------------------------------------------------------------------------------------------------------


static func _text(line: Dictionary, locale: String) -> String:
	var language := Reader._language(locale)
	return str(line.get(language, line.get("en", line.get("zh", ""))))


static func _made(text: String, thing: Thing, word: String, locale: String, id: String, axis: StringName) -> Dictionary:
	var tokens := PackedStringArray()
	var loaded := -1
	for raw in text.split("/", false):
		var token := raw
		if token.begins_with("*"):
			token = token.substr(1)
			loaded = tokens.size()
		if token.contains("{"):
			token = token.replace("{name}", name_of(thing.kinds, locale)).replace("{word}", word)
		if tokens.is_empty() and Reader._language(locale) == "en" and not token.is_empty():
			token = token[0].to_upper() + token.substr(1)
		if not token.is_empty():
			tokens.append(token)
	return {"tokens": tokens, "id": id, "axis": axis, "loaded": loaded}


static func _name_at(tokens: PackedStringArray, thing: Thing, locale: String) -> int:
	for index in tokens.size():
		var sense := Reader.sense(tokens[index], locale)
		if sense.get("group", "") == "things" and StringName(sense["id"]) in thing.kinds:
			return index
	return -1
