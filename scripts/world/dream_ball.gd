class_name DreamBall
extends RigidBody3D
## The green ball lying in the light under the hole of the first room's ceiling, as big as a basketball. Whoever walks
## into it kicks it ahead of them, through the passage and out into the great hall; it bounces off everything that stands.
## The walker's own body never holds it up (`ignore`): a ball in a corner would stop them.

## It was hit or hit something, this hard (metres a second).
signal struck(speed: float)

const RADIUS := 0.121
## How much of its speed a bounce leaves it: on the lawn after its fall, and once it is kicked about.
const BOUNCE_FALLING := 0.56
const BOUNCE := 0.62
## How near a walker's middle comes to the ball's before they touch.
const REACH := 0.34 + RADIUS
const SPRING := 0.72
## After a kick it may roll back past the feet that kicked it.
const REST := 0.35
const QUIET := 0.40

## How much of a kick that goes roughly the right way is turned towards `aim`: with nothing but its feet a walker cannot
## take aim, and the ball would end in every corner.
const HELP := 0.75

## The broken edge of the ceiling it rolls off: solid for the ball alone.
const EDGE_LAYER := 4
## How the lawn holds on to a ball that only rolls on by itself, slower than this.
const LAWN_DRAG := 1.5
const ROLLING := 0.9
## How much of its way along the lawn leaves it each time it comes down.
const LAWN_KEEPS := 0.62

## Where the way on is, or nowhere (not finite).
var aim := Vector3.INF
## What the water does to it, in newtons.
var flow := Vector3.ZERO
## Nobody has kicked it yet: it only fell.
var untouched := true

var _was := Vector3.ZERO
var _since_kick := 10.0
## Its motion while the world is held: along and round, or nothing.
var _kept: Array[Vector3] = []


func _init() -> void:
	mass = 0.6
	linear_damp = 0.20
	angular_damp = 0.45
	var rubber := PhysicsMaterial.new()
	rubber.bounce = BOUNCE_FALLING
	rubber.friction = 0.8
	physics_material_override = rubber
	var ball := SphereShape3D.new()
	ball.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = ball
	add_child(collision)
	# Walkers look for the world on the first layer only.
	collision_layer = 2
	collision_mask = 1 | EDGE_LAYER
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 48
	mesh.rings = 24
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.0, 0.83, 0.06)
	skin.roughness = 0.28
	skin.metallic_specular = 0.6
	skin.clearcoat_enabled = true
	skin.clearcoat = 0.6
	skin.clearcoat_roughness = 0.18
	# So that it stays the one loud colour in here even in shade.
	skin.emission_enabled = true
	skin.emission = Color(0.0, 0.55, 0.03)
	skin.emission_energy_multiplier = 0.10
	mesh.material = skin
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)


func ignore(walker: PhysicsBody3D) -> void:
	add_collision_exception_with(walker)


## From now on it moves by itself.
func let_go(velocity: Vector3) -> void:
	freeze = false
	linear_velocity = velocity
	angular_velocity = Vector3.UP.cross(velocity) / RADIUS
	_was = velocity


## The world is held, or goes on: the ball stops in the air and falls on from there.
func hold(held: bool) -> void:
	if held and not freeze:
		_kept = [linear_velocity, angular_velocity]
		freeze = true
	elif not held and not _kept.is_empty():
		freeze = false
		linear_velocity = _kept[0]
		angular_velocity = _kept[1]
		_was = _kept[0]
		_kept.clear()


## A walker stands at `at` (their feet) and moves at `velocity`.
func touched_by(at: Vector3, velocity: Vector3) -> void:
	if freeze or _since_kick < REST or position.y > at.y + 1.2:
		return
	var to := Vector3(position.x - at.x, 0.0, position.z - at.z)
	var far := to.length()
	if far > REACH:
		return
	var way := to / far if far > 0.03 else Vector3(velocity.x, 0.0, velocity.z).normalized()
	var closing := (velocity - linear_velocity).dot(way)
	if closing < 0.12:
		return
	_since_kick = 0.0
	untouched = false
	physics_material_override.bounce = BOUNCE
	# Kicked hard, it must not pass through a thin wall. While it falls this would swallow most of its bounces.
	continuous_cd = true
	if aim.is_finite():
		var on := Vector3(aim.x - position.x, 0.0, aim.z - position.z).normalized()
		if way.dot(on) > 0.35:
			way = way.lerp(on, HELP).normalized()
	linear_velocity += way * closing * (1.0 + SPRING) + Vector3.UP * clampf(closing * 0.26, 0.0, 1.2)
	angular_velocity = Vector3.UP.cross(way) * linear_velocity.dot(way) / RADIUS


func _physics_process(delta: float) -> void:
	_since_kick += delta
	if freeze:
		return
	if flow != Vector3.ZERO:
		apply_central_force(flow)
	if untouched and position.y < RADIUS * 1.3 and linear_velocity.length() < ROLLING:
		apply_central_force(-linear_velocity * Vector3(1.0, 0.0, 1.0) * LAWN_DRAG * mass)
	var hit := (linear_velocity - _was).length()
	_was = linear_velocity
	if untouched and hit > QUIET and position.y < 1.0:
		linear_velocity *= Vector3(LAWN_KEEPS, 1.0, LAWN_KEEPS)
	if hit > QUIET:
		struck.emit(hit)
