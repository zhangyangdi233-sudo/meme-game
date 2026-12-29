extends RefCounted
## Makes sure that what is loaded really arrives on the graphics card. The engine sends everything through one piece of memory. When that is full it waits
## for the card to fetch it, but for no longer than a second. While another program keeps the card busy a second is not enough: the next picture is then
## written over one that is still on its way, and a page of light holds another's, or half the hotel is black. The engine says nothing about it.
## So a level is read piece by piece, and if one piece took long enough for that to have happened everything is read once more (read(), was_too_busy()).
## And of the pages of light, the largest of all, single texels are read back, and a page that does not hold what was sent is sent again (settle()).
## (No class_name: whoever wants it preloads it.)

const SHADER_PATH := "res://shaders/page_spots.glsl"
## Milliseconds after which the engine gives the card up.
const GIVES_UP := 1000
## How often a level is read at most.
const ATTEMPTS := 3
## Texels looked at on every page, across and down.
const ACROSS := 16
const DOWN := 16
## Milliseconds: how long one question to the card goes on in all, waits for an answer, and lets a page travel before it is asked again.
const PATIENCE := 40000
const ANSWER := 6000
const TRAVEL := 200

## Somebody waits for the loading thread while the game stands still, because the program is being closed: the card cannot answer, so nothing is asked
## any more, and nothing more is read.
static var hurry := false
## Milliseconds the longest piece took since `begin()`.
static var _longest := 0
## Looks nobody waits for any more; the card may still answer them.
static var _late: Array[Look] = []


## One look at the card: what is asked and what it said, passed on from thread to thread.
class Look extends RefCounted:
	var picture: RID
	var spots: PackedInt32Array
	var held: PackedByteArray
	var answered := false
	var door := Mutex.new()

	func take(data: PackedByteArray) -> void:
		door.lock()
		held = data
		answered = true
		door.unlock()

	func has_answer() -> bool:
		door.lock()
		var so := answered
		door.unlock()
		return so


static func begin() -> void:
	_longest = 0


## Whether something that was sent since `begin()` may have been written over on its way.
static func was_too_busy() -> bool:
	return _longest >= GIVES_UP and not hurry


## Does `work`, which sends something to the card, and remembers how long that took.
static func send(work: Callable) -> Variant:
	var began := Time.get_ticks_msec()
	var made: Variant = work.call()
	_longest = maxi(_longest, Time.get_ticks_msec() - began)
	return made


## Loads a scene after everything it is made of, one thing after another.
static func read(path: String) -> Resource:
	var parts: Array[Resource] = []											# held until the scene has them
	for part in _parts(path, []):
		if hurry:
			return null
		parts.append(send(load.bind(part)))
	return send(load.bind(path))


## A picture for the card by itself, from an image that lies on the disk; null where there is none.
static func picture(path: String) -> ImageTexture:
	var image: Image = load(path) if ResourceLoader.exists(path) else null
	return null if image == null else send(func() -> ImageTexture: return ImageTexture.create_from_image(image))


## Takes from the card what `picture` shows; whoever still wears it is left with a small empty one.
static func empty(picture: Texture) -> void:
	if picture == null:
		return
	var nothing := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	var instead := RenderingServer.texture_2d_layered_create([nothing], RenderingServer.TEXTURE_LAYERED_2D_ARRAY) if picture is TextureLayered \
			else RenderingServer.texture_2d_create(nothing)
	RenderingServer.texture_replace(picture.get_rid(), instead)


## `pages` was made of `images` a moment ago; `again` gives one of them once more by its number. Returns how many pages had to be sent again, or -1 if it
## could not see to it.
static func settle(pages: Texture2DArray, images: Array[Image], again: Callable) -> int:
	if not _can_wait():
		return -1
	var spots := PackedInt32Array()
	var sent := PackedFloat32Array()
	for page in images.size():
		sent.append_array(texels(images[page], page, spots))
	var until := Time.get_ticks_msec() + PATIENCE
	var resent := {}
	var suspect := -1
	while Time.get_ticks_msec() < until and not hurry:
		var look := Look.new()
		look.picture = pages.get_rid()
		look.spots = spots
		RenderingServer.call_on_render_thread(_ask.bind(look))
		if not _wait(look.has_answer, ANSWER):
			_late.append(look)
			continue
		var wrong := first_wrong(sent, look.held.to_float32_array())
		if wrong < 0:
			return resent.size()
		# An answer can come too early as well, with nothing in it: only what is wrong twice is sent again.
		if wrong == suspect:
			resent[wrong] = true
			pages.update_layer(again.call(wrong), wrong)
			suspect = -1
		else:
			suspect = wrong
		_wait(func() -> bool: return false, TRAVEL)
	return -1


## What a page should hold at the places looked at, which are added to `spots`. A packed one has to be unpacked to tell.
static func texels(image: Image, page: int, spots: PackedInt32Array) -> PackedFloat32Array:
	if image.is_compressed():
		image = image.duplicate()
		image.decompress()
	var sent := PackedFloat32Array()
	for index in ACROSS * DOWN:
		var at := Vector2i((index % ACROSS * 2 + 1) * image.get_width() / (ACROSS * 2), (index / ACROSS * 2 + 1) * image.get_height() / (DOWN * 2))
		var texel := image.get_pixelv(at)
		spots.append_array([at.x, at.y, page, 0])
		sent.append_array([texel.r, texel.g, texel.b, texel.a])
	return sent


## The first page with a texel that is not what was sent; -1 if all of them are.
static func first_wrong(sent: PackedFloat32Array, held: PackedFloat32Array) -> int:
	if held.size() != sent.size():
		return 0
	for spot in range(0, sent.size(), 4):
		var most := maxf(maxf(sent[spot], sent[spot + 1]), sent[spot + 2])
		for channel in 3:
			if not absf(sent[spot + channel] - held[spot + channel]) <= 0.02 * most + 0.00001:
				return spot / 4 / (ACROSS * DOWN)
	return -1


## The card answers only while the game goes on drawing, so this is for a thread that loads.
static func _can_wait() -> bool:
	return RenderingServer.get_rendering_device() != null and OS.get_thread_caller_id() != OS.get_main_thread_id()


static func _wait(over: Callable, longest: int) -> bool:
	var until := Time.get_ticks_msec() + longest
	while Time.get_ticks_msec() < until and not hurry:
		if over.call():
			return true
		OS.delay_msec(4)
	return over.call()


## Everything `path` is made of, each thing after what it is made of itself.
static func _parts(path: String, known: Array[String]) -> Array[String]:
	for need in ResourceLoader.get_dependencies(path):
		var part := need.get_slice("::", need.get_slice_count("::") - 1)
		if part not in known:
			_parts(part, known)
			known.append(part)
	return known


## On the render thread.
static func _ask(look: Look) -> void:
	var device := RenderingServer.get_rendering_device()
	var picture := RenderingServer.texture_get_rd_texture(look.picture)
	var file := load(SHADER_PATH) as RDShaderFile
	if not picture.is_valid() or file == null:
		return
	var shader := device.shader_create_from_spirv(file.get_spirv())
	if not shader.is_valid():
		return
	var pipeline := device.compute_pipeline_create(shader)
	var asked := look.spots.to_byte_array()
	var from := device.storage_buffer_create(asked.size(), asked)
	var to := device.storage_buffer_create(asked.size())
	var sampler := device.sampler_create(RDSamplerState.new())
	var pages := RDUniform.new()
	pages.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	pages.binding = 0
	pages.add_id(sampler)
	pages.add_id(picture)
	var bound := device.uniform_set_create([pages, _buffer(1, from), _buffer(2, to)], shader, 0)
	var count := look.spots.size() / 4
	var numbers := PackedInt32Array([count, 0, 0, 0]).to_byte_array()
	var list := device.compute_list_begin()
	device.compute_list_bind_compute_pipeline(list, pipeline)
	device.compute_list_bind_uniform_set(list, bound, 0)
	device.compute_list_set_push_constant(list, numbers, numbers.size())
	device.compute_list_dispatch(list, ceili(count / 64.0), 1, 1)
	device.compute_list_end()
	device.buffer_get_data_async(to, look.take)
	for made: RID in [bound, pipeline, shader, from, to, sampler]:						# they go once the frame is over
		device.free_rid(made)


static func _buffer(binding: int, buffer: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	uniform.binding = binding
	uniform.add_id(buffer)
	return uniform
