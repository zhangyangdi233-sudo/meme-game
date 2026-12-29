extends RefCounted
## Reads what words put side by side say. Nobody is asked for grammar: every word is looked up in
## `content/words/lexicon.json`, and from the things, states and small joining words found, in whatever order they lie, it
## makes claims -- the least surprising ones it can. A heap of words that says nothing gives no claims, never an error.
##
## A claim is a dictionary:
##   who    "thing" (with `kind`), "this" (what was spoken of last), "me", "you", "here" or "all"
##   every  true: all of that kind, not one of them
##   says   "state": `axis` goes `to` (`not`: away from it)      "role": it is a `role` too (`not`: no longer)
##          "there": it is here (`not`: it is not)               "plain": it is only itself again, as it should be
##          "undo": what was said last is taken back
## `strong` is 2 where the sentence says very.

const LEXICON_PATH := "res://content/words/lexicon.json"
const WHO := ["this", "me", "you", "at", "all"]
## What a word for a state may end with and still say the same.
const ENDINGS := {"zh": "的了着", "ja": "なのに"}
## 「赤く」, 「赤くなった」 and 「赤かった」 say what 「赤い」 says; "bigger", "closed" and "falling" what "big", "close" and "fall" say.
const BENT := {"ja": ["くなった", "くなって", "くなる", "かった", "くて", "く"], "en": ["ing", "est", "er", "ed", "es", "d", "s", "r"]}
## Joining words that one scrap may begin with: 变红, 很大, 没人, 都红.
const LEADS := ["is", "much", "all", "not", "isnt", "hasnt", "has"]
## So many scraps at most are tried as one word.
const TOGETHER := 3
const DENIALS := ["not", "isnt", "hasnt"]

static var _lexicon := {}
static var _index := {}


static func lexicon() -> Dictionary:
	if _lexicon.is_empty():
		_lexicon = JSON.parse_string(FileAccess.get_file_as_string(LEXICON_PATH))
	return _lexicon


## What a kind of thing is: its entry in the word list, or an empty one.
static func kind_entry(kind: StringName) -> Dictionary:
	return (lexicon()["things"] as Dictionary).get(str(kind), {})


## The sense of a word: {"group": "things" / "states" / "joints", "id"}; empty for a word that only fills the sentence.
static func sense(word: String, locale: String) -> Dictionary:
	var words := _words_of(locale)
	var clean := word.strip_edges()
	var found: Dictionary = words.get(clean, words.get(clean.to_lower(), {}))
	if found.is_empty() and clean.length() > 1:
		for stem in _stems(clean.to_lower(), _language(locale)):
			found = words.get(stem, {})
			if found.get("group", "") == "states":
				return found
		return {}
	return found


## What a word may come from: 「大的」 from 「大」.
static func _stems(word: String, language: String) -> PackedStringArray:
	var out := PackedStringArray()
	if word.right(1) in ENDINGS.get(language, ""):
		out.append(word.left(-1))
	for ending: String in BENT.get(language, []):
		var stem := word.trim_suffix(ending)
		if stem == word or stem.is_empty():
			continue
		if language == "ja":
			out.append(stem + "い")
		elif stem.length() > 2:
			out.append_array([stem, stem + "e", stem + "s"])
			if stem[-1] == stem[-2]:
				out.append(stem.left(-1))
	return out


## The word he stumbles over: one that says nothing to him and looks as if it should, not one that only joins the others.
static func stumbles(words: Array, locale: String) -> String:
	var language := _language(locale)
	var bears := RegEx.create_from_string("..") if language == "zh" else RegEx.create_from_string("[\\p{Han}\\p{Katakana}]" if language == "ja" else "\\w{4}")
	for word: Variant in words:
		if senses([word], locale).is_empty() and bears.search(str(word)) != null:
			return str(word).strip_edges()
	return ""


## What scraps say that lie side by side. Where one says nothing by itself, it and its neighbours may make a word (出, 口), or it holds
## several (不在): they are read as if they were written that way. What still says nothing is left out.
static func senses(words: Array, locale: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var known := _words_of(locale)
	var between := " " if _language(locale) == "en" else ""
	var alone := words.map(func(word: Variant) -> Dictionary: return sense(str(word), locale))
	var at := 0
	while at < words.size():
		var step := 1
		var found: Dictionary = alone[at]
		for length in range(mini(TOGETHER, words.size() - at), 1, -1):
			if not _wants_neighbours(words, alone, at, length, locale):
				continue
			var whole := between.join(words.slice(at, at + length).map(func(word: Variant) -> String: return str(word).strip_edges().to_lower()))
			if known.has(whole):
				found = known[whole]
				step = length
				break
		if not found.is_empty():
			out.append(found)
		else:
			out.append_array(_inside(str(words[at]), locale))
		at += step
	return out


## Whether there is one among these that says nothing by itself. A state's ending does not count: 走 with 了 after it still says 走.
static func _wants_neighbours(words: Array, alone: Array, at: int, length: int, locale: String) -> bool:
	for index in range(at, at + length):
		if (alone[index] as Dictionary).is_empty():
			var ending: bool = index > at and str(words[index]).strip_edges() in ENDINGS.get(_language(locale), "") and (alone[index - 1] as Dictionary).get("group", "") == "states"
			if not ending:
				return true
	return false


## The senses of the words one scrap is made of, if nothing is left over and it says something as a whole: it denies (不在 is 不 and
## 在, 開かない is 開か and ない), or a joining word leads (变红, 很大, 都是). 门口 is not a door, 一直 is neither one nor straight, and 每天
## and 当天 have no sky.
static func _inside(word: String, locale: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pieces := cut(word, locale)
	for piece in pieces:
		var found := sense(piece, locale)
		if found.is_empty():
			if not out.is_empty() and out[-1]["group"] == "states" and piece in ENDINGS.get(_language(locale), ""):
				continue
			out.clear()
			return out
		out.append(found)
	var joins := out.all(func(one: Dictionary) -> bool: return one["group"] == "joints")
	var denies := func(one: Dictionary) -> bool: return one["id"] in DENIALS or one["id"] == "all"
	var whole: bool = out.size() > 1 and (out[0]["id"] in DENIALS or joins and out.any(denies) or _leads(out) and "当" not in pieces)
	if not whole and not (out.size() > 1 and _language(locale) == "ja" and out[-1]["id"] in DENIALS):
		out.clear()
	return out


## Joining words, and at the end what they lead to: a state after any of them, a thing only after "is", "has" and "no".
static func _leads(found: Array[Dictionary]) -> bool:
	for one in found.slice(0, -1):
		if one["group"] != "joints" or one["id"] not in LEADS or one["id"] in ["much", "all"] and found[-1]["group"] == "things":
			return false
	return found[-1]["group"] != "joints"


## The first word a sense has in a language: what a scrap says after the language was changed.
static func word_for(found: Dictionary, locale: String) -> String:
	if found.is_empty():
		return ""
	var entry: Dictionary = lexicon()[found["group"]][found["id"]]
	return str((entry.get(_language(locale), [""]) as Array)[0])


## Cuts running text into words of the list, longest first; what is in between stays as it is.
static func cut(text: String, locale: String) -> PackedStringArray:
	var words := _words_of(locale)
	var longest := 1
	for word: String in words:
		longest = maxi(longest, word.length())
	var spaced := _language(locale) == "en"
	var out := PackedStringArray()
	var rest := ""
	var at := 0
	while at < text.length():
		var taken := ""
		var starts := not spaced or at == 0 or not _is_letter(text[at - 1]) or not _is_letter(text[at])
		if starts:
			for length in range(mini(longest, text.length() - at), 0, -1):
				var piece := text.substr(at, length)
				var ends := not spaced or at + length >= text.length() or not _is_letter(text[at + length]) or not _is_letter(piece[-1])
				if ends and (words.has(piece) or words.has(piece.to_lower())):
					taken = piece
					break
		if taken.is_empty():
			rest += text[at]
			at += 1
			continue
		if not rest.strip_edges().is_empty():
			out.append(rest.strip_edges())
		rest = ""
		out.append(taken)
		at += taken.length()
	if not rest.strip_edges().is_empty():
		out.append(rest.strip_edges())
	return out


## The claims of a row of words.
static func read(words: Array, locale: String) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for found in senses(words, locale):
		var id: String = found["id"]
		match found["group"]:
			"things":
				items.append({"t": "thing", "kind": id})
			"states":
				items.append({"t": "state", "id": id})
			"joints":
				match id:
					"isnt":
						items.append({"t": "not", "bound": true})
						items.append({"t": "is"})
					"hasnt":
						items.append({"t": "not", "bound": true})
						items.append({"t": "has"})
					_:
						items.append({"t": id} if id not in WHO else {"t": "who", "who": id})
	return _claims(items, _language(locale) == "ja")


## Whether two readings say the same: used to see what has become new in a sentence that lost a word.
static func new_in(after: Array[Dictionary], before: Array[Dictionary]) -> Array[Dictionary]:
	var known := {}
	for claim in before:
		known[_key(claim)] = true
	return after.filter(func(claim: Dictionary) -> bool: return not known.has(_key(claim)))


# --- sentences ----------------------------------------------------------------------------------------------------


static func _claims(items: Array[Dictionary], negates_after: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var clause := _clause(negates_after)
	for index in items.size():
		var item := items[index]
		match item["t"]:
			"stop":
				_flush(clause, out)
				clause = _clause(negates_after)
			"and":
				clause["joined"] = true
			"much":
				clause["strong"] = 2
			"not":
				# Before what it denies, or in Japanese after it; at the end of a sentence it can only look back.
				var next: String = items[index + 1]["t"] if index + 1 < items.size() else "stop"
				var back: bool = not (clause["states"] as Array).is_empty() or not (clause["objects"] as Array).is_empty() or clause["verb"] != ""
				if back and not item.has("bound") and (negates_after or next in ["stop", "and"]):
					if not (clause["states"] as Array).is_empty() and clause["verb"] != "is":
						clause["states"][-1]["not"] = not clause["states"][-1]["not"]
					else:
						clause["denied"] = not clause["denied"]
				else:
					clause["not"] = not clause["not"]
			"is", "has":
				if clause["verb"] != "" and (not (clause["objects"] as Array).is_empty() or not (clause["states"] as Array).is_empty()):
					clause = _next(clause, out, true)
				clause["verb"] = item["t"]
				# In Japanese the joining word comes last: "the door, the exit, is".
				if (clause["subjects"] as Array).size() >= 2 and not clause["joined"] and (clause["objects"] as Array).is_empty() and (clause["states"] as Array).is_empty():
					clause["objects"] = [(clause["subjects"] as Array).pop_back()]
				if clause["not"]:
					clause["denied"] = not clause["denied"]
					clause["not"] = false
			"state":
				(clause["states"] as Array).append({"id": item["id"], "not": clause["not"]})
				clause["not"] = false
			"who":
				if item["who"] == "all":
					clause["every"] = true
				else:
					clause = _noun(clause, item, out)
			"thing":
				clause = _noun(clause, item, out)
	_flush(clause, out)
	return out


static func _clause(noun_first: bool) -> Dictionary:
	return {"subjects": [], "verb": "", "objects": [], "states": [], "not": false, "denied": false, "every": false, "strong": 1, "joined": false, "noun_first": noun_first}


## A thing or a person comes up: the second half of "is" and "has", one more to speak about, or the next sentence.
static func _noun(clause: Dictionary, item: Dictionary, out: Array[Dictionary]) -> Dictionary:
	var subjects: Array = clause["subjects"]
	var states: Array = clause["states"]
	# "This door": the pointing word and the thing are one.
	if not subjects.is_empty() and item["t"] == "thing" and (clause["objects"] as Array).is_empty() and states.is_empty() \
			and clause["verb"] == "" and subjects[-1].get("who", "") in ["this", "at"]:
		subjects[-1] = {"t": "thing", "kind": item["kind"], "pointed": true}
		return clause
	# "Here is a big door", "the wall has a red door": what is said before the noun is said of it, not of the place or of what has it.
	var place: bool = not subjects.is_empty() and subjects[-1].get("who", "") == "at"
	if not subjects.is_empty() and item["t"] == "thing" and (clause["objects"] as Array).is_empty() and not states.is_empty() \
			and (clause["verb"] == "has" and not clause["noun_first"] or place and (clause["verb"] != "" or clause["noun_first"])):
		clause["subjects"] = [item]
		clause["verb"] = ""
		return clause
	if clause["verb"] != "" and (clause["objects"] as Array).is_empty() and states.is_empty():
		if clause["not"]:
			clause["denied"] = not clause["denied"]
			clause["not"] = false
		(clause["objects"] as Array).append(item)
		return clause
	var said: bool = not states.is_empty() or not (clause["objects"] as Array).is_empty()
	if said and not subjects.is_empty():
		var next := _next(clause, out, false)
		(next["subjects"] as Array).append(item)
		return next
	if clause["not"] and subjects.is_empty() and states.is_empty():
		clause["denied"] = not clause["denied"]
		clause["not"] = false
	subjects.append(item)
	return clause


static func _next(clause: Dictionary, out: Array[Dictionary], keeps_subject: bool) -> Dictionary:
	_flush(clause, out)
	var next := _clause(clause["noun_first"])
	next["not"] = clause["not"]
	if keeps_subject:
		next["subjects"] = (clause["subjects"] as Array).duplicate()
	return next


static func _flush(clause: Dictionary, out: Array[Dictionary]) -> void:
	var noun_first: bool = clause["noun_first"]
	var subjects: Array = clause["subjects"]
	var objects: Array = clause["objects"]
	var states: Array = clause["states"]
	var denied: bool = clause["denied"] != clause["not"]
	var verb: String = clause["verb"]
	# Two things and nothing between them: the one is the other. "Door and window" stay two.
	if verb == "" and states.is_empty() and subjects.size() >= 2 and not clause["joined"]:
		verb = "is"
		objects = [subjects[-1]]
		subjects = subjects.slice(0, -1)
	# "An exit there is", "an exit it is": the noun before a last verb is what is said, not what it is said of.
	if objects.is_empty() and states.is_empty() and not subjects.is_empty() and (verb == "has" or (verb == "is" and noun_first)):
		objects = [subjects[-1]]
		subjects = subjects.slice(0, -1)
	if not objects.is_empty():
		var object: Dictionary = objects[0]
		if verb == "has" and (subjects.is_empty() or subjects[0].get("who", "") == "at" or subjects[0].get("kind", "") in ["room", "corridor"]):
			if _is_exit(object):
				_say(out, clause, {"who": "all"} if denied else {"who": "this"}, {"says": "role", "role": "exit", "not": denied})
			elif object["t"] == "thing" or denied and object["who"] in ["me", "you"]:
				_say(out, clause, object, {"says": "there", "not": denied})
		else:
			for subject: Dictionary in (subjects if not subjects.is_empty() else [_nobody_named(clause)]):
				var one := subject
				var other := object
				if _is_exit(one) and not _is_exit(other):
					one = object
					other = subject
				if one.get("who", "") == "at":
					one = {"t": "who", "who": "this"}
				if one["t"] == other["t"] and one.get("kind", "") == other.get("kind", "") and one.get("who", "") == other.get("who", ""):
					_say(out, clause, one, {"says": "there", "not": true} if denied else {"says": "plain", "not": false})
				else:
					_say(out, clause, one, {"says": "role", "role": other.get("kind", other.get("who", "")), "not": denied})
	if not states.is_empty():
		var about: Array = subjects
		if about.is_empty():
			about = [_nobody_named(clause)]
		elif not objects.is_empty() and verb == "has":
			about = objects
		for state: Dictionary in states:
			var entry: Dictionary = lexicon()["states"][state["id"]]
			var is_not: bool = state["not"] != clause["denied"]
			for subject: Dictionary in about:
				if entry.get("plain", false) and not is_not:
					_say(out, clause, subject, {"says": "plain", "not": false})
				else:
					_say(out, clause, subject, {"says": "state", "axis": entry["axis"], "to": int(entry["to"]) if entry["to"] is float else entry["to"], "not": is_not, "strong": clause["strong"]})
	elif objects.is_empty() and verb != "is":
		if subjects.is_empty():
			if denied and verb == "":
				out.append({"who": "this", "says": "undo"})
		elif verb == "" or denied:
			for subject: Dictionary in subjects:
				if subject["t"] == "thing" and (denied or not _is_exit(subject)):
					_say(out, clause, subject, {"says": "there", "not": denied})
				elif subject["t"] == "thing":
					_say(out, clause, {"who": "this"}, {"says": "role", "role": "exit", "not": false})
				elif denied and subject["who"] in ["me", "you"]:
					_say(out, clause, subject, {"says": "there", "not": true})


## Of whom a sentence speaks that names nobody: of the thing before her, or, with "all", of everything.
static func _nobody_named(clause: Dictionary) -> Dictionary:
	return {"t": "who", "who": "all" if clause["every"] else "this"}


static func _is_exit(item: Dictionary) -> bool:
	return item["t"] == "thing" and (item["kind"] == "exit" or str(kind_entry(item["kind"]).get("as", "")) == "exit")


static func _say(out: Array[Dictionary], clause: Dictionary, subject: Dictionary, claim: Dictionary) -> void:
	var said := claim.duplicate()
	if subject.has("kind"):
		said["who"] = "thing"
		said["kind"] = subject["kind"]
		if _is_exit(subject):
			said["kind"] = "exit"
		if subject.get("pointed", false):
			said["pointed"] = true
	else:
		said["who"] = "here" if subject["who"] == "at" else subject["who"]
	if said.get("role", "") != "" and str(kind_entry(said["role"]).get("as", "")) == "exit":
		said["role"] = "exit"
	said["every"] = clause["every"]
	out.append(said)


static func _key(claim: Dictionary) -> String:
	var who: String = claim["who"]
	if claim.get("pointed", false):
		who = "this"
	return "%s|%s|%s|%s|%s|%s" % [who, "" if who == "this" else claim.get("kind", ""), claim["says"], claim.get("axis", claim.get("role", "")), claim.get("to", ""), claim.get("not", false)]


# --- words --------------------------------------------------------------------------------------------------------


static func _language(locale: String) -> String:
	return "zh" if locale.begins_with("zh") else ("ja" if locale.begins_with("ja") else "en")


static func _words_of(locale: String) -> Dictionary:
	var language := _language(locale)
	if not _index.has(language):
		var words := {}
		for group: String in lexicon():
			for id: String in lexicon()[group]:
				for word: String in lexicon()[group][id].get(language, []):
					words[word] = {"group": group, "id": id}
					if not words.has(word.to_lower()):
						words[word.to_lower()] = words[word]
		_index[language] = words
	return _index[language]


static func _is_letter(character: String) -> bool:
	return character.to_lower() != character.to_upper() or character == "'"
