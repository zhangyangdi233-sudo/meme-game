extends Node
class_name RealitySceneAdapter
## 3D reality floor, player locomotion, and proximity interaction for the main scene adapter.
## Crosses the host seam with nearby / interaction outcomes and pose. Host sends snapshot intents.
## Chapter one's opening and basement are a chapter stage built here instead of a tower floor; the tower street is
## built when the deps carry no chapter progress or a tower one. The basement's CRT is a `terminal` outcome: entering
## it pushes the view in to its glass (`view_position` on the look pose) and leaving gives the look back. The phone
## lying on the basement's table while nobody owns it is a `phone` outcome; picking it up takes it off the table.
## An object a basement round has made its exit is an `exit` outcome in reach of any of its places; leaving by it plays
## the one exit transition every object shares (the view pushes in to it while the host darkens the screen), and only
## then is the next round built. The round's one-shot events (#114) run on a clock this adapter holds while the world
## is held: the phone up, settings open or the window out of focus (`set_paused`), the CRT entered or a transition
## playing. The wall switch is a `switch` outcome while an event it can end goes on. Round one's CRT focus cinematic
## (a Room event) is a `crt_focus` outcome while it plays: no walking, its line advanced by `advance_crt_focus`, and the
## look pose turns to the CRT with a narrower `fov` and, while the room is isolated, the CRT's `cull_mask`.
## The opening's white door opens by itself on an elevator; `ride_elevator` starts its ride, an `elevator` outcome until
## it arrives. The last round's exit door leads to one too: leaving by that door from inside it rides on into the dream. The player keeps walking and looking in the car, except while the look is held on the place where the
## hidden floor's button comes up (`interaction_active`), when the pose's view goes to it.
## The passage that leads out of the basement for good is no chapter stage but the dream (`DreamEnding`): it steers the player
## and the look while its shows play. In the demo the player stepping into its elevator is an `ending` outcome until the
## screen has gone black. In the full version that elevator goes on to floor two (`ElevatorRideCrossing`): an `elevator`
## outcome while it rides, seen from its security camera; from the threshold on the player walks there (`past_dream`), and
## the world is theirs again.

const RealityFloorGeneratorScript = preload("res://scripts/reality_floor_generator.gd")
const FloorComposerScript = preload("res://scripts/game/floor_composer.gd")
const MemeGameStateScript = preload("res://scripts/meme_game_state.gd")
const UiPaletteScript = preload("res://scripts/ui/ui_palette.gd")
const ChapterOneProgressScript = preload("res://scripts/game/chapter_one_progress.gd")
const ChapterOneStageScript = preload("res://scripts/world/chapter_one_stage.gd")
const CarpetFootstepsScript = preload("res://scripts/world/carpet_footsteps.gd")
const WalkSwayScript = preload("res://scripts/world/walk_sway.gd")
const DreamEndingScript = preload("res://scripts/world/dream_ending.gd")
const ElevatorRideCrossingScript = preload("res://scripts/world/elevator_ride_crossing.gd")
const ElevatorRideStandInScript = preload("res://scripts/world/elevator_ride_stand_in.gd")
const HotelVisitScript = preload("res://scripts/world/hotel_visit.gd")
const FloorTwoWayScript = preload("res://scripts/world/floor_two/floor_two_way.gd")
const WordLevelScript = preload("res://scripts/words/word_level.gd")
const GameEventBusScript = preload("res://scripts/ui/game_event_bus.gd")
const GameEventsScript = preload("res://scripts/game_events.gd")

## What `_built_stage` says while the dream is built.
const DREAM_STAGE := "dream"

const MOVE_SPEED := 3.3
const SPRINT_MULTIPLIER := 1.85
const ACCELERATION := 14.0
const INTERACTION_DISTANCE := 2.25
const FALL_RECOVERY_Y := -3.0
const SAFE_INSET := 1.2
## Chapter rooms are small; the opening's bounds already sit inside its ground.
const CHAPTER_SAFE_INSET := 0.35
## Opening the white door: it swings for the first seconds while the player is walked through, then the stage changes.
const DOOR_TRANSITION_SECONDS := 2.4
## Where the walk through the white door ends, past the door center.
const DOOR_WALK_THROUGH := Vector3(0.0, 0.0, -0.8)
## How far from the CRT's reach point the player may stand for it to answer.
const TERMINAL_REACH_RADIUS := 0.9
## The pushed-in view fills this share of the main camera's height with the CRT's glass.
const TERMINAL_VIEW_FILL := 0.72
const TERMINAL_VIEW_FOV := 58.0
## Round one's CRT focus cinematic narrows the view to this, as the old one did.
const CRT_FOCUS_FOV := 34.0
## How far from the phone on the table the player may stand for it to answer.
const PHONE_REACH_RADIUS := 1.1
## How far from one of an exit object's places the player may stand for it to answer.
const EXIT_REACH_RADIUS := 1.0
## How far from the wall switch's reach point the player may stand to press it.
const SWITCH_REACH_RADIUS := 0.9
## The portal held up to something solid: the other world begins this far short of it (never nearer the eye than the
## minimum), and a body counts as walked in once its middle is this far short of it (the player's body stops 0.34 m
## short of a wall), but never without a first step.
const PORTAL_WALL_GAP := 0.12
const PORTAL_NEAR_MIN := 0.3
const PORTAL_BODY_REACH := 0.40
const PORTAL_ENTER_MIN := 0.08
## Leaving by an exit: the view pushes in toward the object over the whole transition; the host darkens the screen as
## it ends, then the next round is built.
const EXIT_TRANSITION_SECONDS := 1.8
## How much of the way from the eye to the object the view pushes in.
const EXIT_PUSH_SHARE := 0.6
## The eye above the player's feet; the host's camera stands here in first person.
const EYE_HEIGHT := 1.56
## Within this horizontal distance an exit object counts as straight overhead or underfoot.
const EXIT_OVERHEAD_REACH := 0.3
## How far above or below one of an exit object's places the player may stand (the stairs have places on their steps).
const EXIT_REACH_HEIGHT := 0.8
## How far above or below a chapter stage's actor the player may stand: the NPC behind the door under the landing is
## out of reach from the landing above it.
const ACTOR_REACH_HEIGHT := 0.8
const MIN_PITCH := -68.0
const MAX_PITCH := 72.0
## Out of the last elevator, on floor two, the player looks this far down (degrees).
const FLOOR_TWO_PITCH := -2.0

signal nearby_targets_changed()
## The player was carried on with everything round them (the elevator reached the next level's floor): the view follows
## by `by`, so nothing moves on screen.
signal view_carried(by: Transform3D)
## What the player sees has changed: in one cut from their own eyes to the elevator's security camera, or back
## (`on_security_camera`); a floor two that films them (`sight_is_filmed`) has no cut there, the camera moves.
signal sight_cut()

## The player has come out of the elevator on floor two; and has gone from there by its exit: what comes after it takes them on.
signal floor_two_reached()
signal floor_two_left()

var player: CharacterBody3D
var floor: RealityFloorGenerator
var yaw := 0.0
var pitch := 0.0
var nearby_actor: Area3D
var nearby_item: Area3D
var active_actor: Area3D

var _built_floor := 0
var _built_day := 0
var _last_safe_position := Vector3.ZERO
var _host: Node3D
var _interaction_active := false
var _gaze_before_interaction: Dictionary = {}
var _chapter_stage: ChapterOneStage
var _ending: DreamEnding
## The basement carpet's footsteps. The adapter owns them because the player body and the stage kind live here.
var _footsteps: CarpetFootstepsScript
var _walk_sway := WalkSwayScript.new()
## The chapter phase the stage was built for; empty while the tower street is built.
var _built_stage := ""
## The basement round the stage was built for; zero outside the basement.
var _built_round := 0
var _nearby_terminal := false
var _nearby_phone := false
## The events the wall switch in reach would end, or empty when it is out of reach or would do nothing.
var _nearby_switch: Array = []
## The exit object in reach and the place of it nearest the player, or empty.
var _nearby_exit := ""
var _nearby_exit_focus := Vector3.ZERO
## Seconds into leaving by an exit, or a negative value when no exit transition plays.
var _exit_time := -1.0
var _exit_object := ""
var _exit_eye := Vector3.ZERO
var _exit_focus := Vector3.ZERO
var _exit_from_look := Vector2.ZERO
var _exit_to_look := Vector2.ZERO
var _terminal_active := false
## Seconds into opening the white door, or a negative value when no door is opening.
var _door_time := -1.0
var _door_from := Vector3.ZERO
var _paused := false
## The full version only: the ride from the dream's elevator to floor two and what stands before its doors there, both made
## while the player walks the dream; and floor two while it is still being read and may not stand anywhere yet.
var _crossing: ElevatorRideCrossing
var _floor_two: ElevatorRideLevel
var _floor_two_comes: ElevatorRideLevel
## The player has stepped into that elevator: it takes them to floor two, and that is where they are from then on.
var _rides_on := false


func attach_to(host: Node3D) -> void:
	_host = host
	name = "RealitySceneAdapterHost"
	host.add_child(self)


func build_world_nodes() -> void:
	if _host == null:
		return
	player = CharacterBody3D.new()
	player.name = "RealityPlayer"
	player.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	player.collision_layer = 1
	player.collision_mask = 1
	_host.add_child(player)
	var player_collision := CollisionShape3D.new()
	player_collision.name = "PlayerCollision"
	var player_capsule := CapsuleShape3D.new()
	player_capsule.radius = 0.34
	player_capsule.height = 1.72
	player_collision.shape = player_capsule
	player_collision.position.y = 0.88
	player.add_child(player_collision)
	# The adapter outlives a world rebuild, so the footsteps of the world before go first: one would pile up per run.
	if _footsteps != null and is_instance_valid(_footsteps):
		remove_child(_footsteps)
		_footsteps.free()
	# The stride follows the speeds this player really has.
	_footsteps = CarpetFootstepsScript.new()
	_footsteps.walk_speed = MOVE_SPEED
	_footsteps.sprint_speed = MOVE_SPEED * SPRINT_MULTIPLIER
	add_child(_footsteps)
	_walk_sway.walk_speed = MOVE_SPEED
	_walk_sway.sprint_speed = MOVE_SPEED * SPRINT_MULTIPLIER
	_walk_sway.reset()

	_clear_crossing()
	floor =RealityFloorGeneratorScript.new()
	floor.name = "RealityFloor"
	_host.add_child(floor)


func reset_session_state() -> void:
	_built_floor = 0
	_built_day = 0
	_built_stage = ""
	_door_time = -1.0
	_exit_time = -1.0
	if _footsteps != null:
		_footsteps.reset()
	_walk_sway.reset()
	if floor != null:
		yaw = floor.start_yaw_degrees()
	pitch = 0.0
	clear_nearby_targets()
	_drop_interaction(false)


func clear_nearby_targets() -> void:
	nearby_actor = null
	nearby_item = null
	_nearby_terminal = false
	_nearby_phone = false
	_nearby_switch = []
	_nearby_exit = ""


func rebuild_floor(deps: Dictionary) -> void:
	if floor == null:
		return
	var stage_phase := _chapter_stage_phase(deps)
	if stage_phase in [DREAM_STAGE, ChapterOneProgressScript.PHASE_FLOOR_TWO]:
		if ChapterOneProgressScript.demo_ended(_chapter_progress(deps)) or not bool(deps.get("in_run", true)):
			_build_nothing(stage_phase)
		elif stage_phase == DREAM_STAGE:
			_build_ending()
		else:
			_go_on_to_floor_two(ChapterOneProgressScript.has_arrived(_chapter_progress(deps)))
		return
	if not stage_phase.is_empty():
		_build_chapter_stage(stage_phase, deps)
		return
	_clear_ending()
	_clear_crossing()
	if _chapter_stage != null:
		_clear_chapter_stage()
		floor.visible = _street_shown()
	var progress: Dictionary = deps.get("day_progress", {})
	var tower_floor := clampi(int(progress.get("tower_floor", 1)), 1, MemeGameStateScript.MAX_TOWER_FLOOR)
	var day_number := int(progress.get("day", 1))
	var load_texture: Callable = deps.get("load_texture", Callable())
	var npc_character_paths: Array = deps.get("npc_character_paths", [])
	var npc_textures: Array[Texture2D] = []
	for texture_path in npc_character_paths:
		var texture := _load_texture(load_texture, str(texture_path))
		if texture != null:
			npc_textures.append(texture)
	var key_npc_texture: Texture2D = null
	if not npc_textures.is_empty():
		key_npc_texture = npc_textures[posmod(tower_floor - 1, npc_textures.size())]
	var actor_textures := {
		"key_npc": key_npc_texture,
		"npcs": npc_textures,
		"doll": _load_texture(load_texture, str(deps.get("guide_doll_path", ""))),
	}
	var composed: Dictionary = FloorComposerScript.compose(deps)
	floor.rebuild(
		tower_floor,
		deps.get("palette", {}),
		actor_textures,
		day_number,
		bool(deps.get("cover_watcher_seen", false)),
		composed.get("items", []),
		composed.get("people", []),
		composed.get("display_names", {}),
		composed.get("events", []),
		composed.get("layout", {}),
	)
	sync_world_state(deps)
	floor.sync_collected_items(_string_ids(deps.get("collected_world_item_ids", [])))
	_built_floor = tower_floor
	_built_day = day_number
	clear_nearby_targets()
	_drop_interaction(false)
	if player != null:
		_last_safe_position = floor.start_position()
		player.position = _last_safe_position
		player.velocity = Vector3.ZERO
	yaw = 0.0
	pitch = 0.0


func ensure_floor_current(deps: Dictionary) -> void:
	if floor == null:
		return
	# The passage stays built while the player walks into its light, and a round while the player leaves it by an exit;
	# the next stage follows once that has ended. Floor two comes with the ride there.
	if _door_time >= 0.0 or _exit_time >= 0.0 or _leaving_dream() or _rides_on:
		return
	var stage_phase := _chapter_stage_phase(deps)
	# Each basement round is built afresh: walking out of one starts the next at the top of the stairs.
	var round_number := ChapterOneProgressScript.round_of(_chapter_progress(deps))
	if stage_phase != _built_stage or round_number != _built_round:
		if _chapter_stage != null and _elevator_riding() and _elevator_reaches(stage_phase, round_number):
			# The elevator's next floor is built round it once its doors are shut and the level has loaded. A jump to any
			# other round leaves the ride.
			if not _chapter_stage.elevator_awaits_floor() or not ChapterOneStageScript.level_ready(stage_phase):
				return
			_ride_into(stage_phase, deps)
		else:
			rebuild_floor(deps)
	if not stage_phase.is_empty():
		if _chapter_stage != null:
			_chapter_stage.sync_progress(_chapter_progress(deps))
			_sync_room_events(deps)
			_chapter_stage.apply_room_state(deps.get("room_state", {}))
		return
	var progress: Dictionary = deps.get("day_progress", {})
	var tower_floor := int(progress.get("tower_floor", 1))
	var day_number := int(progress.get("day", 1))
	if _built_floor != tower_floor:
		rebuild_floor(deps)
	elif _built_day != day_number:
		var composed: Dictionary = FloorComposerScript.compose(deps)
		floor.configure_authored_events(day_number, deps.get("palette", {}), composed.get("events", []))
		_built_day = day_number


static func room_count_for_floor(floor_number: int) -> int:
	var composed: Dictionary = FloorComposerScript.compose({
		"day_progress": {"tower_floor": floor_number},
	})
	var layout: Dictionary = composed.get("layout", {})
	return int(layout.get("room_count", 0))


static func npc_count_for_floor(floor_number: int) -> int:
	var composed: Dictionary = FloorComposerScript.compose({
		"day_progress": {"tower_floor": floor_number},
	})
	var people: Array = composed.get("people", [])
	var count := 0
	for person in people:
		if person is Dictionary and str((person as Dictionary).get("kind", "")) == "npc":
			count += 1
	return count


func update_player(delta: float, deps: Dictionary) -> void:
	if player == null:
		return
	if _rides_on:
		_ride_to_floor_two(delta, deps)
		return
	if in_dream():
		_walk_dream(delta, deps)
		return
	# The title stands where the dream was, or floor two could not be reached: there is nothing to walk on.
	if _built_stage in [DREAM_STAGE, ChapterOneProgressScript.PHASE_FLOOR_TWO]:
		return
	if _chapter_stage != null:
		_chapter_stage.advance_events(delta, _world_held(deps))
		_chapter_stage.advance_crt_focus(delta)
		_chapter_stage.advance_opening(delta)
		_chapter_stage.advance_elevator_ride(delta)
	# Round one's CRT focus cinematic takes the player's control: no walking until the view has turned back.
	if _crt_focus_playing():
		player.velocity = Vector3.ZERO
		_tick_footsteps(delta, false)
		return
	if _elevator_holds_look():
		player.velocity = Vector3.ZERO
		_tick_footsteps(delta, false)
		return
	if _door_time >= 0.0:
		_advance_door_opening(delta)
		_tick_footsteps(delta, false)
		return
	if _exit_time >= 0.0:
		_advance_exit_transition(delta)
		_tick_footsteps(delta, false)
		return
	if _should_recover_player():
		_recover_player()
		_tick_footsteps(delta, false)
		return
	# A held world (open settings, a window out of focus) holds the player too: Escape now opens settings in the world,
	# and walking on under the window was possible.
	var can_walk: bool = str(deps.get("view_state", "")) == "npc_up" and not _interaction_active and not _terminal_active and not _paused and not bool(deps.get("hands_busy", false))
	_move_player(_wanted_velocity() * float(deps.get("walks_at", 1.0)) if can_walk else Vector3.ZERO, can_walk, delta)
	if _should_recover_player():
		_recover_player()
	elif player.is_on_floor() and _contains_playable(player.position, _safe_inset()):
		_last_safe_position = player.position
	if _chapter_stage != null:
		_chapter_stage.track_player(player.position)
	_tick_footsteps(delta, can_walk)


## Where the keys ask to go, as a speed along the floor.
func _wanted_velocity() -> Vector3:
	var input_vector := Input.get_vector("reality_left", "reality_right", "reality_forward", "reality_back")
	var world_direction := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(input_vector.x, 0.0, input_vector.y)
	if world_direction.length_squared() > 0.001:
		world_direction = world_direction.normalized()
	return world_direction * MOVE_SPEED * _sprint_multiplier()


func _sprint_multiplier() -> float:
	return SPRINT_MULTIPLIER if Input.is_action_pressed("reality_sprint") else 1.0


func _move_player(target_velocity: Vector3, can_walk: bool, delta: float) -> void:
	var acceleration := ACCELERATION * (_sprint_multiplier() if can_walk else 1.0)
	player.velocity.x = move_toward(player.velocity.x, target_velocity.x, acceleration * delta)
	player.velocity.z = move_toward(player.velocity.z, target_velocity.z, acceleration * delta)
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = 0.0
	player.rotation.y = deg_to_rad(yaw)
	if player.is_inside_tree() and player.get_world_3d() != null:
		player.move_and_slide()


## One tick of the dream: it may hold the walk and the look for its shows, and it hears and answers every step.
func _walk_dream(delta: float, deps: Dictionary) -> void:
	if ChapterOneProgressScript.leads_to_floor_two(_chapter_progress(deps)):
		_make_crossing_ready()
	var can_walk: bool = str(deps.get("view_state", "")) == "npc_up" and not _paused
	_move_player(_ending.steer(_wanted_velocity() if can_walk else Vector3.ZERO), can_walk, delta)
	var look := _ending.own_look(Vector2(yaw, pitch), delta)
	yaw = look.x
	pitch = look.y
	_walk_sway.advance(player.position, player.is_on_floor(), CarpetFootstepsScript.STRIDE_METERS, delta, -1.0, yaw)
	# Held, the body still slides to a stop. No ride to floor two begins then: its camera would take no picture until the
	# game is let go, and leave the screen black.
	_ending.walked(_walk_sway.contacts(), not (_paused and is_instance_valid(_crossing)))


## Development seam: the dream begins where its last elevator is about to come.
func wait_for_last_lift() -> void:
	if in_dream():
		_ending.begin_late()


## The player walks the dream after the last round, until the demo's end stands on the screen or the doors of the ride to floor
## two have shut before it.
func in_dream() -> bool:
	return _ending != null and is_instance_valid(_ending) and not _ending.is_queued_for_deletion()


## The player is in the dream's elevator, which ends the demo, and the screen goes black.
func _leaving_dream() -> bool:
	return not _rides_on and in_dream() and _ending.is_over() and _ending.ended < DreamEndingScript.TITLE_AFTER


## The player is in the dream's elevator. In the full version it rides on with them; floor two need not stand yet, the ride
## travels until it does.
func _on_dream_crossed() -> void:
	if is_instance_valid(_crossing):
		if _crossing.build():
			_rides_on = true
			_crossing.begin(_ending.ride_on(), Vector2(yaw, pitch))
		else:
			push_error("The ride to floor two cannot be taken: a file of it is missing")
	GameEventBusScript.raise_event(GameEventsScript.PASSAGE_DOOR_ENTERED)


## Loads the ride to floor two and what stands before its doors there behind the player's walk through the dream, and makes
## each in a tick of its own once it has come in: the hotel, or a plain room for it in a copy without the hotel's files. There one
## walks and looks, no more: F finds nothing (`refresh_nearby_actor`), and the host keeps the phone down and X to itself
## (`past_dream`). ADR 0005 says what it takes to play it.
func _make_crossing_ready() -> void:
	if not is_instance_valid(_crossing):
		_crossing = ElevatorRideCrossingScript.new()
		_crossing.name = "ElevatorRideCrossing"
		_host.add_child(_crossing)
		_crossing.set_paused(_paused)
		_crossing.sealed.connect(_on_dream_shut_out)
		if in_dream():
			_ending.leads_on()
		_crossing.taken_over.connect(sight_cut.emit)
		_crossing.crossed.connect(_on_floor_two_reached)
	elif _floor_two_comes != null:
		if _floor_two_comes.is_built():
			_floor_two = _floor_two_comes
			_floor_two_comes = null
			_crossing.arrive_at(_floor_two)
	elif _floor_two == null:
		var stands_in := not FloorTwoWayScript.is_here() and not HotelVisitScript.is_here()
		if _crossing.make_ready(ElevatorRideStandInScript.files() if stands_in else PackedStringArray()):
			_floor_two_comes = _new_floor_two()
			_floor_two_comes.build()


## Floor two as far as this copy of the project has it: the hotel with the maze behind it, the hotel alone, or a plain room.
func _new_floor_two() -> ElevatorRideLevel:
	var level: ElevatorRideLevel
	if FloorTwoWayScript.is_here():
		level = FloorTwoWayScript.new()
		level.name = "FloorTwo"
	elif HotelVisitScript.is_here():
		level = HotelVisitScript.new()
		level.name = "FloorTwoHotel"
	else:
		level = ElevatorRideStandInScript.new()
		level.name = "FloorTwoStandIn"
	return level


## The player has the dream behind them: on the ride to floor two, or on it.
func past_dream() -> bool:
	return _rides_on


## The player sees the picture of the elevator's security camera, and not with their own eyes.
func on_security_camera() -> bool:
	return _rides_on and is_instance_valid(_crossing) and _crossing.riding()


## Floor two has the player's camera in its own hands: it shows what they see, and nothing of the game's lies over that.
func sight_is_filmed() -> bool:
	return _rides_on and is_instance_valid(_floor_two) and _floor_two.is_filmed()


## Floor two moves the player by rules of its own, and is told what they hold in their hands (`hold_xray`, `use`).
func floor_two_leads() -> bool:
	return sight_is_filmed() and _floor_two.leads()


## The X-ray on floor two: held up by its key, or in the hands with its frame where `frame` says.
func hold_floor_two_xray(held: bool, frame: Rect2) -> void:
	_floor_two.hold_xray(held, frame)


func use_on_floor_two() -> bool:
	return _floor_two.use()


## Development and story seam: the player stands at a place of floor two by its name (`FloorTwoWay.PLACES`). False when it is not there yet.
func start_on_floor_two(place: String) -> bool:
	return sight_is_filmed() and _floor_two.start_at(place)


## The words of floor two, from the moment the player sees it with their own eyes; null during the ride and anywhere else.
func floor_two_words() -> WordLevelScript:
	return _floor_two.words() if _rides_on and is_instance_valid(_floor_two) and _crossing.seen_by_player() else null


## One tick of the ride to floor two, and of the walk there. At first the doors shut before the player's own eyes. During the ride the
## keys move the man whom the security camera sees, and the player's body goes along with him; since the camera has come off its
## wall they walk and look for themselves again, as far as the ride lets them until it is in their hand (`steer`, `hands`).
func _ride_to_floor_two(delta: float, deps: Dictionary) -> void:
	if _floor_two == null:
		_make_crossing_ready()
	_crossing.look_through(0.0 if sight_is_filmed() else float(deps.get("lens_bow", 0.0)))
	if _crossing.before_own_eyes():
		_shut_before_eyes(delta)
		return
	var can_walk: bool = str(deps.get("view_state", "")) == "npc_up" and not _paused and not bool(deps.get("hands_busy", false))
	var keys := Input.get_vector("reality_left", "reality_right", "reality_forward", "reality_back") if can_walk else Vector2.ZERO
	_crossing.advance(delta, Vector2(keys.x, -keys.y), can_walk and Input.is_physical_key_pressed(KEY_SPACE))
	if _crossing.riding():
		_stand_at(_crossing.place())
		return
	if _paused and sight_is_filmed():
		return
	if floor_two_leads():
		var led := _floor_two.lead(delta, _crossing.leads_on(Vector2(keys.x, -keys.y), MOVE_SPEED), can_walk and Input.is_action_pressed("reality_sprint"))
		player.position = led.origin
		player.rotation.y = led.basis.get_euler().y
		_last_safe_position = player.position
		_crossing.track(player.position)
		return
	var goes := _crossing.steer(_wanted_velocity() if can_walk else Vector3.ZERO)
	if sight_is_filmed():
		goes = _floor_two.steer(goes)
		var look := _floor_two.own_look(Vector2(yaw, pitch))
		yaw = look.x
		pitch = look.y
		_floor_two.look(yaw, pitch)
	_move_player(goes, can_walk, delta)
	if player.position.y < FALL_RECOVERY_Y:
		player.position = _last_safe_position
		player.velocity = Vector3.ZERO
	_crossing.track(player.position)
	if sight_is_filmed():
		_floor_two.walked(player.position, player.is_on_floor(), delta)
	else:
		_tick_footsteps(delta, can_walk)


## The player is in the last elevator and turns round, and its doors shut before their own eyes.
func _shut_before_eyes(delta: float) -> void:
	_crossing.advance(delta)
	if _paused or not _crossing.before_own_eyes():
		return
	var look := _crossing.own_look()
	yaw = wrapf(look.x, -180.0, 180.0)
	pitch = look.y
	_move_player(_crossing.steps(player.position), false, delta)
	_walk_sway.advance(player.position, player.is_on_floor(), CarpetFootstepsScript.STRIDE_METERS, delta, -1.0, yaw)
	_crossing.track(player.position)


## The last elevator's doors are shut: the dream before them goes, and the car stands in floor two's doorway with the player
## in it, their view with them.
func _on_dream_shut_out() -> void:
	var stood := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), player.position)
	_clear_ending()
	_stand_at(_crossing.place())
	view_carried.emit(_crossing.place() * stood.affine_inverse())


func _on_floor_two_reached(place: Transform3D, velocity: Vector3, _wish: Vector2) -> void:
	_stand_at(place)
	player.velocity = velocity
	_last_safe_position = player.position
	_walk_sway.reset()
	_footsteps.reset()
	_floor_two.left.connect(floor_two_left.emit)
	_floor_two.receive(player, _host.get_viewport().get_camera_3d(), _crossing.car)
	if sight_is_filmed():
		_floor_two.look(yaw, pitch)
		_crossing.look_through(0.0)
	sight_cut.emit()
	floor_two_reached.emit()


func _stand_at(place: Transform3D) -> void:
	player.position = place.origin
	player.velocity = Vector3.ZERO
	yaw = rad_to_deg(place.basis.get_euler().y)
	pitch = FLOOR_TWO_PITCH
	player.rotation.y = deg_to_rad(yaw)


## Ends the ride to floor two wherever it is, with what stands there; what of it is still being made goes too.
func _clear_crossing() -> void:
	if is_instance_valid(_crossing):
		if _crossing.get_parent() != null:
			_crossing.get_parent().remove_child(_crossing)
		_crossing.queue_free()
	if is_instance_valid(_floor_two_comes):
		_floor_two_comes.dismiss(_host.get_tree())
	_crossing = null
	_floor_two = null
	_floor_two_comes = null
	_rides_on = false


## The carpet sounds only in a basement round with the world in the player's hands: the phone down, settings closed
## (`_paused` also holds for a lost focus), outside the CRT terminal and any conversation (`can_walk`), no door or exit
## transition (their branches pass false), and on the room's floor: the wooden stairs stay silent (old version's mix).
## What stands for floor two has the same carpet.
func _tick_footsteps(delta: float, world_free: bool) -> void:
	if _footsteps == null or player == null:
		return
	var in_basement_round := _chapter_stage != null and _built_stage == ChapterOneProgressScript.PHASE_BASEMENT
	var enabled := world_free and (in_basement_round or _rides_on) and CarpetFootstepsScript.on_carpet(player.position)
	_footsteps.advance(player.position, enabled, player.is_on_floor(), delta)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var contact := _footsteps.step_progress(speed) if enabled else -1.0
	_walk_sway.advance(player.position, world_free and player.is_on_floor(), _footsteps.stride_for_speed(speed), delta, contact, yaw)


## Whether the world is held for the room's events: the phone up, the CRT entered, the white door or an exit's
## transition playing, or the elevator's doors shut on the player between floors. Open settings and a lost focus hold it through `set_paused`.
func _world_held(deps: Dictionary) -> bool:
	return str(deps.get("view_state", "")) != "npc_up" or _terminal_active or _door_time >= 0.0 or _exit_time >= 0.0 or _elevator_sealed()


## The X-ray looks (X held, or the hands' frame): the stage shows what only it shows (#114).
func set_xray_looking(looking: bool) -> void:
	if _chapter_stage != null:
		_chapter_stage.set_xray_looking(looking)


## The basement's portal (`ChapterOneStage.portal_*`, planner's design of 2026-10-31): the host hands the X-ray's frame
## on while it looks, fixes it once it was held long enough, and asks whether the player has walked into it.
func portal_look_through(eye: Transform3D, frame: Rect2, fov_degrees: float, aspect: float, held: float) -> void:
	if _chapter_stage != null and player != null:
		var reach := _portal_reach(eye, frame, fov_degrees, aspect)
		_chapter_stage.portal_look_through(eye, frame, fov_degrees, aspect, held, player.global_position, float(reach["near"]))


func portal_look_away() -> void:
	if _chapter_stage != null:
		_chapter_stage.portal_look_away()


func portal_fix(eye: Transform3D, frame: Rect2, fov_degrees: float, aspect: float, used_up: bool) -> void:
	if _chapter_stage != null and player != null:
		var reach := _portal_reach(eye, frame, fov_degrees, aspect)
		_chapter_stage.portal_fix(eye, frame, fov_degrees, aspect, used_up, player.global_position, float(reach["near"]), float(reach["enter_at"]))


func portal_clear() -> void:
	if _chapter_stage != null:
		_chapter_stage.portal_clear()


## How far in front of the eye the portal's other world begins (`near`) and from where a body counts as walked in
## (`enter_at`): the portal's own distances, or shorter when the frame's middle looks at something solid close by, so a
## frame held up to a wall is pasted on that wall and walked into by walking at it (the player's body stops a little
## short of the wall).
func _portal_reach(eye: Transform3D, frame: Rect2, fov_degrees: float, aspect: float) -> Dictionary:
	var reach := {"near": BasementPortal.NEAR, "enter_at": BasementPortal.NEAR + BasementPortal.WALK_IN_MARGIN}
	if player == null or not player.is_inside_tree() or player.get_world_3d() == null:
		return reach
	var middle := BasementPortal.frame_tangents(frame, fov_degrees, aspect).get_center()
	var direction := (eye.basis * Vector3(middle.x, middle.y, -1.0)).normalized()
	var query := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin + direction * (BasementPortal.NEAR + 1.0), player.collision_mask)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return reach
	var ahead := -(eye.affine_inverse() * (hit["position"] as Vector3)).z
	reach["near"] = clampf(ahead - PORTAL_WALL_GAP, PORTAL_NEAR_MIN, BasementPortal.NEAR)
	reach["enter_at"] = minf(float(reach["enter_at"]), maxf(PORTAL_ENTER_MIN, ahead - PORTAL_BODY_REACH))
	return reach


func portal_fixed() -> bool:
	return _chapter_stage != null and _chapter_stage.portal_fixed()


## Whether the player has walked into the fixed portal; never while a door or an exit plays.
func portal_holds_player() -> bool:
	if _chapter_stage == null or player == null or _exit_time >= 0.0 or _door_time >= 0.0:
		return false
	return _chapter_stage.portal_holds(_chapter_stage.transform.affine_inverse() * player.position)


## Where walking into the portal puts the player in the passage, as `restore_world_pose` takes it (`player_position`,
## `yaw`, `pitch`), with `to_passage`, the room's space to the passage's, for the view to follow.
func portal_crossing() -> Dictionary:
	if _chapter_stage == null or player == null:
		return {}
	# The stage's own mapping, taken to the space the player and the host's camera are in.
	var to_passage := _chapter_stage.transform * _chapter_stage.portal_to_passage() * _chapter_stage.transform.affine_inverse()
	var landed := to_passage * player.position
	return {
		"to_passage": to_passage,
		# On the passage's ground, wherever the room's floor was.
		"player_position": Vector3(landed.x, 0.04, landed.z),
		"yaw": yaw + rad_to_deg(to_passage.basis.get_euler().y),
		"pitch": pitch,
	}


## A floor two that is still being read when the game ends stands nowhere, and would be forgotten.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_floor_two_comes):
		_floor_two_comes.free()


## Opening settings (or losing the window's focus) holds the knock, a door that is opening and the room's events.
func set_paused(paused: bool) -> void:
	_paused = paused
	if _chapter_stage != null:
		_chapter_stage.set_paused(paused)
	if in_dream():
		_ending.set_paused(paused)
	if is_instance_valid(_crossing):
		_crossing.set_paused(paused)
	if _floor_two != null:
		_floor_two.set_paused(paused)


## Where the player stands to use the basement CRT; zero when no stage has one.
func chapter_terminal_position() -> Vector3:
	if _chapter_stage == null:
		return Vector3.ZERO
	return _chapter_stage.crt_reach_position()


## Where a world-space ray meets the CRT's glass, as a 0..1 UV from the top left; (-1, -1) when it does not.
func terminal_screen_uv(origin: Vector3, direction: Vector3) -> Vector2:
	var screen := _crt_screen()
	if screen == null:
		return CrtScreen.MISS
	return screen.uv_at(origin, direction)


## The basement round the player is in, for the words of floor one; null anywhere else.
func basement_stage() -> ChapterOneStage:
	return _chapter_stage if _chapter_stage != null and is_instance_valid(_chapter_stage) and _built_stage == ChapterOneProgressScript.PHASE_BASEMENT else null


## Shows the terminal's display on the CRT's glass, with or without its own VHS look.
func show_terminal_display(texture: Texture2D, vhs_enabled: bool) -> void:
	var screen := _crt_screen()
	if screen != null:
		screen.show_display(texture, vhs_enabled)


func _crt_screen() -> CrtScreen:
	if _chapter_stage == null or not is_instance_valid(_chapter_stage):
		return null
	return _chapter_stage.crt_screen()


## The white door's center on the ground; zero when no stage has a door.
func chapter_door_position() -> Vector3:
	if _chapter_stage == null or not _chapter_stage.has_door():
		return Vector3.ZERO
	return _chapter_stage.door_position()


## Where the basement round's NPC stands; zero when no stage has one.
func chapter_npc_position() -> Vector3:
	if _chapter_stage == null or _chapter_stage.interactable_actors().is_empty():
		return Vector3.ZERO
	return _chapter_stage.interactable_actors()[0].global_position


## Where the phone lies on the basement's table; zero when no phone is there.
func chapter_phone_position() -> Vector3:
	if _chapter_stage == null:
		return Vector3.ZERO
	return _chapter_stage.phone_position()


## Where the basement exit's doorway meets the floor; zero when no stage has one.
func chapter_exit_position() -> Vector3:
	if _chapter_stage == null:
		return Vector3.ZERO
	return _chapter_stage.exit_position()


## Where the player stands to use each place of an exit object; empty when no stage has one.
func chapter_exit_reaches(object_name: String) -> Array:
	if _chapter_stage == null:
		return []
	return _chapter_stage.exit_points(object_name).map(func(point: Dictionary) -> Vector3: return point["reach"])


## Whether a position is inside the chapter stage's playable bounds; false while the tower street is built.
func chapter_contains(position: Vector3) -> bool:
	return _chapter_stage != null and _chapter_stage.contains_playable_position(position)


func apply_look_delta(relative_motion: Vector2, sensitivity: float) -> void:
	if _rides_on and is_instance_valid(_crossing):
		sensitivity *= _crossing.hands()
	if sight_is_filmed() and _floor_two.shows():
		return
	yaw = wrapf(yaw - relative_motion.x * sensitivity, -180.0, 180.0)
	pitch -= relative_motion.y * sensitivity
	# Where floor two leads it turns the view as well (a fall, a film, a corridor that turns) and only takes turns from here: it keeps the limits itself, of
	# where they really look. Limits of this number would be reached while they still look straight ahead.
	if not floor_two_leads():
		pitch = clampf(pitch, MIN_PITCH, MAX_PITCH)
	if sight_is_filmed():
		_floor_two.look(yaw, pitch)


func refresh_nearby_actor(deps: Dictionary) -> void:
	var previous_actor := nearby_actor
	var previous_item := nearby_item
	var previous_terminal := _nearby_terminal
	var previous_phone := _nearby_phone
	var previous_switch := _nearby_switch
	var previous_exit := _nearby_exit
	if (
		str(deps.get("view_state", "")) != "npc_up"
		or _interaction_active
		or _terminal_active
		or _crt_focus_playing()
		or _door_time >= 0.0
		or _exit_time >= 0.0
		or _elevator_riding()
		or in_dream()
		or _rides_on
		or floor == null
		or player == null
	):
		clear_nearby_targets()
		if previous_actor != null or previous_item != null or previous_terminal or previous_phone or not previous_switch.is_empty() or not previous_exit.is_empty():
			nearby_targets_changed.emit()
		return
	if _chapter_stage != null:
		if bool(deps.get("words_rule", false)):
			# In the full version the words answer for terminal, switch and exits (`words_in_game.gd`).
			_nearby_terminal = false
			_nearby_phone = false
			_nearby_switch = []
			_nearby_exit = ""
		else:
			_nearby_terminal = _terminal_in_reach()
			_nearby_phone = _phone_in_reach()
			_nearby_switch = _chapter_stage.switch_targets() if _switch_in_reach() else []
			_find_exit_in_reach(deps)
		nearby_actor = _nearest_actor(_chapter_stage.interactable_actors())
		if (
			previous_terminal != _nearby_terminal
			or previous_phone != _nearby_phone
			or previous_switch != _nearby_switch
			or previous_exit != _nearby_exit
			or previous_actor != nearby_actor
		):
			nearby_targets_changed.emit()
		return
	var nearest: Area3D = null
	var nearest_kind := ""
	var nearest_distance := INTERACTION_DISTANCE
	for actor in floor.get_interactable_actors():
		var offset: Vector3 = actor.position - player.position
		offset.y = 0.0
		var distance: float = offset.length()
		if distance <= nearest_distance:
			nearest = actor
			nearest_kind = "actor"
			nearest_distance = distance
	for item in floor.get_interactable_items():
		var item_offset: Vector3 = item.position - player.position
		item_offset.y = 0.0
		var item_distance: float = item_offset.length()
		if item_distance <= nearest_distance:
			nearest = item
			nearest_kind = "item"
			nearest_distance = item_distance
	nearby_actor = nearest if nearest_kind == "actor" else null
	nearby_item = nearest if nearest_kind == "item" else null
	if previous_actor != nearby_actor or previous_item != nearby_item:
		nearby_targets_changed.emit()


## The nearest of the chapter stage's actors in reach. One on another floor (the NPC behind the door under the landing,
## seen from the landing above it) is out of reach.
func _nearest_actor(actors: Array[Area3D]) -> Area3D:
	var nearest: Area3D = null
	var nearest_distance := INTERACTION_DISTANCE
	for actor in actors:
		var offset: Vector3 = actor.global_position - player.global_position
		if absf(offset.y) > ACTOR_REACH_HEIGHT:
			continue
		offset.y = 0.0
		if offset.length() <= nearest_distance:
			nearest = actor
			nearest_distance = offset.length()
	return nearest


func nearby_outcome() -> Dictionary:
	# The phone is picked up first, so leaving by the table under it never leaves it behind.
	if _nearby_phone:
		return {
			"kind": "phone",
			"action": "pick_up_phone",
		}
	# In the dark or the flicker the switch answers before the stairs beside it.
	if not _nearby_switch.is_empty():
		return {
			"kind": "switch",
			"action": "press_switch",
			"events": _nearby_switch.duplicate(),
		}
	# An object that is the exit answers before the CRT it may be.
	if not _nearby_exit.is_empty():
		return {
			"kind": "exit",
			"action": "leave_by_exit",
			"object": _nearby_exit,
		}
	if _nearby_terminal:
		return {
			"kind": "terminal",
			"action": "enter_terminal",
		}
	if nearby_item != null:
		return {
			"kind": "item",
			"action": "collect",
			"item_data": _item_data(nearby_item),
		}
	if nearby_actor != null:
		var actor_data := _actor_data(nearby_actor)
		actor_data["kind"] = "actor"
		actor_data["action"] = "converse"
		return actor_data
	return {
		"kind": "none",
		"action": "none",
	}


func probe_interaction(deps: Dictionary) -> Dictionary:
	refresh_nearby_actor(deps)
	var nearby := nearby_outcome()
	if str(nearby.get("action", "none")) == "converse":
		var locale_translate: Callable = deps.get("locale_translate", Callable())
		var actor_label := str(nearby.get("actor_label", "对方"))
		if locale_translate.is_valid():
			actor_label = str(locale_translate.call(actor_label))
		nearby["actor_label"] = actor_label
	return nearby


func interaction_outcome() -> Dictionary:
	if _door_time >= 0.0:
		return {
			"kind": "door",
			"action": "enter_passage",
			"interaction_active": true,
			"progress": clampf(_door_time / DOOR_TRANSITION_SECONDS, 0.0, 1.0),
		}
	if _exit_time >= 0.0:
		return {
			"kind": "exit",
			"action": "leave_by_exit",
			"object": _exit_object,
			"interaction_active": true,
			"progress": clampf(_exit_time / EXIT_TRANSITION_SECONDS, 0.0, 1.0),
		}
	if _leaving_dream():
		return {
			"kind": "ending",
			"action": "enter_passage",
			"interaction_active": true,
			"progress": clampf(_ending.ended / DreamEndingScript.DARK_SECONDS, 0.0, 1.0),
		}
	if _elevator_riding():
		return {
			"kind": "elevator",
			"action": "ride_elevator",
			"interaction_active": _elevator_holds_look(),
			"progress": float(_elevator_ride().get("progress", 0.0)),
		}
	if _crt_focus_playing():
		var focus: Dictionary = _chapter_stage.crt_focus()
		return {
			"kind": "crt_focus",
			"action": "advance_crt_focus",
			"interaction_active": true,
			"line": int(focus.get("line", -1)),
			"progress": float(focus.get("weight", 0.0)),
		}
	if _terminal_active:
		return {
			"kind": "terminal",
			"action": "enter_terminal",
			"interaction_active": true,
		}
	if not _interaction_active:
		return {
			"kind": "none",
			"action": "none",
			"interaction_active": false,
		}
	var actor_data := active_actor_outcome()
	actor_data["interaction_active"] = true
	if str(actor_data.get("action", "none")) == "none":
		actor_data["action"] = "converse"
	return actor_data


func apply_interaction(intent: Dictionary) -> Dictionary:
	var action := str(intent.get("action", "none"))
	# Once the player walks into the passage's light, leaves by an exit or rides the elevator, nothing turns it back.
	if _door_time >= 0.0 or _exit_time >= 0.0 or _elevator_riding() or _leaving_dream():
		return interaction_outcome()
	# While the CRT focus cinematic plays, a click on a shown line is the only thing the player does.
	if _crt_focus_playing():
		if action == "advance_crt_focus":
			_chapter_stage.advance_crt_focus_line()
		return interaction_outcome()
	if action == "leave_by_exit":
		if player != null and _chapter_stage != null:
			if intent.get("object", "") == ChapterOneProgressScript.DOOR_EXIT and _chapter_stage.exit_elevator_boarded():
				_start_ride(false)
			else:
				_start_exit_transition(str(intent.get("object", "")))
		return interaction_outcome()
	if action == "ride_elevator":
		if player != null and _chapter_stage != null:
			_start_ride(bool(intent.get("reveals_hidden_floor", false)))
			ChapterOneStageScript.request_level(ChapterOneProgressScript.PHASE_BASEMENT)
		return interaction_outcome()
	if action == "enter_passage":
		if player != null and _chapter_stage != null and _chapter_stage.has_door():
			_start_door_walk()
		return interaction_outcome()
	if action == "enter_terminal":
		if _nearby_terminal and player != null and _crt_screen() != null:
			_gaze_before_interaction = {"yaw": yaw, "pitch": pitch}
			_face_terminal()
			_nearby_terminal = false
			_terminal_active = true
			player.velocity = Vector3.ZERO
			nearby_targets_changed.emit()
		return interaction_outcome()
	if action == "press_switch":
		var ended: Array = _chapter_stage.press_switch() if _chapter_stage != null else []
		_nearby_switch = []
		nearby_targets_changed.emit()
		return {"kind": "switch", "action": "press_switch", "events": ended, "interaction_active": false}
	if action == "pick_up_phone":
		if _chapter_stage != null:
			_chapter_stage.take_phone()
		if _nearby_phone:
			_nearby_phone = false
			nearby_targets_changed.emit()
		return interaction_outcome()
	if action == "end":
		return _drop_interaction(true)
	if action == "collect":
		apply_item_collected(str(intent.get("item_id", "")))
		var collected := nearby_outcome()
		collected["interaction_active"] = _interaction_active
		return collected
	if action == "converse":
		if not bool(intent.get("accepted", false)):
			return _drop_interaction(true)
		var actor_id := str(intent.get("actor_id", "")).strip_edges()
		if actor_id.is_empty() or _find_actor(actor_id) == null:
			return _drop_interaction(true)
		if not _interaction_active:
			_gaze_before_interaction = {"yaw": yaw, "pitch": pitch}
		face_actor(actor_id)
		remember_actor(actor_id)
		_interaction_active = true
		return interaction_outcome()
	return interaction_outcome()


func _drop_interaction(restore_gaze: bool) -> Dictionary:
	if restore_gaze and not _gaze_before_interaction.is_empty():
		yaw = float(_gaze_before_interaction.get("yaw", yaw))
		pitch = float(_gaze_before_interaction.get("pitch", pitch))
	_gaze_before_interaction = {}
	clear_active_actor()
	_interaction_active = false
	if _terminal_active and _crt_screen() != null:
		# The glass goes back to what the room idles it on (round two's recording), if it has anything.
		_crt_screen().clear_display()
	_terminal_active = false
	return {
		"kind": "none",
		"action": "end",
		"interaction_active": false,
	}


func apply_item_collected(item_id: String) -> void:
	var item := _find_item(item_id)
	if item == null:
		return
	item.set_meta("collected", true)
	item.visible = false
	item.monitoring = false
	item.monitorable = false
	nearby_item = null


func face_actor(actor_id: String) -> void:
	if player == null:
		return
	var actor := _find_actor(actor_id)
	if actor == null:
		return
	var actor_type := str(actor.get_meta("actor_type", "npc"))
	var actor_direction: Vector3 = actor.position - player.position
	if actor_direction.length_squared() > 0.001:
		yaw = rad_to_deg(atan2(-actor_direction.x, -actor_direction.z))
		pitch = -30.0 if actor_type == "doll" else -2.0


func remember_actor(actor_id: String) -> void:
	active_actor = _find_actor(actor_id)


func clear_active_actor() -> void:
	active_actor = null


func sync_world_state(deps: Dictionary) -> void:
	if floor == null:
		return
	floor.sync_prerequisite_items(
		_string_ids(deps.get("revealed_prerequisite_item_ids", [])),
		_string_ids(deps.get("collected_prerequisite_item_ids", []))
	)
	floor.sync_claimed_dolls(_string_ids(deps.get("claimed_doll_ids", [])))


func sync_ultimate_task_props(deps: Dictionary) -> void:
	if floor == null or not is_instance_valid(floor):
		return
	var progress: Dictionary = deps.get("day_progress", {})
	var tower_floor := int(progress.get("tower_floor", 1))
	if tower_floor == 3:
		var floor3_complete := bool(deps.get("floor3_task_complete", false))
		var sealed_door := _ensure_task_prop_body("FloorThreeSealedDoor", Vector3(2.6, 3.2, 0.34), Vector3(0.0, 1.6, -7.0), deps)
		var open_frame := _ensure_task_prop_mesh("FloorThreeDoorOpenFrame", Vector3(2.8, 3.4, 0.08), Vector3(0.0, 1.7, -7.0), true, deps)
		if sealed_door != null:
			sealed_door.visible = not floor3_complete
			var door_shape := sealed_door.get_node_or_null("DoorCollision") as CollisionShape3D
			if door_shape != null:
				# An opened door no longer blocks passage.
				door_shape.disabled = floor3_complete
		if open_frame != null:
			open_frame.visible = floor3_complete
	elif tower_floor == 4:
		var floor4_complete := bool(deps.get("floor4_task_complete", false))
		var exit_frame := _ensure_task_prop_mesh("FloorFourExitFrame", Vector3(2.8, 3.4, 0.08), Vector3(0.0, 1.7, -6.0), true, deps)
		if exit_frame != null:
			exit_frame.visible = floor4_complete


func _ensure_task_prop_body(node_name: String, body_size: Vector3, body_position: Vector3, deps: Dictionary) -> StaticBody3D:
	var existing := floor.get_node_or_null(node_name) as StaticBody3D
	if existing != null:
		return existing
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = body_position
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "DoorMesh"
	var box := BoxMesh.new()
	box.size = body_size
	var material := StandardMaterial3D.new()
	material.albedo_color = UiPaletteScript.color(deps.get("palette", {}), "ink")
	box.material = material
	mesh_instance.mesh = box
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	collision.name = "DoorCollision"
	var shape := BoxShape3D.new()
	shape.size = body_size
	collision.shape = shape
	body.add_child(collision)
	floor.add_child(body)
	return body


func _ensure_task_prop_mesh(node_name: String, mesh_size: Vector3, mesh_position: Vector3, emissive: bool, deps: Dictionary) -> MeshInstance3D:
	var existing := floor.get_node_or_null(node_name) as MeshInstance3D
	if existing != null:
		return existing
	var prop := MeshInstance3D.new()
	prop.name = node_name
	var box := BoxMesh.new()
	box.size = mesh_size
	var palette: Dictionary = deps.get("palette", {})
	var material := StandardMaterial3D.new()
	if emissive:
		var flash := UiPaletteScript.color(palette, "flash_text")
		material.albedo_color = flash
		material.emission_enabled = true
		material.emission = flash
		material.emission_energy_multiplier = 1.4
	else:
		material.albedo_color = UiPaletteScript.color(palette, "ink")
	box.material = material
	prop.mesh = box
	prop.position = mesh_position
	floor.add_child(prop)
	return prop


func active_actor_outcome() -> Dictionary:
	if active_actor == null or not is_instance_valid(active_actor):
		return {
			"kind": "none",
			"action": "none",
		}
	var actor_data := _actor_data(active_actor)
	actor_data["kind"] = "actor"
	return actor_data


func _chapter_progress(deps: Dictionary) -> Dictionary:
	if not deps.has("chapter_one_progress"):
		return ChapterOneProgressScript.tower()
	return ChapterOneProgressScript.normalize(deps.get("chapter_one_progress"))


## The chapter phase the deps ask a stage for, the dream for the passage out of the basement for good and for the demo's end
## screen reached through it, or empty for the tower street.
func _chapter_stage_phase(deps: Dictionary) -> String:
	var progress := _chapter_progress(deps)
	var stage_phase := ChapterOneProgressScript.phase_of(progress)
	if ChapterOneProgressScript.leads_past_basement(progress) or stage_phase == ChapterOneProgressScript.PHASE_DEMO_END:
		return DREAM_STAGE
	return "" if stage_phase == ChapterOneProgressScript.PHASE_TOWER else stage_phase


func _start_ride(reveals_hidden_floor: bool) -> void:
	_chapter_stage.start_elevator_ride(reveals_hidden_floor)
	clear_nearby_targets()
	nearby_targets_changed.emit()


## Whether the elevator the player rides in can go on into that level: the round it stands in, or the dream.
func _elevator_reaches(stage_phase: String, round_number: int) -> bool:
	return stage_phase == DREAM_STAGE or ChapterOneStageScript.elevator_reaches(stage_phase, round_number)


## Changes the stage round the riding elevator: the same car, with the player standing and looking in it as they were,
## goes on into the next level.
func _ride_into(stage_phase: String, deps: Dictionary) -> void:
	var car: ElevatorCar = _chapter_stage.release_elevator()
	var before := car.transform
	var stood := player.position
	var moved := player.velocity
	var looked := Vector2(yaw, pitch)
	if stage_phase == DREAM_STAGE:
		_build_ending(car)
	else:
		_build_chapter_stage(stage_phase, deps, car)
	var by := car.transform * before.affine_inverse()
	player.position = by * stood
	_walk_sway.carry(by)
	player.velocity = by.basis * moved
	yaw = wrapf(looked.x + rad_to_deg(by.basis.get_euler().y), -180.0, 180.0)
	pitch = looked.y
	player.rotation.y = deg_to_rad(yaw)
	if _chapter_stage != null:
		_chapter_stage.track_player(player.position)
	view_carried.emit(by)


## Stands the player at the beginning of the dream: the one the last round has ready, or a new one (a save made in it).
## `arriving` is the elevator they ride in.
func _build_ending(arriving: ElevatorCar = null) -> void:
	var ending: DreamEnding = null
	if _chapter_stage != null and is_instance_valid(_chapter_stage):
		ending = _chapter_stage.release_ending()
	_clear_ending()
	_clear_crossing()
	_clear_chapter_stage()
	floor.visible = false
	var ready_made := ending != null
	if not ready_made:
		ending = DreamEndingScript.new()
		ending.name = "DreamEnding"
	_host.add_child(ending)
	if not ready_made:
		ending.build()
	ending.entered.connect(_on_dream_crossed)
	ending.start(player, arriving)
	ending.set_paused(_paused)
	_footsteps.reset()
	_ending = ending
	_built_stage = DREAM_STAGE
	_built_round = 0
	clear_nearby_targets()
	_drop_interaction(false)
	_door_time = -1.0
	_exit_time = -1.0
	_last_safe_position = ending.start_position()
	player.position = _last_safe_position
	player.velocity = Vector3.ZERO
	yaw = 0.0
	pitch = 0.0


## A run that was left on floor two, or on the way there, goes on in the elevator: its security camera sees the player in it
## until they have walked out of it there. The level is read meanwhile. Who had not `arrived` yet takes the whole ride.
func _go_on_to_floor_two(arrived: bool) -> void:
	_clear_ending()
	_clear_crossing()
	_build_nothing(ChapterOneProgressScript.PHASE_FLOOR_TWO)
	_drop_interaction(false)
	_door_time = -1.0
	_exit_time = -1.0
	_make_crossing_ready()
	if not _crossing.build():
		push_error("Floor two cannot be reached: a file of the ride there is missing")
		return
	_rides_on = true
	_crossing.go_on(arrived)
	_stand_at(_crossing.place())


## The title after the dream needs no world, nor does the main menu over a run left in the dream or on floor two: nothing is
## built and nothing heard. What is left of a dream just walked goes by itself.
func _build_nothing(stage_phase: String) -> void:
	_clear_chapter_stage()
	floor.visible = false
	_built_stage = stage_phase
	_built_round = 0
	clear_nearby_targets()


func _clear_ending() -> void:
	if _ending != null and is_instance_valid(_ending):
		if _ending.get_parent() != null:
			_ending.get_parent().remove_child(_ending)
		_ending.queue_free()
	_ending = null


func _build_chapter_stage(stage_phase: String, deps: Dictionary, arriving: ElevatorCar = null) -> void:
	_clear_ending()
	_clear_crossing()
	_clear_chapter_stage()
	floor.visible = false
	var round_number := ChapterOneProgressScript.round_of(_chapter_progress(deps))
	_chapter_stage = ChapterOneStageScript.new()
	_chapter_stage.name = "ChapterOneStage"
	_host.add_child(_chapter_stage)
	# Deps that do not say the phone is missing (the tower, older callers) lay no phone on the table.
	var phone_on_table := not bool(deps.get("phone_owned", true))
	# Deps that do not say the round stands no NPC stand one, as every round did before #125.
	var npc_stands := bool(deps.get("basement_npc_stands", true))
	_chapter_stage.build(stage_phase, round_number, phone_on_table, npc_stands, arriving)
	if bool(deps.get("in_run", true)):
		_chapter_stage.prepare_ending()
	_chapter_stage.decorate(int(deps.get("run_seed", 0)))
	_sync_room_events(deps)
	_chapter_stage.apply_room_state(deps.get("room_state", {}))
	_chapter_stage.set_paused(_paused)
	_chapter_stage.visible = _street_shown()
	_built_stage = stage_phase
	_built_round = round_number
	clear_nearby_targets()
	_drop_interaction(false)
	_door_time = -1.0
	_exit_time = -1.0
	if player != null:
		_last_safe_position = _chapter_stage.start_position()
		player.position = _last_safe_position
		player.velocity = Vector3.ZERO
	yaw = _chapter_stage.start_yaw_degrees()
	pitch = 0.0


## Hands the stage the round's events and which of them the state saved as started or ended.
func _sync_room_events(deps: Dictionary) -> void:
	var progress := _chapter_progress(deps)
	_chapter_stage.set_room_events(deps.get("room_events", []), ChapterOneProgressScript.started_events(progress), ChapterOneProgressScript.ended_events(progress))


func _switch_in_reach() -> bool:
	var reach := _chapter_stage.switch_reach_position()
	if reach == Vector3.ZERO:
		return false
	var offset: Vector3 = reach - player.position
	return absf(offset.y) <= EXIT_REACH_HEIGHT and Vector2(offset.x, offset.z).length() <= SWITCH_REACH_RADIUS


func _clear_chapter_stage() -> void:
	if _chapter_stage != null and is_instance_valid(_chapter_stage):
		_chapter_stage.get_parent().remove_child(_chapter_stage)
		_chapter_stage.queue_free()
	_chapter_stage = null
	_built_stage = ""
	_built_round = 0


func _terminal_in_reach() -> bool:
	if _crt_screen() == null:
		return false
	var offset: Vector3 = _chapter_stage.crt_reach_position() - player.position
	offset.y = 0.0
	return offset.length() <= TERMINAL_REACH_RADIUS


func _phone_in_reach() -> bool:
	var phone := _chapter_stage.phone_position()
	if phone == Vector3.ZERO:
		return false
	var offset: Vector3 = phone - player.position
	offset.y = 0.0
	return offset.length() <= PHONE_REACH_RADIUS


## Turns the look to the CRT's glass from the pushed-in view.
func _face_terminal() -> void:
	var direction := _crt_screen().center() - _terminal_view_position()
	yaw = rad_to_deg(atan2(-direction.x, -direction.z))
	pitch = rad_to_deg(asin(clampf(direction.normalized().y, -1.0, 1.0)))


func _terminal_view_position() -> Vector3:
	return _crt_screen().view_position(TERMINAL_VIEW_FOV, TERMINAL_VIEW_FILL)


## The nearest place, in reach, of an object this round has made its exit.
func _find_exit_in_reach(deps: Dictionary) -> void:
	_nearby_exit = ""
	var nearest_distance := EXIT_REACH_RADIUS
	for object_name: Variant in ChapterOneProgressScript.exits(_chapter_progress(deps)):
		for point: Dictionary in _chapter_stage.exit_points(str(object_name)):
			var offset: Vector3 = (point["reach"] as Vector3) - player.position
			if absf(offset.y) > EXIT_REACH_HEIGHT:
				continue
			offset.y = 0.0
			if offset.length() <= nearest_distance:
				nearest_distance = offset.length()
				_nearby_exit = str(object_name)
				_nearby_exit_focus = point["focus"]


## Which of `object_names` (exit objects, `RoomContent.EXIT_OBJECTS`) have a place in reach of the player, in the given
## order; empty off a chapter stage or while a transition plays. The host asks it for what the X-ray shows (#127).
func exit_objects_in_reach(object_names: Array) -> Array:
	var found: Array = []
	if _chapter_stage == null or player == null or _exit_time >= 0.0 or _door_time >= 0.0:
		return found
	for object_name: Variant in object_names:
		for point: Dictionary in _chapter_stage.exit_points(str(object_name)):
			var offset: Vector3 = (point["reach"] as Vector3) - player.position
			if absf(offset.y) <= EXIT_REACH_HEIGHT and Vector2(offset.x, offset.z).length() <= EXIT_REACH_RADIUS:
				found.append(object_name)
				break
	return found


## Starts the exit transition toward the object's place nearest the player (the one in reach, or the door walked out
## through); an object the room lacks pushes the view straight ahead.
func _start_exit_transition(object_name: String) -> void:
	_exit_eye = player.position + Vector3(0.0, EYE_HEIGHT, 0.0)
	_exit_focus = _exit_eye + Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)) * Vector3.FORWARD
	if object_name == _nearby_exit:
		_exit_focus = _nearby_exit_focus
	else:
		var nearest := INF
		for point: Dictionary in _chapter_stage.exit_points(object_name):
			var distance := (point["reach"] as Vector3).distance_to(player.position)
			if distance < nearest:
				nearest = distance
				_exit_focus = point["focus"]
	_exit_object = object_name
	_exit_from_look = Vector2(yaw, pitch)
	_exit_to_look = _exit_from_look
	var direction := _exit_focus - _exit_eye
	# An object straight above or below (a lamp overhead) keeps the yaw; the pitch stays inside the usual look range.
	if Vector2(direction.x, direction.z).length() > EXIT_OVERHEAD_REACH:
		_exit_to_look.x = rad_to_deg(atan2(-direction.x, -direction.z))
	if direction.length_squared() > 0.0001:
		_exit_to_look.y = clampf(rad_to_deg(asin(clampf(direction.normalized().y, -1.0, 1.0))), MIN_PITCH, MAX_PITCH)
	_exit_time = 0.0
	player.velocity = Vector3.ZERO
	clear_nearby_targets()
	nearby_targets_changed.emit()


## Turns the look to the exit object and pushes the view in; when the transition ends the next ensure builds the next
## round. Open settings holds it.
func _advance_exit_transition(delta: float) -> void:
	if _paused:
		return
	_exit_time += maxf(delta, 0.0)
	player.velocity = Vector3.ZERO
	# The turn is a function of the time alone, so it looks the same at any frame rate.
	var turn := smoothstep(0.0, EXIT_TRANSITION_SECONDS * 0.4, _exit_time)
	yaw = rad_to_deg(lerp_angle(deg_to_rad(_exit_from_look.x), deg_to_rad(_exit_to_look.x), turn))
	pitch = lerpf(_exit_from_look.y, _exit_to_look.y, turn)
	if _exit_time >= EXIT_TRANSITION_SECONDS:
		_exit_time = -1.0
		_exit_object = ""


func _exit_view_position() -> Vector3:
	var push := smoothstep(0.0, EXIT_TRANSITION_SECONDS, _exit_time) * EXIT_PUSH_SHARE
	return _exit_eye.lerp(_exit_focus, push)


## Where the ride of the elevator the player is in stands (`ElevatorCar.ride`), or empty when none plays.
func _elevator_ride() -> Dictionary:
	if _rides_on:
		return {"progress": 0.0} if _crossing.riding() or _crossing.before_own_eyes() else {}
	if in_dream():
		return _ending.arrival_ride()
	return _chapter_stage.elevator_ride() if _chapter_stage != null else {}


func _elevator_riding() -> bool:
	return not _elevator_ride().is_empty()


func _elevator_sealed() -> bool:
	return _chapter_stage != null and _chapter_stage.elevator_sealed()


## The look is held on the place of the hidden floor's button.
func _elevator_holds_look() -> bool:
	return float(_elevator_ride().get("weight", 0.0)) > 0.0


func _start_door_walk() -> void:
	_door_time = 0.0
	_door_from = player.position
	player.velocity = Vector3.ZERO
	nearby_targets_changed.emit()


## Walks the player into the passage's light; when the walk ends the next ensure builds the next stage.
func _advance_door_opening(delta: float) -> void:
	if _paused:
		return
	_door_time += maxf(delta, 0.0)
	var through: Vector3 = _chapter_stage.door_position() + DOOR_WALK_THROUGH
	through.y = _door_from.y
	var walk := smoothstep(0.0, DOOR_TRANSITION_SECONDS, _door_time)
	player.position = _door_from.lerp(through, walk)
	player.velocity = Vector3.ZERO
	yaw = rad_to_deg(lerp_angle(deg_to_rad(yaw), 0.0, walk))
	pitch = lerpf(pitch, 0.0, walk)
	if _door_time >= DOOR_TRANSITION_SECONDS:
		_door_time = -1.0


## The host hides the street and the player together while the phone is down.
func _street_shown() -> bool:
	return player == null or player.visible


func _safe_inset() -> float:
	return CHAPTER_SAFE_INSET if _chapter_stage != null else SAFE_INSET


func _contains_playable(position: Vector3, inset: float) -> bool:
	if _chapter_stage != null:
		return _chapter_stage.contains_playable_position(position, inset)
	return floor != null and floor.contains_playable_position(position, inset)


func _clamp_playable(position: Vector3, inset: float) -> Vector3:
	if _chapter_stage != null:
		return _chapter_stage.clamp_to_playable_position(position, inset)
	return floor.clamp_to_playable_position(position, inset)


func _start_position() -> Vector3:
	if _chapter_stage != null:
		return _chapter_stage.start_position()
	return floor.start_position()


func apply_palette(palette: Dictionary) -> void:
	if floor != null and is_instance_valid(floor):
		floor.apply_palette(palette)


func set_street_shown(shown: bool) -> void:
	if floor != null and is_instance_valid(floor):
		floor.visible = shown and _chapter_stage == null and not in_dream() and not _rides_on
	if _chapter_stage != null and is_instance_valid(_chapter_stage):
		_chapter_stage.visible = shown
	if player != null and is_instance_valid(player):
		player.visible = shown


func pose() -> Dictionary:
	var look_pose := {
		"player_position": player.position if player != null else Vector3.ZERO,
		"yaw": yaw,
		"pitch": pitch,
		"has_player": player != null,
	}
	# A look that something holds stays still: the shake is the walking player's own.
	if _walk_sway.strength() > 0.0 and not _terminal_active and _exit_time < 0.0 and not _crt_focus_playing() and not _elevator_holds_look():
		look_pose["sway_offset"] = _walk_sway.offset()
		look_pose["sway_turn"] = _walk_sway.turn()
		look_pose["sway_swing"] = _walk_sway.swing()
	if in_dream():
		look_pose.merge(_ending.view(Vector2(yaw, pitch)), true)
	if _terminal_active and _crt_screen() != null:
		look_pose["view_position"] = _terminal_view_position()
	if _exit_time >= 0.0:
		look_pose["view_position"] = _exit_view_position()
	if _crt_focus_playing():
		_lay_crt_focus_over(look_pose)
	if _elevator_holds_look():
		_lay_elevator_focus_over(look_pose)
	return look_pose


## Round one's CRT focus cinematic turns the look from the player's own to the CRT's glass and narrows the view, and
## while the room is isolated the camera sees only the CRT's layer. The player's own yaw and pitch stay untouched, so
## the look comes back to them.
func _lay_crt_focus_over(look_pose: Dictionary) -> void:
	var focus: Dictionary = _chapter_stage.crt_focus()
	var weight := float(focus.get("weight", 0.0))
	_turn_pose_to(look_pose, player.position + Vector3(0.0, EYE_HEIGHT, 0.0), focus.get("target", Vector3.ZERO), weight)
	look_pose["fov"] = lerpf(TERMINAL_VIEW_FOV, CRT_FOCUS_FOV, weight)
	if bool(focus.get("isolated", false)):
		look_pose["cull_mask"] = int(focus.get("layer", 0))


## The elevator's ride takes the view in front of the panel and holds it on the hidden floor's place there; the player
## and their own look stay where they are, so the view comes back to them.
func _lay_elevator_focus_over(look_pose: Dictionary) -> void:
	var ride := _elevator_ride()
	var weight := float(ride.get("weight", 0.0))
	var view: Vector3 = ride.get("view_position", Vector3.ZERO)
	_turn_pose_to(look_pose, view, ride.get("target", Vector3.ZERO), weight)
	look_pose["view_position"] = (player.position + Vector3(0.0, EYE_HEIGHT, 0.0)).lerp(view, weight)
	look_pose["fov"] = lerpf(TERMINAL_VIEW_FOV, float(ride.get("fov", TERMINAL_VIEW_FOV)), weight)


## Turns the pose's look from the player's own toward `target` as seen from `eye`, by `weight`.
func _turn_pose_to(look_pose: Dictionary, eye: Vector3, target: Vector3, weight: float) -> void:
	var direction := target - eye
	if direction.length_squared() <= 0.0001:
		return
	var to_yaw := rad_to_deg(atan2(-direction.x, -direction.z))
	var to_pitch := rad_to_deg(asin(clampf(direction.normalized().y, -1.0, 1.0)))
	look_pose["yaw"] = rad_to_deg(lerp_angle(deg_to_rad(yaw), deg_to_rad(to_yaw), weight))
	look_pose["pitch"] = lerpf(pitch, to_pitch, weight)


func _crt_focus_playing() -> bool:
	return _chapter_stage != null and _chapter_stage.crt_focus_playing()


func restore_world_pose(world_data: Dictionary) -> void:
	if world_data.is_empty() or player == null or floor == null:
		return
	# The dream is walked from its beginning: only the portal, which knows where it leads, puts the player into it. To floor
	# two one comes by the elevator.
	if _rides_on or in_dream() and not world_data.has("to_passage"):
		return
	var saved_position: Variant = world_data.get("player_position", Vector3.ZERO)
	# A save made while the white door opened is already past the opening; its pose belongs to the old stage.
	if _chapter_stage != null and saved_position is Vector3 and not _chapter_stage.contains_playable_position(saved_position):
		return
	if saved_position is Vector3:
		_last_safe_position = saved_position if in_dream() else _clamp_playable(saved_position, _safe_inset())
		player.position = _last_safe_position
		player.velocity = Vector3.ZERO
	yaw = wrapf(float(world_data.get("yaw", 0.0)), -180.0, 180.0)
	pitch = clampf(float(world_data.get("pitch", 0.0)), -68.0, 72.0)


func world_save_pose() -> Dictionary:
	# Leaving by an exit or the elevator the state is already past this stage (the next round, or the passage after the last): no
	# pose of this stage belongs to it, so the next one starts at its own beginning. The dream and floor two always do.
	if _exit_time >= 0.0 or _elevator_riding() or in_dream() or _rides_on:
		return {}
	var look_pose := pose()
	return {
		"player_position": look_pose.get("player_position", Vector3.ZERO),
		"yaw": look_pose.get("yaw", 0.0),
		"pitch": look_pose.get("pitch", 0.0),
	}


func update_authored_events(delta: float, camera_forward: Vector3) -> void:
	if floor == null or player == null or _chapter_stage != null or in_dream() or _rides_on:
		return
	floor.update_authored_events(delta, player.global_position, camera_forward)


func _should_recover_player() -> bool:
	if player == null or floor == null:
		return false
	if player.position.y < FALL_RECOVERY_Y:
		return true
	return not _contains_playable(player.position, -2.0)


func _recover_player() -> void:
	if player == null or floor == null:
		return
	var recovery_position := _last_safe_position
	if not _contains_playable(recovery_position, _safe_inset()):
		recovery_position = _start_position()
	recovery_position = _clamp_playable(recovery_position, _safe_inset())
	# The street's ground is flat; a chapter stage keeps the height it was safe at (the basement landing is raised).
	if _chapter_stage == null:
		recovery_position.y = 0.08
	player.position = recovery_position
	player.velocity = Vector3.ZERO


func _item_data(item: Area3D) -> Dictionary:
	return {
		"id": str(item.get_meta("item_id", "")),
		"label": str(item.get_meta("display_name", "街区遗物")),
		"effect": str(item.get_meta("item_effect", "")),
		"value": item.get_meta("item_value", 0),
		"description": str(item.get_meta("item_description", "")),
	}


func _actor_data(actor: Area3D) -> Dictionary:
	return {
		"actor_id": str(actor.get_meta("actor_id", "actor")),
		"actor_type": str(actor.get_meta("actor_type", "npc")),
		"actor_label": str(actor.get_meta("display_name", "对方")),
	}


func _string_ids(value: Variant) -> Array[String]:
	var ids: Array[String] = []
	if value is Array:
		for item in value:
			ids.append(str(item))
	return ids


func _load_texture(load_texture: Callable, texture_path: String) -> Texture2D:
	if not load_texture.is_valid() or texture_path.is_empty():
		return null
	return load_texture.call(texture_path) as Texture2D


func _find_actor(actor_id: String) -> Area3D:
	if actor_id.is_empty():
		return null
	if nearby_actor != null and str(nearby_actor.get_meta("actor_id", "")) == actor_id:
		return nearby_actor
	if active_actor != null and is_instance_valid(active_actor) and str(active_actor.get_meta("actor_id", "")) == actor_id:
		return active_actor
	var actors: Array[Area3D] = []
	if _chapter_stage != null:
		actors = _chapter_stage.interactable_actors()
	elif floor != null:
		actors = floor.get_interactable_actors()
	for actor in actors:
		if str(actor.get_meta("actor_id", "")) == actor_id:
			return actor
	return null


func _find_item(item_id: String) -> Area3D:
	if item_id.is_empty():
		return null
	if nearby_item != null and str(nearby_item.get_meta("item_id", "")) == item_id:
		return nearby_item
	if floor == null:
		return null
	for item in floor.get_interactable_items():
		if str(item.get_meta("item_id", "")) == item_id:
			return item
	return null
