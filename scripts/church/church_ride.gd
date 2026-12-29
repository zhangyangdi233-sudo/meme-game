extends Node3D
## How the player comes to the church (`church_floor.gd`): the last lift of the floor before has shut with them in it, goes, stands still, and opens on nothing;
## then there is a sky, and an island under it. They see all of it through the camera they came with.
##
## Whoever owns the floor before hands the player over once the lift's doors are shut (`begin`) and lets this read the church then (`read`): that takes a
## small part of the ride. From then on this moves them (`lead`): on the lift's floor they walk, in the water they wade. Behind its shut doors the lift, with
## whoever is in it, is put before the church, which stands where the world begins (its light was made for that place). Whatever else stands there holds
## nobody up; to be seen it is not either, that is for its owner to do. (No class_name: whoever wants it preloads it.)

const Church = preload("res://scripts/church/church_floor.gd")
const Mirror = preload("res://scripts/church/water_mirror.gd")
const FilmedCar = preload("res://scripts/world/film_floors/film_car.gd")
const Blur = preload("res://scripts/world/motion_blur.gd")
const OneFile = preload("res://scripts/world/one_file.gd")
const Guard = preload("res://scripts/world/upload_guard.gd")
const SteadyPace = preload("res://scripts/world/steady_pace.gd")

## A step on a firm floor, for whoever heard the player's steps until now. In the water it is the church that lets them be heard.
signal stepped(weight: float, running: float)

## The lift goes for so long at least (seconds), its doors take this long, and the sky comes on so long after they have opened so far.
const RIDES := 6.5
const DOORS := 2.6
const OPEN_ENOUGH := 0.55
const STAYS_DARK := 1.0
## How loud it hums: everything on the floor before is softer than the basement it was made for.
const HUMS := 0.45
## The hum goes down before it stands still, and the lamp before that, to so little: the player's eyes are used to the dark by then.
const SLOWS := 1.2
const LAMP_GOES := Vector2(3.4, 5.8)
const LAMP_LEFT := 0.06
## Walking on a floor and with the water up to the knees (m/s), both also in a hurry, and how soon the legs do what they are told (1/s).
const WALKS := Vector2(2.3, 3.4)
const WADES := Vector2(1.33, 1.9)
const LEGS := Vector2(7.0, 3.2)
## How far down and up the player can look (radians).
const LOOKS := Vector2(-1.18, 1.25)
const GIRTH := 0.27
const TALL := 1.7
const FALLS := 9.8
## Once the player has waded so far from it the lift shuts, and then there is none (metres, seconds).
const LEFT_ALONE := 3.6
const GOES_OUT := 1.6
const FAR := 160.0
## The physics layer of what holds the player up here. Nothing else in the game is on it.
const SOLID := 1 << 19
## Behind the shut doors the church is drawn part by part, one every so many seconds: all of it at once would hold the picture for a moment. The spring
## comes last, at this moment of its outbreak, and is put away again before the doors open.
const PART_EVERY := 0.22
const SPRING_TRIED := 1.0
## How the player starts when it breaks out.
const STARTLES := 0.8
## The lift's own axes in the church's: its doors look at it.
const BEFORE_CHURCH := Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0)), Church.DOORS_AT)

var church: Church
var car: ElevatorCar
var body: CharacterBody3D
## Seconds since the player was handed over; below 0 before.
var since := -1.0
## How far the lift's doors are open, and how much of it has gone out for good (seconds).
var doors := 0.0
var out := 0.0
## What keeps the walk smooth. The floor before hands its own over: how fast this computer is, it has found out by then.
var pace := SteadyPace.new()
## The player has brought the three monkeys from the floor before: something lies on the altar for them.
var earned := false

var _reading: OneFile
var _filming: BodyCamera
var _there := false
var _unseen: Array[MeshInstance3D] = []
var _lit_in := INF
var _next_part := 0.0
var _opens := false
var _shuts := false
var _speed := Vector3.ZERO
## How deep the player stands in the water, 1 up to the knees.
var _deep := 0.0
## Where the player looks as they mean it (radians), and how far the lift has turned them since.
var _look := Vector2.ZERO
var _turn := 0.0
var _paused := false
var _car_solids: Array[CollisionObject3D] = []


static func is_here() -> bool:
	return Church.is_here()


func _init() -> void:
	name = "ChurchRide"
	top_level = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		forget()


## The church is read on a thread. Not beside something else that is being read: whoever hands pages to the graphics card counts what goes wrong for everybody.
func read() -> void:
	if church != null or not is_here():
		return
	church = Church.new()
	church.name = "Church"
	_reading = OneFile.new(church.load_level)


func is_read() -> bool:
	if _reading != null and _reading.is_over():
		_reading = null
	return church != null and _reading == null


## A church that was read, or is being read, and never stood anywhere.
func forget() -> void:
	if _reading != null:
		Guard.hurry = true
		_reading.wait()
		Guard.hurry = false
		_reading = null
	if is_instance_valid(church) and church.get_parent() == null:
		church.free()
	church = null


## The doors of `lift` are shut and the player stands in it, with their feet there, looking there (`look`), through this camera.
func begin(lift: ElevatorCar, feet: Vector3, yaw: float, pitch: float, filming: BodyCamera, camera: Camera3D) -> void:
	since = 0.0
	car = lift
	car.hum(HUMS)
	_filming = filming
	for heard in _filming.stepped.get_connections():
		_filming.stepped.disconnect(heard.callable)
		stepped.connect(heard.callable)
	_filming.stepped.connect(_on_stepped)
	look(yaw, pitch)
	body = CharacterBody3D.new()
	body.name = "Wader"
	body.collision_layer = 0
	body.collision_mask = SOLID
	body.floor_max_angle = deg_to_rad(50.0)
	body.floor_snap_length = 0.4
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = GIRTH
	capsule.height = TALL
	shape.shape = capsule
	shape.position.y = TALL * 0.5
	body.add_child(shape)
	add_child(body)
	car.lay_floor()
	for solid: CollisionObject3D in car.find_children("*", "CollisionObject3D", true, false):
		_car_solids.append(solid)
	# The lift is put before the place where the church will stand, and everything in it with it.
	var by := global_transform * BEFORE_CHURCH * car.global_transform.affine_inverse()
	car.move_to(self, BEFORE_CHURCH)
	_turn = by.basis.get_euler().y
	body.global_position = by * feet
	_filming.carry(by)
	Blur.cuts += 1
	_track(car.to_global(Vector3(0.0, 0.0, 0.5)))
	_track(body.global_position)
	if camera != null:
		camera.far = FAR


## Where the player looks (radians), as if the lift had never turned them.
func look(yaw: float, pitch: float) -> void:
	_look = Vector2(yaw, pitch)


## They turn by so much.
func look_by(yaw_by: float, pitch_by: float) -> void:
	look(_look.x + yaw_by, clampf(_look.y + pitch_by, LOOKS.x, LOOKS.y))


## One tick of their own walk: `wish` is where they want to go (x to the right, y ahead, each -1 to 1). Says where their feet are, looking along its -z.
func lead(delta: float, wish: Vector2, runs: bool) -> Transform3D:
	if not _paused:
		_walk(delta, wish, runs)
	return Transform3D(Basis(Vector3.UP, yaw()), body.global_position)


func yaw() -> float:
	return _look.x + _turn


func is_in_lift() -> bool:
	return car != null and car.holds_player()


func set_paused(paused: bool) -> void:
	_paused = paused
	if car != null:
		car.set_paused(paused)
	if _opens:
		church.set_paused(paused)


func _process(delta: float) -> void:
	if since < 0.0 or _paused:
		return
	since += delta
	_ride(delta)
	_filming.follow(rad_to_deg(yaw()), rad_to_deg(_look.y), delta)
	_track(body.global_position)
	FilmedCar.shine(car)
	car.set_light_level(lerpf(1.0, LAMP_LEFT, smoothstep(LAMP_GOES.x, LAMP_GOES.y, since)) * (1.0 - out / GOES_OUT))
	# Behind the shut doors everything is only being loaded: how long that takes says nothing about the walk.
	var view := get_viewport()
	pace.keep(view, clampf(BodyCamera.LINES / maxf(SteadyPace.picture_of(view).y, 1.0), 0.5, 1.0), delta if _opens else 0.0)


## The lift knows where the player is. It is solid for them alone, as the church is.
func _track(at: Vector3) -> void:
	car.track_player(at)
	for solid in _car_solids:
		if solid.collision_layer != 0:
			solid.collision_layer = SOLID


func _ride(delta: float) -> void:
	if church == null:
		return																					# this copy of the game has none: the lift goes on and on
	if not _there and is_read() and since > 0.3:
		_put_church_up()
	if not _there:
		return
	if not _unseen.is_empty() and since > _next_part:
		_unseen.pop_front().visible = true
		_next_part = since + PART_EVERY
		if _unseen.is_empty():
			church.spring.begin()
			church.spring.advance(SPRING_TRIED)
	if not _opens and since > RIDES and _unseen.is_empty():
		_opens = true
		car.ding()
		car.sound_doors()
	car.hum(HUMS * (1.0 - smoothstep(RIDES - SLOWS, RIDES, since)))
	if _opens and not _shuts:
		if doors == 0.0:
			church.spring.stop()
			church.set_paused(false)
		doors = minf(1.0, doors + delta / DOORS)
		if doors >= OPEN_ENOUGH and _lit_in == INF:
			_lit_in = STAYS_DARK
		if doors >= 1.0 and not car.holds_player() and _from_doors() > LEFT_ALONE:
			_shuts = true
			car.sound_doors()
	elif _shuts and doors > 0.0:
		doors = maxf(0.0, doors - delta / DOORS)
	elif _shuts and out < GOES_OUT:
		out = minf(GOES_OUT, out + delta)
		if out >= GOES_OUT:
			car.visible = false
	car.set_doors_open(smoothstep(0.0, 1.0, doors))
	if _lit_in < INF and church.lit == 0.0:
		_lit_in -= delta
		if _lit_in <= 0.0:
			church.let_light_in()


func _put_church_up() -> void:
	_there = true
	add_child(church)
	church.place()
	for solid: CollisionObject3D in church.find_children("*", "CollisionObject3D", true, false):
		solid.collision_layer = SOLID
	church.begin_anew()
	church.item.visible = earned
	church.set_paused(true)
	church.spring_broke.connect(_filming.shake.strike.bind(STARTLES))
	for part: Node in church.get_children():
		if part is MeshInstance3D:
			_unseen.append(part)
			part.visible = false
	# The water shows the lift standing in it.
	for part: Node in car.find_children("*", "VisualInstance3D", true, false):
		if part is GeometryInstance3D:
			(part as VisualInstance3D).layers |= 1 << (Mirror.LAYER - 1)


func _from_doors() -> float:
	var at := to_local(body.global_position) - Church.DOORS_AT
	return Vector2(at.x, at.z).length()


func _on_stepped(weight: float, running: float) -> void:
	if _deep <= 0.0:
		stepped.emit(weight, running)


## On a floor the player walks, in the water they wade: slower, and slow to begin and to end.
func _walk(delta: float, wish: Vector2, runs: bool) -> void:
	_deep = church.depth_at(church.to_local(body.global_position)) / (Church.WATER - Church.GROUND) if _there else 0.0
	var paces := WALKS.lerp(WADES, _deep)
	var wanted := Basis(Vector3.UP, yaw()) * Vector3(wish.x, 0.0, -wish.y).limit_length() * (paces.y if runs else paces.x)
	_speed = _speed.lerp(wanted, 1.0 - exp(-lerpf(LEGS.x, LEGS.y, _deep) * delta))
	body.velocity = Vector3(_speed.x, body.velocity.y - FALLS * delta, _speed.z)
	body.move_and_slide()
	_filming.moved(body.global_position, body.is_on_floor(), delta)
	if _opens:
		church.walked(body.global_position, body.is_on_floor(), delta)
