class_name FloorTwoLooks
extends RefCounted
## The six looks floor two can be in: the hotel as it is, and five films (`FilmLooks`) it could have been shot for. All six stand in the same place, corridor
## for corridor, but not everything is wrong in each of them (`WRONG_IN`), and that is how one gets through. Here is what the light, the air and the film
## stock are in each, and the small table by which every material of the floor knows them and the portals between them
## (`shaders/floor_two_looks.gdshaderinc` says what is in it, row for row).

const Portal = preload("res://scripts/world/floor_two/floor_two_portal.gd")

enum { NOW, WES, RET, SUB, PT, DS }
## Their names as films have them.
const NAMES: Array[StringName] = [&"hotel", &"wes", &"ret", &"sub", &"pt", &"ds"]
const EVERY := 63
## The X-ray shows another one every time, in this order.
const IN_TURN: Array[int] = [WES, RET, SUB, PT, DS, NOW]
## In which looks a place is wrong: 2 to the look, added up. Whatever is not in here is wrong in all of them, or in none.
const WRONG_IN := {
	"crooked": 1 << NOW | 1 << PT | 1 << DS,
	"narrow": 1 << NOW | 1 << WES | 1 << SUB,
	"stretched": 1 << NOW | 1 << RET | 1 << DS,
	"upside": 1 << NOW | 1 << WES | 1 << PT,
	"first_wall": 1 << NOW | 1 << RET | 1 << SUB,
	"giant": 1 << NOW | 1 << RET | 1 << SUB,
	"second_wall": 1 << NOW | 1 << RET | 1 << PT,
	"third_wall": 1 << WES | 1 << SUB | 1 << DS,
	"signs": 1 << NOW | 1 << WES | 1 << PT,
	"doubles": 1 << NOW | 1 << WES | 1 << DS,
}
## What the film makes of the light: by colour, how strong the colours are, how hard the picture is and round which light. The air: how much of it there is
## in a metre, and the light in it. How much a relief shows, the light there always is, the lamps that burn, and what the hotel's own light is taken for
## where none was baked for this look.
const TAKEN := {
	NOW: {"gain": Vector3.ONE, "colour": 1.0, "contrast": 1.0, "haze": 0.0, "air": Vector3.ZERO, "relief": 1.0, "always": Vector3.ZERO, "lamps": Vector3.ONE, "own": Vector3.ONE},
	WES: {
		"gain": Vector3(0.44, 0.56, 0.50), "colour": 1.05, "contrast": 0.90, "haze": 0.0, "air": Vector3.ZERO, "relief": 0.55,
		"always": Vector3(0.004, 0.003, 0.003), "lamps": Vector3(1.15, 1.50, 2.01), "own": Vector3(2.2, 2.9, 3.8),
	},
	RET: {
		"gain": Vector3(0.80, 0.55, 0.50), "colour": 1.0, "contrast": 1.22, "haze": 0.004, "air": Vector3(0.012, 0.0065, 0.0025), "relief": 0.8,
		"always": Vector3.ZERO, "lamps": Vector3(0.45, 0.414, 0.324), "own": Vector3(0.9, 0.85, 0.7),
	},
	SUB: {
		"gain": Vector3(1.24, 0.84, 0.51), "colour": 0.85, "contrast": 1.28, "haze": 0.018, "air": Vector3(0.036, 0.050, 0.047), "relief": 1.0,
		"always": Vector3(0.002, 0.003, 0.003), "lamps": Vector3.ZERO, "own": Vector3(0.5, 1.4, 2.6),
	},
	PT: {
		"gain": Vector3(6.6, 5.4, 2.9), "colour": 0.88, "contrast": 1.18, "haze": 0.0, "air": Vector3.ZERO, "relief": 1.0,
		"always": Vector3(0.0006, 0.0005, 0.0003), "lamps": Vector3(0.85, 0.68, 0.40), "own": Vector3(0.05, 0.045, 0.04),
	},
	DS: {
		"gain": Vector3(2.1, 1.75, 1.22), "colour": 0.70, "contrast": 1.12, "haze": 0.050, "air": Vector3(0.0020, 0.0028, 0.0036), "relief": 0.9,
		"always": Vector3(0.0010, 0.0014, 0.0018), "lamps": Vector3.ZERO, "own": Vector3(0.05, 0.12, 0.22),
	},
}
const PIVOT := 0.02
## How the camera is set for whoever walks about in that look, in stops from how it is set for the hotel: left to itself it would make a dark film as
## bright as all the others.
const STOPS: Array[float] = [0.0, 0.05, -0.30, -0.95, -0.70, -1.35]
## And how much further than that the camera closes down where it looks into the light: the cold film burns out beside its panels.
const CLOSES: Array[float] = [0.0, 0.0, 0.0, -1.3, 0.0, -0.9]

const WIDE := 8
const LOOK_ROWS := 1
const GLOW_ROW := 7
const PAGE_ROWS := 8
const PORTAL_ROWS := 16
const MOST := 12
const LIGHTS := 4
## Portals farther from the eye than this are not told.
const FAR := 46.0

var table: ImageTexture
var _numbers := PackedFloat32Array()
var _image: Image


## `pages`: on which layer of the looks' light each page of light begins, plus one (`tools/build_floor_two_looks.gd`).
func _init(pages: PackedInt32Array) -> void:
	var rows := PORTAL_ROWS + MOST
	_numbers.resize(WIDE * rows * 4)
	for look: int in TAKEN:
		var taken: Dictionary = TAKEN[look]
		var row := LOOK_ROWS + look
		_put(row, 0, taken["gain"], taken["colour"])
		_put(row, 1, Vector3(taken["contrast"], PIVOT, taken["haze"]), taken["relief"])
		_put(row, 2, taken["air"], 0.0)
		_put(row, 3, taken["always"], 1.0)
		_put(row, 4, taken["lamps"], 0.0)
		_put(row, 5, taken["own"], 0.0)
	for page in pages.size():
		_numbers[PAGE_ROWS * WIDE * 4 + page] = pages[page]
	_image = Image.create_empty(WIDE, rows, false, Image.FORMAT_RGBAF)
	table = ImageTexture.create_from_image(_image)


## `look` is the eye's, `portals` all that hang and the one held up; `lights` those that make the air glow, a place and what it sends out each, all in the look
## DS. `to_world` takes the plan's axes into the world's; `grows` is what `FloorTwoSide` says of the room that grows tall, and `gap` in which looks a corridor
## has a piece missing.
func tell(look: int, portals: Array[Portal], lights: PackedVector4Array, eye: Vector3, to_world: Transform3D, grows: Vector4, gap: int) -> void:
	var told := 0
	for portal in portals:
		if told == MOST or portal.middle.distance_to(eye) > FAR:
			continue
		var row := PORTAL_ROWS + told
		var opened := smoothstep(0.0, Portal.OPENS, portal.age)
		_put(row, 0, to_world * portal.middle, portal.before)
		_put(row, 1, to_world.basis * portal.right * maxf(opened, 0.004), portal.behind)
		_put(row, 2, to_world.basis * portal.up, portal.age)
		told += 1
	for index in LIGHTS:
		var there := index * 2 < lights.size()
		var at := lights[index * 2] if there else Vector4.ZERO
		_put(GLOW_ROW, index * 2, to_world * Vector3(at.x, at.y, at.z), DS if there else -1)
		var shines := lights[index * 2 + 1] if there else Vector4.ONE
		_put(GLOW_ROW, index * 2 + 1, Vector3(shines.x, shines.y, shines.z), shines.w)
	_put(0, 0, Vector3(told, look, mini(lights.size() / 2, LIGHTS)), 0.0)
	var to_plan := to_world.affine_inverse()
	for line in 3:
		_put(0, 1 + line, Vector3(to_plan.basis.x[line], to_plan.basis.y[line], to_plan.basis.z[line]), to_plan.origin[line])
	_put(0, 4, Vector3(grows.x, grows.y, grows.z), grows.w)
	_put(0, 5, Vector3(gap, 0.0, 0.0), 0.0)
	_image.set_data(WIDE, PORTAL_ROWS + MOST, false, Image.FORMAT_RGBAF, _numbers.to_byte_array())
	table.update(_image)


static func is_wrong_in(place: String, look: int) -> bool:
	return (int(WRONG_IN.get(place, EVERY)) >> look) & 1 == 1


## The look the X-ray shows after `last`, for whoever is in `own`.
static func after(last: int, own: int) -> int:
	var at := IN_TURN.find(last)
	for step in range(1, IN_TURN.size() + 1):
		var next := IN_TURN[posmod(at + step, IN_TURN.size())]
		if next != own:
			return next
	return last


func _put(row: int, at: int, three: Vector3, fourth: float) -> void:
	var first := (row * WIDE + at) * 4
	_numbers[first] = three.x
	_numbers[first + 1] = three.y
	_numbers[first + 2] = three.z
	_numbers[first + 3] = fourth
