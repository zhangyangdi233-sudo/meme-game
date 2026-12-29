extends RefCounted
## The game's elevator before a camera that measures light: its colours become the light that `BodyLens` turns back into the same colours. The hotel does the
## same with the car the player comes in (`HotelVisit`). (No class_name: whoever wants it preloads it.)

const Car = preload("res://scripts/world/elevator_car.gd")
const Lens = preload("res://scripts/world/body_lens.gd")
## The exposure (stops) at which the camera makes the car's own picture of it, and what falls out of its doors onto the floor before them.
const EXPOSURE := 3.3
const SPILL := 0.11
const SPILL_COLOR := Color(1.0, 0.86, 0.62)
## How dark the landing doors are once they are shut, and how far shut they are when that begins.
const LANDING_LIGHT := 0.30
const LANDING_FROM := 0.7
const SOFTER_DB := 9.0


## `car` stands in a building already (`ElevatorCar.stand_in_building`).
static func film(car: Car) -> void:
	var spill := car.get_node("ElevatorSpill") as SpotLight3D
	var balance := Lens.WHITE_BALANCE
	var cast := Color(SPILL_COLOR.srgb_to_linear())
	cast = Color(cast.r / balance.x, cast.g / balance.y, cast.b / balance.z)
	var most := maxf(cast.r, maxf(cast.g, cast.b))
	spill.light_specular = 1.0
	spill.light_cull_mask = 1
	spill.light_color = Color(cast.r / most, cast.g / most, cast.b / most).linear_to_srgb()
	var grade := PackedFloat32Array()
	for step in Car.GRADE_KNOTS:
		var shown := Color(1.0, 1.0, 1.0) * (Car.GRADE_REACH * step / (Car.GRADE_KNOTS - 1.0))
		grade.append(_light_for(shown.linear_to_srgb().r * 255.0) / pow(2.0, EXPOSURE))
	for node: Node in car.find_children("*", "MeshInstance3D", true, false):
		var material := (node as MeshInstance3D).material_override as ShaderMaterial
		if material != null:
			material.set_shader_parameter("grade", grade)
			material.set_shader_parameter("grade_in", Basis.IDENTITY)
			material.set_shader_parameter("grade_out", Basis.from_scale(Vector3.ONE / balance))


## Its bell and its doors are softer here than in the basement they were made for.
static func soften(car: Car) -> void:
	for sound: String in ["ElevatorDing", "ElevatorDoorSound"]:
		(car.get_node(sound) as AudioStreamPlayer3D).volume_db -= SOFTER_DB


## Once a frame: its light goes with its doors. A car that stands in a building may have none that falls out of it.
static func shine(car: Car) -> void:
	var spill := car.get_node_or_null("ElevatorSpill") as SpotLight3D
	if spill != null:
		spill.light_energy = SPILL * car.doors_open
	car.set_light_level(1.0 if car.holds_player() else lerpf(1.0, LANDING_LIGHT, smoothstep(LANDING_FROM, 1.0, 1.0 - car.doors_open)))


static func _light_for(code: float) -> float:
	var curve := Lens.CURVE
	if code <= curve[0].y:
		return curve[0].x * code / curve[0].y
	for index in curve.size() - 1:
		if code <= curve[index + 1].y:
			return exp(lerpf(log(curve[index].x), log(curve[index + 1].x), (code - curve[index].y) / (curve[index + 1].y - curve[index].y)))
	return curve[-1].x
