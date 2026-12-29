extends Node3D
## The spring in front of the altar: red water heaves, breaks open and goes on like a pulse. Its shape was simulated (source_assets/church_v1/tools/
## fountain.py, the clip's own water): one mesh for each 24th of a second, and between two of them every corner flies on by its own velocity. After the
## outbreak the last beats go round. The drops fly by themselves, each on the path it had in the clip.
## Everything is given in the spring's own axes: x right, y up, -z towards the altar, y 0 the platform under the water. (No class_name: preload it.)

const HOME := "res://assets/floor_three_church/spring.res"
const SHADERS := "res://shaders/church/"
const FPS := 24.0
## From the first swelling to the outbreak, and between two beats of the pulse, in seconds.
const SWELL := 0.45
const BEAT := 0.875
## Drops that leave the water within so many seconds are drawn together, and only while one of them is in the air.
const BUNCH := 0.12
const REACH := AABB(Vector3(-4.0, -0.5, -4.0), Vector3(8.0, 3.5, 8.0))

## Seconds since the water began to swell; below 0 there is no spring yet.
var seconds := -1.0
var materials: Array[ShaderMaterial] = []
## What a single drop is drawn with.
var drop: Mesh

var _frames: Array = []
var _loop_from := 0
var _shown := -2
var _water := MeshInstance3D.new()
var _mound := MeshInstance3D.new()
var _drops := Node3D.new()
## The drops in bunches, by the moment they leave the water: [node, first, last, longest flight, whether they go round].
var _bunches: Array[Array] = []
var _rehearsed := -1


## Reads what it is made of; may run on a thread.
func read() -> void:
	if not ResourceLoader.exists(HOME):
		return
	var kept: Resource = load(HOME)
	_frames = kept.get_meta("frames")
	_loop_from = kept.get_meta("loop_from")
	drop = kept.get_meta("ball")
	var flying: PackedFloat32Array = kept.get_meta("drops")
	_drops.name = "Drops"
	var sorted := {}
	for k in range(0, flying.size(), 16):
		var rounds := flying[k + 15] > 0.5
		var bunch := int(floorf(flying[k + 12] / BUNCH)) * 2 + int(rounds)
		if not sorted.has(bunch):
			sorted[bunch] = [PackedFloat32Array(), INF, -INF, 0.0, rounds]
		var one: Array = sorted[bunch]
		one[0].append_array(flying.slice(k, k + 16))
		one[1] = minf(one[1], flying[k + 12])
		one[2] = maxf(one[2], flying[k + 12])
		one[3] = maxf(one[3], flying[k + 13])
	for bunch: int in sorted:
		var one: Array = sorted[bunch]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = kept.get_meta("ball")
		many.instance_count = one[0].size() / 16
		many.buffer = one[0]
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		_drops.add_child(node)
		_bunches.append([node, one[1], one[2], one[3], one[4]])


func is_here() -> bool:
	return not _frames.is_empty()


## `layers`: the drawing layers; the mirror in the water must see it too.
func place(layers: int) -> void:
	for part: String in ["water", "mound", "drops"]:
		var material := ShaderMaterial.new()
		material.shader = load(SHADERS + ("church_drops" if part == "drops" else "church_gush") + ".gdshader")
		material.set_shader_parameter("loop_seconds", _loop_seconds())
		material.set_shader_parameter("loop_from", _loop_from / FPS)
		material.set_shader_parameter("mound", part == "mound")
		material.render_priority = 2 if part == "drops" else 1								# after the water they rise from
		materials.append(material)
		var nodes: Array[Node] = _drops.get_children()
		if part != "drops":
			nodes = [_water if part == "water" else _mound]
		for node: GeometryInstance3D in nodes:
			node.material_override = material
			node.layers = 1 if part == "drops" else layers					# in the mirror its waves hide the drops
			node.custom_aabb = REACH
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if part != "drops":
				node.name = part.to_pascal_case()
				add_child(node)
	add_child(_drops)
	_mound.mesh = _disc()
	_show()


func begin() -> void:
	seconds = 0.0
	_show()


func stop() -> void:
	seconds = -1.0
	_show()


func advance(delta: float) -> void:
	if seconds >= 0.0:
		seconds += delta
		_show()


## Once in the dark, while nothing is lit and all of this is black on black: shows every frame and every drop, so that the graphics card has met them all
## before the outbreak. One step of it each time; true when it is done.
func rehearse() -> bool:
	if not is_here() or seconds >= 0.0 or _rehearsed >= _frames.size():
		return true
	_rehearsed += 1
	while _rehearsed < _frames.size() and _frames[_rehearsed] == null:
		_rehearsed += 1
	var going := _rehearsed < _frames.size()
	_water.mesh = _frames[_rehearsed] if going else null
	for node: Node3D in [_water, _mound, _drops]:
		node.visible = going
	for bunch in _bunches:
		bunch[0].visible = going
	return not going


## 0 between two beats, 1 at the height of one.
func pulse() -> float:
	var after := seconds - SWELL
	if after < 0.0:
		return 0.0
	var q := fmod(after, BEAT)
	return maxf(_push(q), 0.5 * _push(q - 0.30))


## Which of its frames is shown now, with what lies between two of them.
func frame_now() -> float:
	var at := seconds * FPS
	return at if at < _frames.size() or _frames.is_empty() else _loop_from + fmod(at - _loop_from, _frames.size() - _loop_from)


func _push(q: float) -> float:
	return clampf(q / 0.06, 0.0, 1.0) * exp(-maxf(0.0, q - 0.06) / 0.24)


func _loop_seconds() -> float:
	return maxf((_frames.size() - _loop_from) / FPS, 0.1)


func _show() -> void:
	var there := seconds >= 0.0 and is_here()
	for node: Node3D in [_water, _mound, _drops]:
		node.visible = there
	if not there:
		_shown = -2
		return
	var at := frame_now()
	var frame := int(at)
	if frame != _shown:
		_shown = frame
		_water.mesh = _frames[frame]
	_water.visible = _water.mesh != null
	for bunch in _bunches:
		var after: float = seconds - bunch[1]									# since the first of them left the water
		var lasting: float = bunch[2] - bunch[1] + bunch[3]
		bunch[0].visible = after >= 0.0 and (fmod(after, _loop_seconds()) if bunch[4] else after) <= lasting
	for material in materials:
		material.set_shader_parameter("between", (at - frame) / FPS)
		material.set_shader_parameter("seconds", seconds)
		material.set_shader_parameter("pulse", pulse())


## The water heaped up at the foot of the column: a flat disc, the shader lifts it.
func _disc() -> ArrayMesh:
	const RINGS := 26
	const SPOKES := 64
	var places := PackedVector3Array([Vector3.ZERO])
	var order := PackedInt32Array()
	for ring in RINGS:
		for spoke in SPOKES:
			places.append(Vector3(0.95 * pow((ring + 1.0) / RINGS, 1.25), 0.0, 0.0).rotated(Vector3.UP, TAU * spoke / SPOKES))
			var a := 1 + ring * SPOKES + spoke
			var b := 1 + ring * SPOKES + (spoke + 1) % SPOKES
			order.append_array([0, a, b] if ring == 0 else [a - SPOKES, a, b, a - SPOKES, b, b - SPOKES])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
