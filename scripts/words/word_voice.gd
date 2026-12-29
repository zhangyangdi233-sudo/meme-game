extends "res://scripts/words/word_source.gd"
## Somebody talks behind a wall. From the corridor it is a murmur; to whoever goes up to the door and stays there it is
## sentences that come through the wood, all of them a blur. One word, or two, or three at most, can be made out each time:
## it jumps out of its sentence, hangs in the air beside the one who listens, and after a while it falls and lies on the
## floor until it is picked up.

const Piece = preload("res://scripts/words/word_piece.gd")
const Sounds = preload("res://scripts/words/word_sounds.gd")
const MURMUR := preload("res://shaders/words_murmur.gdshader")

## From how far it is heard at all, and how near the ear has to be to the wood.
const HEARD := 5.5
const CLOSE := 1.25
## How loud it is out in the corridor, and with an ear at the door (dB).
const FAR_OFF := -21.0
const AT_THE_EAR := -15.0
const LEANS_IN := 1.4
const LETS_GO := 0.7
## One letter as it is said, one of the Latin ones, the breath after a sentence, how long a word hangs in the air, how many lie
## about at most.
const SYLLABLE := 0.17
const LATIN := 0.062
const BREATH := 1.5
const HANGS := 6.5
const MOST := 11
const TALL := 0.066
## So many words are made out each time one comes to listen; so long away (seconds) and it is another time. Whoever stays makes out
## one more after so many sentences.
const CLEAR := Vector2i(1, 3)
const FORGETS := 5.0
const PATIENT := 3
## A sentence: its letters and the width it may have (metres), from one row to the next (letters), how far under the ear its first
## row is and how far before the wood, how long it stays after its last word and how long it goes.
const SMALL := 0.040
const WIDEST := 0.43
const ROWS_APART := 1.28
const UNDER := 0.085
const BEFORE := 0.09
const LINGERS := 0.9
const GOES := 1.3
## Where they hang in the air: so far to the side of the look (metres, at arm's length), and between these heights, on so many rows.
const BESIDE := 0.115
const LOWEST := -0.05
const HIGHEST := 0.20
const ROWS := 5
## So many steps, of two centimetres, one makes way for what has to stay free.
const ASIDE := 12
const LETTERS := 96
## How fine a sentence is drawn before it is blurred (dots a letter), and how long a word takes to jump out of it.
const DOTS := 13.0
const JUMPS := 0.62
const GRAVITY := 6.2

## What hangs on the wood there and stays to be read, measured from the ear: to the right and up.
var keeps_free := Rect2()
var _lines: Array = []
var _ear := Vector3.ZERO
var _out := Vector3.BACK
var _floor := 0.0
var _bright := Color.WHITE
var _voice: AudioStreamPlayer3D
var _lean := 0.0
var _line := 0
## What is being said, those before it that have not gone yet, and how many more words will be made out.
var _saying := {}
var _going: Array[Dictionary] = []
var _left := 0
var _away := INF
var _without := 0
var _wait := 0.5
var _clear := 0.0
var _number := 0
var _words: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()


## `ear`: where on the wood one listens, in the parent's space; `out`: from the wall into the corridor; `floor_height`: of
## the ground there; `said`: {"who": "low" / "high" / "two", "lines": [...]} as a level's line file has it under "walls".
## `bright`: how bright white is there, for a level with a lens of its own.
func lay(name_of_it: String, said: Dictionary, ear: Vector3, out: Vector3, floor_height: float, bright := Color.WHITE) -> void:
	id = name_of_it
	name = "Voice_" + name_of_it
	_lines = said.get("lines", [])
	_ear = ear
	_out = out.normalized()
	_floor = floor_height
	_bright = bright
	_dice.seed = hash(name_of_it)
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = Sounds.stream("wall_" + str(said.get("who", "low")))
	if AudioServer.get_bus_index(Sounds.BUS) >= 0:
		_voice.bus = Sounds.BUS
	_voice.position = ear - _out * 0.55
	_voice.unit_size = 1.1
	_voice.max_distance = HEARD
	_voice.attenuation_filter_cutoff_hz = 900.0
	_voice.attenuation_filter_db = -18.0
	_voice.volume_db = FAR_OFF
	add_child(_voice)


func closes_in() -> float:
	return smoothstep(0.0, 1.0, _lean)


func set_paused(paused: bool) -> void:
	_voice.stream_paused = paused


func set_locale(code: String) -> void:
	if code == locale:
		return
	super(code)
	for word in _words:
		(word["node"] as Node3D).queue_free()
	_words.clear()
	for sentence in _going + ([_saying] if not _saying.is_empty() else []):
		(sentence["node"] as Node3D).queue_free()
	_going.clear()
	_saying = {}


func attend(eye: Camera3D, delta: float, awake: bool) -> void:
	if eye == null or _lines.is_empty():
		return
	var to := to_local(eye.global_position) - _ear
	var flat := Vector2(to.x, to.z).length()
	if flat < HEARD and not _voice.playing and _voice.stream != null:
		_voice.play(_dice.randf_range(0.0, 3.0))
	elif flat > HEARD + 1.5 and _voice.playing:
		_voice.stop()
	var near := awake and flat < CLOSE and to.dot(_out) > 0.05
	if near and _away > FORGETS:
		_left = _dice.randi_range(CLEAR.x, CLEAR.y)
		_without = 0
		_away = 0.0
	_lean = move_toward(_lean, 1.0 if near else 0.0, delta / (LEANS_IN if near else LETS_GO))
	_clear = move_toward(_clear, 0.0, delta * 2.2)
	_voice.volume_db = lerpf(FAR_OFF, AT_THE_EAR, _lean) + 3.0 * _clear
	_voice.attenuation_filter_cutoff_hz = lerpf(900.0, 2300.0, _lean) + 2600.0 * _clear
	_away = 0.0 if _lean > 0.45 else _away + delta
	if _lean > 0.45:
		_say(delta, to_local(eye.global_position))
	elif not _saying.is_empty():
		# Whoever turns away does not hear the end of it.
		_going.append(_saying)
		_saying = {}
	for sentence in _going.duplicate():
		_go(sentence, delta)
	_move(eye, delta)


# --- what is said -------------------------------------------------------------------------------------------------------


func _language() -> String:
	return "zh" if locale.begins_with("zh") else ("ja" if locale.begins_with("ja") else "en")


func _say(delta: float, eye: Vector3) -> void:
	_wait -= delta
	if _saying.is_empty():
		if _wait > 0.0:
			return
		var line: Dictionary = _lines[_line % _lines.size()]
		_line += 1
		if _left == 0 and _without >= PATIENT:
			_left = 1
		_saying = _lay_out(str(line.get(_language(), line.get("en", ""))), eye)
		_without = 0 if _saying["clear"] else _without + 1
	_saying["said"] = float(_saying["said"]) + delta
	var pieces: Array = _saying["pieces"]
	while int(_saying["next"]) < pieces.size() and float(_saying["said"]) >= float(pieces[_saying["next"]]["at"]):
		var piece: Dictionary = pieces[_saying["next"]]
		_saying["next"] = int(_saying["next"]) + 1
		if piece["clear"]:
			_jump_out(piece, eye)
	_show_sentence(_saying)
	if float(_saying["said"]) > float(_saying["long"]) + LINGERS:
		_going.append(_saying)
		_saying = {}
		_wait = BREATH


## A sentence in rows, one under the other: "{" and "}" stand round what can be made out of it, as long as anything can be.
func _lay_out(text: String, eye: Vector3) -> Dictionary:
	var latin := _language() == "en"
	var font := Piece.face_for("ear", locale)
	var gap := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x * SMALL / LETTERS if latin else 0.0
	var pieces: Array[Dictionary] = []
	var time := 0.0
	var clear := false
	for part in _parts(text, latin):
		var made_out: bool = part["clear"] and _left > 0
		if made_out:
			_left -= 1
			clear = true
		var wide := font.get_string_size(part["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x * SMALL / LETTERS
		pieces.append({"text": part["text"], "clear": made_out, "wide": wide, "at": time, "row": 0, "x": 0.0})
		time += (LATIN if latin else SYLLABLE) * (str(part["text"]).length() + (1.0 if latin else 0.0))
	var rows: Array[float] = [0.0]
	for piece in pieces:
		if rows[-1] > 0.0 and rows[-1] + float(piece["wide"]) > WIDEST:
			rows.append(0.0)
		piece["row"] = rows.size() - 1
		piece["x"] = rows[-1]
		rows[-1] += float(piece["wide"]) + gap
	# Each row in the middle; and a margin round it all, for the blur.
	var size := Vector2(WIDEST + SMALL * 2.0, SMALL * (ROWS_APART * rows.size() + 1.0))
	for piece in pieces:
		piece["x"] = float(piece["x"]) + (size.x - rows[piece["row"]] + gap) * 0.5
	var view := SubViewport.new()
	view.size = Vector2i(size / SMALL * DOTS)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ground := ColorRect.new()
	ground.color = Color.BLACK
	ground.size = view.size
	view.add_child(ground)
	var sheet := Node2D.new()
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.add_child(sheet)
	var look := ShaderMaterial.new()
	look.shader = MURMUR
	var light := Color(0.86, 0.90, 0.88).srgb_to_linear() * _bright
	look.set_shader_parameter(&"said", view.get_texture())
	look.set_shader_parameter(&"light", Vector3(light.r, light.g, light.b))
	look.set_shader_parameter(&"letters", size / SMALL)
	look.set_shader_parameter(&"apart", ROWS_APART)
	look.set_shader_parameter(&"seed", _dice.randf_range(0.0, 40.0))
	look.render_priority = 1
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	node.mesh = quad
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(view)
	add_child(node)
	# Before whoever listens, and yet before the wood.
	var along := Vector3.UP.cross(_out).normalized()
	node.position = _ear + along * clampf((eye - _ear).dot(along), -0.12, 0.12) + _out * BEFORE + Vector3.DOWN * (UNDER + size.y * 0.5 - SMALL * 0.5)
	node.rotation.y = atan2(_out.x, _out.z)
	var sentence := {"node": node, "look": look, "view": view, "sheet": sheet, "pieces": pieces, "next": 0, "said": 0.0, "long": time, "clear": clear, "size": size, "gone": 0.0, "font": font, "rows": rows}
	sheet.draw.connect(_draw_sentence.bind(sentence))
	return sentence


## Letter by letter, or word by word.
static func _parts(text: String, latin: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if latin:
		for word in text.split(" ", false):
			var bare := word.replace("{", "").replace("}", "")
			var clear := word.contains("{")
			# What stands behind the word goes with it as long as nobody makes it out.
			out.append({"text": bare.rstrip(".,?!…") if clear else bare, "clear": clear})
		return out
	for part in text.split("{", true):
		var cut := part.split("}")
		if cut.size() == 2:
			out.append({"text": cut[0], "clear": true})
		for letter in cut[cut.size() - 1]:
			out.append({"text": letter, "clear": false})
	return out


## Its letters as they are blurred by the shader; what has jumped out is not there any more.
func _draw_sentence(sentence: Dictionary) -> void:
	var sheet: Node2D = sentence["sheet"]
	var font: Font = sentence["font"]
	var dots := DOTS / SMALL
	var number := 0
	for piece: Dictionary in sentence["pieces"]:
		number += 1
		if piece["clear"] and number <= int(sentence["next"]):
			continue
		var foot := (0.5 + ROWS_APART * (int(piece["row"]) + 0.5)) * DOTS + (font.get_ascent(int(DOTS)) - font.get_descent(int(DOTS))) * 0.5
		sheet.draw_string(font, Vector2(float(piece["x"]) * dots, foot), piece["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(DOTS), Color.RED)


## How much of it has been said: whole rows, and how far in the one that is being said (letters).
func _show_sentence(sentence: Dictionary) -> void:
	var pieces: Array = sentence["pieces"]
	var look: ShaderMaterial = sentence["look"]
	var now := mini(int(sentence["next"]), pieces.size()) - 1
	var spoken := Vector2.ZERO
	if now >= 0:
		var piece: Dictionary = pieces[now]
		var until: float = pieces[now + 1]["at"] if now + 1 < pieces.size() else sentence["long"]
		var share := clampf((float(sentence["said"]) - float(piece["at"])) / maxf(until - float(piece["at"]), 0.01), 0.0, 1.0)
		spoken = Vector2((float(piece["x"]) + float(piece["wide"]) * share) / SMALL, float(piece["row"]))
	look.set_shader_parameter(&"spoken", spoken if float(sentence["said"]) <= float(sentence["long"]) else Vector2(1000.0, 1000.0))
	look.set_shader_parameter(&"clock", float(sentence["said"]))


## It sinks a little, spreads and is gone.
func _go(sentence: Dictionary, delta: float) -> void:
	sentence["gone"] = float(sentence["gone"]) + delta / GOES
	sentence["said"] = float(sentence["said"]) + delta
	var node: Node3D = sentence["node"]
	if float(sentence["gone"]) >= 1.0:
		node.queue_free()
		_going.erase(sentence)
		return
	node.position.y -= delta * 0.012 * float(sentence["gone"])
	(sentence["look"] as ShaderMaterial).set_shader_parameter(&"gone", sentence["gone"])
	(sentence["look"] as ShaderMaterial).set_shader_parameter(&"clock", sentence["said"])


## Beside where the listener looks, on the left or the right, where nothing hangs yet; and so far before the wood that a word this wide can
## turn to them there. INF while there is no room.
func _free_place(eye: Vector3, wide: float) -> Vector3:
	var along := Vector3.UP.cross(_out).normalized()
	var far := _out.dot(eye - _ear)
	var front := eye - _out * far
	var spread := clampf(far, 0.5, 1.1)
	var found: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for row in ROWS:
			var off := (BESIDE + _dice.randf_range(0.0, 0.12)) * spread + wide * 0.5
			var height := lerpf(LOWEST, HIGHEST, (row + _dice.randf()) / ROWS) * spread
			var at := front + along * side * off + Vector3.UP * height + _out * (0.05 + wide * 0.30 + _dice.randf_range(0.0, 0.08))
			var steps := 0
			while steps < ASIDE and covers(at, wide, eye).intersects(keeps_free):
				at += along * side * 0.02
				steps += 1
			if steps == ASIDE:
				continue
			if _words.all(func(word: Dictionary) -> bool: return not word["state"] in ["out", "air", "held"] or _apart(word, at, wide, along)):
				found.append(at)
	return found[_dice.randi_range(0, found.size() - 1)] if not found.is_empty() else Vector3.INF


## What a word of that width hides of the wood from whoever listens, as `keeps_free` is measured.
func covers(at: Vector3, wide: float, eye: Vector3) -> Rect2:
	var far := _out.dot(eye - _ear)
	var larger := far / maxf(far - _out.dot(at - _ear), 0.05)
	var on_wood := eye + (at - eye) * larger - _ear
	var half := Vector2(wide * 0.5 + 0.012, TALL * 0.7) * larger
	return Rect2(Vector2(on_wood.dot(Vector3.UP.cross(_out).normalized()), on_wood.y) - half, half * 2.0)


## Whether a word hangs clear of a place another one of that width would take.
func _apart(word: Dictionary, at: Vector3, wide: float, along: Vector3) -> bool:
	var between := at - (word["home"] as Vector3)
	return absf(between.dot(along)) > (wide + float(word["wide"])) * 0.5 + TALL * 0.4 or absf(between.y) > TALL * 1.45


## A word that can be made out jumps out of its sentence, to a place beside the look.
func _jump_out(piece: Dictionary, eye: Vector3) -> void:
	var node: Node3D = _saying["node"]
	var size: Vector2 = _saying["size"]
	var from := node.transform * Vector3(float(piece["x"]) + float(piece["wide"]) * 0.5 - size.x * 0.5, size.y * 0.5 - SMALL * (0.5 + ROWS_APART * (int(piece["row"]) + 0.5)), 0.004)
	(_saying["sheet"] as Node2D).queue_redraw()
	(_saying["view"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	var font := Piece.face_for("ear", locale)
	var wide := font.get_string_size(piece["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x * TALL / LETTERS
	var home := _free_place(eye, wide)
	if home == Vector3.INF:
		home = from + _out * 0.10
	_clear = 1.0
	_number += 1
	_words.append({"id": str(_number), "text": piece["text"], "wide": wide, "node": _hang(piece["text"], font), "state": "out", "age": 0.0, "from": from, "home": home, "at": from, "speed": Vector3.ZERO, "turn": Vector3.ZERO,
			"spin": Vector3.ZERO, "phase": _dice.randf() * TAU})
	var lying := _words.filter(func(word: Dictionary) -> bool: return word["state"] == "lie")
	if lying.size() > MOST:
		lying[0]["state"] = "fade"
		lying[0]["age"] = 0.0


## A word in the air. A label takes its colours as they are on paper; the level's measure is one of light.
func _hang(text: String, font: Font) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = font
	label.font_size = LETTERS
	label.pixel_size = TALL / LETTERS
	label.outline_size = 14
	label.outline_modulate = Color((Color(0.04, 0.05, 0.05).srgb_to_linear() * _bright).linear_to_srgb(), 0.0)
	label.modulate = Color((Color(0.86, 0.90, 0.88).srgb_to_linear() * _bright).linear_to_srgb(), 0.0)
	label.double_sided = true
	label.shaded = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.render_priority = 2
	label.outline_render_priority = 1
	add_child(label)
	return label


# --- how they move ------------------------------------------------------------------------------------------------------


func _move(eye: Camera3D, delta: float) -> void:
	var here := to_local(eye.global_position)
	for word in _words.duplicate():
		word["age"] = float(word["age"]) + delta
		var age: float = word["age"]
		var node := word["node"] as Node3D
		var shown := 1.0
		var turned := 1.0
		var large := 1.0
		match word["state"]:
			"out":
				# Out of its row at a leap: too far, too large, and back.
				var share := clampf(age / JUMPS, 0.0, 1.0)
				var leaps := 1.0 + 2.4 * pow(share - 1.0, 3.0) + 1.4 * pow(share - 1.0, 2.0)
				word["at"] = (word["from"] as Vector3).lerp(word["home"], leaps) + (Vector3.UP * 0.030 + _out * 0.045) * sin(PI * share)
				large = lerpf(SMALL / TALL, 1.0, leaps) + 0.30 * sin(PI * minf(share * 1.25, 1.0)) * (1.0 - share * 0.5)
				shown = smoothstep(0.0, 0.07, age)
				turned = smoothstep(0.0, 0.6, share)
				if share >= 1.0:
					word["state"] = "air"
					word["age"] = 0.0
			"air":
				var home: Vector3 = word["home"]
				word["at"] = home + Vector3(0.0, sin(age * 1.5 + float(word["phase"])) * 0.006 - 0.004 * age, 0.0) + _out * 0.010 * age
				if age > HANGS or _lean <= 0.05 and age > 0.6:
					word["state"] = "fall"
					word["age"] = 0.0
					word["speed"] = _out * _dice.randf_range(0.10, 0.34) + Vector3(_dice.randf_range(-0.16, 0.16), 0.25, _dice.randf_range(-0.16, 0.16))
					word["spin"] = Vector3(_dice.randf_range(-3.4, -1.6), _dice.randf_range(-1.3, 1.3), _dice.randf_range(-1.6, 1.6))
					word["turn"] = node.rotation
			"fall":
				_fall(word, delta)
			"held":
				shown = 0.0
			"lie":
				pass
			"fade":
				shown = 1.0 - clampf(age / 1.2, 0.0, 1.0)
				if shown <= 0.0:
					_forget(word)
					continue
		node.position = word["at"]
		if word["state"] in ["out", "air"]:
			# It keeps its face to the one who listens, a little late.
			var facing := here - (word["at"] as Vector3)
			var flat := atan2(_out.x, _out.z)
			var goal := lerp_angle(flat, atan2(facing.x, facing.z), turned)
			node.rotation = Vector3(-atan2(facing.y, Vector2(facing.x, facing.z).length()) * 0.6 * turned, goal if word["state"] == "out" else lerp_angle(node.rotation.y, goal, 1.0 - exp(-delta * 4.0)), sin(age * 1.1 + float(word["phase"])) * 0.03 * turned)
		elif word["state"] in ["fall", "lie", "fade"]:
			node.rotation = word["turn"]
		node.scale = Vector3.ONE * large
		node.visible = shown > 0.0
		var label := node as Label3D
		label.modulate.a = shown * 0.95
		label.outline_modulate.a = 0.75 * shown
		# In the air nothing of the door hides it, not the plate it comes out behind; once it falls it is a thing like any other.
		var in_the_air: bool = word["state"] in ["out", "air"]
		if label.no_depth_test != in_the_air:
			label.no_depth_test = in_the_air


## It drops, turns over, strikes the floor once or twice and comes to lie on its back.
func _fall(word: Dictionary, delta: float) -> void:
	var speed: Vector3 = word["speed"]
	var spin: Vector3 = word["spin"]
	var turn: Vector3 = word["turn"]
	speed.y -= GRAVITY * delta
	var at: Vector3 = (word["at"] as Vector3) + speed * delta
	turn += spin * delta
	# It never goes back through the wall.
	var before := _out.dot(at - _ear)
	if before < 0.10:
		at += _out * (0.10 - before)
		speed -= _out * minf(0.0, speed.dot(_out)) * 1.4
	var low := _floor + 0.006 + absf(cos(turn.x)) * TALL * 0.42
	if at.y < low and speed.y < 0.0:
		at.y = low
		if speed.y < -0.7:
			sounded.emit("land", -7.0 + clampf(-speed.y, 0.0, 3.0) * 2.0, 1.5)
			speed = Vector3(speed.x * 0.55, -speed.y * 0.24, speed.z * 0.55)
			spin = Vector3(spin.x * 0.5, spin.y * 0.6, spin.z * 0.5)
		else:
			speed = Vector3(speed.x, 0.0, speed.z) * exp(-delta * 9.0)
			# Over onto its back, letters up.
			var lies := -PI * 0.5
			turn.x = lerp_angle(turn.x, lies, 1.0 - exp(-delta * 11.0))
			turn.z = lerp_angle(turn.z, 0.0, 1.0 - exp(-delta * 11.0))
			spin = Vector3(0.0, spin.y * exp(-delta * 8.0), 0.0)
			if absf(angle_difference(turn.x, lies)) < 0.02 and speed.length() < 0.02:
				turn.x = lies
				turn.z = 0.0
				at.y = _floor + 0.006
				word["state"] = "lie"
				word["age"] = 0.0
	word["at"] = at
	word["speed"] = speed
	word["spin"] = spin
	word["turn"] = turn


func _forget(word: Dictionary) -> void:
	(word["node"] as Node3D).queue_free()
	_words.erase(word)


# --- taking them ----------------------------------------------------------------------------------------------------------


func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for word in _words:
		if word["state"] in ["out", "air", "fall", "lie"]:
			out.append({"id": word["id"], "text": word["text"], "at": to_global(word["at"]), "tall": TALL, "from": "ear", "way": "ear", "near": 2.7})
	return out


func _word(word_id: String) -> Dictionary:
	for word in _words:
		if word["id"] == word_id:
			return word
	return {}


func held(word_id: String) -> void:
	var word := _word(word_id)
	if not word.is_empty():
		word["was"] = word["state"]
		word["state"] = "held"


func slipped(word_id: String) -> void:
	var word := _word(word_id)
	if not word.is_empty():
		# Out of the hand it falls, wherever it was.
		word["state"] = "lie" if word.get("was", "") == "lie" else "fall"
		word["age"] = 0.0
		if word["state"] == "fall":
			word["speed"] = _out * 0.2
			word["spin"] = Vector3(-2.0, 0.6, 0.5)
			word["turn"] = (word["node"] as Node3D).rotation


func taken(word_id: String) -> void:
	var word := _word(word_id)
	if not word.is_empty():
		_forget(word)
