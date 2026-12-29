@abstract
class_name ElevatorRideLevel
extends Node3D
## What can stand before the elevator's doors on floor two (`ElevatorRideCrossing.arrive_at`): the hotel (`HotelVisit`), or the plain room
## that stands in for it. Its origin is the middle of the doorway on the floor, x to the right, y up; the level lies at z < 0.
## Whoever walks the player across tells it when they have come out of the elevator (`receive`), where they stand after each tick (`walked`)
## and where they look whenever that changes (`look`). A level that films them itself takes the player's camera behind the shut doors already
## (`take_camera`) and says so (`is_filmed`).

const WordsOfLevel = preload("res://scripts/words/word_level.gd")


## The player has gone from this floor by its exit, and there is nothing more to see of it: whoever walks them across takes them on.
signal left()


## Begins to make it. It may take its time: until `is_built` it cannot be put before the doors. What has to be read for it behind the running game is
## read as `one_file.gd` does it, because the program may be closed meanwhile.
@abstract func build() -> void


func is_built() -> bool:
	return true


## Nobody wants it any more, and it stands nowhere yet: it goes, once whatever is still being made of it has come in.
func dismiss(_tree: SceneTree) -> void:
	queue_free()


## The level stands before the shut doors, and the player's camera draws it for the first time, unseen behind the security camera's picture. A level
## that films the player itself takes `camera` now, so that nothing of it has to be made ready when the player comes out; `car` is the elevator, which
## it films as well. Where the camera is until then, and on its way into the player's eyes, the ride sees to (`ElevatorRideCrossing`): the level goes on
## putting it where the player's eyes are.
func take_camera(_camera: Camera3D, _car: ElevatorCar) -> void:
	pass


## Nothing but black is on the screen: the moment for whatever of the level holds the picture up. Told in every tick of the ride's blacks, once the
## level stands before the doors.
func nobody_sees() -> void:
	pass


## The player has stepped over the threshold; `car` stands open behind them.
func receive(_body: CharacterBody3D, _camera: Camera3D, _car: ElevatorCar) -> void:
	pass


func walked(_feet: Vector3, _on_floor: bool, _delta: float) -> void:
	pass


## The picture is still on its way into the player's eyes and shows them walking from behind: how far the step that is seen has gone (0 to 1), or below 0
## once nobody sees it. A level that lets their steps be heard keeps time with it.
func keep_step(_gone: float) -> void:
	pass


## The picture is the player's own from now on: at once where it is cut at the threshold, else when the camera has come into their eyes. What only they
## are to see, or what moves their view, waits for this. Told once, after `receive`.
func camera_has_come() -> void:
	pass


## Where the player looks (degrees).
func look(_yaw: float, _pitch: float) -> void:
	pass


## The level shows the player something and they have no say in it: their keys and their mouse count for nothing, and nobody offers them anything.
func shows() -> bool:
	return false


## Where the player's body goes (m/s) when their keys want `wanted`: whoever walks them across asks this every tick, as long as the level does not `lead`.
func steer(wanted: Vector3) -> Vector3:
	return wanted


## Where the player looks (yaw, pitch, degrees) after one more tick, if it were `look` by their mouse.
func own_look(look: Vector2) -> Vector2:
	return look


## The world is held: settings are open, or the window is out of focus.
func set_paused(_paused: bool) -> void:
	pass


## The player's camera is in the level's hands: nobody lays a filter over its picture, nobody moves it after the level but the ride until it is in the
## player's eyes (`ElevatorRideCrossing`), and the level lets their steps be heard itself.
func is_filmed() -> bool:
	return false


## The level has rules of its own that move the player: whoever walks them across asks it every tick where they are (`lead`) instead of moving
## their body and saying so (`walked`), and passes on the X-ray (`hold_xray`) and F (`use`).
func leads() -> bool:
	return false


## One tick of the player's walk: `wish` is where the keys want to go (x to the right, y ahead, each -1 to 1). Answers where their feet are now;
## they look along its -z.
func lead(_delta: float, _wish: Vector2, _runs: bool) -> Transform3D:
	return global_transform


## The X-ray is held up, by its key or in the hands: then `frame` is where, as a part of the screen (0 to 1, y down), or empty for the key.
func hold_xray(_held: bool, _frame: Rect2) -> void:
	pass


## F: whatever there is to do here with it. False when there is nothing.
func use() -> bool:
	return false


## Development and story seam: the player stands at a place of this floor by its name, with everything before it done. False where there is none.
func start_at(_place: String) -> bool:
	return false


## The words of this floor (`scripts/words/word_level.gd`): what stands on it, what the narrator says about it, what words may change. Null where
## there are none, or none yet. Asked every frame.
func words() -> WordsOfLevel:
	return null
