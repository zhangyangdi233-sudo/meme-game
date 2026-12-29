extends SceneTree
## What he makes of words that lie side by side, in all three languages: what is plain to see for the player has to be plain
## for him. And every word that can be taken anywhere in the game is either known to him, or one of those that only join.

const Reader = preload("res://scripts/words/word_reader.gd")

## Words parted by "/", and what they say: whom : what, one claim after the other.
const SENTENCES := {
	"zh": [
		["灯/变红", "lamp: colour red"], ["灯/变红了", "lamp: colour red"], ["灯/红", "lamp: colour red"], ["灯/是/红的", "lamp: colour red"],
		["门/变大", "door: size 1"], ["门/很大", "door: size 1"], ["门/很/大", "door: size 1"], ["门/不大", "door: size not 1"],
		["椅子/多", "chair: many 12"], ["椅子/很多", "chair: many 12"], ["椅子/七", "chair: many 7"], ["椅子/四/个", "chair: many 4"],
		["灯/关不掉", "lamp: light 1"], ["门/关着", "door: open -1"], ["门/不/关", "door: open not -1"], ["门/开了", "door: open 1"],
		["水/上来/了", "water: up 1"], ["字/吃掉了", "word: there -1"], ["椅子/躺下", "chair: up -1"], ["椅子/倒/了", "chair: turned 1"],
		["门/是/出口", "door: is exit"], ["门/不是/出口", "door: is not exit"], ["门/没有", "door: is not here"], ["没人", "person: is not here"],
		["门/不在", "door: there not 1"], ["全部/灯/变红", "all lamp: colour red"], ["都/变红", "all: colour red"], ["我/是/出口", "me: is exit"],
		["椅子/正常", "chair: is itself"], ["一切/正常", "all: is itself"], ["全部/椅子/正常", "all chair: is itself"], ["椅子/不/正常", "chair: right not 1"],
		["红/门", "door: colour red"], ["门/我", "door: is me"], ["门/是/门", "door: is itself"], ["出/口/门", "door: is exit"],
	],
	"ja": [
		["灯り/赤い", "lamp: colour red"], ["灯り/が/赤く/なった", "lamp: colour red"], ["灯り/が/赤くなった", "lamp: colour red"], ["ドア/が/大きくなる", "door: size 1"],
		["ドア/は/開かない", "door: open not 1"], ["ドア/が/開か/ない", "door: open not 1"], ["椅子/多い", "chair: many 12"], ["椅子/七つ", "chair: many 7"],
		["すべて/正常", "all: is itself"], ["椅子/は/いつも/の/とおり", "chair: is itself"], ["椅子/は/正常/ではない", "chair: right not 1"],
		["ドア/は/出口/だ", "door: is exit"], ["ドア/は/出口/ではない", "door: is not exit"], ["字/なくなった", "word: there -1"], ["ドア/近く", "door: near 1"],
	],
	"en": [
		["the/lamp/is/red", "lamp: colour red"], ["the/door/is/bigger", "door: size 1"], ["the/door/not/opening", "door: open not 1"], ["seven/chairs", "chair: many 7"],
		["Everything/is/normal", "all: is itself"], ["the/chair/is not/normal", "chair: right not 1"],
		["the/door/is/an/exit", "door: is exit"], ["the/door/is not/an/exit", "door: is not exit"], ["the/chairs/falling", "chair: up -1"], ["the/room/is/turned", "room: turned 1"],
	],
}
## What looks as if it said something and does not.
const EMPTY := {"zh": ["每天", "当天", "一直", "门口", "小心", "昨天", "一下", "的", "说"], "ja": ["毎日", "少し", "から", "昨日"], "en": ["other", "thing", "yours", "over", "never mind"]}
const STUMBLES := {"zh": [["灯/满意", "满意"], ["灯/的", ""], ["灯/变红", ""], ["我/也/昨天", "昨天"]], "ja": [["灯り/昨日", "昨日"], ["灯り/から", ""]], "en": [["the/lamp/remembers", "remembers"], ["the/lamp/red", ""]]}

var _failures: Array[String] = []


func _init() -> void:
	for locale: String in SENTENCES:
		for pair: Array in SENTENCES[locale]:
			_same(_said(str(pair[0]).split("/"), locale), pair[1], "%s, %s" % [locale, pair[0]])
	for locale: String in EMPTY:
		for word: String in EMPTY[locale]:
			_same(_said([word], locale), "", "%s, %s alone" % [locale, word])
	for locale: String in STUMBLES:
		for pair: Array in STUMBLES[locale]:
			_same(Reader.stumbles(Array(str(pair[0]).split("/")), locale), pair[1], "%s, he stumbles in %s" % [locale, pair[0]])
	_test_the_words_of_the_list_mean_what_they_are_listed_for()
	if _failures.is_empty():
		print("words reader tests passed")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


## No word stands in the list twice in one language, or the later one would silently win.
func _test_the_words_of_the_list_mean_what_they_are_listed_for() -> void:
	var lexicon := Reader.lexicon()
	for locale: String in SENTENCES:
		var seen := {}
		for group: String in lexicon:
			for id: String in lexicon[group]:
				for word: String in lexicon[group][id].get(locale, []):
					if seen.has(word) and seen[word] != id:
						_failures.append("%s: \"%s\" is listed for %s and for %s" % [locale, word, seen[word], id])
					seen[word] = id


func _said(words: Array, locale: String) -> String:
	var out := PackedStringArray()
	for claim in Reader.read(words, locale):
		var who := str(claim["kind"]) if claim["who"] == "thing" else str(claim["who"])
		if claim.get("every", false) and who != "all":
			who = "all " + who
		var denied := "not " if claim.get("not", false) else ""
		match claim["says"]:
			"state": out.append("%s: %s %s%s" % [who, claim["axis"], denied, claim["to"]])
			"role": out.append("%s: is %s%s" % [who, denied, claim["role"]])
			"there": out.append("%s: is %shere" % [who, denied])
			"plain": out.append("%s: is itself" % who)
			_: out.append("%s: %s" % [who, claim["says"]])
	return ", ".join(out)


func _same(got: String, wanted: String, what: String) -> void:
	if got != wanted:
		_failures.append("%s: he reads \"%s\" and not \"%s\"" % [what, got, wanted])
