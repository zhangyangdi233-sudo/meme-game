extends SceneTree
## Whatever a thing is like, by the level or by what was said before: said to be something it is that, said not to be it
## it is not, and said to be as usual there is nothing left to be seen of any word. For every state in the list, in every language.
## And a thing said to be another one is that, until it is said not to be it: then it is only itself again.

const Reader = preload("res://scripts/words/word_reader.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const World = preload("res://scripts/words/word_world.gd")
const KINDS := {"zh": "箱子", "ja": "箱", "en": "box"}
const NOT := {"zh": "不", "ja": "ない", "en": "not"}
const USUAL := {"zh": "正常", "ja": "正常", "en": "normal"}
const COLOURS := ["", "red", "blue"]

var _failures: Array[String] = []
var _world := World.new()
var _asked := 0


func _init() -> void:
	var states: Dictionary = Reader.lexicon()["states"]
	for locale: String in KINDS:
		for id: String in states:
			var word: String = states[id][locale][0]
			var axis := StringName(states[id]["axis"])
			for nature: Dictionary in _natures(axis):
				for before: Dictionary in _histories(axis, nature):
					_ask(locale, word, states[id], axis, nature, before)
		for kind: String in Reader.lexicon()["things"]:
			_ask_what_it_is(locale, kind)
	if _failures.is_empty():
		print("words truth tests passed (%d sentences)" % _asked)
	for failure in _failures.slice(0, 20):
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _ask(locale: String, word: String, entry: Dictionary, axis: StringName, nature: Dictionary, before: Dictionary) -> void:
	var to: Variant = entry["to"] if entry["to"] is String else int(entry["to"])
	var named: String = KINDS[locale]
	var is_so := _thing(nature, before)
	_tell(is_so, [named, word], locale)
	_check(entry.get("plain", false) or _is(is_so, axis, to), "%s %s: it is not so" % [named, word], nature, before, is_so)
	var again := _thing(nature, is_so.state)
	_tell(again, [named, word], locale)
	_check(entry.get("plain", false) or _is(again, axis, to), "%s %s, said twice: it is not so any more" % [named, word], nature, before, again)
	for start: Dictionary in [before, is_so.state, again.state]:
		var is_not := _thing(nature, start)
		_tell(is_not, [named, word, NOT[locale]] if locale == "ja" else [named, NOT[locale], word], locale)
		_check(not _is(is_not, axis, to), "%s not %s: it is so all the same" % [named, word], nature, start, is_not)
	var usual := _thing(nature, is_so.state)
	_tell(usual, [named, USUAL[locale]], locale)
	_check(_is_as_it_should(usual), "%s %s after %s: something is left" % [named, USUAL[locale], word], nature, is_so.state, usual)
	var itself := _thing(nature, is_so.state)
	_tell(itself, [named, "だ", named] if locale == "ja" else [named, "是" if locale == "zh" else "is", named], locale)
	_check(itself.state == usual.state, "%s is %s says something else than that it is as usual" % [named, named], nature, is_so.state, itself)


func _ask_what_it_is(locale: String, kind: String) -> void:
	var word: String = Reader.lexicon()["things"][kind][locale][0]
	var role := &"exit" if str(Reader.kind_entry(kind).get("as", kind)) == "exit" else StringName(kind)
	if kind == "firebox":
		return
	var named: String = KINDS[locale]
	var is_it := _thing({}, {})
	_tell(is_it, [named, "は", word, "だ"] if locale == "ja" else [named, "是" if locale == "zh" else "is", word], locale)
	_check(is_it.has_role(role), "%s is %s: it is not" % [named, word], {}, {}, is_it)
	var is_not := _thing({}, is_it.state)
	_tell(is_not, [named, "は", word, "ではない"] if locale == "ja" else [named, "不是" if locale == "zh" else "is not", word], locale)
	_check(is_not.state.is_empty(), "%s is not %s: something is left" % [named, word], {}, is_it.state, is_not)


func _tell(thing: Thing, words: Array, locale: String) -> void:
	_asked += 1
	var claims := Reader.read(words, locale)
	if claims.size() != 1:
		_failures.append("%s: %d claims and not one" % [" ".join(PackedStringArray(words)), claims.size()])
	for claim in claims:
		thing.state = _world._after(claim, thing)


## The side it shows: what was said of it, else how it was made.
func _is(thing: Thing, axis: StringName, to: Variant) -> bool:
	match axis:
		&"colour":
			return str(thing.state.get(axis, thing.by_nature.get(axis, ""))) == str(to)
		&"many":
			return int(thing.state.get(axis, thing.by_nature.get(axis, 1))) == int(to)
		&"there":
			return signi(int(thing.state.get(axis, thing.by_nature.get(axis, 1)))) == signi(int(to))
	var side := thing.shown(axis) if thing.state.has(axis) else int(thing.by_nature.get(axis, 0))
	# What has nothing wrong with it stands straight.
	return signi(side) == signi(int(to)) or axis == &"right" and int(to) > 0 and side == 0


func _is_as_it_should(thing: Thing) -> bool:
	for axis: Variant in thing.state:
		if StringName(axis) in Thing.TWO_SIDED or not thing.by_nature.has(axis) or str(thing.state[axis]) not in ["0", "", "1"]:
			return false
	return thing.by_nature.keys().all(func(axis: Variant) -> bool: return StringName(axis) in Thing.TWO_SIDED or thing.state.has(axis))


func _natures(axis: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{}]
	match axis:
		&"colour": out.append({axis: "red"})
		&"many": out.append({axis: 9})
		&"there": out.append({axis: -1})
		_: out.append_array([{axis: 1}, {axis: -1}])
	return out


## What may have been said of it before: anything a sentence can leave behind on this axis.
func _histories(axis: StringName, nature: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{}]
	var values: Array = COLOURS if axis == &"colour" else ([1, 2, 12] if axis == &"many" else ([-1, 1] if axis == &"there" else [-1, 0, 1]))
	if World.FURTHEST.has(axis):
		values = values + [-2, 2]
	for value: Variant in values:
		if value != nature.get(axis, null) and not (nature.is_empty() and str(value) in ["0", "", "1"] and axis in [&"many", &"colour"]):
			out.append({axis: value})
	return out


func _thing(nature: Dictionary, state: Dictionary) -> Thing:
	return Thing.made("it", [&"firebox"], Vector3.ZERO, {"nature": nature, "state": state.duplicate()})


func _check(holds: bool, what: String, nature: Dictionary, before: Dictionary, thing: Thing) -> void:
	if not holds:
		_failures.append("%s (made %s, was %s, now %s)" % [what, nature, before, thing.state])
