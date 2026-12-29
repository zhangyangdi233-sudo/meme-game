class_name ElevatorRidePage
extends RefCounted
## What is written in a black of the elevator's ride, by somebody at a keyboard: letters first, then the characters they stand for, as one types Chinese.
## It begins as any text does. From page to page more of it is only nearly right: characters turn into others that look like them while one reads, a
## sentence says itself over and over, and in the end characters are made of halves that do not belong together. Whoever has read it turns the page.
## The planner's text, shortened (2026-12-27); after it comes the diary (`ElevatorRideDiary`).

## A word: the letters typed for it and what they give. Without letters it comes by itself, character by character.
## `turns`: [line, character, what it turns into, seconds after the last word]. "社/机" is the left of the one with the right of the other, "需-要" the upper
## half with the lower. `rots`: what alone is left of the page in the end, and in how many seconds all else goes.
const PAGES := {
	&"institution": {"lines": [
		[["lssls", "历史上来说，"], ["shjq", "社会机器"], ["queshao", "缺少"], ["ldrk", "劳动人口，"]],
		[["dzl", "导致了"], ["jsbyd", "精神病院的"], ["cx", "出现。"]],
	]},
	&"others": {"lines": [
		[["zczq", "在此之前，"], ["gds", "更多是"], ["wo", "“我”"], ["rw", "认为"]],
		[["nh", "你和"], ["wod", "“我”的"], ["sikaofs", "思考方式"], ["byy", "不一样。"]],
		[["wl", "为了"], ["bfa", "不妨碍"], ["wo", "“我”"], ["srwd", "所认为的"], ["dds", "大多数，"]],
		[["wyjn", "我要将你"], ["qiujin", "囚禁"], ["ql", "起来。"]],
	], "turns": [[2, 12, "太", 1.3], [3, 4, "因", 2.1]]},
	&"medicine": {"lines": [
		[["jsby", "精神病院"], ["yj", "以及"], ["jsyx", "精神医学"], ["ddans", "的诞生，"]],
		[["cdl", "承担了"], ["weihu", "维护"], ["shzx", "杜会秩序"]],
		[["yj", "以及"], ["zhiliao", "“冶疗”"], ["dshjn", "的社会机熊。"]],
	], "turns": [[0, 8, "社/院"], [0, 12, "涎"], [1, 7, "铁"], [2, 7, "扯"], [0, 3, "阮"], [2, 3, "冶/神"]], "every": 0.55},
	&"dangerous": {"lines": [
		[["rgbns", "如果不能说"], ["tdtrs", "他对他人是"], ["wxd", "“危险的”，"]],
		[["ntdzj", "那他对自己"], ["js", "就是"], ["wxd", "“危险的”。"]],
		[["", "那他对自已就是“危脸的”。"]],
		[["", "那也对目已就是“厄捡的”。"]],
		[["", "哪地对目巳就是“厄检白勺”。"]],
	], "turns": [[2, 8, "危/险"], [3, 1, "他/神"], [4, 9, "险/社"], [4, 1, "神/也"]], "every": 0.4},
	&"needed": {"lines": [
		[["jsbhz", "精神病患者，"]],
		[["jsb", "既是被"], ["shjq", "社会机器"], ["xuyao", "需要，"], ["ysb", "也是被"], ["shjq", "社会机器"], ["paoqi", "抛弃。"]],
		[["xydym", "需要的一面，"], ["s", "是"], ["shjq", "社会机器"], ["csd", "产生的"], ["yuwang", "欲望。"]],
		[["pqdym", "抛弃的一面，"], ["s", "是"], ["shjqd", "社会机器的"], ["ql", "权力"], ["ningshi", "凝视。"]],
	], "rots": ["凝视", 2.9]},
}
## A practised hand: letters a second, how much sooner or later one may come, and how long it takes to choose the characters and to go to the next line.
const LETTERS := 12.5
const UNEVEN := 0.35
const CHOOSES := 0.13
const NEXT_LINE := 0.34
const BY_ITSELF := 15.0
const BEGINS := 0.45
## It is there so long after the last change before it goes, for whoever turned the page early.
const LAST_LOOK := 0.5

var name: StringName
var time := 0.0
## Everything is written, for how long.
var complete := false
var since_complete := 0.0
## What stands there: a line's characters one by one, the letters nobody has chosen characters for yet and the line they are in.
var lines: Array[PackedStringArray] = []
var letters := ""
var row := 0
## All that will have been written, for its place on the screen.
var whole: Array[PackedStringArray] = []
## [line, character] -> when it last turned into something else (`time`).
var changed := {}
## The keys struck in the last step of time, by their names in `ElevatorRideSound`.
var struck: Array[StringName] = []

## [when, line, letters, characters or null, sound]
var _strokes: Array[Array] = []
var _next := 0
var _turns: Array[Array] = []
var _turned := 0
var _wants_on := false
var _last_change := 0.0


func _init(which: StringName) -> void:
	name = which
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(which)
	var of: Dictionary = PAGES[which]
	var at := BEGINS
	for line: Array in of["lines"]:
		var here := lines.size()
		lines.append(PackedStringArray())
		whole.append(PackedStringArray())
		for word: Array in line:
			for index in String(word[0]).length():
				at += (1.0 + dice.randf_range(-UNEVEN, UNEVEN)) / LETTERS
				_strokes.append([at, here, String(word[0]).left(index + 1), null, &"key"])
			if String(word[0]).is_empty():
				for character in String(word[1]):
					at += 1.0 / BY_ITSELF
					_strokes.append([at, here, "", character, &"key"])
			else:
				at += CHOOSES
				_strokes.append([at, here, "", word[1], &"key_long"])
			whole[here].append_array(String(word[1]).split(""))
		at += NEXT_LINE
	var every := float(of.get("every", 0.0))
	for turn: Array in of.get("turns", []):
		_turns.append([float(turn[3]) if turn.size() > 3 else every * (_turns.size() + 1.5), turn[0], turn[1], turn[2]])
	if of.has("rots"):
		_let_rot(of["rots"][0], of["rots"][1], dice)


## One step of time.
func advance(delta: float) -> void:
	struck.clear()
	time += delta
	while _next < _strokes.size() and float(_strokes[_next][0]) <= time:
		_strike(_strokes[_next])
		struck.append(_strokes[_next][4])
		_next += 1
	if not complete:
		complete = _next == _strokes.size()
		return
	since_complete += delta
	while _turned < _turns.size() and float(_turns[_turned][0]) <= since_complete:
		_turn(_turns[_turned])


## The player wants to go on: what is not written yet stands there at once, and the next time the page goes.
func turn() -> void:
	if not complete:
		while _next < _strokes.size():
			_strike(_strokes[_next])
			_next += 1
		complete = true
		struck.append(&"key_long")
		return
	_wants_on = true
	# What would still have turned does so now; only a page that goes by itself keeps its pace.
	while not PAGES[name].has("rots") and _turned < _turns.size():
		_turn(_turns[_turned])


func over() -> bool:
	return _wants_on and _turned == _turns.size() and (_turned == 0 or time - _last_change > LAST_LOOK)


## How long all of it has stood there unchanged (seconds), 0 while something still changes. Who had the rest of it at once has the time its typing would
## have taken to read it.
func still_for() -> float:
	var since := maxf(maxf(_last_change, time - since_complete), float(_strokes[-1][0]))
	return maxf(time - since, 0.0) if complete and _turned == _turns.size() else 0.0


## Whether it waits for the player.
func waits() -> bool:
	return complete and not _wants_on and (_turned == _turns.size() or not PAGES[name].has("rots"))


func _strike(stroke: Array) -> void:
	row = stroke[1]
	letters = stroke[2]
	if stroke[3] != null:
		lines[row].append_array(String(stroke[3]).split(""))


func _turn(turn: Array) -> void:
	lines[turn[1]][turn[2]] = turn[3]
	changed[[turn[1], turn[2]]] = time
	_last_change = time
	_turned += 1


## Everything but `stays` turns into something made of two of its characters, and then into nothing, here and there.
func _let_rot(stays: String, seconds: float, dice: RandomNumberGenerator) -> void:
	for line in whole.size():
		var written := "".join(whole[line])
		var kept := written.find(stays)
		for index in whole[line].size():
			if kept >= 0 and index >= kept and index < kept + stays.length():
				continue
			var goes := dice.randf_range(0.45, 1.0) * seconds
			var others := whole[(line + 1) % whole.size()]
			var other := others[dice.randi() % (others.size() - 1)]
			if not whole[line][index] in "，。“”" and not other in "，。“”":
				_turns.append([goes * dice.randf_range(0.35, 0.8), line, index, whole[line][index] + ("/" if dice.randf() < 0.7 else "-") + other])
			_turns.append([goes, line, index, ""])
	_turns.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
