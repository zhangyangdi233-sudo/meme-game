extends Node3D
## One arm of Emida's. It is told where its fingers hold and in what way; the rest follows with weight: the wrist bends
## between the forearm and the way the fingers point, and every finger goes to its pose in its own time. The left arm is
## the right one mirrored. Nothing here is a recorded animation.

const ARM := "res://assets/words/hand.scn"
const SCALE := 1.50
const DIP_SHADER := preload("res://shaders/words_dip.gdshader")
## A light that is only for her skin has this as its cull mask.
const SKIN_LAYER := 2
const FINGERS := ["index", "middle", "ring", "little"]
## How the hand points (fingers, back of the hand) and holds its fingers in each thing it does; for the right hand.
const WAYS := {
	"rest": {"pose": "rest", "point": Vector3(-0.42, 0.78, -0.42), "back": Vector3(0.62, 0.52, 0.58)},
	"reach": {"pose": "reach", "point": Vector3(-0.80, 0.50, -0.34), "back": Vector3(0.44, 0.78, 0.44)},
	"grab": {"pose": "grab", "point": Vector3(-0.72, 0.64, -0.26), "back": Vector3(0.58, 0.72, 0.36)},
	"pinch": {"pose": "pinch", "point": Vector3(-0.66, 0.66, -0.36), "back": Vector3(0.54, 0.70, 0.46)},
	# By the corner, from below: what is torn stays to be seen.
	"tear": {"pose": "pinch", "point": Vector3(-0.42, 0.80, -0.42), "back": Vector3(0.62, 0.40, 0.68)},
	"flat": {"pose": "flat", "point": Vector3(-0.22, 0.94, -0.24), "back": Vector3(0.22, 0.24, 0.94)},
	# The fingers behind an edge, to lever it off.
	"hook": {"pose": "hook", "point": Vector3(-0.78, 0.44, -0.44), "back": Vector3(0.40, 0.86, 0.32)},
	# Straight into a glass, there round a word, and out with it.
	"dive": {"pose": "reach", "point": Vector3(-0.77, 0.25, -0.59), "back": Vector3(0.14, 0.80, 0.58)},
	"dive_grab": {"pose": "grab", "point": Vector3(-0.79, 0.23, -0.57), "back": Vector3(0.12, 0.81, 0.57)},
	"show": {"pose": "grab", "point": Vector3(-0.70, 0.46, -0.55), "back": Vector3(0.44, 0.66, 0.56)},
	# A sheet by its edge, the thumb before it and the fingers behind: `over` is where the thumb is from the fingers.
	"hold": {"pose": "pinch", "point": Vector3(-0.76, 0.65, 0.0), "over": Vector3(0.10, 0.06, 1.0)},
}

var way := "rest"
## Where the held place is, how fast it goes, and where the elbow is (in the arm's parent).
var at := Vector3.ZERO
var speed := Vector3.ZERO
var elbow := Vector3.ZERO
## 0..1: it shakes with effort. `idles`: the open fingers play a little.
var effort := 0.0
var idles := false
## Turned out of its way by this much, for a wrist that goes along with what it pulls.
var lean := Quaternion.IDENTITY

var _side := Vector3.ONE
var _arm: Node3D
var _bones: Skeleton3D
var _poses := {}
var _joints := {}
var _tips := {}
var _back := Vector3.BACK
var _pose := PackedFloat32Array()
var _dip: ShaderMaterial
var _turn := Quaternion.IDENTITY
var _age := 0.0


func _init(left := false) -> void:
	name = "LeftArm" if left else "RightArm"
	if left:
		_side = Vector3(-1.0, 1.0, 1.0)
		scale = _side


func _ready() -> void:
	_arm = (load(ARM) as PackedScene).instantiate() as Node3D
	add_child(_arm)
	_bones = _arm.get_node("Bones") as Skeleton3D
	for skin in _bones.find_children("*", "VisualInstance3D", true, false):
		(skin as VisualInstance3D).layers = 1 | SKIN_LAYER
	for index in _bones.get_bone_count():
		_joints[_bones.get_bone_name(index)] = _bones.get_bone_global_rest(index).origin
	for finger: String in _arm.get_meta(&"tips"):
		var tip: Array = _arm.get_meta(&"tips")[finger]
		_tips[finger] = Vector3(tip[0], tip[1], tip[2])
	var back: Array = _arm.get_meta(&"back")
	_back = Vector3(back[0], back[1], back[2])
	for name_of_pose: String in _arm.get_meta(&"poses"):
		_poses[name_of_pose] = _flat_pose(_arm.get_meta(&"poses")[name_of_pose])
	_pose = (_poses["rest"] as PackedFloat32Array).duplicate()


## It is there at once, as it comes into the picture.
func enter(place: Vector3, from_elbow: Vector3, in_way := "rest") -> void:
	at = place
	speed = Vector3.ZERO
	elbow = from_elbow
	way = in_way
	lean = Quaternion.IDENTITY
	effort = 0.0
	_pose = (_poses[WAYS[way]["pose"]] as PackedFloat32Array).duplicate()
	_turn = _wanted_turn()
	visible = true


## The plane z = 0 is a glass from now on, and what is behind it is seen as `look` says: the parameters of
## `words_dip.gdshader`. Empty: there is no glass.
func behind_glass(look: Dictionary) -> void:
	if not look.is_empty():
		if _dip == null:
			_dip = ShaderMaterial.new()
			_dip.shader = DIP_SHADER
		for what: String in look:
			_dip.set_shader_parameter(what, look[what])
	for skin in _bones.find_children("*", "GeometryInstance3D", true, false):
		(skin as GeometryInstance3D).material_overlay = _dip if not look.is_empty() else null


## One step towards `goal`, as stiff and as damped as asked.
func go(step: float, goal: Vector3, elbow_goal: Vector3, stiff: float, damp: float) -> void:
	_age += step
	speed += ((goal - at) * stiff - speed * damp) * step
	at += speed * step
	elbow = elbow.lerp(elbow_goal, 1.0 - exp(-step * 7.0))
	_pose_fingers(step)
	_stand(step)


func _wanted_turn() -> Quaternion:
	var point: Vector3 = (WAYS[way]["point"] as Vector3).normalized()
	if (WAYS[way] as Dictionary).has("over"):
		var over: Vector3 = (WAYS[way]["over"] as Vector3).normalized()
		point = (point - over * point.dot(over)).normalized()
		var across := (_tip("thumb") - (_tip("index") + _tip("middle")) * 0.5).normalized()
		var ahead := (Vector3.UP - across * across.y).normalized()
		return lean * (Basis(point.cross(over), point, over) * Basis(ahead.cross(across), ahead, across).transposed()).get_rotation_quaternion()
	var back: Vector3 = WAYS[way]["back"]
	back = (back - point * back.dot(point)).normalized()
	return lean * Basis(point.cross(back), point, back).get_rotation_quaternion()


func _flat_pose(pose: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for finger: String in FINGERS + ["thumb"]:
		for angle: Variant in pose[finger]:
			out.append(deg_to_rad(float(angle)))
	return out


func _pose_fingers(step: float) -> void:
	var goal: PackedFloat32Array = _poses[WAYS[way]["pose"]]
	var closing := way in ["grab", "pinch", "hold", "tear", "hook", "dive_grab", "show"]
	var quick := 30.0 if way in ["grab", "tear", "hook", "dive_grab"] else 13.0
	for index in _pose.size():
		var finger := mini(index / 3, 4)
		# The little finger leads when they close, the index finger when they open.
		var own := 1.0 + (0.10 * finger if closing else -0.11 * finger)
		var wish := goal[index]
		if idles and index % 3 != 2 and finger < 4:
			wish += 0.05 * sin(_age * 3.1 + finger * 0.9)
		if effort > 0.0:
			wish += 0.012 * effort * sin(_age * 37.0 + index)
		_pose[index] = lerpf(_pose[index], wish, 1.0 - exp(-step * quick * own))
	for finger in 4:
		var a := _pose[finger * 3]
		var b := _pose[finger * 3 + 1]
		var spread := _pose[finger * 3 + 2]
		_bend(FINGERS[finger] + "1", Quaternion(Vector3.BACK, -spread) * Quaternion(Vector3.RIGHT, -a))
		_bend(FINGERS[finger] + "2", Quaternion(Vector3.RIGHT, -b))
		_bend(FINGERS[finger] + "3", Quaternion(Vector3.RIGHT, -b * 0.3))
	var length: Vector3 = (_joints["thumb2"] - _joints["thumb1"]).normalized()
	var hinge: Vector3 = (_joints["thumb3"] - _joints["thumb2"]).cross(_back).normalized()
	_bend("thumb1", Quaternion(length, _pose[15]) * Quaternion(Vector3.BACK, _pose[12]) * Quaternion(Vector3.UP, _pose[14]))
	_bend("thumb2", Quaternion(hinge, _pose[13] * 0.55))
	_bend("thumb3", Quaternion(hinge, _pose[13]))


func _bend(bone: String, turn: Quaternion) -> void:
	_bones.set_bone_pose_rotation(_bones.find_bone(bone), turn)


## Where a fingertip is, from the wrist, as the fingers are now.
func _tip(finger: String) -> Vector3:
	var chain := Transform3D.IDENTITY
	for joint in ["1", "2", "3"]:
		var bone := _bones.find_bone(finger + joint)
		chain = chain * Transform3D(Basis(_bones.get_bone_pose_rotation(bone)), _bones.get_bone_rest(bone).origin)
	return chain * (_tips[finger] - (_joints[finger + "3"] as Vector3))


## The place between thumb and fingers where a thing is held; on the flat hand, the palm.
func _hold() -> Vector3:
	if way == "flat":
		return Vector3(-0.002, 0.052, -0.010)
	return (_tip("thumb") + (_tip("index") + _tip("middle")) * 0.5) * 0.5


func _stand(step: float) -> void:
	var fast := speed * _side
	var sway := Quaternion(Vector3.BACK, clampf(fast.x * -0.16, -0.35, 0.35)) * Quaternion(Vector3.RIGHT, clampf(fast.y * 0.14, -0.3, 0.3))
	_turn = _turn.slerp(sway * _wanted_turn(), 1.0 - exp(-step * 15.0))
	var hand := Basis(_turn)
	var wrist := at * _side - hand * _hold() * SCALE
	var forearm := (wrist - elbow * _side).normalized()
	# The wrist takes up to half a right angle; past that the forearm comes round.
	var bend := forearm.angle_to(hand.y)
	if bend > 1.0:
		forearm = forearm.slerp(hand.y, (bend - 1.0) / bend).normalized()
	var over := (hand.z - forearm * hand.z.dot(forearm)).normalized()
	var arm := Basis(forearm.cross(over), forearm, over)
	_arm.transform = Transform3D(arm.scaled(Vector3.ONE * SCALE), wrist)
	_bones.set_bone_pose_rotation(0, (arm.inverse() * hand).get_rotation_quaternion())
