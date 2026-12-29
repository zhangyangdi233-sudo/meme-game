class_name ElevatorRideCrossing
extends Node3D
## The way from the dream to floor two. The player stands in the dream's elevator, turns round, and its doors shut before their own eyes; then the picture
## tears (`elevator_ride_tear.gd`), and from there on the car is seen as its own security camera takes it (`ElevatorRide` says what happens,
## `ElevatorRideView` shows it, `ElevatorRideSound` sounds it), until the player has taken that camera off its wall on floor two and carries it. The game's
## adapter walks its player across, and so does the ride's viewer.
## Before a level that films the player itself (`ElevatorRideLevel.is_filmed`) nothing is cut: the camera comes into the player's hand and clears up while they
## walk on (`elevator_ride_taking.gd`). Before any other the view changes at once when it comes off the wall. For a while the print of the hand is on its glass.
##
## Whoever owns it makes it some time before it is needed (`build` at once, or `make_ready` behind the running game), gives
## it the level that will stand before the doors (`arrive_at`), calls `begin` once the player stands in the car, and
## `advance` in every tick. Whoever comes back to a run that was left on the way or on floor two calls `go_on` instead. It
## holds no body of the player's: `place` is where they stand meanwhile, and
## `crossed` hands them back. From then on `advance` and `track` are still to be called until it is `over`: the camera comes into
## the player's hand, the print dries, and the doors shut behind them; and until then `steer` says how fast they walk, and
## `hands` how much their mouse counts. It hides the 3D view under its picture by itself and lays the picture over
## everything on the screen but what stands on a canvas layer above PICTURE_LAYER.
##
## What is to be read on the way (`ElevatorRide.tell`) is laid over the picture; its pages go by themselves (`reads_by_itself`), and sooner with a click, F or
## Enter.
##
## Its own place is floor two's doorway: the origin on the floor in the middle of it, x to the right, y up, into the
## floor along -z. The level before the doors has its origin there too.

## Nobody sees the level the player has left any more: the doors are shut, or the ride is skipped in this very tick. It may
## go. The car stands in floor two's doorway from now on.
signal sealed
## The doors have shut before the player's eyes, the picture has torn, and the security camera's is all there is to be seen from now on.
signal taken_over
## The camera has come off its wall on floor two and is the player's; a view that is cut is theirs from here on. `place` is where their feet are, and
## they look along its -z; `velocity` is how they go on (m/s), `wish` the keys they hold (x to the right, y ahead).
signal crossed(place: Transform3D, velocity: Vector3, wish: Vector2)

const CarScript := preload("res://scripts/world/elevator_car.gd")
const TextScript := preload("res://scripts/world/elevator_ride_text.gd")
const RideScript := preload("res://scripts/world/elevator_ride.gd")
const PageScript := preload("res://scripts/world/elevator_ride_page.gd")
const ViewScript := preload("res://scripts/world/elevator_ride_view.gd")
const SoundScript := preload("res://scripts/world/elevator_ride_sound.gd")
const GlassScript := preload("res://scripts/world/elevator_ride_glass.gd")
const KeysScript := preload("res://scripts/world/elevator_ride_keys.gd")
const TakingScript := preload("res://scripts/world/elevator_ride_taking.gd")
const TearScript := preload("res://scripts/world/elevator_ride_tear.gd")
const BodyLensScript := preload("res://scripts/world/body_lens.gd")

## The parts of the ride in which the doors stand open on floor two.
const ARRIVED: Array[StringName] = [&"arrival", &"comes_back", &"takes"]
## So far out of the doorway the camera has the car behind it (metres).
const OUT_OF_CAR := 0.12
## The car in floor two's doorway: its own +z, out of its doors, is the way into the floor.
const CAR_PLACE := Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3.ZERO)
## The picture lies over the game's own interface; while the ride is held it goes under it, for that is where the menus are.
## Whoever owns this lays nothing else over it then: neither its picture filter nor its dark corners (`riding`).
const PICTURE_LAYER := 2
const PICTURE_LAYER_HELD := 0
## After the doors have shut, the time until the level left behind goes: what sounded in it has stopped by then.
const SEALED_AFTER := 0.12
## So long into a black the level before the doors is put up, and drawn for the player's own eyes: the black is on the screen
## by then, and nobody sees the picture stumble.
const STANDS_AFTER := 0.1
## The longest step of time that is taken at once: when a level is built meanwhile, the ride waits instead of jumping.
const LONGEST_STEP := 0.05
## This long has the skip key to be held (seconds).
const SKIP_HOLD := 0.6
## The player stepped in and sees with their own eyes still: how long they take to turn round to the doors (seconds), how far behind the doorway they stand
## then (metres) and how fast they get there (m/s); when the doors begin to shut, how long that takes, and how long they look at the shut doors.
const TURNS := 1.5
const STANDS_BACK := 1.02
const STEPS_BACK := 0.9
const SHUTS_FROM := 0.85
const SHUTS := 2.05
const LOOKS_ON := 0.30
const LOOKS_AT := -3.0
## Once the camera is in their hand, whoever holds the keys down gets from the pace of its way to their own in this time (seconds).
const GETS_GOING := 0.6
## A page has been read this long after the last of it was written, or has changed (seconds).
const READS_FOR := 1.7
const TURNS_PAGE: Array[Key] = [KEY_F, KEY_ENTER, KEY_KP_ENTER]
## The doors shut behind them once they are LEFT_BEHIND metres away from the doorway. Nobody is shut in: until the doors
## have met they open again for whoever comes back nearer than COMES_BACK. How long the one and the other takes.
const LEFT_BEHIND := 1.6
const COMES_BACK := 1.35
const SHUT_SECONDS := 2.1
const OPEN_SECONDS := 1.0

## The next ride tells its story; and nobody has to turn its pages.
var tells := true
var reads_by_itself := true
var ride: ElevatorRide
var car: ElevatorCar
## Everything is made: the ride can be taken.
var built := false
## The level before the doors on floor two, once it stands there.
var outside: Node3D

var _view: ElevatorRideView
var _sound: ElevatorRideSound
var _glass: ElevatorRideGlass
var _keys: ElevatorRideKeys
var _text: TextScript
var _picture_layer: CanvasLayer
## The files asked for in the background that have not come in yet, the ride's own and those beside them, and what has
## come in, held until the level stands.
var _asked := false
var _own_files: Array[String] = []
var _other_files: Array[String] = []
var _here: Array[Resource] = []
var _tried := false
var _riding := false
var _paused := false
var _sealed_for := 0.0
var _is_sealed := false
var _given: Node3D
## The skip key has been seen up since the ride began: one that was already held down does not count.
var _skip_counts := false
var _skip_held := 0.0
var _skips := false
var _dark_view := false
## The player has left the doors behind; how far these have shut (0 to 1), and which way they are moving.
var _left := false
var _shut := 0.0
var _doors_go := 0
## How long the player has been in the car and still sees with their own eyes, below 0 when they do not; where they looked when they came in.
var _before_eyes := -1.0
## Where the player's feet are.
var _stands := Vector3.ZERO
var _came_looking := Vector2.ZERO
var _doors_heard := false
var _tear: TearScript
## The camera's way into the player's hand, while it is on it, and the way out of the car.
var _taking: TakingScript
var _ahead := Vector3.FORWARD
## How long the camera has been in the player's hand; it did not have to come there if the view was cut.
var _since_taken := INF


func _init() -> void:
	# In every frame it comes after whoever moves the player's camera.
	process_priority = 1000


## Loads behind the running game what the ride needs and, along with it, the files in `besides`: those of the level before
## the doors. To be called in every tick, with the same files, until it answers true: then the level can be made without a
## stumble. The ride itself may be taken as soon as it is `built`. A file of the level's that cannot be loaded is told of
## by the engine and not waited for; without one of the ride's own models it never answers true.
func make_ready(besides: PackedStringArray = PackedStringArray()) -> bool:
	if not _asked:
		_asked = true
		_own_files.assign(ViewScript.files() + SoundScript.files() + GlassScript.files() + KeysScript.files() + TextScript.files())
		_other_files.assign(besides)
		for path: String in _own_files + _other_files:
			ResourceLoader.load_threaded_request(path)
		return false
	var own_here := _take_in(_own_files)
	var others_here := _take_in(_other_files)
	if not _tried:
		if own_here:
			build()
		return false
	return built and others_here


## Loads and makes everything, and waits for what is still coming in. False when a model is missing; then the ride cannot be
## taken.
func build() -> bool:
	if _tried:
		return built
	_tried = true
	_view = ViewScript.new()
	_view.name = "ElevatorRideView"
	add_child(_view)
	if not _view.build():
		return false
	_sound = SoundScript.new()
	_sound.name = "ElevatorRideSound"
	add_child(_sound)
	_sound.build()
	_glass = GlassScript.new()
	_glass.name = "ElevatorRideGlass"
	add_child(_glass)
	_glass.build()
	_picture_layer = CanvasLayer.new()
	_picture_layer.name = "ElevatorRidePicture"
	_picture_layer.layer = PICTURE_LAYER
	_picture_layer.visible = false
	add_child(_picture_layer)
	_picture_layer.add_child(_view.screen)
	_tear = TearScript.new()
	_tear.build(_view)
	_picture_layer.add_child(_tear)
	_keys = KeysScript.new()
	_keys.name = "ElevatorRideKeys"
	_picture_layer.add_child(_keys)
	_keys.build()
	_text = TextScript.new()
	_text.name = "ElevatorRideText"
	_picture_layer.add_child(_text)
	_text.build()
	built = true
	_hold()
	return true


## Takes in those of the `paths` that have come, and strikes them off along with what never will. True once none is left.
func _take_in(paths: Array[String]) -> bool:
	for path: String in paths.duplicate():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		paths.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_here.append(ResourceLoader.load_threaded_get(path))
	return paths.is_empty()


## The player stands in `from`, an elevator with open doors, and looks along `looking` (yaw, pitch; degrees). They turn round, and its doors shut before
## their eyes; then it travels until the level that will stand before them is there (`arrive_at`).
func begin(from: ElevatorCar, looking: Vector2) -> void:
	_ride_in(from)
	if tells:
		ride.tell()
	_came_looking = looking
	_before_eyes = 0.0
	_skip_counts = false


## The player is in the car and still sees with their own eyes: `look` says where, and `steps` how they move meanwhile.
func before_own_eyes() -> bool:
	return _before_eyes >= 0.0


## Where they look (yaw, pitch; degrees): round to the doors, by the shorter way.
func own_look() -> Vector2:
	var doors := rad_to_deg(car.global_basis.get_euler().y) + 180.0
	var share := smoothstep(0.0, 1.0, _before_eyes / TURNS)
	return Vector2(_came_looking.x + wrapf(doors - _came_looking.x, -180.0, 180.0) * share, lerpf(_came_looking.y, LOOKS_AT, share))


## How fast they go (m/s) from `at`, to stand where both doors are in sight.
func steps(at: Vector3) -> Vector3:
	var way := car.global_transform * Vector3(0.0, 0.0, -STANDS_BACK) - at
	way.y = 0.0
	return (way * 3.0).limit_length(STEPS_BACK)


## One tick of it. The camera's picture comes up while it tears: by then the car is on its way.
func _shut_before_eyes(delta: float) -> void:
	_before_eyes += delta
	if _before_eyes >= SHUTS_FROM and not _doors_heard:
		_doors_heard = true
		car.sound_doors()
	car.set_doors_open(1.0 - smoothstep(SHUTS_FROM, SHUTS_FROM + SHUTS, _before_eyes))
	if _before_eyes < SHUTS_FROM + SHUTS + LOOKS_ON:
		return
	if not _picture_layer.visible:
		var stood := car.global_transform.affine_inverse() * _stands
		ride.stands(Vector2(stood.x, stood.z), 0.0)
		_view.enter(car)
		_view.screen.visible = false
		_picture_layer.visible = true
		_tear.begin(_view)
		_sound.play(&"torn", 1.0)
	ride.advance(delta, Vector2.ZERO)
	_view.show_ride(ride)
	if _tear.advance(delta, _view):
		return
	_before_eyes = -1.0
	_view.screen.visible = true
	_riding = true
	_set_dark(true)
	taken_over.emit()


## Goes on with a run in a car of the ride's own: the player is on the way in it, behind shut doors. Whoever has `arrived` before comes straight to floor
## two's as soon as the level that will stand there has been given; whoever broke the ride off takes it from there.
func go_on(arrived := true) -> void:
	var on_its_way := CarScript.new()
	add_child(on_its_way)
	on_its_way.build()
	on_its_way.light_floor(1)
	on_its_way.transform = CAR_PLACE
	_ride_in(on_its_way)
	if arrived:
		ride.be_on_the_way()
	else:
		if tells:
			ride.tell()
		ride.stands(Vector2(0.0, -STANDS_BACK), 0.0)
	_skips = arrived
	_show_picture()


func _ride_in(this: ElevatorCar) -> void:
	car = this
	ride = RideScript.new()
	ride.floor_ready = _given != null
	ride.sounded.connect(_sound.play)


func _show_picture() -> void:
	_view.enter(car)
	_riding = true
	_picture_layer.visible = true
	_set_dark(true)
	advance(0.0)
	_skip_counts = false


## Gives the one level that the doors open on. It has to be complete, for from now on nothing waits for it, and it goes when
## this node does. It may be given at any time, even before `begin`, and waits outside the tree until it is put before the
## doors in the ride's first black. From then on it runs, some fifteen seconds before anybody sees it: its sounds and its
## events have to wait for `crossed`, and its owner has to hold it when the game is held, for `set_paused` holds the ride
## only. The car stands in it as it stood in the basement: on a floor of its own, its light falling out of the doors, its
## colours made for the basement's picture.
func arrive_at(level: Node3D) -> void:
	if level == null or outside != null or _given != null:
		push_error("The ride to floor two takes one level, and once")
		return
	_given = level
	if ride != null:
		ride.floor_ready = true


func _stand_outside() -> void:
	outside = _given
	_given = null
	_here.clear()
	if outside.get_parent() == null:
		add_child(outside)
	car.stand_in_building()
	if outside is ElevatorRideLevel:
		(outside as ElevatorRideLevel).take_camera(get_viewport().get_camera_3d(), car)


## Whether the picture can stand still for a moment without anybody seeing it: it is black and nobody types there, or it is just being skipped.
func _may_hold() -> bool:
	if _skips:
		return true
	var page := ride.page
	return ride.black_for() > STANDS_AFTER and (page == null or page.since_complete > STANDS_AFTER or page.time < PageScript.BEGINS)


## One tick. `wish` is where the player wants to go (x to the right, y ahead, each -1 to 1); in the camera's picture that
## is towards its right and towards the doors. `skips` while the skip key is down.
func advance(delta: float, wish: Vector2 = Vector2.ZERO, skips: bool = false) -> void:
	if _paused or car == null:
		return
	var step := minf(delta, LONGEST_STEP)
	if _before_eyes >= 0.0:
		_shut_before_eyes(step)
		return
	if not _riding:
		_leave_car(step)
		return
	_skip_counts = _skip_counts or not skips
	_skip_held = _skip_held + step if skips and _skip_counts else 0.0
	_skips = _skips or _skip_held > SKIP_HOLD
	ride.advance(step, Vector2(-wish.x, wish.y))
	if reads_by_itself and ride.page != null and ride.page.still_for() > READS_FOR:
		ride.turn_page()
	if _skips and _given != null:
		# Whoever skips to a floor that is there does not wait for the doors: they are shut at once, not with the next picture,
		# so that what is heard through them has fallen silent before the last level goes.
		ride.doors = 0.0
		car.set_doors_open(0.0)
	_seal(step)
	if _is_sealed and _given != null and _may_hold():
		_stand_outside()
	elif outside is ElevatorRideLevel and _may_hold():
		(outside as ElevatorRideLevel).nobody_sees()
	if _skips and outside != null:
		_skips = false
		ride.skip()
	_view.show_ride(ride)
	_text.asks_to_turn = not reads_by_itself
	_text.show_now(ride.page, ride.day, ride.told_for)
	_keys.advance(step, ride.asks_for_keys() and wish == Vector2.ZERO)
	# The level is drawn for the player's own eyes ahead of time, under the picture: its first pictures are the slow ones.
	_set_dark(ride.black_for() <= STANDS_AFTER and not ride.part() in ARRIVED)
	if ride.finished:
		_cross(wish)


## A page is turned by a click anywhere, or by the key that takes things up.
func _input(event: InputEvent) -> void:
	if _paused or not _riding or ride.page == null:
		return
	var click := event as InputEventMouseButton
	var key := event as InputEventKey
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or (key != null and key.pressed and not key.echo and key.physical_keycode in TURNS_PAGE):
		ride.turn_page()
		get_viewport().set_input_as_handled()


## The security camera's picture is what is seen.
func riding() -> bool:
	return _riding


## The player sees for themselves: no ride is on, and no camera on its way into their hand any more.
func seen_by_player() -> bool:
	return not _riding and _taking == null


## The player has been handed back, the print has dried, the doors have shut behind them, and the security camera is gone: nothing is left to be done.
func over() -> bool:
	return car != null and not _riding and _view == null and not _glass.visible and car.doors_open <= 0.0


## How far the game's own picture filter bows the view (0 flat, 1 fully, `VhsOverlay.lens_bow`): the print on the glass is
## drawn under that filter, and has to stand still before the eyes all the same.
func look_through(bow: float) -> void:
	_glass.look_through(bow)


## Where the player's feet stand; they look along its -z.
func place() -> Transform3D:
	return _place(ride.x, ride.heading)


## How fast the player walks (m/s) who wants to walk at `wanted`: until the camera is in their hand they go on by themselves,
## and whoever holds the keys down then gets to their own pace little by little.
func steer(wanted: Vector3) -> Vector3:
	if _taking != null:
		return Vector3.ZERO if _paused else _taking.steer(wanted, _ahead)
	if _since_taken >= GETS_GOING or wanted.length() <= TakingScript.HURRY:
		return wanted
	return wanted.normalized() * lerpf(TakingScript.HURRY, wanted.length(), smoothstep(0.0, GETS_GOING, _since_taken))


## The same for a level that moves the player by itself: `wish` is what their keys want (x to the right, y ahead, each -1 to 1), `speed` how fast that is.
func leads_on(wish: Vector2, speed: float) -> Vector2:
	var goes := steer(Vector3(wish.x, 0.0, -wish.y).limit_length() * speed) if _taking == null else _taking.steer(Vector3(wish.x, 0.0, -wish.y) * speed, Vector3.FORWARD)
	return Vector2.ZERO if _paused else Vector2(goes.x, -goes.z) / speed


## How much the player's mouse counts, 0 to 1: nothing during the ride and while the camera comes off its wall, then more and more, and all of it shortly
## before the camera is wholly theirs (`HANDS` in elevator_ride_taking.gd).
func hands() -> float:
	if _taking == null:
		return 0.0 if _riding or _before_eyes >= 0.0 else 1.0
	return TakingScript.hands(_taking.time)


## Tells where the player is since they have crossed: the doors shut behind them, and open again if they come back in time.
func track(walker: Vector3) -> void:
	car.track_player(walker)
	_stands = walker
	if _before_eyes >= 0.0:
		return
	var at := to_local(walker)
	var away := Vector2(at.x, at.z).length() if at.z < 0.0 else 0.0
	if away > LEFT_BEHIND:
		_left = true
	elif away < COMES_BACK:
		_left = false


## Holds the ride, or lets it go on; one that is still being made is held as soon as it is there.
func set_paused(paused: bool) -> void:
	if paused == _paused:
		return
	_paused = paused
	if built:
		_hold()


func _hold() -> void:
	if _picture_layer != null:
		_picture_layer.layer = PICTURE_LAYER_HELD if _paused else PICTURE_LAYER
	_sound.set_paused(_paused)
	if car != null:
		car.set_paused(_paused)


func _exit_tree() -> void:
	_set_dark(false)


func _notification(what: int) -> void:
	# The level that waited for a ride that was never taken goes with it.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_given) and _given.get_parent() == null:
		_given.free()


## Once the doors are shut: the car leaves the level it stood in and stands in floor two's doorway, and the level may go.
func _seal(delta: float) -> void:
	if _is_sealed or not ride.sealed():
		return
	_sealed_for += delta
	if _sealed_for < SEALED_AFTER:
		return
	_is_sealed = true
	car.move_to(self, CAR_PLACE)
	car.close_joint()
	sealed.emit()


func _cross(wish: Vector2) -> void:
	_riding = false
	_set_dark(false)
	_keys.queue_free()
	_keys = null
	_glass.lay()
	car.lose_camera()
	# Under the camera he faces its corner; the way on is out of the doors.
	var out := _place(ride.x, 0.0)
	_ahead = -out.basis.z
	if _is_filmed():
		var here := global_transform.affine_inverse()
		_taking = TakingScript.new(here * car.global_transform * ride.camera_place(), (here * out).basis.get_euler().y, ride)
		_sound.play(&"comes_off", 1.0)
	else:
		_put_camera_away()
	crossed.emit(out, Vector3.ZERO, wish)
	if _taking == null:
		_tell_camera_has_come()


## Nobody looks at the security camera's picture again.
func _put_camera_away() -> void:
	_picture_layer.visible = false
	_view.leave()
	_sound.play(&"hum", 0.0)


## It is large in the graphics card's memory. Giving that back costs a frame, and that must not be the one in which the camera comes into the player's
## hand: it is done last, when the doors have shut and the print has dried.
func _give_camera_back() -> void:
	_picture_layer.queue_free()
	_picture_layer = null
	_view.queue_free()
	_view = null


## The level before the doors has the player's camera in its own hands.
func _is_filmed() -> bool:
	return outside is ElevatorRideLevel and (outside as ElevatorRideLevel).is_filmed()


## A frame, after the level has put the player's camera where they hold it.
func _process(_delta: float) -> void:
	if _paused or not _is_filmed():
		return
	if _taking != null:
		_carry()
	elif _riding and ride.part() in ARRIVED:
		# Behind the security camera's picture the player's camera looks from the same place already: whatever it is slow to draw
		# for the first time is behind it when the picture clears up, and it has got used to the light.
		_view.rehearse_letting_go()
		get_viewport().get_camera_3d().global_transform = car.global_transform * ride.camera_place()
		_see_as_at(0.0)


## The camera is on its way into the player's hand, which is where the level has put its own.
func _carry() -> void:
	var camera := get_viewport().get_camera_3d()
	var now := _taking.moment(Engine.get_physics_interpolation_fraction())
	var from := global_transform * _taking.view(now, global_transform.affine_inverse() * camera.global_transform)
	camera.global_transform = from
	_see_as_at(now)
	car.watch_from_inside(to_local(from.origin).z > -OUT_OF_CAR)
	_view.carry(ride, _taking, now, from)


## Gives the player's camera the lens of this moment of its way. It is the level's own (`BodyLens`); without one there is nothing to change.
func _see_as_at(time: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera.compositor == null:
		return
	var seen := get_viewport().get_visible_rect().size
	for effect in camera.compositor.compositor_effects:
		var lens := effect as BodyLensScript
		if lens != null:
			var has := TakingScript.lens(time, seen.x / maxf(seen.y, 1.0))
			lens.focal = has.x
			lens.bowing = has.y
			camera.fov = has.z


## The camera is in the player's hand.
func _has_it() -> void:
	_taking = null
	_since_taken = 0.0
	_see_as_at(TakingScript.SECONDS)
	_put_camera_away()
	_tell_camera_has_come()


func _tell_camera_has_come() -> void:
	if outside is ElevatorRideLevel:
		(outside as ElevatorRideLevel).camera_has_come()


## On floor two: the camera comes into the player's hand, the print dries, and the doors shut once the player has left them behind.
func _leave_car(delta: float) -> void:
	_since_taken += delta
	if _taking != null:
		var had := _taking.time
		_taking.advance(delta)
		ride.told_for += delta
		_text.show_now(null, ride.day, ride.told_for)
		if had < TakingScript.IN_HAND and _taking.time >= TakingScript.IN_HAND:
			_sound.play(&"grip", 1.0)
		_sound.play(&"hum", ride.hums() * (1.0 - TakingScript.cleared(_taking.time)))
		if _taking.over():
			_has_it()
	if _taking == null or _taking.time > TakingScript.PRINT_WAITS:
		_glass.advance(delta)
	if car.doors_open <= 0.0:
		if _view != null and _taking == null and not _glass.visible:
			_give_camera_back()
		return
	var before := _shut
	_shut = move_toward(_shut, 1.0 if _left else 0.0, delta / (SHUT_SECONDS if _left else OPEN_SECONDS))
	var goes := int(signf(_shut - before))
	if goes != 0:
		if goes != _doors_go:
			car.sound_doors()
		car.set_doors_open(1.0 - smoothstep(0.0, 1.0, _shut))
		if car.doors_open <= 0.0:
			car.stay_shut()
	_doors_go = goes


func _place(x: float, heading: float) -> Transform3D:
	return car.global_transform * Transform3D(Basis(Vector3.UP, PI + deg_to_rad(heading)), Vector3(x, 0.0, ride.z))


## Under the picture nothing need be drawn for the player's own eyes.
func _set_dark(dark: bool) -> void:
	if dark == _dark_view:
		return
	_dark_view = dark
	get_viewport().disable_3d = dark
