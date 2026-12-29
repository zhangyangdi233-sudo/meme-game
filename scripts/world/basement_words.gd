class_name BasementWords
extends "res://scripts/words/word_level.gd"
## Floor one as the words see it: what stands in the basement, what it is called, how it is made and what happens to it
## when something is said. The room itself is `ChapterOneStage`; most of what words do to a thing is done by the general
## change (`thing_changer.gd`), and only lamps, screen, door and clocks have a way of their own.
##
## Everything here can be made the way out. The door also is one once it is open.

const StageScript = preload("res://scripts/world/chapter_one_stage.gd")
const Feed = preload("res://scripts/words/word_feed.gd")
const Sheet = preload("res://scripts/words/word_sheet.gd")
const LonePost = preload("res://scripts/words/word_lone_post.gd")

## The player leaves the round by a thing: one of `ChapterOneProgress.EXIT_OBJECTS`, or `WORD_EXIT` for any other.
signal left_by(object_name: String)
## What is a way out now, by the same names.
signal exits_changed(object_names: Array)
## The wall switch was pressed: it may also end what goes on in the room.
signal switch_pressed()

## Things and the exit objects they are.
const EXIT_NAMES := {"door": "door", "stairs": "stairs", "tv": "tv", "table": "table", "side_table": "table", "chair_a": "chair", "chair_b": "chair",
		"clock": "clock", "lamp_main": "light", "lamp_rear": "light"}
const CLOCKS := ["wall_clock", "half_clock", "clock_wall"]
## Below this her eyes are in the room and no longer on the stairs.
const IN_THE_ROOM := 1.75
const LAMPS: Array[StringName] = [&"lamp_main", &"lamp_rear"]
## The light the television throws into the room.
const TUBE_LIGHT := "CRT_Green_PointLight"
## How far before a thing what is met on the way to it still belongs to it (metres).
const BEFORE_IT := 0.12
const INTO_THE_STAIRS := 1.4
## Round two has a dozen screens in its floor and walls. In this one, at the height of her eyes, a red post stands still: she can reach in and
## have it. Nothing here needs it.
const POST_SCREEN := 10
const RED_POST := {"model": "res://assets/special/red_post.scn", "size": Vector3(0.105, 0.148, 0.004), "colour": Color(0.56, 0.055, 0.045), "glass": Feed.BEHIND}

var stage: StageScript
var round_number := 1
var eye: Camera3D
## World point -> canvas point, through whatever lens the picture has.
var to_glass := Callable()
var busy := Callable()
var feed: Feed

var _places: Array[Source] = []
var _things: Array[Thing] = []
## What lies on the table with print on it: the evening paper and the record.
var _sheets: Array[Sheet] = []
var _language := "zh"
var _put_aside: Array[Node3D] = []
var _named := {}
var _switched_off := false
var _everywhere := false
var _came_down := false
var _tube_light: Light3D
var _tube_energy := 1.0
var _post: LonePost


## Reads the room. False when this stage has none to speak about.
func set_up(on_stage: StageScript, number: int, camera: Camera3D) -> bool:
	stage = on_stage
	round_number = number
	eye = camera
	if stage == null or stage.room_part("ExitDoorPivot") == null:
		return false
	stage.follow_words()
	var door := _name("door", [&"door"], ["ExitDoorPivot"], Vector3(-3.18, 1.25, -3.43), {"fixed": "wall", "wide": 0.62, "near": 3.0, "nature": {&"open": -1}})
	# The stage swings the hinge; words change what hangs on it. What keeps the player in stays the stage's.
	door.nodes.assign(door.nodes[0].find_children("*", "MeshInstance3D", false, false))
	_name("stairs", [&"stairs"], [], Vector3(-2.5, 1.1, 1.3), {"wide": 0.95, "near": 3.0, "can": [&"light", &"sound", &"colour", &"roles"]})
	_name("table", [&"table"], ["Prop_ChildTable"], Vector3(-1.18, 0.74, 0.02), {"fixed": "floor", "wide": 0.62, "bodies": ["PropCollision_ChildTable"]})
	_name("chair_a", [&"chair"], ["Prop_Windsor_A"], Vector3.INF, {"fixed": "floor", "wide": 0.36, "line": "chair", "nature": {&"alive": -1}, "bodies": ["PropCollision_WindsorA"], "lift": 0.62})
	_name("chair_b", [&"chair"], ["Prop_Windsor_B"], Vector3.INF, {"fixed": "floor", "wide": 0.36, "line": "chair", "nature": {&"alive": -1}, "bodies": ["PropCollision_WindsorB"], "lift": 0.62})
	_name("side_table", [&"table"], ["Prop_RearSideTable"], Vector3.INF, {"fixed": "floor", "wide": 0.45, "line": "table", "bodies": ["PropCollision_RearSideTable"], "lift": 0.55})
	_name("lamp_main", [&"lamp"], ["Main_OpalGlobe", "Prop_CeilingLamp_Main", "BasementMainLight"], Vector3(0.3, 2.52, 1.5), {"fixed": "ceiling", "wide": 0.34, "near": 3.4, "line": "lamp", "nature": {&"light": 1}, "lit": true})
	_name("lamp_rear", [&"lamp"], ["Rear_OpalGlobe", "Prop_CeilingLamp_Rear", "BasementRearLight"], Vector3(0.0, 2.52, -3.4), {"fixed": "ceiling", "wide": 0.34, "near": 3.4, "line": "lamp", "nature": {&"light": 1}, "lit": true})
	_name("tv", [&"tv"], ["Prop_CRT_TV"], Vector3(1.90, 1.08, 3.48), {"fixed": "floor", "wide": 0.42, "near": 2.6, "nature": {&"light": 1, &"sound": 1}, "bodies": ["PropCollision_CRT_TV"], "closer": 3.4})
	_name("picture", [&"picture"], ["Prop_Frame_Partition", "LD_Glass_Prop_Frame_Partition"], Vector3(-0.35, 1.65, -2.37), {"fixed": "wall", "wide": 0.34})
	_name("photo", [&"photo", &"picture"], ["Prop_Frame_Rear", "LD_Glass_Prop_Frame_Rear"], Vector3(-1.51, 1.65, -4.15), {"fixed": "wall", "wide": 0.3})
	for clock: String in CLOCKS:
		var node := stage.room_part(clock)
		if node != null and node.visible:
			var hangs := Vector3(3.14, 1.95, -1.6)
			if clock == "clock_wall":
				# Many of them, on another wall.
				hangs = Vector3.ZERO
				for one: Node3D in node.get_children():
					hangs += one.global_position / node.get_child_count()
			_name("clock", [&"clock"], [clock], hangs, {"fixed": "wall", "wide": 0.34 if clock != "clock_wall" else 1.3, "near": 3.2, "nature": {&"moves": -1}})
			break
	_name("switch", [&"switch"], ["Prop_LightSwitch"], Vector3(-3.16, 1.19, 3.16), {"fixed": "wall", "wide": 0.14, "near": 1.8})
	_name("cup", [&"cup"], ["Prop_Cup"], Vector3(-1.4, 0.84, 0.51), {"fixed": "floor", "wide": 0.09, "near": 1.9, "on": &"table"})
	_name("blank_book", [&"book"], ["Prop_Notebook"], Vector3(-1.12, 0.81, 0.28), {"fixed": "floor", "wide": 0.16, "near": 1.9, "on": &"table"})
	_name("pencil", [&"pencil"], ["Prop_Pencil"], Vector3(-0.89, 0.8, 0.13), {"fixed": "floor", "wide": 0.07, "near": 1.7, "on": &"table"})
	_name("ledger", [&"book"], ["Prop_Ledger"], Vector3(-1.29, 0.83, -0.38), {"fixed": "floor", "wide": 0.2, "near": 2.0, "on": &"table", "reads": ["primer", "analysis", "register"][clampi(round_number, 1, 3) - 1]})
	_name("leaf", [&"record", &"paper"], ["Prop_LooseLeaf"], Vector3(-1.08, 0.8, -0.06), {"fixed": "floor", "wide": 0.17, "near": 2.0, "on": &"table", "reads": "record_%d" % clampi(round_number, 1, 3)})
	_name("pills", [&"medicine"], ["Prop_PillStrip_01", "Prop_PillStrip_02"], Vector3(-1.24, 0.8, 0.55), {"fixed": "floor", "wide": 0.12, "near": 1.9, "on": &"table", "reads": "leaflet"})
	_lay_papers()
	_show_the_post()
	var room := _name("room", [&"room", &"wall", &"floor", &"ceiling", &"carpet", &"wallpaper"], [], Vector3(0.0, 1.4, 0.0), {})
	room.surrounds = true
	room.near = INF
	room.can.assign([&"size", &"tall", &"up", &"turned", &"right", &"alive", &"light", &"colour", &"sound", &"roles"])
	feed = Feed.new()
	add_child(feed)
	feed.set_up(round_number)
	var screen := stage.crt_screen()
	if screen != null:
		screen.show_display(feed.texture(), true)
		feed.glass = _tube
		_tube_light = stage.room_part(TUBE_LIGHT) as Light3D
		if _tube_light != null:
			_tube_energy = _tube_light.light_energy
			feed.flickered.connect(func(share: float) -> void: _tube_light.light_energy = _tube_energy * share)
		_places.assign([feed])
	return true


func _show_the_post() -> void:
	var screens := stage.room_part("sunken_crts")
	var glass := screens.get_node_or_null("SunkenCrt%02d/Glass" % POST_SCREEN) as MeshInstance3D if screens != null and screens.visible else null
	if glass != null:
		_name("red_post", [&"tv"], [], glass.global_transform * glass.get_aabb().get_center(),
				{"fixed": "wall", "wide": 0.24, "near": 2.4, "closer": 2.4, "takes": RED_POST, "can": [&"sound", &"roles"]})


## The recording on that screen is made once the room shows it: the post is laid over it then, unless she has it already.
func _follow_the_post() -> void:
	if _post != null or not _named.has(&"red_post") or has_taken(&"red_post"):
		return
	var picture := stage.get_node_or_null("CrtLoop/Screen%02d" % POST_SCREEN)
	if picture != null:
		_post = LonePost.new()
		picture.add_child(_post)
		taken_along.connect(func(_id: StringName) -> void:
			if is_instance_valid(_post):
				_post.tear_out())


## The television's glass as it stands now: its middle, facing out of it, and its size.
func _tube() -> Array:
	var screen := stage.crt_screen()
	var tall := screen.height()
	return [Transform3D(Basis.looking_at(-screen.forward()), screen.center()), Vector2(tall * 4.0 / 3.0, tall)]


## The evening paper is folded on the near corner of the table; the loose leaf gets the print of the record.
func _lay_papers() -> void:
	var table := stage.room_part("Prop_ChildTable")
	if table == null:
		return
	var number := clampi(round_number, 1, 3)
	var paper := Sheet.new()
	if paper.lay("news_%d" % number, true):
		add_child(paper)
		paper.global_transform = Transform3D(Basis(Vector3.UP, 1.72), Vector3(-0.965, 0.7905, -0.47))
		_sheets.append(paper)
		var news := _name("news", [&"paper"], [], paper.global_position, {"fixed": "floor", "wide": 0.17, "near": 2.0, "on": &"table", "reads": paper.reads})
		news.nodes.append(paper)
	else:
		paper.free()
	var leaf := thing_called(&"leaf")
	if leaf == null or leaf.nodes.is_empty():
		return
	var record := Sheet.new()
	if not record.lay(leaf.reads):
		record.free()
		return
	add_child(record)
	record.global_transform = Transform3D(Basis(Vector3.UP, 1.95), Vector3(-1.09, 0.7912, -0.055))
	for old in leaf.nodes:
		old.visible = false
		_put_aside.append(old)
	leaf.nodes.assign([record])
	_sheets.append(record)


func _exit_tree() -> void:
	for old in _put_aside:
		if is_instance_valid(old):
			old.visible = true
	_put_aside.clear()


func thing_called(id: StringName) -> Thing:
	return _named.get(id)


func words_gone(reads: String, gone: Array) -> void:
	for sheet in _sheets:
		if sheet.reads == reads:
			sheet.print_it(_language, gone)


func _name(id: StringName, kinds: Array, parts: Array, place: Vector3, more: Dictionary) -> Thing:
	var thing := Thing.new()
	thing.id = id
	thing.kinds.assign(kinds)
	for part: String in parts:
		var node := stage.room_part(part)
		if node != null:
			thing.nodes.append(node)
	if not parts.is_empty() and thing.nodes.is_empty():
		return thing
	for body: String in more.get("bodies", []):
		var solid := stage.room_part(body)
		if solid is CollisionObject3D:
			thing.bodies.append(solid as CollisionObject3D)
	thing.place = place if place != Vector3.INF else thing.nodes[0].global_position + Vector3.UP * float(more.get("lift", 0.5))
	thing.near = more.get("near", 2.4)
	thing.wide = more.get("wide", 0.4)
	thing.fixed = more.get("fixed", "")
	thing.line = more.get("line", "")
	thing.by_nature = more.get("nature", {})
	thing.can.assign(more.get("can", []))
	thing.on = more.get("on", &"")
	thing.reads = more.get("reads", "")
	thing.takes = more.get("takes", {})
	thing.closer = more.get("closer", 1.0)
	thing.lit_by_level = more.get("lit", false)
	_things.append(thing)
	_named[id] = thing
	return thing


# --- the level ----------------------------------------------------------------------------------------------------------


func level_id() -> StringName:
	return &"basement"


func things() -> Array[Thing]:
	return _things


func camera() -> Camera3D:
	return eye


func setting() -> Dictionary:
	return {"round": round_number}


func visit() -> String:
	return str(round_number)


func _process(_delta: float) -> void:
	_follow_the_post()
	if not _came_down and eye != null and eye.global_position.y < IN_THE_ROOM and not is_busy():
		_came_down = true
		moment.emit("begin")


## The switch works; whether it is dark then is another matter.
func use(thing: Thing) -> void:
	if thing.id == &"switch":
		_switched_off = not _switched_off
		_light_lamps()
		switch_pressed.emit()


func is_busy() -> bool:
	return busy.is_valid() and bool(busy.call())


## A wall hides what is behind it. The furniture and the unseen barrier along the rail do not.
func sees(point: Vector3) -> bool:
	if eye == null or not eye.is_inside_tree():
		return true
	var stairs := thing_called(&"stairs")
	# The middle of the stairs lies deep in them.
	var nearly := INTO_THE_STAIRS if stairs != null and point == stairs.place else BEFORE_IT
	var look := PhysicsRayQueryParameters3D.create(eye.global_position, point)
	var passed: Array[RID] = []
	for attempt in 12:
		look.exclude = passed
		var met := eye.get_world_3d().direct_space_state.intersect_ray(look)
		if met.is_empty() or (met["position"] as Vector3).distance_to(point) < nearly:
			return true
		var body := met["collider"] as Node
		if body is StaticBody3D and not (body.name in ["LeafCollider", "Body", "BasementTable"] or body.name.begins_with("PropCollision") or body.name.ends_with("Barrier")):
			return false
		passed.append(met["rid"])
	return true


func on_glass(point: Vector3) -> Vector2:
	return to_glass.call(point) if to_glass.is_valid() else super(point)


func bowed() -> Vector2:
	return Vector2(0.09, 0.085)


## By the lamps that burn, near ones more.
func daylight() -> float:
	var light := 0.0
	for lamp in stage.word_lights():
		if lamp.visible:
			var distance := lamp.global_position.distance_to(eye.global_position)
			light += lamp.light_energy / (1.0 + 0.32 * distance * distance)
	return clampf(0.36 + 0.60 * light, 0.34, 0.95)


func is_walked_through(thing: Thing) -> bool:
	return thing != null and thing.id == &"door" and stage.exit_is_walked_into()


func leave_by(thing: Thing) -> void:
	var object_name := _exit_name(thing)
	if object_name == ChapterOneProgress.WORD_EXIT:
		stage.set_word_exit(thing.at() if thing != null and not thing.surrounds else eye.global_position - eye.global_basis.z * 2.0)
	left_by.emit(object_name)


static func _exit_name(thing: Thing) -> String:
	return str(EXIT_NAMES.get(str(thing.id), ChapterOneProgress.WORD_EXIT)) if thing != null else ChapterOneProgress.WORD_EXIT


## What the general change cannot know: the lamps' own light, the screen's glass, the door's hinge, the hands of a clock.
func change(thing: Thing, state: Dictionary, sudden: bool) -> bool:
	match thing.id:
		&"door":
			_sync_exits()
			# It swings instead of growing brighter; everything else about it is general.
			var rest := state.duplicate()
			rest.erase(&"open")
			general.change(thing, rest, sudden)
			return true
		&"lamp_main", &"lamp_rear":
			_light_lamps()
			var rest := state.duplicate()
			rest.erase(&"light")
			general.change(thing, rest, sudden)
			_sync_exits()
			return true
		&"tv":
			stage.set_word_screen_off(thing.shown(&"light") < 0)
			feed.haste = 2.6 if thing.shown(&"light") > 0 or thing.shown(&"moves") > 0 else 1.0
			feed.visible = thing.shown(&"light") >= 0 and thing.state.get(&"there", 1) > 0
		&"room":
			_light_lamps()
			_sync_exits()
			return true
	_sync_exits()
	return false


func _light_lamps() -> void:
	for index in LAMPS.size():
		var lamp: Thing = _named[LAMPS[index]]
		stage.set_word_lamp(index, _lamp_brightness(lamp), _lamp_colour(lamp))


func _lamp_brightness(lamp: Thing) -> float:
	var room: Thing = _named[&"room"]
	var said := lamp.shown(&"light")
	if said == 0:
		said = room.shown(&"light")
	if lamp.state.get(&"there", 1) < 0:
		return 0.0
	# He says it is lit, so it is, whatever the switch says.
	return 0.0 if said < 0 or said == 0 and _switched_off else (1.75 if said > 0 else 1.0)


func _lamp_colour(lamp: Thing) -> Color:
	var paint: String = lamp.state.get(&"colour", (_named[&"room"] as Thing).state.get(&"colour", ""))
	return {"red": Color(1.0, 0.10, 0.06), "green": Color(0.25, 1.0, 0.35), "blue": Color(0.30, 0.48, 1.0), "yellow": Color(1.0, 0.72, 0.28),
			"black": Color(0.16, 0.15, 0.22), "white": Color(1.0, 1.0, 1.0)}.get(paint, Color.WHITE)


func leads_out_everywhere(yes: bool) -> void:
	if yes != _everywhere:
		_everywhere = yes
		_sync_exits()


## An open door is a way out as well, and so is the hole where none is; `leads_out` says so to whoever asks.
func _sync_exits() -> void:
	var door: Thing = _named[&"door"]
	door.leads_out = door.shown(&"open") > 0 or door.shown(&"there") < 0
	var names := [ChapterOneProgress.WORD_EXIT] if _everywhere else []
	for thing in _things:
		if thing.has_role(&"exit") and _exit_name(thing) not in names:
			names.append(_exit_name(thing))
	exits_changed.emit(names)


## What made something the way out without a word (the X-ray): the thing that object is.
func thing_of_exit(object_name: String) -> Thing:
	for thing in _things:
		if EXIT_NAMES.get(str(thing.id), "") == object_name:
			return thing
	return null


# --- words in the room ----------------------------------------------------------------------------------------------------


## The posts that run down behind the glass of the television.
func sources() -> Array[Source]:
	return _places


func sentence_read(text: String) -> void:
	feed.post(text)


func set_locale(code: String) -> void:
	_language = code
