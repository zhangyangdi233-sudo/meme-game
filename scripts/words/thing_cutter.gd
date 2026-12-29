extends Node
## Gives a thing a body of its own that was built into one mesh with the walls round it: a door of a corridor whose light
## is baked. Its triangles are taken out of the wall's mesh and hung where the level wants them, with the same material, the
## same baked light and the same steps of detail. Nothing has to be prepared for it and no asset is added: any door of any
## corridor can be cut out at the moment somebody speaks of it.
##
## Nobody waits for it. The mesh is read back from the graphics card surface by surface, a few thousandths of a second in
## each frame, sorted on another thread, and all that was asked for together comes loose in one frame. A level that hears
## beforehand what a sentence is about (`word_level.gd`: `will_change`) has it ready before the sentence is over.
##
##     cutter.cut([{"wall": wall, "box": AABB(...), "called": ["door_"], "not": ["door_film_frame"], "into": shell}], then)
##
## Where many things are one surface (the church's), "marked" names what is wanted by the first custom number of its points.

const NOTHING := preload("res://shaders/words_nothing.gdshader")
const POINT := 12
## So long a frame may go on reading (microseconds); one surface is always read whole.
const READS_FOR := 2500
## So many times a surface is asked for that does not arrive.
const ASKS := 8

## The numbers the level's shaders want of every instance (`instance uniform`): a piece has those of its wall, always.
var numbers: Array[StringName] = []

var _jobs: Array[Job] = []
## The jobs that are being sorted, and what the other thread has of each wall: nobody else touches it meanwhile.
var _sorted_now: Array[Job] = []
var _lots: Array[Dictionary] = []
var _task := -1
## By the number the engine knows them by: a wall may be gone with its house when it is asked for next.
var _walls: Dictionary[int, Wall] = {}
var _nothing: ShaderMaterial


class Job:
	var wanted: Array = []
	var then := Callable()


class Wall:
	var stands: MeshInstance3D
	## The names of its materials, and what is left of the surfaces that have been read, by number.
	var names := PackedStringArray()
	var left := {}
	var asked := {}
	## All that is left, in place of the surfaces that have been put out of sight.
	var rest: MeshInstance3D
	var pieces: Array[MeshInstance3D] = []
	var numbers := {}
	## What it wears over all of its surfaces, if it does.
	var skin: Material


## `wanted`: for each piece "wall" (MeshInstance3D), "box" (in the wall's own axes), "called" and "not" (how the names of its
## materials begin), and "into": the node it is to hang under, where it stands now. They come loose together; then `then`
## is called. Where nothing was found nothing is hung up.
func cut(wanted: Array, then := Callable()) -> void:
	var job := Job.new()
	job.wanted = wanted
	job.then = then
	_jobs.append(job)
	set_process(true)


func is_busy() -> bool:
	return not _jobs.is_empty() or _task >= 0


## All that has been asked for, at once: for whoever cannot wait.
func finish() -> void:
	while is_busy():
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_put_up()
		else:
			_read(INF)
			_begin_sorting()


## A number of the walls has changed (their light): the pieces follow at the next frame anyway, this does it now.
func keep_up() -> void:
	for id: int in _walls.keys():
		var wall := _walls[id]
		if not is_instance_valid(wall.stands):
			_walls.erase(id)
			continue
		if wall.rest == null:
			continue
		for number in numbers:
			var value: Variant = wall.stands.get_instance_shader_parameter(number)
			if value == null or value == wall.numbers.get(number):
				continue
			wall.numbers[number] = value
			for piece: Variant in [wall.rest] + wall.pieces:
				if is_instance_valid(piece):
					(piece as MeshInstance3D).set_instance_shader_parameter(number, value)


func _process(_delta: float) -> void:
	keep_up()
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_put_up()
	elif not _jobs.is_empty() and _read(READS_FOR):
		_begin_sorting()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_jobs.clear()


# --- reading ------------------------------------------------------------------------------------------------------------


func _wall_of(stands: MeshInstance3D) -> Wall:
	var id := stands.get_instance_id()
	if not _walls.has(id):
		var wall := Wall.new()
		wall.stands = stands
		for number in stands.mesh.get_surface_count():
			wall.names.append(name_of(stands.mesh, number))
		_walls[id] = wall
	return _walls[id]


## What the material of a surface is called: its file's name.
static func name_of(mesh: Mesh, number: int) -> String:
	var material := mesh.surface_get_material(number)
	return material.resource_path.get_file().get_basename() if material != null else ""


## Reads what the first job still lacks, for so many microseconds. True when nothing is missing any more.
func _read(for_long: float) -> bool:
	var until := Time.get_ticks_usec() + for_long
	for want: Dictionary in _jobs[0].wanted:
		var stands: Variant = want["wall"]
		if not is_instance_valid(stands):
			continue
		var wall := _wall_of(stands)
		for number in wall.names.size():
			if wall.left.has(number) or not _is_called(wall.names[number], want):
				continue
			var surface := _surface(wall.stands.mesh, number)
			wall.asked[number] = int(wall.asked.get(number, 0)) + 1
			if not has_arrived(surface) and int(wall.asked[number]) < ASKS and for_long != INF:
				return false
			wall.left[number] = surface
			if Time.get_ticks_usec() > until:
				return false
	return true


func _is_read(job: Job) -> bool:
	for want: Dictionary in job.wanted:
		if not is_instance_valid(want["wall"]):
			continue
		var wall := _wall_of(want["wall"])
		for number in wall.names.size():
			if not wall.left.has(number) and _is_called(wall.names[number], want):
				return false
	return true


## Whether a surface was really handed over: a graphics card that has too much to do answers with nothing but zeros. It is asked
## again then, in one of the next frames.
static func has_arrived(raw: Dictionary) -> bool:
	for part: String in ["vertex_data", "attribute_data", "index_data"]:
		var begins := (raw.get(part, PackedByteArray()) as PackedByteArray).slice(0, 48)
		if begins.size() == 48 and begins.count(0) == 48:
			return false
	return true


## A surface as `ArrayMesh` keeps it.
static func _surface(mesh: Mesh, number: int) -> Dictionary:
	var raw := RenderingServer.mesh_get_surface(mesh.get_rid(), number)
	var steps := []
	for step: Dictionary in raw.get("lods", []):
		steps.append_array([step["edge_length"], step["index_data"]])
	raw["lods"] = steps
	raw["material"] = mesh.surface_get_material(number)
	return raw


# --- sorting, on another thread -----------------------------------------------------------------------------------------


func _begin_sorting() -> void:
	_sorted_now = _jobs.filter(_is_read)
	_jobs = _jobs.filter(func(job: Job) -> bool: return job not in _sorted_now)
	var by_wall := {}
	for job in _sorted_now:
		for want: Dictionary in job.wanted:
			if is_instance_valid(want["wall"]):
				by_wall.get_or_add(want["wall"], []).append(want)
	_lots.clear()
	for stands: MeshInstance3D in by_wall:
		var wall := _wall_of(stands)
		_lots.append({"wall": wall, "names": wall.names, "left": wall.left.duplicate(), "wanted": by_wall[stands], "taken": []})
	_task = WorkerThreadPool.add_task(_sort.bind(_lots), false, "Cutting things out of walls")


static func _sort(lots: Array[Dictionary]) -> void:
	for lot in lots:
		var left: Dictionary = lot["left"]
		var names: PackedStringArray = lot["names"]
		for want: Dictionary in lot["wanted"]:
			var taken := []
			for number: int in left:
				var surface: Dictionary = left[number]
				if surface.is_empty() or not _is_called(names[number], want) or not (surface["aabb"] as AABB).intersects(want["box"]):
					continue
				# All of it lies in there (a bedspread, a curtain): there is nothing to be sorted.
				if (want["box"] as AABB).encloses(surface["aabb"]) and (want.get("marked", []) as Array).is_empty():
					taken.append(surface)
					left[number] = {}
					continue
				var parts := _split(surface, want["box"], want.get("marked", []))
				if not parts.is_empty():
					taken.append(_packed(parts[1]))
					left[number] = parts[0]
			(lot["taken"] as Array).append(taken)


# --- putting it up ------------------------------------------------------------------------------------------------------


func _put_up() -> void:
	for lot in _lots:
		var wall: Wall = lot["wall"]
		if not is_instance_valid(wall.stands):
			continue
		wall.left = lot["left"]
		if wall.rest == null:
			wall.skin = wall.stands.material_override
			if wall.skin != null:
				wall.stands.material_override = null
				for number in wall.names.size():
					wall.stands.set_surface_override_material(number, wall.skin)
			wall.rest = _instance(wall, null)
			wall.stands.add_child(wall.rest)
		wall.rest.mesh = _mesh_of(wall.left.values())
		for number: int in wall.left:
			wall.stands.set_surface_override_material(number, _not_there())
		for index in (lot["wanted"] as Array).size():
			var into: Variant = lot["wanted"][index]["into"]
			var taken: Array = lot["taken"][index]
			if taken.is_empty() or not is_instance_valid(into):
				continue
			var piece := _instance(wall, _mesh_of(taken))
			(into as Node3D).add_child(piece)
			piece.global_transform = wall.stands.global_transform
			wall.pieces.append(piece)
	_lots.clear()
	var done := _sorted_now
	_sorted_now = []
	for job in done:
		if job.then.is_valid():
			job.then.call()


func _not_there() -> ShaderMaterial:
	if _nothing == null:
		_nothing = ShaderMaterial.new()
		_nothing.shader = NOTHING
	return _nothing


## An instance that looks like the wall it comes from: its layers and the numbers its shaders want.
func _instance(wall: Wall, mesh: Mesh) -> MeshInstance3D:
	var from := wall.stands
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = wall.skin
	piece.layers = from.layers
	piece.cast_shadow = from.cast_shadow
	piece.gi_mode = from.gi_mode
	piece.lod_bias = from.lod_bias
	for number in numbers:
		var value: Variant = from.get_instance_shader_parameter(number)
		if value != null:
			wall.numbers[number] = value
			piece.set_instance_shader_parameter(number, value)
	return piece


static func _mesh_of(surfaces: Array) -> ArrayMesh:
	var made := ArrayMesh.new()
	made.set("_surfaces", surfaces.filter(func(surface: Dictionary) -> bool: return not surface.is_empty()))
	return made


# --- the triangles ------------------------------------------------------------------------------------------------------


static func _is_called(name: String, want: Dictionary) -> bool:
	for not_this: String in want.get("not", []):
		if name.begins_with(not_this):
			return false
	for begins: String in want["called"]:
		if name.begins_with(begins):
			return true
	return false


## Where the points of a surface are, as it was read.
static func points_of(surface: Dictionary) -> PackedVector3Array:
	return (surface["vertex_data"] as PackedByteArray).slice(0, int(surface["vertex_count"]) * POINT).to_vector3_array()


## [the surface without what is in the box ({} if nothing is left), only what is in it]; empty if nothing is. `marked`: only what bears one
## of these numbers, if there are any.
static func _split(surface: Dictionary, box: AABB, marked: Array) -> Array:
	var count: int = surface["vertex_count"]
	var points := points_of(surface)
	var format: int = surface["format"]
	var marks: PackedByteArray = surface.get("attribute_data", PackedByteArray())
	var stride := RenderingServer.mesh_surface_get_format_attribute_stride(format, count)
	var begins := RenderingServer.mesh_surface_get_format_offset(format, count, Mesh.ARRAY_CUSTOM0)
	var inside := PackedByteArray()
	inside.resize(count)
	var found := 0
	for index in count:
		if box.has_point(points[index]) and (marked.is_empty() or roundi(marks.decode_float(begins + index * stride)) in marked):
			inside[index] = 1
			found += 1
	if found == 0:
		return []
	var wide := count > 65536
	var sorted := _sorted(surface["index_data"], wide, inside)
	if (sorted[1] as PackedByteArray).is_empty():
		return []
	var out := _with(surface, sorted[0], wide)
	var own := _with(surface, sorted[1], wide)
	var steps: Array = surface.get("lods", [])
	var out_steps := []
	var own_steps := []
	for step in range(0, steps.size(), 2):
		sorted = _sorted(steps[step + 1], wide, inside)
		if not (sorted[0] as PackedByteArray).is_empty():
			out_steps.append_array([steps[step], sorted[0]])
		if not (sorted[1] as PackedByteArray).is_empty():
			own_steps.append_array([steps[step], sorted[1]])
	if not out.is_empty():
		out["lods"] = out_steps
	own["lods"] = own_steps
	own["aabb"] = box.intersection(surface["aabb"])
	return [out, own]


static func _with(surface: Dictionary, index_data: PackedByteArray, wide: bool) -> Dictionary:
	if index_data.is_empty():
		return {}
	var made := surface.duplicate()
	made["index_data"] = index_data
	made["index_count"] = index_data.size() / (4 if wide else 2)
	return made


## The triangles outside and inside, as they stand in the buffer. What belongs together stands together, so that whole runs
## are taken at once.
static func _sorted(index_data: PackedByteArray, wide: bool, inside: PackedByteArray) -> Array:
	var triangle := 12 if wide else 6
	var halves: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
	var from := 0
	var side := -1
	for at in range(0, index_data.size(), triangle):
		var here := inside[index_data.decode_u32(at) if wide else index_data.decode_u16(at)]
		if here != side:
			if side >= 0:
				halves[side].append_array(index_data.slice(from, at))
			from = at
			side = here
	if side >= 0:
		halves[side].append_array(index_data.slice(from))
	return halves


## A surface with only the vertices it needs: a door out of a wall with forty of them would else carry all forty about.
static func _packed(surface: Dictionary) -> Dictionary:
	var count: int = surface["vertex_count"]
	var wide := count > 65536
	var number := PackedInt32Array()
	number.resize(count)
	number.fill(-1)
	var order := PackedInt32Array()
	var steps: Array = (surface.get("lods", []) as Array).duplicate()
	var lists: Array[PackedByteArray] = [surface["index_data"]]
	for step in range(1, steps.size(), 2):
		lists.append(steps[step])
	var decoded: Array[PackedInt32Array] = []
	for list in lists:
		var indices := PackedInt32Array()
		var size := 4 if wide else 2
		indices.resize(list.size() / size)
		for index in indices.size():
			var vertex := list.decode_u32(index * size) if wide else list.decode_u16(index * size)
			if number[vertex] < 0:
				number[vertex] = order.size()
				order.append(vertex)
			indices[index] = number[vertex]
		decoded.append(indices)
	var made := surface.duplicate()
	var format: int = surface["format"]
	var points := RenderingServer.mesh_surface_get_format_vertex_stride(format, count)
	var ways := RenderingServer.mesh_surface_get_format_normal_tangent_stride(format, count)
	var rest := RenderingServer.mesh_surface_get_format_attribute_stride(format, count)
	made["vertex_data"] = _picked(surface["vertex_data"], order, points, 0) + _picked(surface["vertex_data"], order, ways, count * points)
	if surface.has("attribute_data"):
		made["attribute_data"] = _picked(surface["attribute_data"], order, rest, 0)
	made["vertex_count"] = order.size()
	var narrow := order.size() <= 65536
	made["index_data"] = _bytes(decoded[0], narrow)
	made["index_count"] = decoded[0].size()
	for step in range(1, steps.size(), 2):
		steps[step] = _bytes(decoded[(step + 1) / 2], narrow)
	made["lods"] = steps
	return made


static func _picked(from: PackedByteArray, order: PackedInt32Array, stride: int, begins: int) -> PackedByteArray:
	var out := PackedByteArray()
	if stride == 0:
		return out
	# Runs of vertices are copied at once here too.
	var first := 0
	for index in range(1, order.size() + 1):
		if index == order.size() or order[index] != order[index - 1] + 1:
			out.append_array(from.slice(begins + order[first] * stride, begins + (order[index - 1] + 1) * stride))
			first = index
	return out


static func _bytes(indices: PackedInt32Array, narrow: bool) -> PackedByteArray:
	if not narrow:
		return indices.to_byte_array()
	var out := PackedByteArray()
	out.resize(indices.size() * 2)
	for index in indices.size():
		out.encode_u16(index * 2, indices[index])
	return out
