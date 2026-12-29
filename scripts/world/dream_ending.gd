class_name DreamEnding
extends Node3D
## The way out of the last round as somebody walks it: the dream passage and its sound, and what the passage does to the body
## and the view of the player in it. The game's adapter walks its player here, and so does the passage's viewer; both ask
## the same four things every tick: how fast the feet go (`steer`), where the step led (`walked`), what is left of the
## player's own look (`own_look`) and what the camera sees (`view`). It holds no body and no camera of its own.
## Built ahead, it stands still and silent in the last round until `start`. The player comes in by an elevator that has
## ridden here with them (planner, 2026-12-16): shut, it waits until the dream stands round it, then chimes and opens, and
## the dream is heard from then on. Once they have walked out of it, it shuts behind them, goes dark and is gone.

## The player stands in the elevator: the way is walked to its end.
signal entered

const DreamPassageScript = preload("res://scripts/world/dream_passage.gd")
const DreamSoundScript = preload("res://scripts/world/dream_sound.gd")
const ElevatorCarScript = preload("res://scripts/world/elevator_car.gd")

## From the player's last step until the picture has gone black, until whoever owns this goes on to the title, and until
## nothing of the passage is heard any more and it takes itself away.
const DARK_SECONDS := 1.5
const TITLE_AFTER := 1.9
const GONE_AFTER := 3.0
## How fast the look straightens in the elevator (1/s), and how fast the feet still go on into it (m/s).
const STRAIGHTEN := 4.0
const LAST_STEP := 0.5
## The doorway of the elevator the player comes in by: behind the dream's own beginning, facing the white door. It lies
## outside the room that gathers later.
const ARRIVAL := Vector3(0.0, 0.0, 4.0)
## How far out of the doorway the player is when its doors begin to shut behind them, how long they take, and how long the
## light in it then takes to go out.
const ARRIVAL_LEFT := 0.9
const ARRIVAL_SHUT_SECONDS := 2.2
const ARRIVAL_DARK_SECONDS := 0.8
## The ride counts no more time than this for one frame: while the dream's first pictures are slow to come, the doors wait.
const ARRIVAL_STEP := 0.05

var passage: DreamPassage
var sound: DreamSound
## Seconds since the player has been in the elevator.
var ended := 0.0

var _walker: CharacterBody3D
## How steep a wall the walker slides along outside of here.
var _walker_slide := 0.0
var _over := false
var _paused := false
var _clock := 0.0
## The footfalls counted when the last one was heard; negative until the first tick, which hears none.
var _foot := -1
var _arrival: ElevatorCar
## Seconds since the player left that elevator behind them; negative while they have not.
var _arrival_left := -1.0
## How far the dream reaches the player through its doors.
var _reveal := 1.0
var _glow := 0.0
## The elevator the player walked into, once the game goes on in it instead of ending here.
var _onward: ElevatorCar


func build() -> void:
	passage = DreamPassageScript.new()
	add_child(passage)
	passage.build()
	passage.entered.connect(_on_entered)
	set_process(false)


## `walker` sets out: the music begins, and from now on time goes by. With `arriving`, the elevator they ride in, they
## stand in it and the music waits for its doors; the elevator is put in its place (`ARRIVAL`) and belongs to the dream.
func start(walker: CharacterBody3D, arriving: ElevatorCar = null) -> void:
	_walker = walker
	# The tree trunks are round: walking straight at one must still slide past it, at any angle.
	_walker_slide = walker.wall_min_slide_angle
	walker.wall_min_slide_angle = 0.0
	passage.meet(walker)
	sound = DreamSoundScript.new()
	add_child(sound)
	sound.build(passage)
	_glow = passage.environment.glow_intensity
	if arriving != null:
		_arrival = arriving
		_arrival.move_to(self, Transform3D(Basis(Vector3.UP, PI), ARRIVAL))
		_arrival.leave_building()
		_set_reveal(0.0)
	set_process(true)


## The dream does not end it but leads on to floor two: its hall goes dark round the player as they come up to the last elevator. To be said before they
## are in the hall.
func leads_on() -> void:
	passage.darkens = true


## Development seam: the first show is long over, and the walker stands a step before the second, which brings the last elevator.
func begin_late() -> void:
	passage.set_block_signals(true)
	passage.track_player(DreamPassageScript.START)
	passage.track_player(Vector3(0.0, 0.0, DreamPassageScript.LINE_ONE - 0.1))
	for tick in roundi((DreamPassageScript.SHOW_ONE + 1.0) * 10.0):
		passage.advance(0.1)
	passage.set_block_signals(false)
	sound.pretend(["gather", "room_whole", "away"])
	_walker.position = Vector3(0.0, 0.03, DreamPassageScript.LINE_TWO + 1.6)
	passage.track_player(_walker.position)


func start_position() -> Vector3:
	return passage.start_position()


func set_paused(paused: bool) -> void:
	_paused = paused
	passage.hold(paused)
	if _arrival != null:
		_arrival.set_paused(paused)


## Where the ride that brings the player stands (`ElevatorCar.ride`), or empty once its doors are open.
func arrival_ride() -> Dictionary:
	return _arrival.ride() if _arrival != null else {}


func is_over() -> bool:
	return _over


## In the full game the last elevator does not end it but goes on to floor two: answers the car the player stands in, whose
## doors and light are the caller's from now on. The dream stays before its doors, heard only as far as they are open,
## until the caller frees it.
func ride_on() -> ElevatorCar:
	_onward = passage.give_lift()
	return _onward


## The walker's speed along the floor, where `wanted` is what the player asks for.
func steer(wanted: Vector3) -> Vector3:
	if _paused:
		return Vector3.ZERO
	var staged := passage.staging()
	if staged["holds"]:
		return staged["carry"]
	if _over:
		return Vector3(0.0, 0.0, -LAST_STEP) * maxf(0.0, 1.0 - ended)
	return wanted


## The walker has moved; `contacts` counts the times a foot came down so far. Without `boards` the last elevator does not
## take them yet.
func walked(contacts: int, boards: bool = true) -> void:
	_walker.position = passage.clamp_to_playable(_walker.position)
	if _over:
		return
	passage.track_player(_walker.position, boards)
	if _arrival != null:
		_arrival.track_player(_walker.position)
	var first := _foot < 0
	if contacts == _foot:
		return
	_foot = contacts
	# The elevator's carpet neither splashes nor sounds.
	if first or (_arrival != null and _arrival.holds_player()):
		return
	passage.step_at(_walker.position)
	sound.step(passage.footing(_walker.position), _walker.position)


## The player's own look (x yaw, y pitch, degrees): a show hands it back where it left it, and in the elevator it turns
## to the back wall.
func own_look(look: Vector2, delta: float) -> Vector2:
	var staged := passage.staging()
	if float(staged["weight"]) >= 0.999:
		return Vector2(staged["yaw"], staged["pitch"])
	if _over:
		var pull := minf(1.0, delta * STRAIGHTEN)
		return Vector2(rad_to_deg(lerp_angle(deg_to_rad(look.x), 0.0, pull)), lerpf(look.y, 0.0, pull))
	return look


## What the camera sees for the player's own `look`: `yaw` and `pitch` with a show's hold laid over them, `fov`, and what
## lies over the view without trailing it: `shake_turn` (pitch, yaw, roll) and `shake_offset` (metres).
func view(look: Vector2) -> Dictionary:
	var staged := passage.staging()
	var weight := float(staged["weight"])
	var shake: Vector3 = staged["shake"]
	# A hand holds the camera: it breathes and never quite rests. Out of the still elevator it comes in with the doors.
	var breath := _reveal * Vector2(sin(_clock * 1.35) * 0.16 + sin(_clock * 0.53 + 1.0) * 0.14, sin(_clock * 0.47) * 0.20 + sin(_clock * 1.13 + 2.0) * 0.09)
	return {
		"yaw": lerpf(look.x, float(staged["yaw"]), weight),
		"pitch": lerpf(look.y, float(staged["pitch"]), weight),
		"fov": float(staged["fov"]),
		"shake_turn": Vector3(breath.x + shake.y * 14.0, breath.y + shake.x * 14.0, sin(_clock * 0.61) * 0.18 + shake.z),
		"shake_offset": Vector2(shake.x, shake.y + sin(_clock * 1.35) * 0.004 * _reveal),
	}


func _process(delta: float) -> void:
	if not _paused:
		_clock += delta
		passage.advance(delta)
		_advance_arrival(delta)
		if _over and _onward == null:
			ended += delta
		if _onward != null:
			sound.hear_through_doors(_onward.doors_open)
	if ended > TITLE_AFTER:
		passage.visible = false
	if _reveal > 0.0:
		sound.darkness = passage.darkness
		sound.advance(delta, _walker.position if is_instance_valid(_walker) else Vector3.ZERO, ended)
	if ended > GONE_AFTER:
		queue_free()


## Moves on the elevator the player comes in by: it arrives and opens, shuts behind them, goes dark, and is gone, at the
## latest when the dream's first show holds the view, which then looks the other way.
func _advance_arrival(delta: float) -> void:
	if _arrival == null:
		return
	if _arrival.ride_playing():
		_set_reveal(_arrival.doors_open if _arrival.advance(minf(delta, ARRIVAL_STEP)) else 1.0)
		return
	if _arrival_left < 0.0:
		if _arrival.holds_player() or not is_instance_valid(_walker) or (_walker.position - ARRIVAL).length() < ARRIVAL_LEFT:
			return
		_arrival.sound_doors()
	_arrival_left = maxf(_arrival_left, 0.0) + delta
	_arrival.set_doors_open(1.0 - smoothstep(0.0, ARRIVAL_SHUT_SECONDS, _arrival_left))
	var dark := _arrival_left - ARRIVAL_SHUT_SECONDS
	_arrival.set_light_level(1.0 - smoothstep(0.0, ARRIVAL_DARK_SECONDS, dark))
	if dark >= ARRIVAL_DARK_SECONDS or float(passage.staging()["weight"]) >= 0.999:
		_arrival.queue_free()
		_arrival = null


## How much of the dream reaches the player: its glow on the lens and, once there is any, its sound.
func _set_reveal(share: float) -> void:
	_reveal = share
	passage.environment.glow_intensity = _glow * share


func _on_entered() -> void:
	_over = true
	entered.emit()


func _exit_tree() -> void:
	if is_instance_valid(_walker):
		_walker.wall_min_slide_angle = _walker_slide
	_walker = null
