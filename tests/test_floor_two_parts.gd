extends SceneTree
## What words can take hold of on floor two (`FloorTwoSide.part`): every thing hangs in a shell of its own. The floor goes on
## dressing the thing and never touches the shell; what is glued on goes with it; and in the X-ray's frames whatever shows
## there as it really is stands beside it, where it was made.

const FloorSide = preload("res://scripts/world/floor_two/floor_two_side.gd")
const Pieces = preload("res://scripts/world/floor_two/floor_two_pieces.gd")
const Piece = preload("res://scripts/world/floor_two/floor_two_piece.gd")
const Plan = preload("res://scripts/world/floor_two/floor_two_plan.gd")
const Rules = preload("res://scripts/world/floor_two/floor_two_rules.gd")
const Slips = preload("res://scripts/world/floor_two/floor_two_slips.gd")
const Looks = preload("res://scripts/world/floor_two/floor_two_looks.gd")

## Stand-ins for the models: a box under the name of every piece that hangs in a shell.
const HOME := "user://floor_two_parts_test/"
const STAND_INS := [
	"vend", "vend_flap", "vend_drinks", "vend_pills", "vend_flow", "vend_pool", "cart_linen", "cart_medical", "monkey_see",
	"monkey_hear", "monkey_speak", "monkey_see_free", "monkey_hear_free", "monkey_speak_free", "window_w", "window_s",
	"chair", "photo", "slip_1", "slip_2", "slip_3", "slip_4", "slip_5", "slip_6",
]
const THINGS := [
	"vending_0", "vending_1", "cart", "chair", "photo", "window_0", "window_1", "sign_0", "sign_8", "statue_0", "statue_1",
	"statue_2", "phone", "the_door", "slip_1", "slip_2", "slip_3", "slip_4", "slip_5", "slip_6",
]

var _failures: Array[String] = []
var _plan := Plan.new()


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	_make_stand_ins()
	var side := _side(HOME)
	_test_everything_has_a_shell(side)
	_test_the_floor_leaves_the_shells_alone(side)
	_test_a_sign_lies_in_some_looks(side)
	_test_a_machine_grows_from_its_feet(side)
	_test_a_note_lies_in_its_look_until_it_is_taken(side)
	side.free()
	_test_what_is_not_there_is_nothing()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("floor two parts tests passed")
	quit(0 if _failures.is_empty() else 1)


func _make_stand_ins() -> void:
	DirAccess.make_dir_recursive_absolute(HOME + "models")
	for piece_name: String in STAND_INS:
		var made := Node3D.new()
		var box := MeshInstance3D.new()
		box.mesh = BoxMesh.new()
		made.add_child(box)
		box.owner = made
		var scene := PackedScene.new()
		scene.pack(made)
		ResourceSaver.save(scene, HOME + "models/%s.scn" % piece_name)
		made.free()


func _side(home: String) -> FloorSide:
	var pieces := Pieces.new()
	pieces.set_home(home)
	var side := FloorSide.new()
	side.build(_plan, pieces)
	root.add_child(side)
	return side


func _test_everything_has_a_shell(side: FloorSide) -> void:
	for thing: String in THINGS:
		_assert(side.part(thing) != null, "%s should have a shell" % thing)
	_assert(side.part("vending_2") == null, "there are only two machines")
	_assert(side.parts().has("cart"), "whoever wants to know what there is should be told")
	var note := side.part("slip_1").position
	_assert(note.is_equal_approx(Vector3(Plan.SLIPS[0][1], Plan.SLIPS[0][2], 0.0)), "a note should be held where it lies, not at %s" % note)


func _test_the_floor_leaves_the_shells_alone(side: FloorSide) -> void:
	var rules := Rules.new(_plan)
	rules.begin("crooked")
	var slips := Slips.new(_plan)
	slips.begin(false)
	side.show_floor(rules)
	side.show_slips(slips)
	var was := {}
	for thing: String in THINGS:
		var shell := side.part(thing)
		shell.position += Vector3(0.3, -0.2, 0.1)
		shell.scale = Vector3.ONE * 1.4
		was[thing] = shell.transform
	rules.ring = 1.2
	slips.machines[0].medicine = true
	side.show_floor(rules)
	side.show_slips(slips)
	for thing: String in THINGS:
		_assert(side.part(thing).transform.is_equal_approx(was[thing]), "%s should stay as words have left it" % thing)
	for thing: String in THINGS:
		var shell := side.part(thing)
		shell.scale = Vector3.ONE
		shell.position -= Vector3(0.3, -0.2, 0.1)


## A sign that points the wrong way does so in some of the looks, and in the others it points to the exit: never both, never neither.
func _test_a_sign_lies_in_some_looks(side: FloorSide) -> void:
	var rules := Rules.new(_plan)
	rules.begin("crooked")
	var lying := 0
	for index in Plan.SIGNS.size():
		if Plan.SIGNS[index][3] == Plan.SIGNS[index][4]:
			continue
		lying += 1
		for look in Looks.NAMES.size():
			rules.look = look
			side.show_floor(rules)
			var truly: Piece = side._signs[index][Plan.SIGNS[index][3]]
			var lies: Piece = side._signs[index][Plan.SIGNS[index][4]]
			var wrong := rules.is_wrong_in("signs", look)
			_assert(lies.visible == wrong and truly.visible != wrong, "sign %d in look %d: lies %s, truly %s" % [index, look, lies.visible, truly.visible])
	_assert(lying > 3, "some of them should lie: %d" % lying)


func _test_a_machine_grows_from_its_feet(side: FloorSide) -> void:
	var shell := side.part("vending_0")
	var stands := Plan.at(Slips.MACHINES[0][0])
	_assert(shell.position.z == 0.0 and shell.position.y > stands.y + 0.2, "a machine should be held by its feet, at the wall")
	var vend := side._machines[0].steady[0] as Node3D
	var before := vend.global_transform
	shell.scale = Vector3.ONE * 2.0
	var origin := side.global_transform.affine_inverse() * vend.global_position
	_assert(is_equal_approx(origin.z, 0.0), "grown to twice its size a machine should still stand on the carpet")
	shell.scale = Vector3.ONE
	_assert(vend.global_transform.is_equal_approx(before), "and it should come back as it was")


## Six notes, one in each look: whoever has taken one along sees it nowhere any more, and the others stay.
func _test_a_note_lies_in_its_look_until_it_is_taken(side: FloorSide) -> void:
	var rules := Rules.new(_plan)
	rules.begin("crooked")
	var looks := {}
	for row: Array in Plan.SLIPS:
		looks[row[4]] = true
	_assert(looks.size() == Looks.NAMES.size(), "every look should have a note of its own")
	for taken: Array in [[], Plan.SLIPS[2]]:
		if not taken.is_empty():
			rules.take(StringName(taken[0]))
		for look in Looks.NAMES.size():
			rules.look = look
			side.show_floor(rules)
			for row: Array in Plan.SLIPS:
				var lies := side._papers[StringName(row[0])].visible
				_assert(lies == (int(row[4]) == look and row != taken), "%s in look %d: %s" % [row[0], look, lies])


func _test_what_is_not_there_is_nothing() -> void:
	var side := _side("user://floor_two_parts_none/")
	_assert(side.part("board") == null, "what this floor does not have should be nothing")
	_assert(side.part("sign_0") != null, "the white box's signs should have their shells too")
	side.free()


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
