class_name FloorTwoLessonPanel
extends Control
## The X-ray's lesson as the player sees it (`FloorTwoRules.lesson`): one sentence with one key beside it, near the place
## it is about, and under it how many of the steps are done. What lies round that place grows darker and out of focus,
## and corners in the place itself show where the frame has to come.
## It asks the rules every frame and decides one thing only: Space, held long enough, ends the lesson.

const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Lesson = preload("res://scripts/world/floor_two/floor_two_lesson.gd")
const Words = preload("res://scripts/ui/floor_two_words.gd")
const Keys = preload("res://scripts/ui/floor_two_keys.gd")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const FOCUS := preload("res://shaders/floor_two_focus.gdshader")
const SOUNDS := "res://assets/floor_two/whitebox_sounds/"

## Laid out for a screen this high; everything grows with it.
const HEIGHT := 900.0
const POINTS := 27
const KEY_HIGH := 44.0
const GAP := 16.0
## The sentence stands so far below what it is about, between these shares of the screen's height, clear of its sides and
## of the phone.
const BELOW := 56.0
const HIGHEST := 0.58
const LOWEST := 0.885
const SIDES := 40.0
const PHONE_WIDE := 292.0
const COMES := 0.26
const LEAVES := 0.17
const RISES := 11.0
const SHAKES := 8.0

const PALE := Color(0.96, 0.95, 0.90)
const WARM := Color(1.0, 0.86, 0.64)
## How much the rest of the picture steps back at each step; with X held the X-ray darkens it by itself.
const STEPS_BACK := {&"look": 1.0, &"raise": 0.85, &"go": 0.45}
const STEPS_BACK_SECONDS := 0.8
const COMES_BACK_SECONDS := 0.4
## The dashes under the sentence, one for each step.
const DASH := Vector2(28.0, 3.0)
const DASH_GAP := 7.0
const DASH_BELOW := 46.0
## The corners in the place: how long their arms are, as a share of its sides.
const ARM := 0.17
const SKIP_SECONDS := 0.8
## In the lower left corner, so far from both sides.
const SKIP_OFF := Vector2(44.0, 40.0)
const TICK_SECONDS := 0.7
const STEP_DB := -13.0

## Space is watched here. Whoever has the keys turns this off and calls `skip_lesson` of the rules.
var takes_keys := true
## Somebody else is just writing at the foot of the picture: a sentence that is not there yet comes when that is gone.
var waits := false
## The two small sounds of a step done and of all done are played here (`sounded`: step, taught).
var makes_sounds := true


## One sentence with its key, coming or going.
class Sentence:
	var id: StringName = &""
	var step: StringName = &""
	var by_hand := false
	var key := ""
	var words := ""
	var is_slip := false
	var shows := 0.0
	var time := 0.0
	## Its step is done: the key lights up once more as it goes.
	var ticked := false


var _rules: Rules
var _bend := Callable()
var _font: Font
var _focus := ColorRect.new()
var _light := ShaderMaterial.new()
var _players := {}
var _beat := 0.0
var _now := Sentence.new()
var _before := Sentence.new()
var _at := Vector2.ZERO
var _kept := PackedVector2Array()
var _back := 0.0
var _marks := 0.0
var _met := 0.0
var _side := 0.0
var _leads := 0.0
var _steps := 0
var _tick := 0.0
var _skipping := 0.0
var _skip_note := 0.0


func _init() -> void:
	name = "FloorTwoLessonPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_light.shader = FOCUS
	_focus.name = "Focus"
	_focus.material = _light
	_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus.set_anchors_preset(Control.PRESET_FULL_RECT)
	_focus.show_behind_parent = true
	_focus.visible = false
	add_child(_focus)
	for sound: String in ["step", "taught"]:
		if not ResourceLoader.exists(SOUNDS + sound + ".res"):
			continue
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS + sound + ".res") as AudioStream
		player.volume_db = STEP_DB
		add_child(player)
		_players[StringName(sound)] = player


## One frame. `bend` says where a point of the engine's picture lies on the screen, if a lens stands between them.
func show_rules(rules: Rules, delta: float, quiet: bool, bend: Callable) -> void:
	if _rules != rules:
		_rules = rules
		rules.sounded.connect(_on_sounded)
	_font = LocaleFontScript.font(Words.language())
	_bend = bend
	_beat += delta
	var lesson := rules.lesson
	var on := lesson.shown and not quiet
	var over := rules.taught_for >= 0.0 and rules.taught_for < Rules.TAUGHT_SAID and not quiet
	_leads = move_toward(_leads, 1.0 if on else 0.0, delta / 0.5)
	_tick = move_toward(_tick, 0.0, delta / TICK_SECONDS)
	if lesson.steps_done > _steps:
		_tick = 1.0
	_steps = lesson.steps_done
	_say(lesson, on, over, delta)
	_lead_the_eye(lesson, on, delta)
	_put_sentence(on or over, delta)
	_wait_for_skip(lesson, on, delta)
	queue_redraw()


## How far everything but the place has stepped back, 0 to 1.
func steps_back() -> float:
	return smoothstep(0.0, 1.0, _back)


## How far the lesson has the screen to itself, 0 to 1.
func leads() -> float:
	return smoothstep(0.0, 1.0, _leads)


## The sentence on the screen now, or "".
func sentence() -> String:
	return _now.words


## How far that sentence has come, 0 to 1.
func shows() -> float:
	return _now.shows


func _on_sounded(what: StringName, how: float) -> void:
	var player: AudioStreamPlayer = _players.get(what)
	if player == null or not makes_sounds or not player.is_inside_tree():
		return
	# Each step a little higher than the one before.
	player.pitch_scale = 1.0 + 0.05 * maxf(0.0, how - 1.0)
	player.play()


func _say(lesson: Lesson, on: bool, over: bool, delta: float) -> void:
	var id: StringName = &"taught" if over else &""
	if on:
		id = lesson.slip if not lesson.slip.is_empty() else lesson.step
	if id != _now.id or (on and _rules.by_hand != _now.by_hand):
		if _now.shows > 0.02:
			_before = _now
			_before.ticked = lesson.done or lesson.steps_done > Lesson.STEPS.find(_before.step)
		_now = _sentence(id, lesson)
	_before.shows = move_toward(_before.shows, 0.0, delta / LEAVES)
	if _before.shows < 0.3 and not _now.id.is_empty() and not (waits and _now.shows <= 0.0):
		_now.shows = move_toward(_now.shows, 1.0, delta / COMES)
	_now.time += delta


func _sentence(id: StringName, lesson: Lesson) -> Sentence:
	var next := Sentence.new()
	next.id = id
	if id.is_empty():
		return next
	next.step = lesson.step
	next.by_hand = _rules.by_hand
	next.is_slip = id == lesson.slip
	var row: Array = Words.LESSON_BY_HAND[id] if next.by_hand and Words.LESSON_BY_HAND.has(id) else Words.LESSON[id]
	next.key = row[0]
	next.words = Words.said(row[1])
	return next


## The rest of the picture steps back from what the lesson is about.
func _lead_the_eye(lesson: Lesson, on: bool, delta: float) -> void:
	var back := float(STEPS_BACK.get(lesson.step, 0.0)) if on else 0.0
	_back = move_toward(_back, back, delta / (STEPS_BACK_SECONDS if back > _back else COMES_BACK_SECONDS))
	var marked := 0.0
	if on and lesson.step == &"aim":
		marked = 1.0
	elif on and lesson.step == &"raise":
		marked = 0.55
	if on and lesson.step == &"hold" and _marks > 0.1:
		# The frame has come to them: they close round the place and are gone.
		_met = 1.0
		_marks = 0.0
	var outline := _rules.lesson_outline()
	_side = 0.0
	if outline.size() == 4:
		_side = signf(_rules.on_screen((outline[0] + outline[2]) * 0.5).x - _rules.frame.get_center().x)
	_marks = move_toward(_marks, marked, delta / 0.35)
	_met = move_toward(_met, 0.0, delta / 0.4)
	var keeps := _place_on_screen()
	if _kept.size() != 4 or _back <= 0.02:
		_kept = keeps
	for index in 4:
		_kept[index] = _kept[index].lerp(keeps[index], 1.0 - exp(-delta * 9.0))
	_focus.visible = _back > 0.0 and size.y > 0.0
	if _focus.visible:
		var corners := PackedVector2Array()
		for corner in _kept:
			corners.append(corner / size.y)
		_light.set_shader_parameter("corners", corners)
		_light.set_shader_parameter("aspect", size.x / size.y)
		_light.set_shader_parameter("strength", steps_back())


## What the lesson is about, as four corners on the screen: the place itself, or the frame where there is no telling.
func _place_on_screen() -> PackedVector2Array:
	var corners := PackedVector2Array()
	if not _rules.holding:
		for corner in _rules.lesson_outline():
			var at := _rules.on_screen(corner)
			if at.z > 0.15:
				corners.append(_on_glass(Vector2(at.x, at.y)))
	if corners.size() == 4:
		return corners
	var frame := _rules.frame
	return PackedVector2Array([
		_on_glass(frame.position), _on_glass(Vector2(frame.end.x, frame.position.y)), _on_glass(frame.end),
		_on_glass(Vector2(frame.position.x, frame.end.y)),
	])


func _on_glass(at: Vector2) -> Vector2:
	return (Vector2(_bend.call(at)) if _bend.is_valid() else at) * size


func _put_sentence(on: bool, delta: float) -> void:
	if not on or size.y <= 0.0:
		return
	var grown := size.y / HEIGHT
	var about := _place_on_screen()
	var half := _wide(_now) * 0.5 + SIDES * grown
	# Under the middle of what can be seen of it: right before the player it fills the screen.
	var middle := (clampf(about[2].x, 0.0, size.x) + clampf(about[3].x, 0.0, size.x)) * 0.5
	var at := Vector2(
		clampf(middle, minf(half, size.x * 0.5), maxf(size.x - PHONE_WIDE * grown - half, size.x * 0.5)),
		clampf(maxf(about[2].y, about[3].y) + BELOW * grown, HIGHEST * size.y, LOWEST * size.y),
	)
	var is_new := _before.shows <= 0.0 and _now.shows <= 0.2
	_at = at if is_new or _rules.calm else _at.lerp(at, 1.0 - exp(-delta * 9.0))


func _wide(shown: Sentence) -> float:
	if shown.words.is_empty():
		return 0.0
	var grown := size.y / HEIGHT
	return Keys.wide(shown.key, KEY_HIGH * grown, _font) + GAP * grown \
			+ _font.get_string_size(shown.words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(POINTS * grown)).x


func _wait_for_skip(lesson: Lesson, on: bool, delta: float) -> void:
	var held := on and takes_keys and Input.is_physical_key_pressed(KEY_SPACE)
	_skipping = _skipping + delta / SKIP_SECONDS if held else maxf(0.0, _skipping - delta * 4.0)
	var told := on and takes_keys and (_skipping > 0.0 or (lesson.steps_done < 2 and lesson.slip.is_empty()))
	_skip_note = move_toward(_skip_note, 1.0 if told else 0.0, delta / 0.5)
	if _skipping >= 1.0:
		_skipping = 0.0
		_rules.skip_lesson()


# ---- drawing -----------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if _rules == null or _font == null or size.y <= 0.0:
		return
	_draw_marks()
	if _before.shows > 0.0:
		_draw_sentence(_before, true)
	if _now.shows > 0.0:
		_draw_sentence(_now, false)
	var most := maxf(_now.shows, _before.shows)
	if most > 0.0:
		_draw_steps(most)
	if _skip_note > 0.0:
		_draw_skip()


## Four corners standing in the place, drawn as the eye has them; the frame has to come round them. Where the place is out
## of sight, an arrow at that side of the screen.
func _draw_marks() -> void:
	if _marks <= 0.0 and _met <= 0.0:
		return
	var outline := _rules.lesson_outline()
	if outline.size() != 4:
		return
	var grown := size.y / HEIGHT
	var middle := (outline[0] + outline[2]) * 0.5
	var seen := _rules.on_screen(middle)
	if seen.z < 0.1 or seen.x < 0.02 or seen.x > 0.98:
		if _marks > 0.0:
			_draw_arrow(1.0 if seen.x > 0.5 else -1.0, _marks)
		return
	var beats := 0.0 if _rules.calm else sin(_beat * 5.0) * 0.5 + 0.5
	var wider := 1.0 + (0.0 if _rules.calm else 0.05 * beats * _marks)
	var arm := lerpf(ARM, 0.5, 1.0 - _met) if _met > 0.0 else ARM
	var paint := Color(WARM, _met if _met > 0.0 else _marks * lerpf(0.7, 1.0, beats))
	for index in 4:
		var corner := middle + (outline[index] - middle) * wider
		var next := middle + (outline[(index + 1) % 4] - middle) * wider
		var last := middle + (outline[(index + 3) % 4] - middle) * wider
		var line := PackedVector2Array()
		for at: Vector3 in [corner.lerp(last, arm), corner.lerp(last, arm * 0.5), corner, corner.lerp(next, arm * 0.5), corner.lerp(next, arm)]:
			var on_screen := _rules.on_screen(at)
			if on_screen.z > 0.05:
				line.append(_on_glass(Vector2(on_screen.x, on_screen.y)))
		if line.size() > 1:
			draw_polyline(line, Color(paint, paint.a * 0.22), 9.0 * grown, true)
			draw_polyline(line, paint, 2.6 * grown, true)


func _draw_arrow(side: float, shows: float) -> void:
	var grown := size.y / HEIGHT
	var beats := 0.0 if _rules.calm else sin(_beat * 5.0) * 0.5 + 0.5
	var tip := Vector2(size.x * 0.5 + side * (size.x * 0.42 + 16.0 * grown * beats), size.y * 0.48)
	for row in 2:
		var at := tip - Vector2(side * row * 27.0 * grown, 0.0)
		var line := PackedVector2Array([at + Vector2(-side * 22.0, -36.0) * grown, at, at + Vector2(-side * 22.0, 36.0) * grown])
		draw_polyline(line, Color(WARM, shows * (0.22 if row == 0 else 0.08)), 14.0 * grown, true)
		draw_polyline(line, Color(WARM, shows * (0.95 if row == 0 else 0.4)), 5.0 * grown, true)


func _draw_sentence(shown: Sentence, leaves: bool) -> void:
	var grown := size.y / HEIGHT
	var shows := 1.0 - pow(1.0 - shown.shows, 3.0)
	var points := roundi(POINTS * grown)
	var high := KEY_HIGH * grown
	var at := _at - Vector2(_wide(shown) * 0.5, high * 0.5)
	if not _rules.calm:
		at.y += (1.0 - shows) * RISES * grown * (-1.0 if leaves else 1.0)
		if shown.is_slip and not leaves:
			at.x += sin(shown.time * 46.0) * exp(-shown.time * 8.0) * SHAKES * grown
	var side := _side if shown.id in [&"aim", &"off"] else 0.0
	var moves := side
	if side == 0.0:
		moves = 0.0 if _rules.calm else sin(_beat * 3.2)
	elif not _rules.calm:
		# Towards the place, a rest there, and quickly back for another push.
		var at_push := fmod(shown.time, 1.3)
		moves = side * smoothstep(0.15, 0.55, at_push) * (1.0 - smoothstep(0.95, 1.2, at_push))
	Keys.draw(self, shown.key, at, high, shows, 1.0 if leaves and shown.ticked else _pressed(shown), moves, side, _font)
	var place := at + Vector2(Keys.wide(shown.key, high, _font) + GAP * grown, high * 0.5 + points * 0.36)
	for shade: Vector2 in [Vector2(15.0, 0.13), Vector2(6.0, 0.42)]:
		draw_string_outline(_font, place, shown.words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, roundi(shade.x * grown), Color(0.0, 0.0, 0.0, shade.y * shows))
	draw_string(_font, place, shown.words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(WARM if shown.is_slip else PALE, shows))


## How far the key is down: held where it has to stay down, and shown going down where it has to be pressed yet.
func _pressed(shown: Sentence) -> float:
	match shown.id:
		&"hold", &"moved":
			return 1.0
		&"raise", &"tapped", &"early":
			var at := fmod(shown.time, 2.0)
			return 0.0 if _rules.calm else smoothstep(0.35, 0.47, at) * (1.0 - smoothstep(1.55, 1.70, at))
		&"go":
			var at := fmod(shown.time, 1.2)
			return 0.0 if _rules.calm else smoothstep(0.35, 0.45, at) * (1.0 - smoothstep(0.75, 0.88, at))
		&"taught":
			return 1.0 if _rules.calm else smoothstep(0.1, 0.7, shown.time)
	return 0.0


## One dash for each step: the ones behind the player lit, whatever has gone wrong since, and the next one breathing, or
## filling with the hold.
func _draw_steps(shows: float) -> void:
	var grown := size.y / HEIGHT
	var dash := DASH * grown
	var count := Lesson.STEPS.size()
	var from := _at + Vector2(-(count * dash.x + (count - 1) * DASH_GAP * grown) * 0.5, DASH_BELOW * grown)
	var due := maxi(_rules.lesson.steps_done, Lesson.STEPS.find(_rules.lesson.step)) if not _rules.learnt.has("lesson") else count
	for index in count:
		var at := Rect2(from + Vector2(index * (dash.x + DASH_GAP * grown), 0.0), dash)
		draw_rect(at.grow(1.5 * grown), Color(0.0, 0.0, 0.0, 0.28 * shows))
		if index == _steps - 1 and _tick > 0.0:
			# The one just done lights up for a moment.
			for glow: Vector2 in [Vector2(9.0, 0.10), Vector2(4.5, 0.22)]:
				draw_rect(at.grow(glow.x * grown), Color(WARM, glow.y * _tick * shows))
		draw_rect(at, Color(PALE, (0.92 if index < due else 0.24) * shows))
		if index != due:
			continue
		if _rules.lesson.step == &"hold":
			draw_rect(Rect2(at.position, Vector2(at.size.x * _rules.held, at.size.y)), Color(PALE, shows))
		elif not _rules.calm:
			draw_rect(at, Color(PALE, (0.18 + 0.18 * sin(_beat * 4.0)) * shows))


func _draw_skip() -> void:
	var grown := size.y / HEIGHT
	var high := 25.0 * grown
	var points := roundi(16.0 * grown)
	var gap := 9.0 * grown
	var wide := Keys.wide(Words.said(Words.SKIP[0]), high, _font)
	var words := _font.get_string_size(Words.said(Words.SKIP[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var at := Vector2(SKIP_OFF.x * grown, size.y - SKIP_OFF.y * grown - high)
	var shows := _skip_note * lerpf(0.55, 1.0, clampf(_skipping * 3.0, 0.0, 1.0))
	Keys.draw(self, Words.said(Words.SKIP[0]), at, high, shows, 1.0 if _skipping > 0.0 else 0.0, 0.0, 0.0, _font)
	var place := at + Vector2(wide + gap, high * 0.5 + points * 0.36)
	draw_string_outline(_font, place, Words.said(Words.SKIP[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, points, roundi(5.0 * grown), Color(0.0, 0.0, 0.0, 0.45 * shows))
	draw_string(_font, place, Words.said(Words.SKIP[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(PALE, shows))
	if _skipping > 0.0:
		var line := Rect2(at + Vector2(0.0, high + 7.0 * grown), Vector2((wide + gap + words) * minf(_skipping, 1.0), 2.5 * grown))
		draw_rect(line, Color(PALE, _skip_note))
