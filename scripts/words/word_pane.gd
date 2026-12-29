extends "res://scripts/words/word_source.gd"
## Words that come with a pane of glass. On a window they form in the wet, stay a while and run down it with the rain,
## each at its own pace. A hand can go through and take one. On still water they lie as if something hung over it that is
## not there; that glass is wherever she looks at the water.
##
## This node's own axes: its origin is the middle of the glass, x to the right of whoever looks at it, y up, z out of it.

const Piece = preload("res://scripts/words/word_piece.gd")
const PANE := preload("res://shaders/words_pane.gdshader")

## Fine enough for letters of a few centimetres.
const DOTS := 620.0
## From here on it is drawn at all, and from here words can be reached.
const SEEN := 7.0
const NEAR := 2.3
const NEAR_BELOW := 2.9
## How the hand looks behind it.
const BEHIND := {
	"rain": {"dots": 0.0, "amount": 0.92, "ink": Color(0.40, 0.46, 0.50), "ground": Color(0.030, 0.040, 0.050), "rim": Color(0.86, 0.94, 1.0)},
	"mirrored": {"dots": 0.0, "amount": 0.90, "ink": Color(0.34, 0.40, 0.42), "ground": Color(0.010, 0.014, 0.018), "rim": Color(0.74, 0.84, 0.90)},
}
## Rain: letters, how long a line takes to form and how long it stays, and between which speeds it runs (metres a second).
const FORMS := 0.34
const STAYS := Vector2(3.6, 6.0)
const RUNS := Vector2(0.055, 0.16)
## Mirrored: so long a line lies there, so long the water is empty before the next, and how soon it settles and blurs (seconds; 1/s).
const LIES := 26.0
const EMPTY := Vector2(1.6, 3.4)
const SETTLES := 0.8
const BLURS := 1.3

var _style := "rain"
var _lines: Array = []
var _size := Vector2.ONE
var _tall := 0.075
var _view: SubViewport
var _sheet: Node2D
var _pane: MeshInstance3D
var _look: ShaderMaterial
var _words: Array[Dictionary] = []
var _line := 0
var _number := 0
var _next := 0.2
var _wait := 0.0
var _awake := true
var _paused := false
var _shown := 1.0
var _rings: Array[Vector4] = []
## Mirrored: `func(eye: Camera3D) -> Variant`: where the next line can lie before whoever looks (Transform3D in the world, x to their
## right, y away from them, z out of the water), null if nowhere just now; and whether a line that lies there is still before them.
var place := Callable()
var _lies := false
var _lay_for := 0.0
var _dice := RandomNumberGenerator.new()


## `lines`: [{"zh", "ja", "en"}], words parted by "/". `style`: "rain" or "mirrored" (which wants `place`). `size` of the glass in metres, `tall` the
## letters, `bright` what white is in the level's own measure of light.
func lay(name_of_it: String, lines: Array, style: String, size: Vector2, tall := 0.075, bright := Color.WHITE) -> void:
	id = name_of_it
	name = "Pane_" + name_of_it
	_lines = lines
	_style = style
	_size = size
	_tall = tall
	_dice.seed = hash(name_of_it)
	_view = SubViewport.new()
	_view.size = Vector2i(size * DOTS)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_sheet = Node2D.new()
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sheet.draw.connect(_draw_sheet)
	var ground := ColorRect.new()
	ground.color = Color.BLACK
	ground.size = size * DOTS
	_view.add_child(ground)
	_view.add_child(_sheet)
	_look = ShaderMaterial.new()
	_look.shader = PANE
	_look.set_shader_parameter(&"mask", _view.get_texture())
	_look.set_shader_parameter(&"dots", size * DOTS)
	_look.set_shader_parameter(&"metres", size)
	_look.set_shader_parameter(&"bright", Vector3(bright.r, bright.g, bright.b))
	_look.set_shader_parameter(&"mirrored", 1.0 if style == "mirrored" else 0.0)
	_look.render_priority = 2 if style == "mirrored" else 0
	var quad := QuadMesh.new()
	quad.size = size
	_pane = MeshInstance3D.new()
	_pane.mesh = quad
	_pane.material_override = _look
	_pane.position.z = 0.002
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pane.sorting_offset = 1.0
	add_child(_pane)


## A level may want its glass for itself for a while: the words go, and come again afterwards.
func rest(quiet: bool) -> void:
	_awake = not quiet


func set_paused(paused: bool) -> void:
	_paused = paused


func set_locale(code: String) -> void:
	if code == locale:
		return
	super(code)
	_words.clear()
	_next = 0.2


func attend(eye: Camera3D, delta: float, _can_be_taken: bool) -> void:
	if eye == null or _lines.is_empty() or _paused:
		return
	if _style == "mirrored":
		if not _reflect(eye, delta):
			return
	else:
		var here := to_local(eye.global_position)
		var near := here.z > 0.0 and here.length() < SEEN
		_pane.visible = near and _shown > 0.0
		if not near:
			return
		_shown = move_toward(_shown, 1.0 if _awake else 0.0, delta * 1.6)
	_look.set_shader_parameter(&"shown", _shown)
	for index in _rings.size():
		_rings[index].z += delta
	_rings = _rings.filter(func(one: Vector4) -> bool: return one.z < 1.8)
	if _style == "rain":
		_rain(delta)
	_wait += delta
	if _wait >= 1.0 / 30.0:
		_wait = 0.0
		_sheet.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var rings := _rings.duplicate()
		while rings.size() < 4:
			rings.append(Vector4.ZERO)
		_look.set_shader_parameter(&"rings", rings)


func _next_line() -> PackedStringArray:
	var line: Dictionary = _lines[_line % _lines.size()]
	_line += 1
	return str(line.get("zh" if locale.begins_with("zh") else ("ja" if locale.begins_with("ja") else "en"), line.get("en", ""))).split("/", false)


func _face() -> Font:
	return Piece.face_for("water", locale)


func _letters() -> int:
	return roundi(_tall * DOTS)


func _wide(text: String) -> float:
	return _face().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _letters()).x / DOTS


func _new_word(text: String, at: Vector2) -> Dictionary:
	_number += 1
	return {"id": str(_number), "text": text, "at": at, "from": at, "wide": _wide(text), "age": 0.0, "speed": 0.0, "pace": _dice.randf(), "phase": _dice.randf() * TAU, "held": false}


# --- rain ---------------------------------------------------------------------------------------------------------------


## A line forms high on the glass, word after word; then they let go one by one, stick, and run on.
func _rain(delta: float) -> void:
	_next -= delta
	if _next <= 0.0 and _awake:
		var line := _next_line()
		var gap := _tall * (0.16 if not locale.begins_with("en") else 0.34)
		var wide := -gap
		for text in line:
			wide += _wide(text) + gap
		var x := _dice.randf_range(-0.5, 0.5) * maxf(0.0, _size.x - wide - 0.10) - wide * 0.5
		var y := _size.y * 0.5 - _tall * _dice.randf_range(0.9, 2.1)
		var waits := _dice.randf_range(STAYS.x, STAYS.y)
		for index in line.size():
			var word := _new_word(line[index], Vector2(x + _wide(line[index]) * 0.5, y + _dice.randf_range(-0.004, 0.004)))
			word["age"] = -FORMS * index
			word["lets_go"] = waits + _dice.randf_range(0.0, 2.6)
			x += float(word["wide"]) + gap
			_words.append(word)
		_next = waits + 2.2
	for word in _words.duplicate():
		word["age"] = float(word["age"]) + delta
		if word["held"] or float(word["age"]) < float(word["lets_go"]):
			continue
		# It hangs on, gathers, and slips on again.
		var beat := sin(float(word["age"]) * (1.3 + float(word["pace"])) + float(word["phase"]))
		var wish := lerpf(RUNS.x, RUNS.y, word["pace"]) * clampf(beat * 1.6 + 0.35, 0.0, 1.6)
		word["speed"] = lerpf(word["speed"], wish, 1.0 - exp(-delta * 5.0))
		word["at"] = (word["at"] as Vector2) + Vector2(sin(float(word["age"]) * 2.1 + float(word["phase"])) * 0.004 * delta, -float(word["speed"]) * delta)
		if (word["at"] as Vector2).y < -_size.y * 0.5 - _tall:
			_words.erase(word)


# --- mirrored --------------------------------------------------------------------------------------------------------------


## True while something is there to be drawn. A line comes up out of the dark, stays as long as she stands over it, and blurs when
## she wades on or has taken it all; the next one lies further along.
func _reflect(eye: Camera3D, delta: float) -> bool:
	var held_now := _words.any(func(word: Dictionary) -> bool: return word["held"])
	if _lies:
		_lay_for += delta
		var to := eye.global_position - global_position
		var over := Vector2(to.x, to.z).length() < 2.7 and (-eye.global_basis.z).dot(-to.normalized()) > 0.45
		var stays := held_now or _awake and over and _lay_for < LIES and not _words.is_empty()
		_shown = move_toward(_shown, 1.0 if stays else 0.0, delta * (SETTLES if stays else BLURS))
		if _shown <= 0.0:
			_lies = false
			_words.clear()
			_next = _dice.randf_range(EMPTY.x, EMPTY.y)
	else:
		_next -= delta
		var stands: Variant = place.call(eye) if _next <= 0.0 and _awake and place.is_valid() else null
		if stands is Transform3D:
			global_transform = stands
			_lies = true
			_lay_for = 0.0
			_shown = 0.0
			_lay_line()
	_pane.visible = _lies
	if _lies:
		_look.set_shader_parameter(&"clock", _lay_for)
	return _lies


func _lay_line() -> void:
	var line := _next_line()
	var gap := _tall * (0.22 if not locale.begins_with("en") else 0.40)
	var wide := -gap
	for text in line:
		wide += _wide(text) + gap
	var x := -wide * 0.5
	for text in line:
		var word := _new_word(text, Vector2(x + _wide(text) * 0.5, _dice.randf_range(-0.012, 0.012)))
		x += float(word["wide"]) + gap
		_words.append(word)


# --- drawing it ------------------------------------------------------------------------------------------------------------


func _to_sheet(at: Vector2) -> Vector2:
	return Vector2(at.x + _size.x * 0.5, _size.y * 0.5 - at.y) * DOTS


func _draw_sheet() -> void:
	var face := _face()
	var letters := _letters()
	for word in _words:
		if word["held"]:
			continue
		var at := _to_sheet(word["at"])
		var formed := clampf(float(word["age"]) / 0.9, 0.0, 1.0) if _style == "rain" else 1.0
		var wide := float(word["wide"]) * DOTS
		if _style == "rain" and (word["from"] as Vector2).y - (word["at"] as Vector2).y > 0.004:
			_draw_track(word, at, wide)
		if formed <= 0.0:
			continue
		_sheet.draw_string(face, at + Vector2(-wide * 0.5, (face.get_ascent(letters) - face.get_descent(letters)) * 0.5), word["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(1.0, 0.0, 0.0, formed))
		if _style == "rain" and float(word["speed"]) > 0.02:
			# It gathers at its foot.
			for drop in 2:
				var off := (fposmod(float(word["phase"]) * (drop + 1.7), 1.0) - 0.5) * wide * 0.7
				_sheet.draw_circle(at + Vector2(off, letters * (0.50 + 0.14 * float(word["speed"]) / RUNS.y)), letters * 0.055, Color(1.0, 0.0, 0.0), true, -1.0, true)


## The wet path it has come down, drying from its upper end.
func _draw_track(word: Dictionary, at: Vector2, wide: float) -> void:
	var top := maxf(_to_sheet(word["from"]).y, at.y - 190.0)
	for lane in 3:
		var x := at.x + (lane - 1 + 0.5 * (fposmod(float(word["phase"]) * (lane + 1.3), 1.0) - 0.5)) * wide * 0.28
		var half := 3.0 + 2.0 * fposmod(float(word["phase"]) * (lane + 2.1), 1.0)
		_sheet.draw_polygon(PackedVector2Array([Vector2(x - half * 0.3, top), Vector2(x + half * 0.3, top), Vector2(x + half, at.y), Vector2(x - half, at.y)]),
				PackedColorArray([Color(0.0, 1.0, 0.0, 0.0), Color(0.0, 1.0, 0.0, 0.0), Color(0.0, 1.0, 0.0, 0.9), Color(0.0, 1.0, 0.0, 0.9)]))


# --- taking them ------------------------------------------------------------------------------------------------------------


func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _shown < 0.6 or not _pane.visible:
		return out
	var half := _size * 0.5
	for word in _words:
		var at: Vector2 = word["at"]
		if word["held"] or _style != "mirrored" and float(word["age"]) < 0.5 or absf(at.x) + float(word["wide"]) * 0.4 > half.x or absf(at.y) + _tall * 0.4 > half.y:
			continue
		out.append({"id": word["id"], "text": word["text"], "at": global_transform * Vector3(at.x, at.y, 0.0), "tall": _tall * 1.1, "from": "water", "way": "fish", "hold": 0.12,
				"near": NEAR if _style != "mirrored" else NEAR_BELOW, "faces": global_basis.z.normalized(), "stands": _upright(), "glass": BEHIND[_style]})
	return out


## How a word stands to whoever takes it. What lies on the water is drawn so long that it looks as if it stood up.
func _upright() -> Basis:
	if _style != "mirrored":
		return global_basis.orthonormalized()
	var right := global_basis.x.normalized()
	var out := (Vector3.UP * 0.72 - global_basis.y.normalized() * 0.70).normalized()
	return Basis(right, out.cross(right), out)


func _word(word_id: String) -> Dictionary:
	for word in _words:
		if word["id"] == word_id:
			return word
	return {}


func _ring(word: Dictionary, power: float) -> void:
	var at := _to_sheet(word["at"]) / (_size * DOTS)
	_rings.push_front(Vector4(at.x, at.y, 0.0, power))
	_rings.resize(mini(_rings.size(), 4))


func held(word_id: String) -> void:
	var word := _word(word_id)
	if not word.is_empty():
		word["held"] = true
		_ring(word, 0.8)


func slipped(word_id: String) -> void:
	var word := _word(word_id)
	if not word.is_empty():
		word["held"] = false
		_ring(word, 0.8)


func taken(word_id: String) -> void:
	var word := _word(word_id)
	if not word.is_empty():
		_ring(word, 1.2)
		_words.erase(word)
