extends RefCounted
## What words have made of a level. It takes the claims of a sentence (`word_reader.gd`), finds whom they speak of, writes
## down how that stands now and has it changed; a claim the level cannot live with is taken back as if never said. It
## keeps no picture and no sound: `thing_changer.gd` and the level do.
##
## Nothing here can leave the player without a way on: things are only ever changed, not lost -- a thing that is gone
## still has its place, its line and its name -- and after each change the level is asked whether the way out stands.

const Reader = preload("res://scripts/words/word_reader.gd")
const Level = preload("res://scripts/words/word_level.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const Changer = preload("res://scripts/words/thing_changer.gd")

## A thing has become other than it was. `axis` is what was moved last, for whoever speaks about it next.
signal changed(thing: Thing, axis: StringName, value: Variant)
## Emida ("me") or the narrator ("you") was spoken about.
signal person_changed(who: StringName, state: Dictionary, sudden: bool)

const EXIT := &"exit"
## Axes that know only one side: not to be turned round is to stand as before.
const ONE_WAY := [&"turned", &"moves", &"alive", &"near"]
## The furthest an axis goes, however often "very" is said.
const FURTHEST := {&"size": 2, &"tall": 2, &"near": 2, &"up": 2, &"light": 2}
const UNDO_STEPS := 24
## So many are "many".
const MANY := 12
## Whom a word means, of several: one in the picture (so far from the middle of it, radians); what is beside that or behind the
## player's back counts as so much farther off. So many of the nearest are asked whether they can be seen, as far as this.
const IN_THE_PICTURE := 0.77
const ASIDE := 3.6
const BEHIND := 4.2
const ASKED := 14
const IN_SIGHT := 14.0

var level: Level
var changer: Changer
var people := {&"me": {}, &"you": {}}
var _things := {}
var _order: Array[Thing] = []
var _undo: Array[Dictionary] = []
## What the player has taken along (ids): it is in no level any more, and no sentence brings it back.
var taken_along := {}
## What was said about things that are not here now: the player is in another part of the level. It holds when they are again.
var _elsewhere := {}


func bind(to: Level, with: Changer) -> void:
	level = to
	changer = with
	level.general = with
	level.prepare(with)
	with.riders = func(id: StringName) -> Array: return _order.filter(func(one: Thing) -> bool: return one.on == id)
	refresh()
	if not level.things_changed.is_connected(refresh):
		level.things_changed.connect(refresh)


## The level is no longer there; nothing is changed back.
func leave() -> void:
	if level != null and is_instance_valid(level) and level.things_changed.is_connected(refresh):
		level.things_changed.disconnect(refresh)
	level = null
	changer = null
	_things.clear()
	_order = []
	_undo.clear()
	_elsewhere.clear()
	people = {&"me": {}, &"you": {}}


## Asks the level for its things again. What was said about them stays said, also of those that are not here now.
func refresh() -> void:
	var before := _things.duplicate()
	for id: StringName in before:
		var state: Dictionary = (before[id] as Thing).state
		if state.is_empty():
			_elsewhere.erase(id)
		else:
			_elsewhere[id] = state
	_things.clear()
	_order = []
	for thing in level.things():
		if thing.takes.is_empty() or not taken_along.has(thing.what_is_taken()):
			_order.append(thing)
		elif thing.stands(&"there") >= 0:
			_elsewhere.erase(thing.id)
			thing.state = {&"there": -1}
			_show(thing, true)
	var come: Array[Thing] = []
	for thing in _order:
		_things[thing.id] = thing
		if _elsewhere.has(thing.id):
			thing.state = _elsewhere[thing.id]
			_elsewhere.erase(thing.id)
			if not before.has(thing.id):
				come.append(thing)
	for thing in come:
		_show(thing, true)


func things() -> Array[Thing]:
	return _order


func thing(id: StringName) -> Thing:
	return _things.get(id)


## Makes true what the claims say. `about` is the thing spoken of last ("this"), `eye` where the player is.
## Returns {"changed": Array of things, "people": Array of names, "answer": the key of the narrator's word on it when
## nothing came of it ("unknown", "not_here", "already", "no_way", or the level's own), "kind": the kind he misses}.
func tell(claims: Array[Dictionary], about: Thing, eye: Vector3) -> Dictionary:
	var outcome := {"changed": [], "people": [], "answer": "", "kind": ""}
	if claims.is_empty():
		outcome["answer"] = "unknown"
		return outcome
	var before := _snapshot()
	var moved := {}
	var answer := ""
	for claim in claims:
		if claim["says"] == "undo":
			var back := take_back()
			outcome["changed"] = back["things"]
			outcome["people"] = back["people"]
			if (back["things"] as Array).is_empty() and (back["people"] as Array).is_empty():
				answer = "already"
			continue
		var who := _who(claim, about, eye)
		if who.is_empty():
			answer = "not_here" if answer.is_empty() else answer
			outcome["kind"] = claim.get("kind", "")
		for one: Variant in who:
			if one is Thing:
				var next := _after(claim, one)
				var refused := _refusal(one, next)
				if not refused.is_empty():
					answer = refused
				elif next.hash() != (one as Thing).state.hash():
					moved[one] = _moved_axis((one as Thing).state, next)
					(one as Thing).state = next
			else:
				var next := _person_after(claim, one)
				if next.hash() != (people[one] as Dictionary).hash():
					people[one] = next
					(outcome["people"] as Array).append(one)
	if moved.is_empty() and (outcome["people"] as Array).is_empty() and (outcome["changed"] as Array).is_empty():
		outcome["answer"] = answer if not answer.is_empty() else "already"
		return outcome
	for one: Thing in moved:
		_show(one, false)
	if not moved.is_empty() and not level.way_out_stands():
		for one: Thing in moved:
			one.state = before["things"].get(one.id, {})
			_show(one, false)
		people = before["people"]
		return {"changed": [], "people": [], "answer": "no_way", "kind": ""}
	if not moved.is_empty() or not (outcome["people"] as Array).is_empty():
		_undo.append(before)
		if _undo.size() > UNDO_STEPS:
			_undo.pop_front()
	for one: Thing in moved:
		(outcome["changed"] as Array).append(one)
		var axis: StringName = moved[one]
		changed.emit(one, axis, one.state.get(axis))
	for who: StringName in outcome["people"]:
		person_changed.emit(who, people[who], false)
	return outcome


## What would come of these claims, without doing anything: "" if something would change, else the key of the answer.
func would(claims: Array[Dictionary], about: Thing, eye: Vector3) -> String:
	if claims.is_empty():
		return "unknown"
	var answer := ""
	for claim in claims:
		if claim["says"] == "undo":
			if not _undo.is_empty() and not _stands_as(_undo.back()):
				return ""
			continue
		var who := _who(claim, about, eye)
		if who.is_empty() and answer.is_empty():
			answer = "not_here"
		for one: Variant in who:
			if one is Thing:
				var next := _after(claim, one)
				var refused := _refusal(one, next)
				if not refused.is_empty():
					answer = refused
				elif next.hash() != (one as Thing).state.hash():
					return ""
			elif _person_after(claim, one).hash() != (people[one] as Dictionary).hash():
				return ""
	return answer if not answer.is_empty() else "already"


## Whom these claims are about, for a level that has something to get ready (`word_level.gd`: `will_change`).
func meant(claims: Array[Dictionary], about: Thing, eye: Vector3) -> Array[Thing]:
	var out: Array[Thing] = []
	for claim in claims:
		if claim["says"] == "undo":
			continue
		for one: Variant in _who(claim, about, eye):
			if one is Thing and one not in out:
				out.append(one)
	return out


## The player has gone out by a way that words made and is still in this level: whatever was made one is none any more.
func spend_ways_out() -> void:
	_undo.clear()
	for one in _order:
		if EXIT in (one.state.get(&"roles", []) as Array):
			let_go_of_role(one)
	for who: StringName in people:
		if EXIT in ((people[who] as Dictionary).get(&"roles", []) as Array):
			var next: Dictionary = (people[who] as Dictionary).duplicate(true)
			(next[&"roles"] as Array).erase(EXIT)
			if (next[&"roles"] as Array).is_empty():
				next.erase(&"roles")
			people[who] = next
			person_changed.emit(who, next, false)


func let_go_of_role(one: Thing) -> void:
	var next := one.state.duplicate(true)
	var roles: Array = next[&"roles"]
	roles.erase(EXIT)
	if roles.is_empty():
		next.erase(&"roles")
	one.state = next
	_show(one, false)


## Takes the last sentence back. Returns what changed with it: {"things": Array of things, "people": Array of names}.
func take_back() -> Dictionary:
	var out := {"things": [], "people": []}
	if _undo.is_empty():
		return out
	var before: Dictionary = _undo.pop_back()
	for one in _order:
		var was: Dictionary = before["things"].get(one.id, {})
		if was.hash() != one.state.hash():
			one.state = was
			_show(one, false)
			(out["things"] as Array).append(one)
	for who: StringName in people:
		if (before["people"][who] as Dictionary).hash() != (people[who] as Dictionary).hash():
			people[who] = before["people"][who]
			person_changed.emit(who, people[who], false)
			(out["people"] as Array).append(who)
	return out


func _stands_as(before: Dictionary) -> bool:
	return _snapshot().hash() == before.hash()


## One axis of a thing as the level made it: the word that said otherwise was taken away.
func let_go(one: Thing, axis: StringName) -> void:
	if not one.state.has(axis):
		return
	_undo.append(_snapshot())
	var next := one.state.duplicate(true)
	if axis == &"roles":
		# What it was made into goes with all that came with it.
		for role: StringName in (next[axis] as Array).duplicate():
			_set_role_back(next, role)
	next.erase(axis)
	one.state = next
	_show(one, false)


## He no longer says so: what these claims held true is given up, whether words or the level had made it so. Returns the
## things that changed.
func unsay(claims: Array[Dictionary], about: Thing, eye: Vector3) -> Array:
	var before := _snapshot()
	var out := []
	for claim in claims:
		if claim["says"] != "state":
			continue
		for one: Variant in _who(claim, about, eye):
			if not one is Thing:
				continue
			var said := _after(claim, one)
			var axis := StringName(claim["axis"])
			var alias: Dictionary = Reader.kind_entry((one as Thing).kinds[0]).get("alias", {}) if not (one as Thing).kinds.is_empty() else {}
			if alias.get(str(axis)) is String:
				axis = StringName(alias[str(axis)])
			if axis in [&"colour", &"many"]:
				if not (one as Thing).state.has(axis) or said.hash() != (one as Thing).state.hash():
					continue
				said.erase(axis)
			else:
				var way := signi(int(claim["to"])) * (-1 if claim.get("not", false) else 1)
				if way == 0 or signi((one as Thing).stands(axis)) != way:
					continue
				said = (one as Thing).state.duplicate(true)
				_set_axis(said, one, axis, 0)
			if said.hash() == (one as Thing).state.hash() or not _refusal(one, said).is_empty():
				continue
			(one as Thing).state = said
			_show(one, false)
			out.append(one)
			changed.emit(one, axis, said.get(axis))
	if not out.is_empty():
		if level.way_out_stands():
			_undo.append(before)
		else:
			for one: Thing in out:
				one.state = before["things"].get(one.id, {})
				_show(one, false)
			return []
	return out


## Everything is again as the level made it.
func clear() -> void:
	_undo.clear()
	_elsewhere.clear()
	for one in _order:
		if not one.state.is_empty():
			one.state = {}
			_show(one, true)
	for who: StringName in people:
		if not (people[who] as Dictionary).is_empty():
			people[who] = {}
			person_changed.emit(who, {}, true)


## The ways out as they stand: what the level leads out by, less what words closed, and what words made one.
func ways_out() -> Array[Thing]:
	var out: Array[Thing] = []
	for one in _order:
		if one.has_role(EXIT):
			out.append(one)
	return out


## Anywhere is a way out: the room itself, Emida or the narrator was made one.
func leads_out_anywhere() -> bool:
	for one in _order:
		if one.surrounds and one.has_role(EXIT):
			return true
	return EXIT in (people[&"me"].get(&"roles", []) as Array) or EXIT in (people[&"you"].get(&"roles", []) as Array)


## How Emida sees after all that was said about her and about what is round her. A room that has grown is one she is
## small in. {"height": of her eyes, 1 is hers; "lift" metres; "roll" radians; "sway", "breath" 0..1; "red"... "tint"}.
func view() -> Dictionary:
	var me: Dictionary = people[&"me"]
	var out := {"height": 1.0, "lift": 0.0, "roll": 0.0, "sway": 0.0, "breath": 0.0, "tint": str(me.get(&"colour", "")), "faint": int(me.get(&"there", 1)) < 0, "dark": int(me.get(&"light", 0)) < 0}
	var size := int(me.get(&"size", 0)) + int(me.get(&"tall", 0))
	var up := int(me.get(&"up", 0))
	var turned := int(me.get(&"turned", 0)) != 0
	var askew := int(me.get(&"right", 0)) < 0
	var alive := int(me.get(&"alive", 0))
	for one in _order:
		if not one.surrounds:
			continue
		size -= one.shown(&"size") + one.shown(&"tall")
		up += signi(one.shown(&"up"))
		turned = turned != (one.shown(&"turned") != 0)
		askew = askew or one.shown(&"right") < 0
		alive = maxi(alive, one.shown(&"alive"))
	out["height"] = {-3: 0.24, -2: 0.36, -1: 0.62, 0: 1.0, 1: 1.3, 2: 1.48, 3: 1.52}[clampi(size, -3, 3)]
	if up > 0:
		out["lift"] = 0.42
		out["sway"] = 1.0
	elif up < 0:
		out["height"] = minf(float(out["height"]), 0.3)
		out["roll"] = -0.95
	if turned:
		out["roll"] = PI
	elif askew:
		out["roll"] = 0.17
	out["breath"] = 1.0 if alive > 0 else 0.0
	return out


func to_save() -> Dictionary:
	var said := {}
	for id: StringName in _elsewhere:
		said[str(id)] = _plain(_elsewhere[id])
	for one in _order:
		if not one.state.is_empty():
			said[str(one.id)] = _plain(one.state)
	return {"things": said, "me": _plain(people[&"me"]), "you": _plain(people[&"you"])}


## Reads a save, whatever it holds: what no thing here answers to, or no axis knows, is left out.
func from_save(saved: Variant) -> void:
	_undo.clear()
	var data: Dictionary = saved if saved is Dictionary else {}
	var said: Dictionary = data.get("things", {}) if data.get("things", {}) is Dictionary else {}
	_elsewhere.clear()
	for id: Variant in said:
		if not _things.has(StringName(str(id))):
			var state := _read_state(said[id])
			if not state.is_empty():
				_elsewhere[StringName(str(id))] = state
	for one in _order:
		one.state = _read_state(said.get(str(one.id), {}))
		_show(one, true)
	for who: StringName in people:
		people[who] = _read_state(data.get(str(who), {}))
		person_changed.emit(who, people[who], true)
	if not level.way_out_stands():
		clear()


# --- who ----------------------------------------------------------------------------------------------------------


func _who(claim: Dictionary, about: Thing, eye: Vector3) -> Array:
	match claim["who"]:
		"me", "you":
			return [StringName(claim["who"])]
		"all":
			if claim["says"] == "plain":
				# "Everything as usual": the room as well, the player and the narrator.
				var everybody: Array = []
				everybody.append_array(_order)
				everybody.append_array([&"me", &"you"])
				return everybody
			# Everything in the room, and not the room itself: that one is called by its name.
			var inside := _order.filter(func(one: Thing) -> bool: return not one.surrounds)
			return inside if not inside.is_empty() else _order.duplicate()
		"this":
			return [about] if about != null else _nearest(_order, eye)
		"here":
			var rooms := _order.filter(func(one: Thing) -> bool: return one.answers_to(&"room") or one.answers_to(&"corridor"))
			return _nearest(rooms, eye) if not rooms.is_empty() else ([about] if about != null else [])
	var kind := StringName(claim["kind"])
	var named: Array = ways_out() if kind == EXIT else _order.filter(func(one: Thing) -> bool: return one.answers_to(kind))
	if named.is_empty():
		# "This lamp" about something that is none: the pointing word wins.
		return [about] if about != null and claim.get("pointed", false) else []
	if claim.get("every", false):
		return named
	# Where several bear the name, one is meant to which this can happen at all.
	var able := named.filter(func(one: Thing) -> bool: return _refusal(one, _after(claim, one)) != "not_so")
	if not able.is_empty():
		named = able
	if about != null and about in named:
		return [about]
	return _nearest(named, eye)


## The one the player must mean: a near one, sooner before their eyes than beside them or behind their back, and not one behind
## a wall.
func _nearest(among: Array, eye: Vector3) -> Array:
	var camera := level.camera() if level != null else null
	var ahead := -camera.global_basis.z if camera != null else Vector3.ZERO
	var ranked: Array = []
	for one: Thing in among:
		var to := one.at() - eye
		var far := to.length()
		if one.surrounds:
			far *= 1.0 if ahead.dot(to) >= 0.0 else 1.8
		elif camera != null and ahead.angle_to(to) > IN_THE_PICTURE:
			far *= ASIDE if ahead.dot(to) >= 0.0 else BEHIND
		ranked.append([far, one])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for row: Array in ranked.slice(0, ASKED):
		if float(row[0]) < IN_SIGHT and level.sees((row[1] as Thing).at()):
			return [row[1]]
	return [ranked[0][1]] if not ranked.is_empty() else []


# --- what ---------------------------------------------------------------------------------------------------------


func _after(claim: Dictionary, one: Thing) -> Dictionary:
	var next := one.state.duplicate(true)
	var denied: bool = claim.get("not", false)
	match claim["says"]:
		"plain":
			next.clear()
			# What the level made wrong is put right; that a lamp is lit and a door shut is nothing wrong.
			for axis: Variant in one.by_nature:
				if StringName(axis) not in Thing.TWO_SIDED:
					next[StringName(axis)] = {&"many": 1, &"colour": ""}.get(StringName(axis), 0)
		"there":
			_set_axis(next, one, &"there", -1 if denied else 1)
		"role":
			var role := StringName(claim["role"])
			if role == EXIT:
				_set_exit(next, one, not denied)
			else:
				_set_role(next, one, role, not denied)
		"state":
			var axis := StringName(claim["axis"])
			var to: Variant = claim["to"]
			var alias: Dictionary = Reader.kind_entry(one.kinds[0]).get("alias", {}) if not one.kinds.is_empty() else {}
			if axis == &"colour" and alias.has(to):
				axis = StringName(alias[to][0])
				to = int(alias[to][1])
			elif alias.has(str(axis)):
				axis = StringName(alias[str(axis)])
			_move(next, one, axis, to, denied, int(claim.get("strong", 1)))
	return next


func _move(next: Dictionary, one: Thing, axis: StringName, to: Variant, denied: bool, strong: int) -> void:
	if axis == &"colour":
		var natural := str(one.by_nature.get(axis, ""))
		if not denied:
			next[axis] = str(to)
			if natural == str(to):
				next.erase(axis)
		elif next.get(axis, natural) == str(to):
			next.erase(axis)
			# A colour the level gave it is taken off as well.
			if natural == str(to):
				next[axis] = ""
		return
	if axis == &"many":
		var made := int(one.by_nature.get(axis, 1))
		var there_are := int(next.get(axis, made))
		var there_will_be := clampi(int(to), 1, MANY)
		if denied:
			# Not one is two, not many is one; and not five is one only where there were five.
			there_will_be = maxi(2, there_are) if there_will_be == 1 else (1 if there_will_be in [there_are, MANY] else there_are)
		next.erase(axis)
		if there_will_be != made:
			next[axis] = there_will_be
		return
	var goes := int(to) * strong
	if denied:
		var natural := int(one.by_nature.get(axis, 0))
		if axis in Thing.TWO_SIDED and signi(natural) == -signi(int(to)):
			# It was not made so: then it is as it was made.
			goes = natural
		elif axis == &"right" and int(to) > 0:
			goes = -1
		else:
			goes = 0 if signi(one.stands(axis)) == signi(int(to)) or axis in ONE_WAY and int(to) > 0 else -signi(int(to))
	else:
		# Said again, it goes further: big, and once more big, is huge.
		var furthest: int = FURTHEST.get(axis, 1)
		if signi(int(next.get(axis, 0))) == signi(goes):
			goes += int(next.get(axis, 0))
		goes = clampi(goes, -furthest, furthest)
	_set_axis(next, one, axis, goes)


## An axis back where the level made it is not worth a word; nor is it that something stands straight which has nothing wrong with it.
func _set_axis(next: Dictionary, one: Thing, axis: StringName, value: int) -> void:
	var natural := int(one.by_nature.get(axis, 1 if axis == &"there" else 0))
	if value == natural or (axis == &"there" and signi(value) == signi(natural)) or (axis == &"right" and value > 0 and not one.is_wrong()):
		next.erase(axis)
	else:
		next[axis] = value


func _set_exit(next: Dictionary, one: Thing, is_exit: bool) -> void:
	var roles: Array = (next.get(&"roles", []) as Array).duplicate()
	roles.erase(EXIT)
	next.erase(&"no_exit")
	if is_exit and not one.leads_out:
		roles.append(EXIT)
	elif not is_exit and one.leads_out:
		next[&"no_exit"] = true
	_set_roles(next, roles)


## A thing made into another takes on what that other is known for.
func _set_role(next: Dictionary, one: Thing, role: StringName, is_role: bool) -> void:
	var roles: Array = (next.get(&"roles", []) as Array).duplicate()
	var had: bool = role in roles
	roles.erase(role)
	if is_role:
		roles.append(role)
	_set_roles(next, roles)
	var traits: Dictionary = {"me": {"alive": 1, "near": 1}, "you": {"alive": 1, "sound": 1}}.get(str(role), Reader.kind_entry(role).get("traits", {}))
	for axis: String in traits:
		var name := StringName(axis)
		if is_role:
			if traits[axis] is String:
				next[name] = traits[axis]
			else:
				_set_axis(next, one, name, int(traits[axis]))
		elif had:
			next.erase(name)
		elif not traits[axis] is String and name not in ONE_WAY:
			_set_axis(next, one, name, -signi(int(traits[axis])))


func _set_role_back(next: Dictionary, role: StringName) -> void:
	for axis: String in Reader.kind_entry(role).get("traits", {}):
		next.erase(StringName(axis))


func _set_roles(next: Dictionary, roles: Array) -> void:
	if roles.is_empty():
		next.erase(&"roles")
	else:
		next[&"roles"] = roles


func _person_after(claim: Dictionary, who: StringName) -> Dictionary:
	var stand_in := Thing.new()
	stand_in.id = who
	stand_in.kinds = [&"person"]
	stand_in.state = people[who]
	return _after(claim, stand_in)


func _refusal(one: Thing, next: Dictionary) -> String:
	for axis: StringName in next:
		if next[axis] == one.state.get(axis):
			continue
		var moves: Array = [axis] if axis != &"no_exit" else [&"roles"]
		if not one.allows(moves[0]):
			return "not_so"
		var refused := level.refuses(one, axis, next[axis])
		if not refused.is_empty():
			return refused
	for axis: StringName in one.state:
		if not next.has(axis):
			var refused := level.refuses(one, axis, 0)
			if not refused.is_empty():
				return refused
	return ""


func _moved_axis(before: Dictionary, after: Dictionary) -> StringName:
	for axis: StringName in after:
		if after[axis] != before.get(axis) and axis != &"roles":
			return axis
	for axis: StringName in before:
		if not after.has(axis):
			return axis
	return &"roles"


func _show(one: Thing, sudden: bool) -> void:
	if not level.change(one, one.state, sudden):
		changer.change(one, one.state, sudden)


func _snapshot() -> Dictionary:
	var said := {}
	for one in _order:
		if not one.state.is_empty():
			said[one.id] = one.state.duplicate(true)
	return {"things": said, "people": people.duplicate(true)}


func _plain(state: Dictionary) -> Dictionary:
	var out := {}
	for axis: Variant in state:
		out[str(axis)] = state[axis] if not state[axis] is Array else (state[axis] as Array).map(func(role: Variant) -> String: return str(role))
	return out


func _read_state(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for axis: Variant in raw:
		var name := StringName(str(axis))
		var value: Variant = raw[axis]
		match name:
			&"roles":
				if value is Array and not (value as Array).is_empty():
					out[name] = (value as Array).map(func(role: Variant) -> StringName: return StringName(str(role)))
			&"no_exit":
				if value is bool and value:
					out[name] = true
			&"colour":
				if value is String and (Changer.COLOURS.has(value) or value == ""):
					out[name] = value
			&"many":
				if value is float or value is int:
					out[name] = clampi(int(value), 1, 12)
			_:
				if name in Changer.AXES and (value is float or value is int):
					out[name] = clampi(int(value), -2, 2)
	return out
