extends SceneTree
## Sentences that come through a door: they are a blur, and each time one comes to listen one word of them, or two, or three
## at most, can be made out; whoever stays or comes again makes out more. While they hang in the air none of these hides
## another, none hides the number on the door; each of them falls after a while and lies on the floor to be picked up, and
## what was picked up is gone.

const Voice = preload("res://scripts/words/word_voice.gd")
const TICK := 1.0 / 30.0
const PLATE := Rect2(-0.078, 0.028, 0.156, 0.124)
const SAID := {"who": "low", "lines": [
	{"zh": "喂……那盏{灯}又自己{亮}了，没有人去按", "ja": "もしもし……あの{灯り}がまた{点く}んです、誰も押さないのに", "en": "hello… the {lamp} is {on} again, nobody touched it"},
	{"zh": "我跟你说过，{别}再{开}那扇{门}", "ja": "言っただろう、あの{扉}はもう{開け}{ないで}くれ", "en": "I told you, do {not} {open} that {door} again"},
	{"zh": "没有人听见", "ja": "誰にも聞こえない", "en": "nobody hears it"},
]}
const LINES := "res://content/words/floor_two.json"
## Where the listener stands: from the door, beside its middle, and how high the eyes are.
const STANDS := [Vector3(0.62, 0.0, 1.58), Vector3(0.45, 0.10, 1.58), Vector3(1.10, -0.32, 1.58), Vector3(0.75, 0.25, 1.05)]

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	for locale: String in ["zh", "ja", "en"]:
		for stands: Vector3 in STANDS:
			await _listen(locale, stands, SAID)
	var walls: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(LINES)) as Dictionary)["walls"] if FileAccess.file_exists(LINES) else {}
	for who: String in walls:
		for locale: String in ["zh", "ja", "en"]:
			await _listen(locale, STANDS[0], walls[who])
	if _failures.is_empty():
		print("words voice tests passed")
	for failure in _failures.slice(0, 20):
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _listen(locale: String, stands: Vector3, said: Dictionary) -> void:
	var here := "%s, from %s" % [locale, stands]
	var eye := Camera3D.new()
	root.add_child(eye)
	var near := Vector3(stands.y, stands.z, stands.x)
	eye.position = near
	var voice := Voice.new()
	voice.keeps_free = PLATE
	root.add_child(voice)
	voice.lay("door", said, Vector3(0.0, 1.5, 0.0), Vector3.BACK, 0.0)
	voice.set_locale(locale)
	var made_out: Array[int] = []
	for visit in 4:
		eye.position = near
		var known := voice._words.map(func(word: Dictionary) -> String: return word["id"])
		var hung := {}
		var lay := {}
		var blurred := 0
		for tick in 260:
			voice.attend(eye, TICK, true)
			blurred = maxi(blurred, voice._going.size() + (0 if voice._saying.is_empty() else 1))
			_check(blurred <= 3, "%s: %d sentences hang there at once" % [here, blurred])
			var in_the_air: Array[Dictionary] = []
			for word: Dictionary in voice._words:
				if word["state"] in ["out", "air"]:
					in_the_air.append(word)
					if hung.has(word["id"]) or word["id"] in known:
						continue
					hung[word["id"]] = true
					_check(not voice.covers(word["home"], word["wide"], near).intersects(PLATE), "%s: \"%s\" hangs before the number" % [here, word["text"]])
				elif word["state"] == "lie":
					lay[word["id"]] = word
			for index in in_the_air.size():
				for other in range(index + 1, in_the_air.size()):
					var one: Dictionary = in_the_air[index]
					_check(voice._apart(one, in_the_air[other]["home"], in_the_air[other]["wide"], Vector3.RIGHT), "%s: \"%s\" hangs before \"%s\"" % [here, one["text"], in_the_air[other]["text"]])
		made_out.append(hung.size())
		_check(blurred > 0, "%s: he should be heard" % here)
		# Away, until it is another time.
		eye.position = Vector3(0.0, 1.58, 9.0)
		for tick in 200:
			voice.attend(eye, TICK, true)
		_check(voice._going.is_empty() and voice._saying.is_empty(), "%s: nothing should be left in the air" % here)
		for word: Dictionary in voice._words:
			_check(word["state"] == "lie" and absf((word["at"] as Vector3).y) < 0.02 and (word["at"] as Vector3).z > 0.05, "%s: \"%s\" is at %s" % [here, word["text"], word["at"]])
	_check(made_out.all(func(count: int) -> bool: return count <= Voice.CLEAR.y), "%s: too many can be made out: %s" % [here, made_out])
	_check(made_out.filter(func(count: int) -> bool: return count >= 1).size() >= 3, "%s: too few can be made out: %s" % [here, made_out])
	for id: String in voice.spots().map(func(spot: Dictionary) -> String: return spot["id"]).slice(0, 2):
		voice.held(id)
		voice.taken(id)
		_check(voice.spots().all(func(spot: Dictionary) -> bool: return spot["id"] != id), "%s: what was picked up should be gone" % here)
	voice.queue_free()
	eye.queue_free()
	await process_frame


func _check(holds: bool, what: String) -> void:
	if not holds and what not in _failures:
		_failures.append(what)
