@abstract
class_name FloorTwoPiece
extends Node3D
## One piece of floor two as it is drawn: a stretch of corridor, a ring of a twisted one, a room, a sign. It lies in the
## plan's own axes (x to the right, y ahead, z up) round the same origin and at the same size as the white box's piece
## of that name, so a modelled one can take its place (`FloorTwoPieces`).


## How bright the piece's own lamps are, from 0 (out) to 1 (as built). A vanishing road's lengths go dark by this, a
## storey further off and a ring still turned away stay dim by it. A ringing phone goes a little over 1.
@abstract func set_light(level: float) -> void


## The same for one corridor or crossing of a piece that holds many, by its name in the plan.
func set_light_of(_cell: String, _level: float) -> void:
	pass


## How much of the piece is there, 0 to 1: water that has run so far.
func set_share(_share: float) -> void:
	pass


## Only for pieces that were asked for as one-sided (`FloorTwoPieces.piece`): the others are always everywhere.
## `looks`: in which looks of the floor it is there (`FloorTwoLooks`), 2 to each, added up; 0 in all of them.
func be_seen(_looks: int) -> void:
	pass


## Where the one who sees it stands, in the plan: a large piece may leave out what cannot be seen from there.
func look_from(_place: Vector2) -> void:
	pass
