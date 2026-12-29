extends Node3D
## The word 出口 on one of the maze's own lamps that show the way (`sign_0` and so on): it can be broken out of the panel, as from every other exit
## lamp. The lamps are the floor's: where a sign lies in some of its looks there are two of them at different places on the wall, and each is there in
## its own looks only. This hangs beside them in the same shell and reads off them which they are, where, and in what looks.

const Sign = preload("res://scripts/words/word_sign.gd")
const Gap = preload("res://scripts/words/word_gap.gd")
const Changer = preload("res://scripts/words/thing_changer.gd")
const RealPiece = preload("res://scripts/world/floor_two/floor_two_real_piece.gd")
const Thing = preload("res://scripts/words/word_thing.gd")

## By the way the arrow on it points: the middle of the word on the panel, to the right of whoever reads it (metres).
const WORD_AT := {"left": 0.0611, "right": -0.0615, "ahead": -0.0578}
## What is broken out with it, and how far out of the wall the panel is.
const BROKEN_OUT := Vector2(0.190, 0.103)
const OUT := 0.0276
const WORD := "exit"

var sign: Sign

var _lamps: Array[RealPiece] = []
var _hung: Array[Transform3D] = []
var _gaps: Array[Gap] = []
## What lies on the carpet before a lamp and is no part of it: each with the number of its lamp.
var _pools := {}
var _gone := false


## `shell`: what the floor hangs its lamps in (`FloorTwoSide.part`); `said`: the word in each language; `skins`: what a gap looks like, by the side
## of it on which the panel is still whole (`Gap.skin`).
func _init(id: String, shell: Node3D, said: Dictionary, skins: Dictionary) -> void:
	name = "Word_" + id
	for lamp: Node in shell.find_children("*", "", true, false):
		if lamp is RealPiece and WORD_AT.has(_arrow(lamp)):
			_lamps.append(lamp)
			_hung.append((lamp as RealPiece).transform)
			var gap := Gap.new(BROKEN_OUT, skins[signf(-WORD_AT[_arrow(lamp)])])
			_gaps.append(gap)
			add_child(gap)
			for part: MeshInstance3D in (lamp as RealPiece).parts():
				if part.material_override != null:
					part.set_meta(Changer.BARE, true)
					_pools[part] = _lamps.size() - 1
	var on_the_panel := Node3D.new()
	add_child(on_the_panel)
	sign = Sign.new(id)
	sign.put(WORD, said, Vector3.ZERO, BROKEN_OUT, "panel", on_the_panel)
	sign.came_off.connect(func(_word: String, gone: bool) -> void: _gone = gone)
	add_child(sign)


## Whether there is a word on that sign to break out: there is none on a white box's.
func has_word() -> bool:
	return not _lamps.is_empty()


static func _arrow(lamp: RealPiece) -> String:
	return lamp.scene_file_path.get_file().get_basename().trim_prefix("sign_")


## In the axes of whoever reads it, from the middle of the word on that lamp.
func _stands(lamp: RealPiece) -> Transform3D:
	var word := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(WORD_AT[_arrow(lamp)], -OUT, 0.0))
	return global_transform.affine_inverse() * lamp.global_transform * word


## The lamps themselves: the same one by turns, wherever the look has it.
func lamps() -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(_lamps)
	return out


## Every frame while the maze is there; `look` is the one the player is in, `thing` the sign as words know it.
func go_along(look: int, thing: Thing) -> void:
	var is_dark := thing.shown(&"light") < 0
	var is_there := false
	for index in _lamps.size():
		var lamp := _lamps[index]
		var panel := lamp.parts()[0]
		var looks: Variant = panel.get_instance_shader_parameter(RealPiece.CUT)
		# What words have made vanish is on no layer.
		var is_seen := lamp.visible and panel.layers != 0
		var gap := _gaps[index]
		gap.visible = is_seen and (_gone or sign.is_held(WORD))
		if gap.visible:
			gap.transform = _stands(lamp).translated_local(Vector3(0.0, 0.0, Gap.BEFORE))
			gap.transparency = panel.transparency
			gap.set_instance_shader_parameter(RealPiece.CUT, looks if looks != null else 0.0)
			gap.set_instance_shader_parameter(Gap.BURNS, 0.0 if is_dark else 1.0)
		if is_seen and (looks == null or int(looks) == 0 or int(looks) & (1 << look) != 0):
			sign.transform = _stands(lamp)
			is_there = true
	sign.visible = is_there
	# The light on the carpet is that of a white lamp in its place.
	var is_white := not is_dark and not thing.state.has(&"colour")
	for pool: MeshInstance3D in _pools:
		pool.visible = is_white and _lamps[_pools[pool]].transform.is_equal_approx(_hung[_pools[pool]])
