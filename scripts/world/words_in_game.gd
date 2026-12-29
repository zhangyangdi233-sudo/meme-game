extends Node
## The words in a running game: gives the word play (`scripts/words/word_play.gd`) the level the player is in now, the
## host's camera, keys and time, and hands on what the words do to the run. The host makes one in the full version only.

const Play = preload("res://scripts/words/word_play.gd")
const Level = preload("res://scripts/words/word_level.gd")
const BasementWords = preload("res://scripts/world/basement_words.gd")
const StageScript = preload("res://scripts/world/chapter_one_stage.gd")
## Under the game's own canvas: her hand and his words are in the same picture as the room, tape and all.
const LAYER := -1
## The height of Emida's eyes changes over about this long.
const VIEW_FOLLOW := 3.2

## The player leaves by an object the words made a way out (`ChapterOneProgress.exits`).
signal left_by(object_name: String)
## The words made these the ways out, and `before` no longer.
signal exits_changed(now: Array, before: Array)
## The wall switch was pressed.
signal switch_pressed()
## What the words are to keep for the save.
signal kept(words: Dictionary)

var play: Play
## Whether nothing can be heard or taken now (a door opens, X is held): the host knows.
var busy := Callable()

var _stage: StageScript
var _level: Level
var _open_ways: Array = []
var _view := {"height": 1.0, "lift": 0.0, "roll": 0.0, "breath": 0.0}
var _age := 0.0


func _init() -> void:
	name = "WordsInGame"


func _ready() -> void:
	play = Play.new()
	play.layer = LAYER
	add_child(play)
	play.kept.connect(func() -> void: kept.emit(play.to_save()))


## Goes along with the player from level to level. `stage` is the basement round they are in, `floor` the words of any
## other level they are in; null where there is nothing to say.
func follow(stage: StageScript, floor_level: Level, round_number: int, camera: Camera3D, saved: Dictionary, locale: String) -> void:
	if stage == _stage and (stage != null or floor_level == _level):
		play.set_locale(locale)
		return
	play.stop()
	if is_instance_valid(_level) and _level is BasementWords:
		_level.queue_free()
	_stage = stage
	_level = floor_level
	_open_ways = []
	if stage != null:
		var basement := BasementWords.new()
		stage.add_child(basement)
		if not basement.set_up(stage, round_number, camera):
			basement.queue_free()
			_level = null
			return
		basement.busy = busy
		basement.exits_changed.connect(_on_exits_changed)
		basement.left_by.connect(func(object_name: String) -> void: left_by.emit(object_name))
		basement.switch_pressed.connect(func() -> void: switch_pressed.emit())
		_level = basement
	if _level != null:
		play.start(_level, saved, locale)


func is_running() -> bool:
	return play != null and play.is_running()


## True when the words took it: nobody else needs it.
func take_input(event: InputEvent) -> bool:
	return is_running() and play.take_input(event)


## The hands are at something: no walking, no looking round.
func holds_player() -> bool:
	return is_running() and play.holds_player()


func set_paused(paused: bool) -> void:
	if play != null:
		play.set_paused(paused)


## Where the player's feet are, for whoever has to know whether they walked on while the eye bends towards something.
func stands_at(feet: Vector3) -> void:
	if play != null:
		play.stands_at = feet


func advance(delta: float) -> void:
	_age += delta
	if is_running():
		play.advance(delta)
	var goal: Dictionary = play.world.view() if is_running() else {"height": 1.0, "lift": 0.0, "roll": 0.0, "breath": 0.0}
	var share := 1.0 - exp(-VIEW_FOLLOW * delta)
	for part: String in _view:
		_view[part] = lerpf(_view[part], goal[part], share)
	if is_running():
		var view := _view.duplicate()
		view["height"] = float(view["height"]) * play.kneels()
		_level.sees_as(view, play.zoom, play.gaze()["at"])


## What made a way out without a word (the X-ray) is one for the words too.
func grant(open: Array) -> void:
	# Once nothing runs any more, the level it ran in may be gone already.
	if not is_running() or not _level is BasementWords:
		return
	var basement := _level as BasementWords
	for object_name: Variant in open:
		if object_name in _open_ways:
			continue
		var thing := basement.thing_of_exit(str(object_name))
		if thing != null and not thing.has_role(&"exit"):
			play.make_way_out(thing)


func _on_exits_changed(now: Array) -> void:
	if now == _open_ways:
		return
	var before := _open_ways
	_open_ways = now.duplicate()
	exits_changed.emit(now, before)


# --- how she sees -----------------------------------------------------------------------------------------------------


## Where her eyes are when she stands at `feet`, `height` metres over them otherwise. For a closer look she bends forward: half
## of what it takes is done by that, half by the lens.
func eye_place(height: float, feet: Vector3, space: PhysicsDirectSpaceState3D, body: RID) -> Vector3:
	var eye := feet + Vector3.UP * _eye_height(height, feet, space, body)
	if not is_running() or play.zoom <= 1.001:
		return eye
	return eye.lerp(play.gaze()["at"], 1.0 - 1.0 / sqrt(play.zoom))


## Never through what is over her head.
func _eye_height(height: float, feet: Vector3, space: PhysicsDirectSpaceState3D, body: RID) -> float:
	var wanted: float = height * float(_view["height"]) * (play.kneels() if is_running() else 1.0) + float(_view["lift"]) * (1.0 + 0.16 * sin(_age * 0.9))
	if wanted <= height + 0.01 or space == null:
		return wanted
	var query := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * height * 0.6, feet + Vector3.UP * (wanted + 0.2))
	query.exclude = [body]
	var hit := space.intersect_ray(query)
	return wanted if hit.is_empty() else maxf(height * 0.6, (hit["position"] as Vector3).y - feet.y - 0.2)


## Degrees the picture is turned.
func roll() -> float:
	return rad_to_deg(float(_view["roll"]))


## The field of view (degrees) that is `plain` otherwise.
func lens(plain: float) -> float:
	var wide := plain + float(_view["breath"]) * 2.6 * sin(_age * TAU / 4.3)
	return wide if not is_running() or play.zoom <= 1.001 else rad_to_deg(2.0 * atan(tan(deg_to_rad(wide) * 0.5) / sqrt(play.zoom)))


## What a movement of the mouse comes to: upside down left is right, and close to something the view turns slower.
func looks(moved: Vector2) -> Vector2:
	return (-moved if absf(float(_view["roll"])) > PI * 0.5 else moved) / (play.zoom if is_running() else 1.0)


## By how much (degrees: right, down) the view goes over by itself to what she bends towards.
func turns(delta: float, yaw: float, pitch: float) -> Vector2:
	var gaze: Dictionary = play.gaze() if is_running() else {}
	if gaze.is_empty() or float(gaze["firm"]) <= 0.0 or _level.camera() == null:
		return Vector2.ZERO
	var to: Vector3 = (gaze["at"] as Vector3) - _level.camera().global_position
	var share := 1.0 - exp(-7.0 * float(gaze["firm"]) * delta)
	var own := _level.facing()
	if own != Vector2.INF:
		yaw = own.x
		pitch = own.y
	return -Vector2(rad_to_deg(angle_difference(deg_to_rad(yaw), atan2(-to.x, -to.z))), rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) - pitch) * share


## One small walks small steps, one tall long ones.
func walks_at() -> float:
	return clampf(sqrt(float(_view["height"])), 0.62, 1.2)
