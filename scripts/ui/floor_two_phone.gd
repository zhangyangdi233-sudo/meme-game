class_name FloorTwoPhone
extends Control
## The phone of floor two, which has only its map: what has been walked past is drawn, everything else is black. The exit
## is always on it, at the edge with an arrow while it lies outside, with a yellow line on the side its doors are.
## It draws what the rules say; it is in the corner once it has been picked up and shakes when it has something to say.

const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Places = preload("res://scripts/world/floor_two/floor_two_places.gd")
const Map = preload("res://scripts/world/floor_two/floor_two_map.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Side = preload("res://scripts/world/floor_two/floor_two_side.gd")
const Words = preload("res://scripts/ui/floor_two_words.gd")
const LocaleFontScript = preload("res://scripts/ui/locale_font.gd")
const MAP_SHADER := preload("res://shaders/floor_two_map.gdshader")

## The screen is laid out in these units; the case is `BEZEL` round it.
const SCREEN := Vector2(300.0, 560.0)
const BEZEL := 12.0
const MAP_AT := Rect2(6.0, 82.0, 288.0, 384.0)
## The plan's picture, pixels to the metre, and how large a metre is on the screen.
const PLAN_PIXELS := 12
const METRE := 9.4
const WALL_WIDE := 0.45
const BUZZ_SECONDS := 0.5
const RISE_SECONDS := 0.45

const CASE := Color("0d0b0b")
const ROAD := Color("fff1c9")
const WALL := Color("73776c")
const DEEP := Color("16100f")
const INK := Color("3f2937")
const PAPER := Color("a7bd8b")
const HERE := Color("e4572e")
const EXIT := Color("2fc27e")
const DOOR := Color("ffe27a")
const PALE := Color("f5ecd8")
const SOFT := Color("b9ae9c")
const STATUS := Color("cfc6b6")
const BACK_ON := Color(0.918, 0.988, 0.851)

var _rules: Rules
var _map := ColorRect.new()
var _marks := Control.new()
var _material := ShaderMaterial.new()
## The plan as it is drawn, for each set of walls that has stood in it.
var _plans: Dictionary[Array, ImageTexture] = {}
var _seen: ImageTexture
var _seen_version := -1
var _seen_by: Map
var _centre := Vector2.ZERO
var _up := 0.0
var _buzz := 0.0


func _init() -> void:
	name = "FloorTwoPhone"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	custom_minimum_size = SCREEN + Vector2.ONE * BEZEL * 2.0
	size = custom_minimum_size
	pivot_offset = size
	_material.shader = MAP_SHADER
	_map.material = _material
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.position = MAP_AT.position + Vector2.ONE * BEZEL
	_map.size = MAP_AT.size
	add_child(_map)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.position = _map.position
	_marks.size = _map.size
	_marks.clip_contents = true
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## Shows the rules' phone. `delta` moves the case; the map follows the player.
func show_rules(rules: Rules, delta: float) -> void:
	var stands := _walls_that_stand(rules)
	var walls := [rules.places.road_is_gone(), rules.places.sunk == Places.Side.PASSED, stands]
	if not _plans.has(walls):
		_plans[walls] = ImageTexture.create_from_image(_draw_plan(rules.plan, rules.places, stands))
	_rules = rules
	_up = move_toward(_up, 1.0 if rules.has_phone else 0.0, delta / RISE_SECONDS)
	_buzz = maxf(0.0, _buzz - delta)
	visible = _up > 0.0
	if not visible:
		return
	var at := rules.place_on_map()
	var half := MAP_AT.size / METRE * 0.5
	_centre = Vector2(
		clampf(at.x, Map.LEFT + half.x, Map.RIGHT - half.x), clampf(at.y, Map.NEAR + half.y, Map.FAR - half.y)
	)
	var whole := Vector2(Map.RIGHT - Map.LEFT, Map.FAR - Map.NEAR)
	_material.set_shader_parameter("part", Vector4(
		(_centre.x - half.x - Map.LEFT) / whole.x, (Map.FAR - _centre.y - half.y) / whole.y, 2.0 * half.x / whole.x, 2.0 * half.y / whole.y
	))
	_material.set_shader_parameter("plan", _plans[walls])
	_material.set_shader_parameter("green", 1.0 if rules.holding else 0.0)
	_take_seen(rules.map)
	queue_redraw()
	_marks.queue_redraw()


func buzz() -> void:
	_buzz = BUZZ_SECONDS


## How far the case is off its place: below the screen's edge until it is picked up, and shaken while it buzzes.
func offset() -> Vector2:
	var risen := 1.0 - pow(1.0 - _up, 3.0)
	return Vector2(sin(_buzz * 90.0) * 5.0 * _buzz / BUZZ_SECONDS, (1.0 - risen) * (size.y + 60.0))


func _take_seen(map: Map) -> void:
	if _seen_by == map and _seen_version == map.version:
		return
	_seen_by = map
	_seen_version = map.version
	var picture := Image.create_from_data(Map.WIDE, Map.HIGH, false, Image.FORMAT_L8, map.seen)
	if _seen == null:
		_seen = ImageTexture.create_from_image(picture)
		_material.set_shader_parameter("seen", _seen)
	else:
		_seen.update(picture)


## The walls across the maze's corridors that nobody has got through yet (`Plan.BESIDE_SUNK`, `Plan.WALLED`).
static func _walls_that_stand(rules: Rules) -> Array[String]:
	var found: Array[String] = []
	if rules.places.sunk != Places.Side.UNTOUCHED:
		found.assign(Plan.BESIDE_SUNK.keys())
	for id: String in Plan.WALLED:
		if not rules.is_right(id):
			found.append(id)
	return found


## The whole floor, with the walls that stand in it now: where the vanishing road ran, across corridors, behind whoever has
## come up by the sunken door.
func _draw_plan(plan: Plan, places: Places, stands: Array[String]) -> Image:
	var road_is_gone := places.road_is_gone()
	var picture := Image.create_empty(roundi(Map.RIGHT - Map.LEFT) * PLAN_PIXELS, roundi(Map.FAR - Map.NEAR) * PLAN_PIXELS, false, Image.FORMAT_RGBA8)
	var lay := func(x0: float, y0: float, x1: float, y1: float, paint: Color) -> void:
		var from := Vector2i(roundi((x0 - Map.LEFT) * PLAN_PIXELS), roundi((Map.FAR - y1) * PLAN_PIXELS))
		var to := Vector2i(roundi((x1 - Map.LEFT) * PLAN_PIXELS), roundi((Map.FAR - y0) * PLAN_PIXELS))
		picture.fill_rect(Rect2i(from, to - from), paint)
	for wide: float in [WALL_WIDE, 0.0]:
		var paint := WALL if wide > 0.0 else ROAD
		for lane in plan.corridors:
			if lane.kind in ["stretched", "giant"] or (road_is_gone and lane.id == "road"):
				continue
			var off := Vector2.ONE * (Plan.HALF + wide)
			var near := lane.from.min(lane.to) - off
			var far := lane.from.max(lane.to) + off
			lay.call(near.x, near.y, far.x, far.y, paint)
		for room in plan.rooms:
			lay.call(room.x - room.half_width - wide, room.front - wide, room.x + room.half_width + wide, room.back + wide, paint)
			if wide == 0.0:
				lay.call(room.x - 0.5, room.near - 0.3, room.x + 0.5, room.far + 0.3, paint)
		lay.call(-Plan.HALL_X - wide, -wide, Plan.HALL_X + wide, Plan.HALL_Y + wide, paint)
		lay.call(Plan.LOBBY_GROUND + WALL_WIDE * 0.5 - wide, Plan.LOBBY.position.y - wide, Plan.LOBBY.end.x + wide, Plan.LOBBY.end.y + wide, paint)
		lay.call(-10.0, 6.85 - wide, -7.0, 8.45 + wide, paint)
		lay.call(-Plan.HALF - wide, 10.0, Plan.HALF + wide, 12.0, paint)
	# The lobby's door shuts for good behind whoever came by it.
	lay.call(Plan.LOBBY.end.x, Plan.LOBBY.position.y, Plan.LOBBY.end.x + 0.25, Plan.LOBBY.end.y, WALL)
	lay.call(-9.25, 27.2, -9.0, 27.55, WALL)
	lay.call(-9.25, 28.55, -9.0, 28.9, WALL)
	if road_is_gone:
		lay.call(14.05, 17.0, 14.5, 18.7, WALL)
		lay.call(5.9, 17.0, 6.35, 18.7, WALL)
	for id in stands:
		var across := Plan.side_way(id) * AABB(Vector3(-Plan.HALF - 0.05, 0.0, 0.0), Vector3(Plan.WIDTH + 0.1, 0.45, 1.0))
		lay.call(across.position.x, across.position.y, across.end.x, across.end.y, WALL)
	if places.sunk == Places.Side.PASSED:
		var behind := Plan.passage("sunk", true).origin
		lay.call(behind.x - Plan.HALF - 0.05, behind.y - 0.45, behind.x + Plan.HALF + 0.05, behind.y, WALL)
	var well := Plan.WELL_X + Plan.PARAPET
	lay.call(-well, Plan.WELL_NEAR - Plan.PARAPET, well, Plan.WELL_FAR + Plan.PARAPET, WALL)
	lay.call(-Plan.WELL_X, Plan.WELL_NEAR, Plan.WELL_X, Plan.WELL_FAR, DEEP)
	for bar in 4:
		lay.call(-8.9, 6.95 + bar * 0.42, -8.5, 7.15 + bar * 0.42, WALL)
	return picture


func _draw() -> void:
	if _rules == null:
		return
	var font := LocaleFontScript.font(Words.language())
	var case_box := StyleBoxFlat.new()
	case_box.bg_color = CASE
	case_box.set_corner_radius_all(30)
	case_box.set_border_width_all(2)
	case_box.border_color = Color(1.0, 1.0, 1.0, 0.10)
	case_box.anti_aliasing_size = 1.2
	draw_style_box(case_box, Rect2(Vector2.ZERO, size))
	draw_set_transform(Vector2.ONE * BEZEL)
	_write(font, Words.CLOCK, Vector2(20.0, 23.0), 13, STATUS)
	_write(font, Words.said(Words.STOREY), Vector2(280.0, 23.0), 13, STATUS, true)
	_write(font, Words.said(Words.MAP), Vector2(20.0, 58.0), 23, PALE)
	var below := MAP_AT.end.y
	_write(font, Words.said(Words.GOAL), Vector2(20.0, below + 31.0), 17, EXIT)
	_write(font, Words.said(Words.EXPLORED) % roundi(_rules.map.share() * 100.0), Vector2(20.0, below + 57.0), 14, SOFT)
	var at := _rules.place_on_map()
	_write(font, Words.said(Words.AWAY) % maxi(1, roundi(Vector2(at.x, at.y - Plan.TOWER_Y).length())), Vector2(280.0, below + 31.0), 14, SOFT, true)


func _write(font: Font, words: String, at: Vector2, points: int, paint: Color, to_left: bool = false) -> void:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, at - Vector2(wide if to_left else 0.0, 0.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, paint)


## A place on the plan, on the map as it is shown.
func _on_map(x: float, y: float) -> Vector2:
	return MAP_AT.size * 0.5 + Vector2(x - _centre.x, _centre.y - y) * METRE


func _draw_marks() -> void:
	if _rules == null:
		return
	if _rules.holding and _rules.places.road == Places.Road.GONE:
		_draw_missing_road()
	_draw_exit()
	var at := _rules.place_on_map()
	var here := _on_map(at.x, at.y).clamp(Vector2.ONE * 9.0, MAP_AT.size - Vector2.ONE * 9.0)
	_marks.draw_set_transform(here, -at.z)
	var arrow := PackedVector2Array([Vector2(0.0, -8.4), Vector2(6.05, 6.72), Vector2(0.0, 3.53), Vector2(-6.05, 6.72)])
	_marks.draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), INK, 2.6, true)
	_marks.draw_colored_polygon(arrow, HERE)
	_marks.draw_set_transform(Vector2.ZERO)
	if _rules.holding:
		_marks.draw_rect(Rect2(Vector2.ONE * 2.5, MAP_AT.size - Vector2.ONE * 5.0), PAPER, false, 5.0)
	if not _rules.phone_says.is_empty():
		_draw_says(Words.said(str(Words.PHONE.get(_rules.phone_says, ""))))


## X shows on the map too what is not there any more.
func _draw_missing_road() -> void:
	var from := _on_map(5.9, 18.65)
	var to := _on_map(14.5, 17.05)
	_marks.draw_rect(Rect2(from, to - from), Color(PAPER, 0.55))
	for y: float in [from.y, to.y]:
		_marks.draw_dashed_line(Vector2(from.x, y), Vector2(to.x, y), BACK_ON, 2.4, 5.0)


func _draw_exit() -> void:
	var true_place := _on_map(0.0, Plan.TOWER_Y)
	var shown := true_place.clamp(Vector2(26.0, 20.0), MAP_AT.size - Vector2(26.0, 20.0))
	var big := Vector2.ONE * (1.0 + 0.35 * _rules.flash)
	if shown.distance_to(true_place) > 2.0:
		_marks.draw_set_transform(shown, (true_place - shown).angle(), big)
		_marks.draw_colored_polygon(PackedVector2Array([Vector2(21.0, 0.0), Vector2(14.0, 5.0), Vector2(14.0, -5.0)]), EXIT)
	else:
		_marks.draw_set_transform(shown, -deg_to_rad(Side.exit_angle(_rules, Side.exit_home(_rules))), big)
		_marks.draw_rect(Rect2(-6.0, 10.5, 12.0, 5.0), DOOR)
	_marks.draw_set_transform(shown, 0.0, big)
	_marks.draw_rect(Rect2(-10.0, -10.0, 20.0, 20.0), EXIT)
	_marks.draw_set_transform(shown + Vector2(-8.2, -8.2) * big, 0.0, big * (16.4 / 38.0))
	_draw_runner()
	_marks.draw_set_transform(Vector2.ZERO)


## The exit signs' running man, in a square of 38.
func _draw_runner() -> void:
	_marks.draw_circle(Vector2(25.5, 6.0), 4.4, Color.WHITE, true, -1.0, true)
	var limbs := [
		[6.0, Vector2(21.5, 14.5), Vector2(17.5, 23.5)],
		[4.2, Vector2(22.0, 13.5), Vector2(28.0, 19.0), Vector2(34.0, 16.5)],
		[4.2, Vector2(20.5, 13.0), Vector2(12.0, 14.0), Vector2(8.5, 20.5)],
		[5.0, Vector2(17.5, 24.0), Vector2(25.0, 28.0), Vector2(22.5, 36.0)],
		[5.0, Vector2(17.0, 24.0), Vector2(12.5, 31.0), Vector2(4.0, 31.5)],
	]
	for limb: Array in limbs:
		var points := PackedVector2Array(limb.slice(1))
		_marks.draw_polyline(points, Color.WHITE, limb[0], true)
		for joint in points:
			_marks.draw_circle(joint, float(limb[0]) * 0.5, Color.WHITE, true, -1.0, true)


func _draw_says(words: String) -> void:
	var font := LocaleFontScript.font(Words.language())
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var box := StyleBoxFlat.new()
	box.bg_color = ROAD
	box.set_corner_radius_all(4)
	var middle := MAP_AT.size.x * 0.5
	_marks.draw_style_box(box, Rect2(middle - wide * 0.5 - 14.0, 12.0, wide + 28.0, 32.0))
	_marks.draw_string(font, Vector2(middle - wide * 0.5, 34.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
