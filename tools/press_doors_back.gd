extends SceneTree
## Presses back into the wall what of a corridor's guest-room doors pokes through it into one of the two rooms one walks through (`FloorTwoPlan.rooms`): the backs
## of the leaves and frames beside a room reach 2 cm farther than its end wall and were seen there as black strips. Only their depth changes, and only of corners
## that lie within the wall; the packed meshes stay as they are otherwise. Run it once after `build_floor_two_models.gd`:
##     godot --headless --path . --script tools/press_doors_back.gd

const MESHES := "res://assets/floor_two/real/meshes/maze_%s.res"
## Part, the wall's face in the room (y in the plan), and the side of it on which the room lies.
const DOORS := [["sc-3_7--4_7", 37.30, -1], ["sc-5_7--4_7", 37.30, -1], ["sc-4_5--3_5", 29.00, 1], ["sc-4_5--5_5", 29.00, 1], ["sc4_1-3_1", 8.60, 1]]
## So far behind the face they end, and so deep into the room is still such a corner (metres).
const BEHIND := 0.006
const POKES := 0.03
## The rooms' width: what lies beside them stays.
const BESIDE := 0.95
## How a corner lies in the packed mesh: all places first, three numbers each, the plan's y as the third of them, negated.
const PLACE := 12
const DEPTH := 8
const ROOMS_X := {37.30: Vector2(-22.1, -18.7), 29.00: Vector2(-22.1, -18.7), 8.60: Vector2(13.6, 17.0)}


func _initialize() -> void:
	for door: Array in DOORS:
		var path: String = MESHES % door[0]
		var mesh := load(path) as ArrayMesh
		var surfaces: Array = mesh.get("_surfaces")
		var moved := 0
		for surface: Dictionary in surfaces:
			assert(not int(surface.format) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			var data: PackedByteArray = surface.vertex_data
			var changed := false
			for vertex in int(surface.vertex_count):
				var at := vertex * PLACE
				var x := data.decode_float(at)
				var y := -data.decode_float(at + DEPTH)
				var width: Vector2 = ROOMS_X[door[1]]
				var into: float = (y - float(door[1])) * int(door[2])
				if into <= -BEHIND or into > POKES or x < width.x - BESIDE or x > width.y + BESIDE:
					continue
				data.encode_float(at + DEPTH, -(float(door[1]) - BEHIND * int(door[2])))
				moved += 1
				changed = true
			if changed:
				surface.vertex_data = data
		mesh.set("_surfaces", surfaces)
		var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d corners pressed back%s" % [door[0], moved, "" if err == OK else ", NOT SAVED: %s" % error_string(err)])
	quit()
