extends Node
## The word play of one level: the narrator speaks about what is looked at, Emida takes words out of what he says,
## puts them together in her notebook and holds the sentence over his own, so that he has to say it -- and what he says
## comes true (`word_world.gd`). Any level that can name its things (`word_level.gd`) has all of it.
##
## The host gives it time (`advance`) and the keys first (`take_input`), stands still while `holds_player`, and saves
## what `to_save` returns whenever `kept` is raised.

const Reader = preload("res://scripts/words/word_reader.gd")
const World = preload("res://scripts/words/word_world.gd")
const Changer = preload("res://scripts/words/thing_changer.gd")
const Level = preload("res://scripts/words/word_level.gd")
const Thing = preload("res://scripts/words/word_thing.gd")
const Line = preload("res://scripts/words/word_line.gd")
const Hand = preload("res://scripts/words/word_hand.gd")
const Book = preload("res://scripts/words/word_notebook.gd")
const Strip = preload("res://scripts/words/word_strip.gd")
const Lines = preload("res://scripts/words/word_lines.gd")
const Sounds = preload("res://scripts/words/word_sounds.gd")
const Glass = preload("res://scripts/words/word_glass.gd")
const Reading = preload("res://scripts/words/word_reading.gd")
const Holding = preload("res://scripts/words/word_holding.gd")
const Source = preload("res://scripts/words/word_source.gd")

## There is something new to save.
signal kept()
## Something came true just now: the picture jumps.
signal came_true(things: Array)

const MOST_WORDS := 34
## A word comes off by itself after this long in the hand; pulling is quicker.
const GRIP_SECONDS := 0.34
const PULL_SECONDS := 0.62
const PULL_LENGTH := 175.0
const LINE_STAYS := 5.5
const LINE_MAKES_WAY := 0.9
const LEFT_OVER_WAIT := 0.42
const ASK_AFTER := 0.55
const BURN_SECONDS := 0.62
## So long a button has to be down for nothing before it counts as a wish.
const WISHES_FROM := 0.30
## A plate or a small sign on a wall is not wider than this from its middle (metres): its key is marked under it.
const SIGN_WIDE := 0.15
## The strip over his line: where she holds it before, and how long the hand draws back, swings it over and strokes it down.
const HOLDS_IT_AT := Vector2(1235.0, 690.0)
## Where her hand gets what it takes out of the notebook.
const OFF_THE_PAGE := Vector2(800.0, 800.0)
const DRAWS_BACK := 0.13
const SWINGS_OVER := 0.34
const STROKES := 0.52
## Seconds without anything coming true until he gives himself away, again and again. The last time it slips out so far
## that it counts.
const HINT_AFTER := [60.0, 75.0, 110.0]
const LAST_HINT := 3
## The eye goes nearer to a word in the world while the hand is out for it, until it is about so tall (canvas pixels), but
## never by more than this.
const LEAN_TALL := 118.0
const LEANS := {"fish": 2.6, "pry": 3.0, "ear": 1.15}
const LEAN_SECONDS := 0.55
## What is low on a wall she does not look at from above: she goes down before it, until she sees it this steeply (the tangent), but not
## lower than this share of her height.
const TALL := 1.56
const KNEELS_TO := 0.30
const KNEELS_LOWEST := 0.30
## How fast she goes down and gets up (the pace of a spring that does not swing).
const KNEELS_AT := 8.5
## What a word torn out of a glass does to her head, and how long she stays there to look at it (seconds).
const RECOIL := 0.90
const LOOKS_AT_IT := 1.05
## It takes at least so long (seconds) to drag one out, however hard the mouse is pulled.
const OUT_SECONDS := 0.55

## In a show of the level's he stays so long at the end of a line, and so long goes by before the next (seconds).
const RESTS_AFTER := 1.15
const BETWEEN_LINES := 0.75
## A dot marks what can be asked about from so far (metres; what is larger, from as far as its line is heard) and so far beside the middle of
## the picture (radians); what calls because the player gets no further is seen from farther off. The wall between is looked for now and then only.
const DOTS_FROM := 2.3
const DOTS_WITHIN := 0.58
const CALLS_FROM := 14.0
const LOOKS_EVERY := 6

enum {IDLE, REACHING, GRIPPING, NOTING, HOLDING, PRESSING, READING, LOOKING, RECITING, HAVING}
const PAGE := "page:"
const SIGN := "sign:"

var state := IDLE
var level: Level
var world: World
var changer: Changer
var line: Line
var hand: Hand
var book: Book
var strip: Strip
var sounds: Sounds
var glass: Glass
## Something with words on it, held up in both hands.
var reading: Reading
## Something she takes along, held before the eyes.
var holding: Holding
var lines: Lines
var locale := "zh"
## The words she has (`word_notebook.gd`), and what the narrator is missing: line id -> numbers of its words.
var stock: Array[Dictionary] = []
var taken := {}
## Things the player has done once and needs no word about any more.
var learned := {}
## What she has taken along (ids of things): it goes with her from level to level.
var has := {}
## Canvas layer numbers of the words on the picture and of the notebook over it.
var layer := 1
## How much nearer things look now (1: as they are): the host bends the eye forward or narrows its lens by it, slows its
## mouse, and turns the view towards `gaze()`.
var zoom := 1.0
## Where the player's feet are, if the host moves the eye by itself; INF: where the eye is.
var stands_at := Vector3.INF

var _hands_full := false
var _screen: CanvasLayer
var _about: Thing
var _aimed: Thing
var _line_id := ""
var _line_axis := &""
var _line_loaded := -1
var _line_tokens := PackedStringArray()
var _time := 0.0
var _quiet := 0.0
var _stuck := 0.0
var _hints_given := 0
var _pointer := Vector2.ZERO
var _at_word := -1
var _at_spot := {}
var _drag := 0.0
var _slips := 0
var _left_over: Array[Dictionary] = []
var _left_over_wait := 0.0
var _read_at := -1
var _read_wait := 0.0
var _read_claims: Array[Dictionary] = []
var _read_answer := ""
## The word nothing came of, if it was that.
var _stumbled := ""
var _strip_words: Array = []
var _burning := {}
var _paper_burn := -1.0
var _asked := false
var _seed := 1
var _paused := false
var _said_after := false
var _next_line: Array = []
var _slip: Array[Dictionary] = []
## The mouse button that holds the hand out.
var _holder := 0
## A button that is held down although there was nothing to reach for yet, and since when: the hand goes out once there is.
var _wishes := 0
var _wished := 0.0
## Whether the hand is out for a word in the room rather than for one of his, and how far the mouse went up since.
var _in_world := false
var _climb := 0.0
var _place := ""
var _said_here := {}
## What was put out of sight in the room while she holds it, and at which page each thing was closed.
var _taken_up: Array[Node3D] = []
var _open_at := {}
var _then_book := false
## Something that is hers already, and that she wants to see once more when the notebook is shut.
var _again := &""
var _torn_now := false
## The thing or the word she bends towards, how near she wants to go, and from where she did so.
var _lean_at := Vector3.INF
var _lean_to := 1.0
var _lean_from := Vector3.ZERO
var _lean_turns := 0.0
## How high her eyes are, as a share of standing, and where they are going.
var _knees := 1.0
var _knees_to := 1.0
var _knees_speed := 0.0
## She gets up and still looks at what she knelt before.
var _gets_up := false
## So long (seconds) she still stays bent over what she has torn off; how far the word is drawn that is in her hand.
var _stays_for := 0.0
var _pulled := 0.0
var _lean_thing: Thing
## The places words come from that are set up already.
var _sources: Array[Source] = []
var _in_view: Array[Dictionary] = []
var _in_view_at := -1
var _about_her: Array[Thing] = []
var _about_until := -1
var _about_from := Vector3.INF
var _about_of: Array[Thing] = []
var _ticks := 0
## The lines of a show still to be said, its name, and how long until something happens in it.
var _recital: Array = []
var _recital_of: Variant = null
var _recital_wait := 0.0
## The thing her hand is fetching or holding, to keep; and whether it is bent over still.
var _fetches: Thing
var _bends := 0.0
## The dots: which things can be seen just now, and whether what helps calls.
var _in_sight := {}
var _calls := false


func _init() -> void:
	name = "WordPlay"


func _ready() -> void:
	_screen = CanvasLayer.new()
	_screen.layer = layer
	add_child(_screen)
	reading = Reading.new()
	_screen.add_child(reading)
	holding = Holding.new()
	_screen.add_child(holding)
	glass = Glass.new()
	_screen.add_child(glass)
	line = Line.new()
	_screen.add_child(line)
	book = Book.new()
	_screen.add_child(book)
	hand = Hand.new()
	_screen.add_child(hand)
	strip = Strip.new()
	add_child(strip)
	sounds = Sounds.new()
	add_child(sounds)
	world = World.new()
	world.changed.connect(_on_changed)
	world.person_changed.connect(_on_person_changed)
	hand.gripped.connect(func() -> void: sounds.play("grip"))
	hand.torn.connect(func() -> void: sounds.play("burst" if _at_spot.get("way", "") == "fish" else "tear"))
	hand.stored.connect(_on_stored)
	hand.slipped.connect(func() -> void: sounds.play("slip"))
	hand.strand_broke.connect(_on_strain_heard)
	hand.dipped.connect(func() -> void: sounds.play("fish"))
	holding.fetched.connect(_on_fetched)
	holding.closed.connect(_on_put_away)
	holding.sounded.connect(func(what: String, loud: float, pitch: float) -> void: sounds.play(what, loud, pitch))
	reading.torn.connect(_on_torn_from_page)
	reading.stored.connect(_on_stored)
	reading.closed.connect(_on_page_down)
	reading.sounded.connect(func(what: String, loud: float, pitch: float) -> void: sounds.play(what, loud, pitch))
	book.torn_out.connect(_on_torn_out)
	book.closed.connect(_on_book_closed)
	book.wanted.connect(func(id: StringName) -> void:
		_again = id
		book.close())
	book.sounded.connect(func(what: String) -> void: sounds.play(what))


## Begins in a level, as `saved` left it (anything a save may hold; empty begins afresh). Another visit than the saved one
## takes over her words only. What changes the things stands in the level's own world and goes with it.
func start(in_level: Level, saved: Variant, in_locale: String) -> void:
	stop()
	level = in_level
	locale = in_locale
	line.locale = locale
	glass.locale = locale
	level.set_locale(locale)
	changer = Changer.new()
	level.add_child(changer)
	level.tree_exiting.connect(_on_level_gone)
	level.moment.connect(say_once)
	level.got_on.connect(_on_got_on)
	level.recital_wanted.connect(recite)
	_read_what_is_hers(saved)
	level.has = has
	world.taken_along = has
	lines = Lines.new(str(level.level_id()))
	_place = "%s/%s" % [level.level_id(), level.visit()]
	world.bind(level, changer)
	_read_save(saved)
	_print_papers()
	changer.eye = level.camera()
	state = IDLE
	if level.waits_for_him != null:
		recite(level.waits_for_him)
		level.waits_for_him = null


## What lies about with print on it is printed, in this language and with the holes it has.
func _print_papers() -> void:
	for thing in world.things():
		if not thing.reads.is_empty():
			level.words_gone(thing.reads, _gone_from(thing.reads, 0))


func stop() -> void:
	if level == null:
		return
	_fill_hands(false)
	var was := level
	level = null
	was.tree_exiting.disconnect(_on_level_gone)
	was.moment.disconnect(say_once)
	was.got_on.disconnect(_on_got_on)
	was.recital_wanted.disconnect(recite)
	if was.is_inside_tree() and not was.is_queued_for_deletion():
		changer.forget()
		changer.queue_free()
	changer = null
	world.leave()
	line.clear()
	line.held_up = false
	hand.drop_sheet()
	hand.vanish()
	reading.vanish()
	holding.vanish()
	_put_back()
	_fetches = null
	_recital.clear()
	_in_sight.clear()
	_calls = false
	book.shut()
	strip.clear()
	glass.clear()
	for source: Variant in _sources:
		if is_instance_valid(source):
			_let_source_go(source)
	_sources.clear()
	_in_view.clear()
	_at_spot = {}
	_stand_back()
	zoom = 1.0
	_knees = 1.0
	_knees_speed = 0.0
	_gets_up = false
	_about = null
	_aimed = null
	_forget_buttons()
	_left_over.clear()
	_next_line.clear()
	_slip.clear()
	_burning.clear()
	_paper_burn = -1.0
	_strip_words = []
	state = IDLE


## The level is taken down with everything in it.
func _on_level_gone() -> void:
	stop()


## Whoever finds their way needs no help.
func _on_got_on() -> void:
	_stuck = 0.0
	_hints_given = 0
	_calls = false


func is_running() -> bool:
	return level != null


## The player neither walks nor looks round: the hands are at something.
func holds_player() -> bool:
	return state in [REACHING, GRIPPING, NOTING, PRESSING, LOOKING, HAVING]


func set_paused(paused: bool) -> void:
	if paused and not _paused:
		_buttons_up()
	_paused = paused
	line.blips.set_paused(paused)
	for source in _sources:
		if is_instance_valid(source):
			source.set_paused(paused)


func set_locale(code: String) -> void:
	if code == locale:
		return
	locale = code
	if level == null:
		return
	_let_go()
	_back_to_book()
	if state == LOOKING:
		reading.vanish()
		_put_back()
		_fetches = null
		state = IDLE
	line.clear()
	line.locale = locale
	glass.locale = locale
	level.set_locale(locale)
	for source in _sources:
		if is_instance_valid(source):
			source.set_locale(locale)
	for key: String in taken.keys():
		if not key.begins_with(PAGE) and not key.begins_with(SIGN):
			taken.erase(key)
	var kept_words: Array[Dictionary] = []
	for word in stock:
		var said: String = Reader.word_for(word.get("sense", {}), locale)
		if not said.is_empty():
			word["text"] = said
			word["locale"] = locale
			kept_words.append(word)
	stock = kept_words
	kept.emit()


# --- keys -------------------------------------------------------------------------------------------------------------


## The level's keys come here first; true: it was meant for the words, nobody else needs it.
func take_input(event: InputEvent) -> bool:
	if level == null or _paused:
		return false
	if state == NOTING:
		return _input_in_book(event)
	if state == LOOKING:
		return _input_at_page(event)
	if state == HAVING:
		return _input_at_held(event)
	if state == RECITING:
		# Nobody can lay a hand on what he says in a show, nor open anything.
		return event is InputEventMouseButton or event.is_action(&"reality_interact") or event.is_action(&"reality_phone")
	if event is InputEventMouseMotion:
		if state in [REACHING, GRIPPING]:
			_move_hand((event as InputEventMouseMotion).relative)
			return true
		return state == PRESSING
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_LEFT]:
			return _click(button)
		return holds_player()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed(&"reality_interact"):
			return _press_f()
		if event.is_action_pressed(&"reality_phone"):
			return _press_tab()
		if (event as InputEventKey).keycode == KEY_ESCAPE and state in [REACHING, GRIPPING]:
			return _let_go()
	return false


## Either button puts the hand out and keeps it there; the other one pulls at once.
func _click(button: InputEventMouseButton) -> bool:
	if not button.pressed:
		if button.button_index == _wishes:
			_wishes = 0
		if button.button_index != _holder:
			return holds_player()
		_holder = 0
		return _let_go()
	if state == REACHING and _holder != 0 and button.button_index != _holder:
		_drag = PULL_LENGTH
		return true
	if state == HOLDING:
		return press_strip()
	_wishes = button.button_index if state == IDLE else 0
	_wished = 0.0
	# The left one alone does not make him speak.
	if state == IDLE and button.button_index == MOUSE_BUTTON_LEFT and not line.is_up() and _spot_in_view().is_empty():
		return false
	if level.is_busy():
		return false
	if state != IDLE:
		return holds_player()
	if _reach_out():
		_holder = button.button_index
		_wishes = 0
		return true
	return false


## What is still held down was meant for something else: the hand does not go out for it any more.
func _forget_buttons() -> void:
	_holder = 0
	_wishes = 0


## While the game stands still nobody hears a button go up: it is as if it went up before.
func _buttons_up() -> void:
	for index: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var up := InputEventMouseButton.new()
		up.button_index = index
		take_input(up)


## Held down before there was a word: as soon as one can be reached, the hand goes for it.
func _wish(delta: float) -> void:
	if _wishes == 0 or state != IDLE:
		return
	if level.is_busy():
		_wishes = 0
		return
	_wished += delta
	if _wished > WISHES_FROM and (line.is_up() or not _spot_in_view().is_empty()) and _reach_out():
		_holder = _wishes
		_wishes = 0


func _press_f() -> bool:
	match state:
		HOLDING:
			return press_strip()
		IDLE:
			if level.is_busy():
				return false
			if _leads_out_here():
				_go_out(_aimed if _aimed != null and _aimed.has_role(&"exit") else null)
				return true
			var thing := _aimed if _aimed != null else _around()
			if thing == null:
				return false
			level.use(thing)
			speak(thing)
			if not take_up(thing) and not take_along(thing) and thing.closer > 1.0:
				_lean(thing.at(), thing.closer, thing)
			return true
	return holds_player()


## F leads out by what she looks at if that was made an exit; and if anywhere is one (she is, he is, the room is), by whatever
## there is before her but for what she could pick up and read.
func _leads_out_here() -> bool:
	if _aimed != null and _aimed.has_role(&"exit") and not level.is_walked_through(_aimed):
		return true
	return world.leads_out_anywhere() and (_aimed == null or _aimed.reads.is_empty() and _aimed.takes.is_empty())


func _go_out(thing: Thing) -> void:
	level.leave_by(thing)
	if level != null and level.leads_on():
		line.leave()
		world.spend_ways_out()
		kept.emit()


## What is all round her, for when she looks at nothing in particular.
func _around() -> Thing:
	for thing in world.things():
		if thing.surrounds:
			return thing
	return null


## Something other than words made a thing a way out: it is one for him too.
func make_way_out(thing: Thing) -> void:
	var claims: Array[Dictionary] = [{"says": "role", "who": "this", "role": "exit", "not": false}]
	var outcome := world.tell(claims, thing, _eye())
	if str(outcome["answer"]).is_empty():
		_after_change(outcome["changed"])


func _press_tab() -> bool:
	match state:
		IDLE:
			if level.is_busy():
				return false
			_stand_back()
			open_book()
			return true
		HOLDING:
			_back_to_book()
			open_book()
			return true
	return true


func _input_in_book(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		book.move((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				book.press()
			else:
				book.release()
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			book.toss()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed(&"reality_interact"):
			book.tear()
		elif event.is_action_pressed(&"reality_phone") or (event as InputEventKey).keycode == KEY_ESCAPE:
			book.close()
	return true


# --- something to read ----------------------------------------------------------------------------------------------------


## Takes a thing with pages up and holds it before the eyes.
func take_up(thing: Thing) -> bool:
	if thing.reads.is_empty() or Reading.Paper.page_count(thing.reads) == 0 or thing.state.get(&"there", 1) < 0:
		return false
	var page: int = clampi(_open_at.get(thing.reads, 0), 0, Reading.Paper.page_count(thing.reads) - 1)
	if not reading.open(thing.reads, page, locale, level.on_glass(thing.at()), _gone_from(thing.reads, page)):
		return false
	_put_back()
	_fetches = null
	if not thing.takes.is_empty():
		_fetches = thing
		_make_hers(thing)
	for node in thing.nodes:
		if _fetches == null and is_instance_valid(node) and node.visible:
			node.visible = false
			_taken_up.append(node)
	_then_book = false
	_torn_now = false
	_forget_buttons()
	state = LOOKING
	return true


## In the save the holes of a page stand beside those of his lines.
func _page_key(id: String, page: int) -> String:
	return "%s%s:%d/%s" % [PAGE, id, page, locale]


func _gone_from(id: String, page: int) -> Array:
	return taken.get(_page_key(id, page), [])


func _put_back() -> void:
	for node in _taken_up:
		if is_instance_valid(node):
			node.visible = true
	_taken_up.clear()


func _input_at_page(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		reading.move((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if button.pressed:
				reading.press()
			else:
				reading.release()
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			reading.lean_in(0.25 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -0.25)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed(&"reality_interact") or (event as InputEventKey).keycode == KEY_ESCAPE:
			reading.close()
		elif event.is_action_pressed(&"reality_phone"):
			_then_book = true
			reading.close()
		elif (event as InputEventKey).physical_keycode in [KEY_D, KEY_RIGHT]:
			_turn_page(1)
		elif (event as InputEventKey).physical_keycode in [KEY_A, KEY_LEFT]:
			_turn_page(-1)
	return true


func _turn_page(by: int) -> void:
	if reading.turn_to(reading.number + by, _gone_from(reading.id, reading.number + by)):
		_learn("turn")


## A word came off the page: it is hers, and the hole stays.
func _on_torn_from_page(word: Dictionary) -> void:
	_seed = (_seed * 131 + 17) % 9973
	var key := _page_key(reading.id, reading.number)
	var gone: Array = taken.get(key, [])
	gone.append(int(word["number"]))
	taken[key] = gone
	_add({"text": word["text"], "sense": word["sense"], "from": word["from"], "face": word["face"], "ink": word["ink"], "seed": _seed, "locale": locale})
	_torn_now = true
	_learn("rip")
	kept.emit()


func _on_page_down() -> void:
	_open_at[reading.id] = reading.number
	_put_back()
	level.words_gone(reading.id, _gone_from(reading.id, 0))
	_quiet = 0.0
	state = IDLE
	if _fetches != null:
		_fetches = null
		_on_stored()
	_remark("read_torn" if _torn_now else "read")
	if _then_book:
		_then_book = false
		open_book()


# --- something to take along ------------------------------------------------------------------------------------------------


## Fetches a thing for good and holds it before the eyes. What is behind a glass she bends towards first.
func take_along(thing: Thing) -> bool:
	if thing.takes.is_empty() or thing.stands(&"there") < 0:
		return false
	_fetches = thing
	_forget_buttons()
	_then_book = false
	state = HAVING
	_bends = 0.0
	if thing.closer > 1.0:
		_lean(thing.at(), thing.closer, thing)
		_bends = LEAN_SECONDS * 1.7
	else:
		holding.fetch(thing.takes, level.on_glass(thing.at()), thing.nodes)
	return true


func _having(delta: float) -> void:
	if _bends > 0.0:
		_bends -= delta
		if _bends <= 0.0:
			holding.fetch(_fetches.takes, level.on_glass(_fetches.at()), _fetches.nodes)
	holding.daylight = hand.daylight
	holding.advance(delta)


func _on_fetched() -> void:
	if _fetches != null:
		book.kept.remember(_fetches.what_is_taken(), holding.model())
		_make_hers(_fetches)
	_stand_back()


## From now on it is nowhere in the level any more; the save knows of it at once.
func _make_hers(thing: Thing) -> void:
	has[thing.what_is_taken()] = true
	_aimed = null
	world.refresh()
	_look_about_again()
	level.taken_along.emit(thing.what_is_taken())
	kept.emit()


func _on_put_away() -> void:
	_quiet = 0.0
	state = IDLE
	if _fetches != null:
		_fetches = null
		_on_stored()
	if _then_book:
		_then_book = false
		open_book()


func _input_at_held(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		holding.move((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		holding.lean_in(0.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.25)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed(&"reality_interact") or (event as InputEventKey).keycode == KEY_ESCAPE:
			holding.close()
		elif event.is_action_pressed(&"reality_phone"):
			_then_book = true
			holding.close()
	return true


# --- a show of the level's --------------------------------------------------------------------------------------------------


## He says the lines of a show by himself (`word_level.gd::recite`). Whatever she had in her hands is put away first.
func recite(what: Variant) -> void:
	_let_go()
	_back_to_book()
	if state == NOTING:
		book.shut()
	if state == LOOKING:
		reading.vanish()
		_put_back()
	holding.vanish()
	line.clear()
	_line_id = ""
	_fetches = null
	_left_over.clear()
	_next_line.clear()
	_slip.clear()
	_aimed = null
	_forget_buttons()
	_stand_back()
	glass.hide_hints()
	_recital = lines.recital(what).duplicate()
	_recital_of = what
	_recital_wait = 0.0
	state = RECITING


func _reciting(delta: float) -> void:
	if line.is_up() and not line.has_been_said():
		return
	_recital_wait -= delta
	if _recital_wait > 0.0:
		return
	if line.is_up():
		line.leave()
		_recital_wait = BETWEEN_LINES
	elif _recital.is_empty():
		state = IDLE
		_quiet = 0.0
		level.recited.emit(_recital_of)
	else:
		line.say(Lines.words_of(_recital.pop_front(), locale), locale, [], true)
		_recital_wait = RESTS_AFTER


# --- he speaks ----------------------------------------------------------------------------------------------------------


## The narrator says his line about a thing.
func speak(thing: Thing) -> void:
	_about = thing
	var found := lines.about(thing, locale, level.setting(), taken)
	_line_axis = found["axis"]
	_line_loaded = found["loaded"]
	_say(found["tokens"], found["id"])


## One of the lines he has for an occasion (`says` in the line files).
func say_for(occasion: String, kind := "") -> bool:
	var found := lines.for_occasion(occasion, locale, level.setting(), kind)
	if (found["tokens"] as PackedStringArray).is_empty():
		return false
	_line_axis = &""
	_line_loaded = -1
	_about = world.thing(found["about"])
	_say(found["tokens"], found["id"])
	return true


## The same, once in a visit: what the level has something to say about.
func say_once(occasion: String) -> void:
	if _said_here.has(occasion):
		return
	_said_here[occasion] = true
	if state == IDLE:
		say_for(occasion)
	else:
		_next_line = [0.6, occasion, ""]
	kept.emit()


## What he remarks on by himself, unasked. Where he is quiet he does not.
func _remark(occasion: String) -> void:
	if not level.he_is_quiet():
		say_once(occasion)


func _say(tokens: PackedStringArray, id: String) -> void:
	_line_id = id
	_line_tokens = tokens
	_quiet = 0.0
	_left_over.clear()
	# Where his dots are he takes his time.
	line.say(tokens, locale, taken.get(_hole_key(id), []), Array(tokens).any(func(token: String) -> bool: return token.begins_with("…") or token.begins_with("..")))


func _hole_key(id: String) -> String:
	return id + "/" + locale


# --- taking a word --------------------------------------------------------------------------------------------------------


func _reach_out() -> bool:
	if level.is_busy() or state not in [IDLE, HOLDING]:
		return holds_player()
	if state == HOLDING:
		return press_strip()
	if not line.is_up() and _spot_in_view().is_empty():
		if _aimed != null:
			speak(_aimed)
			line.finish_typing()
		else:
			return false
	state = REACHING
	_time = 0.0
	_drag = 0.0
	_slips = level.grip_of_his()
	_at_spot = {}
	_at_word = -1
	_climb = 0.0
	var spot := _spot_in_view()
	# Bent over a glass she means what is in it; otherwise his words come first while he speaks.
	_in_world = not spot.is_empty() and (not line.is_up() or _lean_thing != null)
	if _in_world:
		_pointer = spot["point"]
	else:
		_to_his_line()
	sounds.play("reach")
	return true


func _to_his_line() -> void:
	_in_world = false
	_pointer = Vector2(800.0, line._placed(Vector2(800.0, 900.0 - Line.FOOT)).y)
	line.held_up = true
	line.finish_typing()


func _let_go() -> bool:
	if state == REACHING:
		hand.leave()
		line.held_up = false
		state = IDLE
		if _lean_thing == null:
			_stand_back()
		return true
	if state == GRIPPING:
		# Let go too early: it springs back into his line.
		_give_back_to_line()
		hand.lose()
		hand.leave()
		line.held_up = false
		state = IDLE
		if _lean_thing == null:
			_stand_back()
		return true
	return false


func _move_hand(by: Vector2) -> void:
	if state == REACHING:
		_pointer += Vector2(by.x, by.y * (0.8 if _in_world else 0.35))
		_pointer = _pointer.clamp(Vector2(60.0, 80.0), Vector2(1540.0, 880.0))
		if _time < 0.30 and line.is_up():
			# Straight away up or down: from his line to a word in the world, or back.
			_climb += by.y if absf(by.y) > absf(by.x) else 0.0
			var spot := _spot_in_view() if not _in_world else {}
			if not _in_world and _climb < -70.0 and not spot.is_empty():
				_in_world = true
				_pointer = spot["point"]
				_climb = 0.0
			elif _in_world and _climb > 110.0:
				_to_his_line()
				_climb = 0.0
		# Up or down is pulling; along the line is choosing.
		elif not _in_world and absf(by.y) > absf(by.x) * 1.2 and _at_word >= 0:
			_drag += absf(by.y)
	elif state == GRIPPING:
		_drag += by.length()


func _reaching(delta: float) -> void:
	_time += delta
	var nearest := line.nearest(_pointer) if line.is_up() and not _in_world else -1
	var spot := _spot_near(_pointer) if nearest < 0 else {}
	# While she goes down before it, it may leave the middle of the picture for a moment.
	if spot.is_empty() and nearest < 0 and not _at_spot.is_empty() and absf(_knees - _knees_to) > 0.02:
		spot = _still_there(_at_spot["id"])
	var goal := _pointer
	if nearest >= 0:
		goal = line.rect_of(nearest).get_center()
	elif not spot.is_empty():
		goal = spot["point"]
		# What runs or sways is followed, not chased from one to the next.
		if not _at_spot.is_empty() and spot["id"] != _at_spot["id"]:
			for other in _spots_on_glass():
				if other["id"] == _at_spot["id"] and (other["point"] as Vector2).distance_to(_pointer) < goal.distance_to(_pointer) + 34.0:
					spot = other
					goal = other["point"]
	if nearest != _at_word or spot.get("id", "") != _at_spot.get("id", ""):
		_time = minf(_time, 0.16)
		if not spot.is_empty() and (_lean_thing == null or spot.has("closest")):
			_lean(spot.get("look", spot["at"]), clampf(float(spot.get("close", LEAN_TALL)) * zoom / float(spot["height"]), 1.08,
					float(spot.get("closest", LEANS.get(spot.get("way", ""), 1.5)))), _lean_thing)
			_kneel(spot)
	_at_word = nearest
	_at_spot = spot
	# The open hand waits at the word's right end, so that it can be read.
	hand.reach(goal + (Vector2(line.rect_of(nearest).size.x * 0.5 + 16.0, -4.0) if nearest >= 0 else Vector2(26.0, -4.0)))
	if nearest >= 0:
		line.words[nearest]["tremble"] = minf(1.0, float(line.words[nearest]["tremble"]) + delta * 9.0)
	elif spot.is_empty():
		if line.is_up():
			_to_his_line()
		else:
			_let_go()
		return
	# A word in the world is waited for until she has bent towards it.
	if _time > (0.30 if nearest >= 0 else 0.46) and (_time > GRIP_SECONDS + 0.30 or _drag > 24.0) and (nearest >= 0 or absf(zoom - _lean_to) < _lean_to * 0.05 and absf(_knees - _knees_to) < 0.08 or _time > 1.2):
		_grip()


func _grip() -> void:
	state = GRIPPING
	_time = 0.0
	_pulled = 0.0
	_drag = maxf(0.0, _drag - 24.0)
	if _at_word >= 0:
		var word := line.words[_at_word]
		hand.grip(word["text"], line.rect_of(_at_word), line.font(), line.font_size(), line._ink())
		line.take(_at_word)
	else:
		_grip_in_the_world()


## Everything the hand has to know about a word that is somewhere in the room: how large it is there, how it stands and
## what holds it.
func _grip_in_the_world() -> void:
	var text := str(_at_spot["text"])
	var from := str(_at_spot.get("from", "sign"))
	var stock: Dictionary = Book.Piece.STOCKS.get(from, {})
	var face: Font = Book.Piece.face_for(from, locale)
	var by_metre: float = _at_spot["by_metre"]
	var way := str(_at_spot.get("way", "ear"))
	var how := {"way": way, "stock": stock, "glass": _at_spot.get("glass", {}), "made": _at_spot.get("made", "pane"), "thick": float(_at_spot.get("thick", 0.003)) * by_metre,
			"glows": _at_spot.get("glows", 0.0), "ground": stock.get("stock", Color.BLACK), "picture": _at_spot.get("picture")}
	if _at_spot.has("stands"):
		how["turn"] = level.camera().global_basis.orthonormalized().inverse() * (_at_spot["stands"] as Basis).orthonormalized()
	var height: float = _at_spot["height"]
	var letters := maxi(12, roundi(height * 0.86))
	var area := Vector2(face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x, height)
	if _at_spot.has("area"):
		area = (_at_spot["area"] as Vector2) * by_metre
	hand.grip(str(_at_spot.get("shown", text)), Rect2((_at_spot["point"] as Vector2) - area * 0.5, area), face, letters, stock.get("ink", Color.WHITE), how)
	_source_of(_at_spot).held(_at_spot["word"])


func _source_of(spot: Dictionary) -> Source:
	return spot["source"]


func _gripping(delta: float) -> void:
	_time += delta
	var way := str(_at_spot.get("way", ""))
	if not _at_spot.is_empty() and not is_instance_valid(_at_spot["source"]):
		# What it was on is gone.
		_at_spot = {}
		_let_go()
		return
	var takes: float = PULL_SECONDS + float(_at_spot.get("hold", 0.0))
	var strain := clampf(maxf((_time - float(Hand.CLOSES.get(way, 0.10))) / takes, _drag / (PULL_LENGTH * (1.0 + float(_at_spot.get("hold", 0.0))))), 0.0, 1.0)
	if _time < float(Hand.CLOSES.get(way, 0.0)):
		# The fingers are not round it yet.
		strain = 0.0
		_drag = 0.0
	if way == "fish":
		strain = minf(strain, _pulled + delta / OUT_SECONDS)
		if level.camera() != null and not level.camera().is_position_behind(_at_spot["at"]):
			hand.lies_at(level.on_glass(_at_spot["at"]))
	_pulled = strain
	# Up and out of his line, towards herself.
	var away := Vector2(120.0, -165.0) if _at_word >= 0 else Vector2(170.0, 60.0)
	hand.pull(strain, away)
	if _at_word >= 0:
		line.tug(_at_word, away * strain)
	else:
		var drags := hand.drags()
		var by: Vector2 = drags["by"] / maxf(1.0, float(_at_spot["by_metre"]))
		_source_of(_at_spot).pulled(_at_spot["word"], strain, Vector2(by.x, -by.y), drags["out"])
	if strain > (Hand.COMES_OUT if way == "fish" else 0.25) and way != "ear" and not sounds.is_playing("stretch"):
		sounds.play("stretch")
	if strain < 1.0 or not hand.is_drawn():
		return
	if _slips > 0 and _at_word >= 0:
		_slips -= 1
		_give_back_to_line()
		hand.lose()
		state = REACHING
		_time = 0.0
		_drag = 0.0
		return
	hand.tear()
	if way == "fish":
		# It lets go all at once: her head goes back with it.
		zoom = lerpf(1.0, zoom, RECOIL)
	line.held_up = false
	state = IDLE
	_take_word()


func _give_back_to_line() -> void:
	if _at_word >= 0 and _at_word < line.words.size():
		line.words[_at_word]["taken"] = false
		line.words[_at_word]["push"] = Vector2(60.0, 24.0)
	elif not _at_spot.is_empty() and is_instance_valid(_at_spot["source"]):
		_source_of(_at_spot).slipped(_at_spot["word"])


func _take_word() -> void:
	_seed = (_seed * 131 + 17) % 9973
	if _at_word >= 0:
		if _at_word >= line.words.size():
			return
		var word := line.words[_at_word]
		var key := _hole_key(_line_id)
		var gone: Array = taken.get(key, [])
		gone.append(_at_word)
		taken[key] = gone
		_add({"text": word["text"], "sense": word["sense"], "from": "voice", "seed": _seed, "locale": locale, "line": key, "number": _at_word})
		_see_what_is_left()
	elif not _at_spot.is_empty():
		var sense := Reader.sense(str(_at_spot["text"]), locale)
		_add({"text": _at_spot["text"], "sense": sense, "from": _at_spot.get("from", "sign"), "seed": _seed, "locale": locale})
		var source := _source_of(_at_spot)
		source.taken(_at_spot["word"])
		if source.keeps_holes():
			var gone: Array = taken.get(SIGN + source.id, [])
			gone.append(str(_at_spot["word"]))
			taken[SIGN + source.id] = gone
		var way := str(_at_spot.get("way", ""))
		_learn(way)
		if {"fish": "fished", "pry": "pried", "ear": "heard"}.has(way):
			_remark({"fish": "fished", "pry": "pried", "ear": "heard"}[way])
		if _lean_thing == null:
			_stand_back(LOOKS_AT_IT if way == "fish" else 0.0)
	_quiet = 0.0
	_learn("grab")
	kept.emit()


func _add(word: Dictionary) -> void:
	stock.append(word)
	# The page holds so many; the oldest slips out and is his again.
	while stock.size() > MOST_WORDS:
		_his_again(stock.pop_front())


## A word is back in his mouth: the hole in his line closes.
func _his_again(word: Dictionary) -> void:
	if not word.has("line"):
		return
	var gone: Array = taken.get(word["line"], [])
	gone.erase(int(word["number"]))
	if gone.is_empty():
		taken.erase(word["line"])


## His sentence without the word. Take his "not", and what is left says the opposite: that is what counts now. Take the
## word for how a thing is, and he cannot say it is so any more: it is not. Other words only leave a gap.
func _see_what_is_left() -> void:
	if _about != null and _line_axis != &"" and _at_word == _line_loaded:
		# The word its change hung on is gone: the thing is as it was.
		world.let_go(_about, _line_axis)
		_after_change([_about])
		return
	if _line_axis != &"":
		return
	var sense: Dictionary = line.words[_at_word]["sense"]
	if sense.is_empty():
		return
	var standing := []
	for index in line.words.size():
		if not line.words[index]["taken"] or index == _at_word:
			standing.append(line.words[index]["text"])
	var before := Reader.read(standing, locale)
	if sense["group"] == "states":
		var given_up := world.unsay(Reader.new_in(before, Reader.read(line.left(), locale)), _about, _eye())
		if not given_up.is_empty():
			_after_change(given_up)
	elif sense["id"] in ["not", "isnt", "hasnt"]:
		# "There is no" without the no is "there is".
		var after := PackedStringArray()
		for index in line.words.size():
			if not line.words[index]["taken"]:
				after.append(line.words[index]["text"])
			elif index == _at_word and sense["id"] != "not":
				after.append(Reader.word_for({"group": "joints", "id": "is" if sense["id"] == "isnt" else "has"}, locale))
		_left_over = Reader.new_in(Reader.read(Array(after), locale), before).filter(func(claim: Dictionary) -> bool:
			return not (claim["says"] == "there" and claim.get("not", false)) and claim["says"] != "undo")
		_left_over_wait = LEFT_OVER_WAIT


## Glue that gives way, strands that break, a glass that will not let go.
func _on_strain_heard() -> void:
	match str(_at_spot.get("way", "")):
		"pry":
			sounds.play("pry", -6.0, 1.35)
		"fish":
			sounds.play("tug", lerpf(-6.0, 0.0, _pulled), lerpf(0.86, 1.16, _pulled))
		_:
			sounds.play("snap", -9.0, 1.35)


func _on_stored() -> void:
	sounds.play("stored")
	glass.flash_book(stock.size())


# --- words in the world -----------------------------------------------------------------------------------------------------


## What the sources have to offer now. A new one is told what the save knows of it.
func _attend_sources(delta: float, camera: Camera3D) -> void:
	var now := level.sources()
	for source in now:
		if source not in _sources:
			source.set_locale(locale)
			source.set_gone(taken.get(SIGN + source.id, []))
			source.sounded.connect(sounds.play)
			_sources.append(source)
	for source: Variant in _sources.duplicate():
		if not is_instance_valid(source) or source not in now:
			_sources.erase(source)
			if is_instance_valid(source):
				_let_source_go(source)
	var awake := not level.is_busy() and state not in [NOTING, LOOKING, HAVING, RECITING]
	var closing := 0.0
	for source in _sources:
		source.attend(camera, delta, awake)
		closing = maxf(closing, source.closes_in())
	glass.closing_in = closing


func _let_source_go(source: Source) -> void:
	if source.sounded.is_connected(sounds.play):
		source.sounded.disconnect(sounds.play)


func _spots_on_glass() -> Array[Dictionary]:
	if _in_view_at == _ticks:
		return _in_view
	_in_view_at = _ticks
	_in_view = []
	var camera := level.camera()
	if camera == null:
		return _in_view
	var eye := camera.global_position
	for source in _sources:
		if not is_instance_valid(source) or not source.is_visible_in_tree():
			continue
		for spot in source.spots():
			var at: Vector3 = spot["at"]
			if camera.is_position_behind(at) or eye.distance_to(at) > float(spot.get("near", 2.6)):
				continue
			# Nothing is read from behind or along the wall it is on.
			if spot.has("faces") and (spot["faces"] as Vector3).dot((eye - at).normalized()) < 0.12:
				continue
			var point := level.on_glass(at)
			if not Rect2(40.0, 40.0, 1520.0, 820.0).has_point(point) or not level.sees(at):
				continue
			var seen := spot.duplicate()
			seen["word"] = str(spot["id"])
			seen["id"] = source.id + "/" + str(spot["id"])
			seen["source"] = source
			seen["point"] = point
			seen["by_metre"] = level.on_glass(at + camera.global_basis.x * 0.05).distance_to(level.on_glass(at - camera.global_basis.x * 0.05)) * 10.0
			seen["height"] = clampf(float(spot.get("tall", 0.1)) * float(seen["by_metre"]), 10.0, 190.0)
			_in_view.append(seen)
	return _in_view


func _spot_near(point: Vector2, reach := 260.0) -> Dictionary:
	var best := {}
	var best_distance := reach
	for spot in _spots_on_glass():
		var distance := (spot["point"] as Vector2).distance_to(point)
		if distance < best_distance:
			best = spot
			best_distance = distance
	return best


func _still_there(id: String) -> Dictionary:
	for spot in _spots_on_glass():
		if spot["id"] == id:
			return spot
	return _at_spot


func _spot_in_view() -> Dictionary:
	return _spot_near(Vector2(800.0, 450.0), 330.0)


# --- a closer look ------------------------------------------------------------------------------------------------------------


## She bends towards a place, until she has seen enough of it, walks on or looks elsewhere.
func _lean(at: Vector3, nearer: float, thing: Thing = null) -> void:
	_lean_at = at
	_lean_to = nearer
	_lean_thing = thing
	_lean_from = _stands()
	_lean_turns = 1.0
	_stays_for = 0.0


func _kneel(spot: Dictionary) -> void:
	var faces: Vector3 = spot.get("faces", Vector3.UP)
	if absf(faces.y) > 0.5:
		return
	var from := _eye() - (spot["at"] as Vector3)
	var stands_tall := from.y + (1.0 - _knees) * TALL
	_knees_to = clampf(1.0 - (stands_tall - Vector2(from.x, from.z).length() * KNEELS_TO) / TALL, KNEELS_LOWEST, 1.0)


func _go_down(delta: float) -> void:
	var step := minf(delta, 0.05)
	_knees_speed += (KNEELS_AT * KNEELS_AT * (_knees_to - _knees) - 2.0 * KNEELS_AT * _knees_speed) * step
	_knees += _knees_speed * step
	if absf(_knees - _knees_to) < 0.001 and absf(_knees_speed) < 0.01:
		_knees = _knees_to
		_knees_speed = 0.0
		_gets_up = false


## How high her eyes are over the floor, as a share of standing.
func kneels() -> float:
	return _knees


func _stand_back(after := 0.0) -> void:
	_stays_for = after
	if after > 0.0:
		return
	_lean_to = 1.0
	_knees_to = 1.0
	_gets_up = _knees < 0.98
	_lean_thing = null
	_lean_turns = 0.0


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


func _stands() -> Vector3:
	return stands_at if stands_at != Vector3.INF else _eye()


## Where the view should turn, and how firmly (1: as when she bends towards something; more on the way down).
func gaze() -> Dictionary:
	# On the way down and up again it does not lose sight of it.
	return {"at": _lean_at, "firm": maxf(_lean_turns, clampf(absf(_knees_to - _knees) * 8.0, 0.0, 1.0) * 2.4) if _lean_to > 1.0 or _gets_up else 0.0}


func _leaning(delta: float, camera: Camera3D) -> void:
	if _stays_for > 0.0 and state == IDLE:
		_stays_for -= delta
		if _stays_for <= 0.0:
			_stand_back()
	zoom = lerpf(zoom, _lean_to, 1.0 - exp(-delta * 3.0 / LEAN_SECONDS))
	if absf(zoom - _lean_to) < 0.002:
		zoom = _lean_to
	_go_down(delta)
	if _lean_to <= 1.0 or camera == null:
		return
	# The view is only led there; after that it is free to look about on it.
	_lean_turns = move_toward(_lean_turns, 0.35 if state in [REACHING, GRIPPING] else 0.0, delta * 1.4)
	if state in [REACHING, GRIPPING]:
		if not _at_spot.is_empty() and (_lean_thing == null or _at_spot.has("look")):
			_lean_at = _at_spot.get("look", _at_spot["at"])
		return
	var to := _lean_at - camera.global_position
	if _flat(_stands()).distance_to(_flat(_lean_from)) > 0.22 or (-camera.global_basis.z).angle_to(to) > 0.50 or level.is_busy():
		_stand_back()
		# Whoever walks on or turns away looks where they please.
		_gets_up = false


# --- the notebook and the strip ----------------------------------------------------------------------------------------------


func open_book() -> void:
	line.leave()
	_forget_buttons()
	state = NOTING
	book.fit(level.bowed())
	book.kept.show_all(has.keys(), locale)
	book.open(stock, hand)
	glass.hide_hints()


func _on_torn_out(words: Array) -> void:
	_strip_words = words
	strip.make(words)
	hand.take_sheet(strip.texture(), strip.area)
	_learn("frame")
	kept.emit()


func _on_book_closed() -> void:
	if _strip_words.is_empty():
		state = IDLE
		_learn("book")
		if _again != &"":
			_look_again()
	else:
		state = HOLDING
		_time = 0.0
		_asked = false
		hand.guide(HOLDS_IT_AT, "pinch", 0.03)
	kept.emit()


## A thing that is hers already comes off the page and before her eyes; after it the notebook is open again.
func _look_again() -> void:
	var id := _again
	_again = &""
	_fetches = null
	_forget_buttons()
	if Book.Kept.is_read(id):
		if not reading.open(str(id), 0, locale, OFF_THE_PAGE, _gone_from(str(id), 0)):
			return
		_torn_now = false
		state = LOOKING
	else:
		var takes := book.kept.takes(id)
		if takes.is_empty():
			return
		_bends = 0.0
		holding.fetch(takes, OFF_THE_PAGE)
		state = HAVING
	_then_book = true


## The strip is taken apart again; every word is on the page.
func _back_to_book() -> void:
	if _strip_words.is_empty():
		return
	for word: Dictionary in _strip_words:
		word.erase("x")
		word.erase("slot")
		stock.append(word)
	_strip_words = []
	strip.clear()
	hand.drop_sheet()
	hand.leave()
	_burning.clear()
	_paper_burn = -1.0
	state = IDLE
	kept.emit()


func _holding(delta: float) -> void:
	_time += delta
	hand.guide(HOLDS_IT_AT + Vector2(sin(_time * 1.3), cos(_time * 1.7)) * 5.0, "pinch", 0.03)
	# He cannot help asking what that is.
	if not _asked and _time > ASK_AFTER:
		_asked = true
		say_for("what_is_that")


## Holds the strip over what he is saying. He has to read it.
func press_strip() -> bool:
	if state != HOLDING:
		return holds_player()
	state = PRESSING
	_time = 0.0
	if not line.is_up():
		say_for("what_is_that")
		line.finish_typing()
	line.blips.stop()
	var words := _strip_words.map(func(word: Dictionary) -> String: return str(word["text"]))
	_read_claims = Reader.read(words, locale)
	_read_answer = world.would(_read_claims, _speaks_of(), _eye())
	_stumbled = Reader.stumbles(words, locale) if _read_answer == "already" or _read_answer == "unknown" and words.size() == 1 else ""
	if _read_answer.is_empty():
		level.will_change(world.meant(_read_claims, _speaks_of(), _eye()))
	_learn("strip")
	sounds.play("paper")
	return true


func _speaks_of() -> Thing:
	return _aimed if _aimed != null else _about


func _pressing(delta: float) -> void:
	var before := _time
	_time += delta
	var place := _strip_place()
	var lies := DRAWS_BACK + SWINGS_OVER
	if _time < DRAWS_BACK:
		hand.guide(HOLDS_IT_AT + Vector2(46.0, 34.0), "pinch", 0.065)
	elif _time < lies:
		# Over his line in a bow, the free end after it.
		var share := smoothstep(0.0, 1.0, (_time - DRAWS_BACK) / SWINGS_OVER)
		var held := place + Vector2(strip.area.x * 0.47, 0.0)
		hand.guide(HOLDS_IT_AT.lerp(held, share) - Vector2(0.0, 84.0 * sin(share * PI)), "pinch", lerpf(0.060, 0.010, share))
		hand.hang_sheet(lerpf(-0.10, 0.0, share), lerpf(0.045, -0.030, share))
	elif _time < lies + STROKES:
		if before < lies:
			sounds.play("press")
		# The end she holds is down; the flat hand strokes the rest down after it, to the other end.
		var share := (_time - lies) / STROKES
		var front := lerpf(0.97, -0.12, share * share * (3.0 - 2.0 * share))
		hand.lay_sheet(place, front)
		hand.guide(place + Vector2(strip.area.x * (front - 0.5) + 58.0, 34.0), "flat", 0.012)
	else:
		hand.lay_sheet(place)
		hand.leave()
		line.leave()
		state = READING
		_read_at = -1
		_read_wait = 0.30
		level.sentence_read((" " if locale == "en" else "").join(PackedStringArray(_strip_words.map(func(word: Dictionary) -> String: return str(word["text"])))))


func _strip_place() -> Vector2:
	return Vector2(800.0, 900.0 - Line.FOOT - 6.0 - line.rise)


func _reading(delta: float) -> void:
	_read_wait -= delta
	if _read_wait > 0.0:
		return
	_read_at += 1
	if _read_at < _strip_words.size():
		var text := str(_strip_words[_read_at]["text"])
		line.blips.speak(text)
		_read_wait = maxf(0.30, 0.15 * text.length()) + (0.16 if _read_answer.is_empty() else 0.30)
		if _read_answer.is_empty():
			_burning[_read_at] = -0.12
			sounds.play("burn")
		return
	if _read_answer.is_empty():
		var words := _strip_words
		_strip_words = []
		_paper_burn = 0.0
		var outcome := world.tell(_read_claims, _speaks_of(), _eye())
		for word: Dictionary in words:
			_his_again(word)
		state = IDLE
		_quiet = 0.0
		if str(outcome["answer"]).is_empty():
			_after_change(outcome["changed"])
			if not _said_after and not level.he_is_quiet():
				_said_after = true
				_next_line = [2.2, "after", ""]
		else:
			_next_line = [0.5, outcome["answer"], outcome["kind"]]
	else:
		var kind := ""
		for claim in _read_claims:
			kind = str(claim.get("kind", kind))
		_back_to_book()
		sounds.play("slip")
		_next_line = [0.35, _read_answer, kind] if _stumbled.is_empty() else [0.35, "cannot", _stumbled]
	kept.emit()


func _burn(delta: float) -> void:
	for index: int in _burning.keys():
		_burning[index] += delta / BURN_SECONDS
		strip.raise_word(index, sin(PI * clampf((_burning[index] + 0.12) / 0.42, 0.0, 1.0)))
		strip.burn_word(index, clampf(_burning[index], 0.0, 1.0))
		if _burning[index] >= 1.0:
			_burning.erase(index)
	if _paper_burn >= 0.0:
		_paper_burn += delta / 0.9
		strip.burn(clampf(_paper_burn, 0.0, 1.0))
		if _paper_burn >= 1.0:
			_paper_burn = -1.0
			_burning.clear()
			if state != HOLDING and state != PRESSING:
				strip.clear()
				hand.drop_sheet()


# --- it comes true --------------------------------------------------------------------------------------------------------


func _after_change(things: Array) -> void:
	_stuck = 0.0
	_hints_given = 0
	_calls = false
	glass.flicker()
	sounds.play("true")
	came_true.emit(things)
	kept.emit()


func _on_changed(thing: Thing, axis: StringName, _value: Variant) -> void:
	lines.changed(thing, axis)


func _on_person_changed(who: StringName, manner: Dictionary, _sudden: bool) -> void:
	if level != null:
		level.leads_out_everywhere(world.leads_out_anywhere())
	if who == &"you":
		line.manner = manner
	elif who == &"me":
		hand.modulate.a = 0.35 if int(manner.get(&"there", 1)) < 0 else 1.0


## Whoever has never taken a word finds his line still there when they have looked round: it stays until they do, or until he
## says something else.
func _is_first_lesson() -> bool:
	return not learned.has("grab") and line.has_been_said() and not level.is_busy()


## Now and then he says a little more than he should: the words for a way out are always in his mouth. Where he is quiet, what helps
## calls by itself: the dot on it.
func _nudge(delta: float) -> void:
	if state != IDLE or line.is_up() and not _is_first_lesson() or not _next_line.is_empty():
		return
	_stuck += delta
	if _stuck < float(HINT_AFTER[mini(_hints_given, HINT_AFTER.size() - 1)]):
		return
	_stuck = 0.0
	_hints_given += 1
	if level.he_is_quiet():
		_calls = true
		_look_about_again()
	elif world.ways_out().is_empty():
		say_for("hint_%d" % mini(_hints_given, LAST_HINT))
		if _hints_given >= LAST_HINT:
			_slip = Reader.read(line.left(), locale)
	elif _hints_given == 1:
		say_for("hint_open")


## He has said it himself, and said aloud it is so.
func _let_slip_count() -> void:
	if _slip.is_empty() or line.is_up() and not line.has_been_said() or state != IDLE:
		return
	var claims := _slip
	_slip = []
	var outcome := world.tell(claims, null, _eye())
	if str(outcome["answer"]).is_empty():
		_after_change(outcome["changed"])


# --- every tick ------------------------------------------------------------------------------------------------------------


func advance(delta: float) -> void:
	if level == null or _paused:
		return
	var camera := level.camera()
	changer.eye = camera
	hand.daylight = lerpf(hand.daylight, level.daylight() if state != NOTING else 0.92, 1.0 - exp(-delta * 6.0))
	_ticks += 1
	_attend_sources(delta, camera)
	_fill_hands(state != IDLE or hand.is_out())
	_keep_to_the_picture(delta)
	_leaning(delta, camera)
	if state in [IDLE, HOLDING]:
		_aimed = _aim(camera)
	_wish(delta)
	match state:
		REACHING:
			_reaching(delta)
		GRIPPING:
			_gripping(delta)
		HOLDING:
			_holding(delta)
		PRESSING:
			_pressing(delta)
		READING:
			_reading(delta)
		LOOKING:
			reading.daylight = hand.daylight
			reading.advance(delta, _gone_from(reading.id, reading.number))
		HAVING:
			_having(delta)
		RECITING:
			_reciting(delta)
	_burn(delta)
	_finish_left_over(delta)
	_say_next(delta)
	_let_slip_count()
	_nudge(delta)
	_let_line_go(delta)
	book.advance(delta)
	line.advance(delta)
	hand.advance(delta)
	glass.advance(delta)
	_show_prompt(camera)


func _fill_hands(yes: bool) -> void:
	if yes != _hands_full:
		_hands_full = yes
		level.hands_full(yes)


## Where a film is lower or narrower than the screen, his line and the hints come with it.
func _keep_to_the_picture(delta: float) -> void:
	var frame := level.frame()
	var share := 1.0 - exp(-delta * 6.0) if line.is_up() else 1.0
	var less := 1.0 - frame.size.y / 900.0
	line.rise = lerpf(line.rise, 900.0 - frame.end.y - Line.FOOT * less, share)
	line.widest = minf(Line.WIDEST, frame.size.x - 120.0)
	level.he_speaks(line.is_up())
	glass.lower = lerpf(glass.lower, frame.position.y - Glass.HINT_AT.y * less, share)


func _finish_left_over(delta: float) -> void:
	if _left_over.is_empty():
		return
	_left_over_wait -= delta
	if _left_over_wait > 0.0:
		return
	var claims := _left_over
	_left_over = []
	line.close_gaps()
	var outcome := world.tell(claims, _about, _eye())
	if str(outcome["answer"]).is_empty():
		_after_change(outcome["changed"])


func _say_next(delta: float) -> void:
	if _next_line.is_empty() or state != IDLE or line.is_up() and not line.has_been_said():
		return
	_next_line[0] -= delta
	if float(_next_line[0]) <= 0.0:
		var next := _next_line
		_next_line = []
		say_for(next[1], next[2])


func _let_line_go(delta: float) -> void:
	if not line.is_up() or not line.has_been_said() or state in [REACHING, GRIPPING, PRESSING, RECITING]:
		return
	_quiet += delta
	# Over a page he is short, so that its foot can be read too; and where the level wants the player's eyes for itself he makes way.
	var stays := LINE_STAYS * 0.5 if state in [LOOKING, HAVING] else (LINE_MAKES_WAY if level.is_busy() else LINE_STAYS)
	if state == IDLE and _is_first_lesson():
		return
	if _quiet > stays and (state in [LOOKING, HAVING] or not (_aimed != null and _aimed == _about and _quiet < LINE_STAYS * 3.0)):
		line.leave()


## What the player looks at from close by.
func _aim(camera: Camera3D) -> Thing:
	if camera == null or level.is_busy():
		return null
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	# A level may have hundreds of things (every door of a hotel): only those about her are looked at every tick.
	if _ticks > _about_until or eye.distance_squared_to(_about_from) > 0.25 or not is_same(_about_of, world.things()):
		_about_until = _ticks + 20
		_about_from = eye
		_about_of = world.things()
		# What gives way to everything else has no fixed place: it may be here by the next tick.
		_about_her = world.things().filter(func(one: Thing) -> bool: return not one.surrounds and (one.yields or eye.distance_to(one.at()) < one.near + 1.0))
	var found: Array[Array] = []
	for thing in _about_her:
		var to := thing.at() - eye
		var distance := to.length()
		if distance > thing.near or distance < 0.01:
			continue
		var off := ahead.angle_to(to)
		var allowed := atan2(thing.wide, distance) + 0.09
		if off > allowed:
			continue
		# What can be taken along is small and lies on something larger: it goes first.
		found.append([off / allowed + distance * 0.05 + (2.0 if thing.yields else 0.0) - (1.0 if not thing.takes.is_empty() else 0.0), thing])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for row in found:
		if level.sees((row[1] as Thing).at()):
			return row[1]
	return null


func _eye() -> Vector3:
	var camera := level.camera()
	return camera.global_position if camera != null else Vector3.ZERO


func _show_prompt(camera: Camera3D) -> void:
	var hint := ""
	match state:
		IDLE:
			var spot := _spot_in_view()
			var way := str(spot.get("way", ""))
			if not way.is_empty() and not learned.has(way) and not level.is_busy() and (not line.is_up() or line.has_been_said()):
				hint = way
			elif line.is_up() and line.has_been_said() and not learned.has("grab"):
				hint = "grab"
			elif not learned.has("frame") and stock.size() >= 2 and not line.is_up():
				hint = "book"
		NOTING:
			hint = "tear" if not book.framed_words().is_empty() else "frame"
			if learned.has("strip"):
				hint = ""
		HOLDING:
			hint = "press" if not learned.has("strip") else ""
		LOOKING:
			if not learned.has("rip") and reading.has_words():
				hint = "rip"
			elif reading.page_count() > 1 and not learned.has("turn"):
				hint = "turn"
			else:
				hint = "down" if _fetches == null else "keep"
		HAVING:
			hint = "keep" if holding.state == Holding.HELD else ""
	if state == IDLE and _aimed == null and world.leads_out_anywhere():
		hint = "leave"
	glass.beside = state in [LOOKING, HAVING]
	glass.hint(lines.hint(hint, locale) if not hint.is_empty() else [])
	glass.foot = move_toward(glass.foot, 1.0 if state in [LOOKING, HAVING] and line.is_up() else 0.0, 0.05)
	var dots := _dots(camera)
	if state == IDLE and _aimed != null and camera != null and not hand.is_out() and not (line.is_up() and _aimed == _about) and _aimed != _lean_thing:
		var point := level.on_glass(_aimed.at())
		var leaves := _leads_out_here()
		# What is as large as a wall or the water is all around: F asks after it as after anything, but nothing marks it.
		if _aimed.yields and not leaves:
			point = Vector2.INF
		else:
			point = _clear_of_letters(point)
		dots[_aimed.id] = [point, 1.0]
		glass.prompt(point, lines.hint("leave", locale) if leaves else _key_of(_aimed))
	else:
		glass.prompt(Vector2.INF, [])
	glass.mark(dots)


func _key_of(thing: Thing) -> Array:
	if thing.takes.has("glass"):
		return lines.hint("dive", locale)
	return lines.hint("read", locale) if not thing.reads.is_empty() or not thing.takes.is_empty() else ["F", ""]


## What else stands about and can be asked: a dot on each, clearer the nearer it is to the middle of the picture. {id: [canvas point, how clearly]}.
func _dots(camera: Camera3D) -> Dictionary:
	var out := {}
	if state != IDLE or camera == null or level.is_busy() or hand.is_out():
		return out
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	if _ticks % LOOKS_EVERY == 0:
		_look_about_again()
	for thing: Thing in _in_sight:
		var to := thing.at() - eye
		if to.dot(ahead) <= 0.0 or line.is_up() and thing == _about:
			continue
		var calls: bool = _in_sight[thing]
		var clearly := 2.0 if calls else smoothstep(DOTS_WITHIN, DOTS_WITHIN * 0.62, ahead.angle_to(to))
		if clearly > 0.0:
			out[thing.id] = [level.on_glass(thing.at()), clearly]
	return out


## Which things a dot is due to: near and not behind a wall; and what calls, if anything does.
func _look_about_again() -> void:
	_in_sight.clear()
	var camera := level.camera()
	if camera == null:
		return
	var eye := camera.global_position
	for thing in _about_her:
		var from := thing.near if thing.near > 3.0 else minf(thing.near, DOTS_FROM)
		if thing.unmarked or thing.yields or thing.surrounds or int(thing.state.get(&"there", 1)) < 0 or eye.distance_to(thing.at()) > from:
			continue
		if (-camera.global_basis.z).angle_to(thing.at() - eye) < DOTS_WITHIN and level.sees(thing.at()):
			_in_sight[thing] = false
	if _calls:
		var helps := _what_helps(eye)
		if helps != null and eye.distance_to(helps.at()) < CALLS_FROM and level.sees(helps.at()):
			_in_sight[helps] = true


## What the level points to; else the nearest thing that is a way out, or that it has made wrong.
func _what_helps(eye: Vector3) -> Thing:
	var best := level.points_to()
	if best != null:
		return best
	for thing in world.things():
		if thing.surrounds or not (thing.has_role(&"exit") or thing.is_wrong() and thing.state.is_empty()):
			continue
		if best == null or eye.distance_to(thing.at()) < eye.distance_to(best.at()):
			best = thing
	return best


## The key is marked at the middle of a thing, or right under what is written there.
func _clear_of_letters(point: Vector2) -> Vector2:
	if _aimed.fixed == "wall" and _aimed.wide <= SIGN_WIDE:
		point = level.on_glass(_aimed.at() + Vector3.DOWN * (_aimed.wide * 0.8 + 0.02))
	for attempt in 2:
		for spot in _spots_on_glass():
			var tall: float = spot["height"]
			var middle: Vector2 = spot["point"]
			var half := Vector2(tall * 0.5 * str(spot.get("shown", spot["text"])).length() + 26.0, tall * 0.5 + 24.0)
			if absf(point.x - middle.x) < half.x and absf(point.y - middle.y) < half.y:
				point.y = middle.y + half.y
	return point


func _learn(what: String) -> void:
	learned[what] = true


# --- the save ----------------------------------------------------------------------------------------------------------------


func to_save() -> Dictionary:
	var words := []
	for word in stock + _strip_words:
		var plain: Dictionary = (word as Dictionary).duplicate()
		plain.erase("sense")
		words.append(plain)
	return {"words": words, "has": has.keys().map(func(id: StringName) -> String: return str(id)), "taken": taken.duplicate(true), "place": _place, "world": world.to_save(), "said": _said_here.keys(), "learned": learned.keys(), "seed": _seed}


func _read_what_is_hers(saved: Variant) -> void:
	has.clear()
	var ids: Variant = (saved as Dictionary).get("has", []) if saved is Dictionary else []
	for id: Variant in (ids if ids is Array else []):
		has[StringName(str(id))] = true


func _read_save(saved: Variant) -> void:
	stock.clear()
	taken.clear()
	learned.clear()
	_said_here.clear()
	_strip_words = []
	_stuck = 0.0
	_hints_given = 0
	var data: Dictionary = saved if saved is Dictionary else {}
	for raw: Variant in (data.get("words", []) if data.get("words", []) is Array else []):
		if raw is Dictionary and raw.get("text", "") is String and not str(raw.get("text", "")).is_empty() and stock.size() < MOST_WORDS:
			var word: Dictionary = (raw as Dictionary).duplicate()
			word["seed"] = int(word.get("seed", 1))
			word["locale"] = str(word.get("locale", locale))
			word["sense"] = Reader.sense(word["text"], word["locale"])
			if word.has("number"):
				word["number"] = int(word["number"])
			for place: String in ["x", "y", "turn", "slot"]:
				if word.has(place) and not (word[place] is float or word[place] is int):
					word.erase(place)
			stock.append(word)
	var gone: Variant = data.get("taken", {})
	if gone is Dictionary:
		for id: Variant in gone:
			if gone[id] is Array:
				taken[str(id)] = (gone[id] as Array).map(func(number: Variant) -> Variant: return str(number) if str(id).begins_with(SIGN) else int(number))
	for what: Variant in (data.get("learned", []) if data.get("learned", []) is Array else []):
		learned[str(what)] = true
	_seed = maxi(1, int(data.get("seed", 1)) if data.get("seed", 1) is float or data.get("seed", 1) is int else 1)
	var same_visit: bool = data.get("place", "") is String and data.get("place", "") == _place
	if same_visit and data.get("said", []) is Array:
		for occasion: Variant in data["said"]:
			_said_here[str(occasion)] = true
	world.from_save(data.get("world", {}) if same_visit else {})
	# A hole whose word is nowhere any more would be a word lost: it closes.
	for id: String in taken.keys():
		if id.begins_with(PAGE) or id.begins_with(SIGN):
			# Paper does not grow back, and a sign is not put up again.
			continue
		taken[id] = (taken[id] as Array).filter(func(number: int) -> bool:
			return stock.any(func(word: Dictionary) -> bool: return word.get("line", "") == id and word.get("number", -1) == number))
		if (taken[id] as Array).is_empty():
			taken.erase(id)
