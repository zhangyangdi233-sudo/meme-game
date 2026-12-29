extends RefCounted
## What every surface of a level that was lit in Blender needs from outside its material: the pages of baked light, the noise, the pictures of the rain and
## the town behind the window; and the level's lamps. A folder is read once, by whoever asks first, on whatever thread that is.
## (No class_name: whoever wants it preloads it.)

const HIGHLIGHT_REACH := 9.0						## metres a lamp's highlight carries
const BEAM := 1.985									## how much stronger the 134 degree beam is straight below than an even glow of the same power
const DISC_LAYER := 2								## the lit lamp discs: reflection probes leave them out, the highlights stand for them
const DISC_RADIUS := 0.078
## Drawing layers of the rooms. A probe's box reaches a little past its walls, into the neighbours'; what lies there must not mirror its room, so each probe
## serves only the surfaces of its own room and whatever is on the first layer: what walks or was put there.
const ROOM_LAYERS := {"hall": 10, "corridor": 11, "right": 11, "room": 12, "far": 13, "left": 14}
const EVERY_LAYER := 0xFFFFF
const LAMP_SHADER := preload("res://shaders/hotel/hotel_lamp.gdshader")
const Guard := preload("res://scripts/world/upload_guard.gd")

static var _kept := {}
static var _door := Mutex.new()
static var _panes := {}
static var _panes_door := Mutex.new()


## The textures by the name of the uniform that wants them. Those for the window have names that begin with "win_".
static func of(home: String) -> Dictionary:
	_door.lock()
	if not _kept.has(home):
		_kept[home] = _read(home)
	var stock: Dictionary = _kept[home]
	_door.unlock()
	return stock


## A level that is not needed again gives its memory back; whoever still wears its materials keeps their textures.
static func forget(home: String) -> void:
	_door.lock()
	_kept.erase(home)
	_door.unlock()


## Gives the shared textures to every material of the hotel below `node`, and returns those materials. `held` are the textures, for somebody who has them.
static func lend(home: String, node: Node, held := {}) -> Array[ShaderMaterial]:
	var stock := of(home) if held.is_empty() else held
	var seen: Array[ShaderMaterial] = []
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for index in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(index) as ShaderMaterial
			if material == null or material in seen:
				continue
			seen.append(material)
			var path := material.shader.resource_path
			var at_window := path.contains("window") or path.contains("mist")
			for key: String in stock:
				if at_window or not key.begins_with("win_"):
					material.set_shader_parameter(key, stock[key])
	return seen


## The bright discs of all lamps that can be seen, in one draw. `light` is an instance uniform: 1 as built, 0 out.
static func discs(lamps: Array) -> MultiMeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = DISC_RADIUS
	disc.bottom_radius = DISC_RADIUS
	disc.height = 0.002
	disc.radial_segments = 40
	disc.rings = 1
	var glow := ShaderMaterial.new()
	glow.shader = LAMP_SHADER
	disc.material = glow
	var spots: Array[Transform3D] = []
	var colours: Array[Color] = []
	for lamp: Dictionary in lamps:
		if not lamp["seen"] or lamp["spread"] <= 170.0:
			continue
		var tint: Color = lamp["colour"]
		var radiance: float = lamp["watts"] / (PI * PI * pow(lamp["size"] * 0.5, 2.0))
		spots.append(Transform3D(Basis.IDENTITY, lamp["at"] - Vector3(0.0, 0.002, 0.0)))
		colours.append(Color(tint.r * radiance, tint.g * radiance, tint.b * radiance))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = disc
	many.instance_count = spots.size()
	for index in spots.size():
		many.set_instance_transform(index, spots[index])
		many.set_instance_color(index, colours[index])
	var node := MultiMeshInstance3D.new()
	node.name = "LampDiscs"
	node.multimesh = many
	node.layers = 1 << (DISC_LAYER - 1)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A light for every lamp that only makes its highlight: what it sheds on the surfaces is baked (light() in hotel_surface.gdshaderinc). A fitting is two
## lamps in one place, the beam and the even glow of its diffuser.
static func highlights(lamps: Array) -> Array[SpotLight3D]:
	var strength := {}																# candela straight below, by place
	var tint := {}
	for lamp: Dictionary in lamps:
		if not lamp["seen"]:
			continue
		var place: Vector3 = (lamp["at"] as Vector3).snapped(Vector3(0.05, 0.05, 0.05))
		strength[place] = strength.get(place, 0.0) + lamp["watts"] / PI * (1.0 if lamp["spread"] > 170.0 else BEAM)
		tint[place] = lamp["colour"]
	var made: Array[SpotLight3D] = []
	for place: Vector3 in strength:
		var light := SpotLight3D.new()
		light.position = place
		light.basis = Basis(Vector3.RIGHT, -PI / 2.0)
		light.spot_range = HIGHLIGHT_REACH
		light.spot_angle = 82.0
		light.spot_angle_attenuation = 2.0
		light.spot_attenuation = 2.0
		light.light_color = (tint[place] as Color).linear_to_srgb()
		light.light_energy = strength[place] / PI
		light.light_specular = 0.5
		light.shadow_enabled = false
		light.light_bake_mode = Light3D.BAKE_DISABLED
		made.append(light)
	return made


static func layer(room: String) -> int:
	return 1 << (int(ROOM_LAYERS[room]) - 1)


## Behind a gap or an open door a reflection sees the colour the picture is cleared with, which is a rather bright grey as a rule.
static func darken_the_void(dark := true) -> void:
	RenderingServer.set_default_clear_color(Color.BLACK if dark else ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))


## Boxes in which reflections are true: they fade out behind the walls, and into their neighbours.
static func mirror(middle: Vector3, size: Vector3, fade: float, lift := 0.0, room := "") -> ReflectionProbe:
	var probe := ReflectionProbe.new()
	probe.position = middle
	probe.size = size + Vector3.ONE * fade * 2.0
	probe.origin_offset = Vector3(0.0, lift, 0.0)
	probe.box_projection = true
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.enable_shadows = false
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.max_distance = 60.0
	probe.cull_mask = EVERY_LAYER & ~(1 << (DISC_LAYER - 1))
	probe.reflection_mask = 1 | layer(room) if ROOM_LAYERS.has(room) else EVERY_LAYER
	probe.blend_distance = fade
	return probe


static func _read(home: String) -> Dictionary:
	var stock := {"lm_light": _pages(home, "light"), "lm_dir": _pages(home, "direction"), "noise_box": _noise(home)}
	stock.merge(window(home))
	return stock


## The pictures of the rain and the town behind a window, by the name of the uniform that wants them. They are large: whoever asks while somebody still has
## them gets the same ones.
static func window(home: String) -> Dictionary:
	_panes_door.lock()
	var pictures := {}
	for key: String in ["rain", "air", "haze", "city", "soft", "red"]:
		var path := "%s/window/%s.res" % [home, key]
		var had: WeakRef = _panes.get(path)
		var picture: Texture = had.get_ref() if had != null else null
		if picture == null and ResourceLoader.exists(path):
			picture = _pane(path)
			if picture == null:													# the program is being closed
				break
			_panes[path] = weakref(picture)
		if picture != null:
			pictures["win_" + key] = picture
	_panes_door.unlock()
	return pictures


## A picture for the window, or the frames of a film, one layer each.
static func _pane(path: String) -> Texture:
	var kept: Resource = load(path)
	if kept == null:
		return null
	if kept is Image:
		return Guard.send(func() -> ImageTexture: return ImageTexture.create_from_image(kept))
	var frames: Array[Image] = []
	frames.assign(kept.get_meta("layers"))
	var film := Texture2DArray.new()
	Guard.send(film.create_from_images.bind(frames))
	return film


static func _pages(home: String, kind: String) -> Texture2DArray:
	var one := func(page: int) -> String: return "%s/light/%s_%d.res" % [home, kind, page]
	var images: Array[Image] = []
	while ResourceLoader.exists(one.call(images.size())):
		if Guard.hurry:
			return null
		images.append(load(one.call(images.size())))
	if null in images:															# the program is being closed
		return null
	var pages := Texture2DArray.new()
	pages.create_from_images(images)
	var again := Guard.settle(pages, images, func(page: int) -> Image: return load(one.call(page)))
	if again > 0:
		print("The graphics card was busy: %d pages of %s sent again." % [again, kind])
	return pages


static func _noise(home: String) -> ImageTexture3D:
	var tall: Image = load(home + "/light/noise_box.res")
	var side := tall.get_width()
	var slices: Array[Image] = []
	for index in side:
		slices.append(tall.get_region(Rect2i(0, index * side, side, side)))
	var box := ImageTexture3D.new()
	box.create(tall.get_format(), side, side, side, false, slices)
	return box
