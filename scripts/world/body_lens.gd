class_name BodyLens
extends CompositorEffect
## What the camera makes of the light on floor two: a phone or a small action camera somebody carries, its glass touched,
## its exposure a moment behind, its picture a little harder and grainier than the world. It goes on the camera's
## `Compositor` after the motion blur and hands Godot a finished picture, so the scene's `Environment` must leave it alone
## (`BodyLens.leave_picture_alone`).
## Every number is the hotel film's (source_assets/hotel_backrooms_v1/hotel/finish.py): the film is what floor two has to
## look like. Light in the scene is measured as in the film too, a lit wall sends out about 0.02.

const Blur = preload("res://scripts/world/motion_blur.gd")
## Made by tools/build_body_camera.gd from source_assets/body_camera/.
const SHADER_PATH := "res://assets/body_camera/body_lens.res"
const DIRT_PATH := "res://assets/body_camera/lens_dirt.res"
const GRAIN_PATH := "res://assets/body_camera/grain.res"
const GHOST_PATH := "res://assets/body_camera/ghost.res"

## The lens: its focal length in half heights of the picture, and how much it bows straight lines (the film's law
## r = f tan(BOW a) / BOW). It sees 98.6 degrees from left to right.
const LENS_F := 1.72840
const LENS_BOW := 0.80
## The flat picture the engine has to draw for it, for a picture 16 by 9: vertical field of view in degrees.
const FLAT_FOV := 68.40

## The lamps are orange (3000 K); the camera takes most of that out.
const WHITE_BALANCE := Vector3(0.69855875, 1.0806253, 1.8617771)
## The full sensor, and the tone curve: light after the exposure to the finished picture's code value.
const WHITE := 4.5
const CURVE: Array[Vector2] = [Vector2(0.0008, 1.25), Vector2(0.003, 5.2), Vector2(0.01, 17.0), Vector2(0.02, 30.8), Vector2(0.035, 50.5),
	Vector2(0.055, 74.0), Vector2(0.095, 108.0), Vector2(0.2, 157.0), Vector2(0.35, 181.0), Vector2(0.5, 191.5), Vector2(0.7, 200.0),
	Vector2(1.0, 208.0), Vector2(1.6, 217.0), Vector2(2.6, 225.0), Vector2(4.5, 232.0)]
## Code value to how much colour is left there, and to how strong the grain is.
const COLOUR: Array[Vector2] = [Vector2(50.0, 0.80), Vector2(90.0, 0.84), Vector2(130.0, 0.95), Vector2(165.0, 1.12), Vector2(200.0, 1.30),
	Vector2(222.0, 1.25), Vector2(232.0, 1.0)]
const GRAIN_BY_CODE: Array[Vector2] = [Vector2(0.0, 0.72), Vector2(14.0, 1.12), Vector2(45.0, 1.00), Vector2(105.0, 1.02), Vector2(128.0, 0.50),
	Vector2(150.0, 0.36), Vector2(200.0, 0.32), Vector2(232.0, 0.12)]
const CURVE_STEPS := 1024

## The glow: how much of the light of every point ends up in each of ever wider discs (red, green, blue), and how much the
## dirt on the glass carves each. An amber rim, a neutral glow, a bluish fog over everything. The dirt shows round lamps; the wide
## discs lie over plain walls as well, which would look dirty themselves.
const GLOW_LEVELS: Array[Vector3] = [Vector3(0.00018, 0.00010, 0.00002), Vector3(0.00057, 0.00030, 0.00006), Vector3(0.00519, 0.00280, 0.00069),
	Vector3(0.00832, 0.00446, 0.00103), Vector3(0.00386, 0.00238, 0.00161), Vector3(0.00379, 0.00216, 0.00033), Vector3(0.01096, 0.01112, 0.01066),
	Vector3(0.00081, 0.00059, 0.0), Vector3(0.03577, 0.04008, 0.04796)]
const GLOW_CARVED: Array[float] = [0.0, 0.0, 0.0, 0.2, 0.5, 1.0, 0.55, 0.3, 0.12]
## The first of those discs is made on a picture of this many lines, whatever the game draws.
const GLOW_LINES := 540
const SCATTERED := 0.082
const STREAK := 0.0040
const STREAK_TWO := 0.75
const STREAK_TINT := Vector3(0.66, 0.93, 1.42)
const STREAK_ANGLE := 21.0
const STREAK_BEND := Vector2(9.0, -5.0)
const STREAK_TWO_ANGLE := 82.0
const STREAK_FADE := 0.9
const STREAK_STEPS: Array[Vector2] = [Vector2(1.0, 0.95), Vector2(4.0, 0.65), Vector2(12.0, 0.15)]
## The cloudy disc a bare lamp throws across the middle of the picture: strength, radius (of the height), how far.
const GHOST := 0.0008
const GHOST_RADIUS := 104.0 * 1.12 / 1080.0
const GHOST_ACROSS := 0.60
const GHOST_MEAN := 0.16532

## The meter: the exposure (stops) for a picture of this level, how much of a change it makes up for, the share of the
## plain average, where the camera runs out of range, and how long it takes towards darker and brighter (seconds).
const METER_LEVEL := -6.90
const METER_MAKES_UP := 0.75
const METER_PLAIN := 0.65
const EV_LEAST := 1.8
const EV_MOST := 4.85
const TOWARDS_DARK := 0.25
const TOWARDS_BRIGHT := 0.45

## Seconds between the first and the last line of a picture: a fast turn leans it, a blow makes it wobble.
const READOUT_SECONDS := 0.0115
## It leans no further than this (share of the view): beyond the picture's edge there is nothing it could show.
const LEANS_MOST := 0.06
## A phone's video holds one grain for a thirtieth of a second.
const GRAIN_SECONDS := 1.0 / 30.0

const SET_PICTURE := 7
const SET_SENSOR := 8

## Exposure in stops for a picture of ordinary brightness; the film's hotel is 3.95, its window at night 3.05.
var ev_base := 3.95
## Holds the exposure at this many stops while it is above zero (a picture to compare with another).
var ev_held := 0.0
## How far down (stops) the camera can go before a bright picture burns out: lower for a place whose lamps are much brighter than the hotel's.
var ev_least := EV_LEAST
## 1 the film's lens; 0 a flat one, straight lines straight.
var bow := 1.0
## The lens itself, for a camera whose lens changes: focal length and bowing, as LENS_F and LENS_BOW have them. The camera's field of view has to
## go along (`flat_fov`).
var focal := LENS_F
var bowing := LENS_BOW
## Rim, glow, fog, streaks and ghosts together: 0.5 a wiped lens, 2 a filthy one.
var glow := 1.35
var vignette := 0.60
var fringe := 0.60
var soft_corners := 0.85
var softness := 0.20
var sharpening := 0.55
var grain := 1.0
var colour := 1.05
var hot_pale := 0.13
var white_balance := WHITE_BALANCE
var readout := READOUT_SECONDS
## Told by whoever tells the story: the picture held dark (0 to 1), its colour taken (0 to 1), lifted (0 up).
var darkness := 0.0
var greyness := 0.0
var lift := 0.0
## Length of the frame being drawn (seconds), said by whoever moves the camera.
var frame_seconds := 1.0 / 60.0

var _device: RenderingDevice
var _shaders := {}
var _pipelines := {}
var _smooth: RID
var _repeating: RID
var _curves: RID
var _sensor: RID
var _dirt: Texture2D
var _grain: Texture2D
var _ghost: Texture2D
var _made: Array[RID] = []
var _size := Vector2i.ZERO
var _base: RID
var _down: Array[RID] = []
var _up: Array[RID] = []
var _streaks: Array[RID] = []
var _ghosts: RID
var _level_sizes: Array[Vector2i] = []
var _clock := 0.0
var _grain_at := Vector2.ZERO
var _grain_until := 0.0
var _last := Transform3D.IDENTITY
var _has_last := false
var _settle := true


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	_dirt = load(DIRT_PATH) as Texture2D
	_grain = load(GRAIN_PATH) as Texture2D
	_ghost = load(GHOST_PATH) as Texture2D
	RenderingServer.call_on_render_thread(_prepare)


## The scene's `Environment` as this camera needs it: light handed over as it is, no glow and no curve of its own.
static func leave_picture_alone(environment: Environment) -> void:
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.0
	environment.glow_enabled = false
	environment.adjustment_enabled = false


## The vertical field of view (degrees) the engine has to draw for a picture this wide for its height.
static func flat_fov(aspect: float, through_focal := LENS_F, through_bowing := LENS_BOW) -> float:
	var corner := sqrt(aspect * aspect + 1.0)
	return 2.0 * rad_to_deg(atan(tan(atan(through_bowing * corner / through_focal) / through_bowing) / corner))


## Where a point of the finished picture lies in the flat one, both from 0 to 1; `flat_to_picture` is the way back.
static func picture_to_flat(uv: Vector2, aspect: float, bowed := 1.0) -> Vector2:
	var q := (uv * 2.0 - Vector2.ONE) * Vector2(aspect, 1.0)
	var r := maxf(q.length(), 0.00001)
	var half := tan(deg_to_rad(flat_fov(aspect)) * 0.5)
	var reach := lerpf(r * half, tan(atan(LENS_BOW * r / LENS_F) / LENS_BOW), bowed)
	return q / r * reach / (Vector2(aspect, 1.0) * half) * 0.5 + Vector2(0.5, 0.5)


static func flat_to_picture(uv: Vector2, aspect: float, bowed := 1.0) -> Vector2:
	var half := tan(deg_to_rad(flat_fov(aspect)) * 0.5)
	var tangent := (uv * 2.0 - Vector2.ONE) * Vector2(aspect, 1.0) * half
	var t := maxf(tangent.length(), 0.00001)
	var r := lerpf(t / half, tan(atan(t) * LENS_BOW) * LENS_F / LENS_BOW, bowed)
	return tangent / t * r / Vector2(aspect, 1.0) * 0.5 + Vector2(0.5, 0.5)


## The next picture gets the exposure it needs at once: the camera has just been switched on, or put somewhere else.
func settle() -> void:
	_settle = true


## What the meter keeps on the graphics card, the exposure in stops first: for an effect that has to know it.
func sensor() -> RID:
	return _sensor


func _notification(what: int) -> void:
	# The object is already half gone here: it may read what it has, not call its own functions.
	if what == NOTIFICATION_PREDELETE and _device != null:
		for made: RID in _made + [_curves, _sensor, _smooth, _repeating] + _shaders.values():
			if made.is_valid():
				_device.free_rid(made)


func _prepare() -> void:
	_device = RenderingServer.get_rendering_device()
	if _device == null:
		return
	var file := load(SHADER_PATH) as RDShaderFile
	if file == null:
		return
	for version: StringName in file.get_version_list():
		var shader := _device.shader_create_from_spirv(file.get_spirv(version))
		if not shader.is_valid():
			push_error("body_lens.glsl: %s: %s" % [version, file.get_spirv(version).get_stage_compile_error(RenderingDevice.SHADER_STAGE_COMPUTE)])
			return
		_shaders[version] = shader
		_pipelines[version] = _device.compute_pipeline_create(shader)
	_smooth = _sampler(RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE)
	_repeating = _sampler(RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
	_sensor = _device.storage_buffer_create(16, PackedFloat32Array([ev_base, ev_base, 0.0, 0.0]).to_byte_array())
	_curves = _curve_picture()


func _sampler(repeat: RenderingDevice.SamplerRepeatMode) -> RID:
	var state := RDSamplerState.new()
	state.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.repeat_u = repeat
	state.repeat_v = repeat
	return _device.sampler_create(state)


## Two lines of numbers: the tone curve over the root of the light, and colour and grain over the code value.
func _curve_picture() -> RID:
	var numbers := PackedFloat32Array()
	numbers.resize(CURVE_STEPS * 2 * 4)
	var stops: Array[Vector2] = []
	for point in CURVE:
		stops.append(Vector2(log(point.x) / log(2.0), point.y))
	for index in CURVE_STEPS:
		var share := float(index) / float(CURVE_STEPS - 1)
		var light := share * share * WHITE
		var code := light / CURVE[0].x * CURVE[0].y if light < CURVE[0].x else monotone(stops, log(light) / log(2.0))
		numbers[index * 4] = code / 255.0
		var below := (CURVE_STEPS + index) * 4
		numbers[below] = straight(COLOUR, share * 255.0)
		numbers[below + 1] = straight(GRAIN_BY_CODE, share * 255.0)
	var format := RDTextureFormat.new()
	format.width = CURVE_STEPS
	format.height = 2
	format.format = RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	return _device.texture_create(format, RDTextureView.new(), [numbers.to_byte_array()])


## A smooth line through points that never overshoots them.
static func monotone(points: Array[Vector2], x: float) -> float:
	var last := points.size() - 1
	if x <= points[0].x:
		return points[0].y
	if x >= points[last].x:
		return points[last].y
	var k := 0
	while x > points[k + 1].x:
		k += 1
	var h := points[k + 1].x - points[k].x
	var s := (x - points[k].x) / h
	var a := _slope(points, k) * h
	var b := _slope(points, k + 1) * h
	return (1.0 + 2.0 * s) * (1.0 - s) * (1.0 - s) * points[k].y + s * (1.0 - s) * (1.0 - s) * a + s * s * (3.0 - 2.0 * s) * points[k + 1].y + s * s * (s - 1.0) * b


static func _slope(points: Array[Vector2], k: int) -> float:
	var last := points.size() - 1
	var before := (points[maxi(k, 1)].y - points[maxi(k, 1) - 1].y) / (points[maxi(k, 1)].x - points[maxi(k, 1) - 1].x)
	var after := (points[mini(k, last - 1) + 1].y - points[mini(k, last - 1)].y) / (points[mini(k, last - 1) + 1].x - points[mini(k, last - 1)].x)
	if k == 0:
		return after
	if k == last:
		return before
	if before * after <= 0.0:
		return 0.0
	var h0 := points[k].x - points[k - 1].x
	var h1 := points[k + 1].x - points[k].x
	var w0 := 2.0 * h1 + h0
	var w1 := h1 + 2.0 * h0
	return (w0 + w1) / (w0 / before + w1 / after)


static func straight(points: Array[Vector2], x: float) -> float:
	if x <= points[0].x:
		return points[0].y
	for k in points.size() - 1:
		if x <= points[k + 1].x:
			return lerpf(points[k].y, points[k + 1].y, (x - points[k].x) / (points[k + 1].x - points[k].x))
	return points[points.size() - 1].y


func _render_callback(_type: int, data: RenderData) -> void:
	if _device == null or not _pipelines.has(&"picture") or _dirt == null or _grain == null or _ghost == null:
		return
	var scene := data.get_render_scene_data()
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if scene == null or buffers == null:
		return
	var size := buffers.get_internal_size()
	if size.x < 16 or size.y < 16:
		return
	_fit_pictures(size)
	var projection := scene.get_cam_projection()
	var half := Vector2(1.0 / absf(projection.x.x), 1.0 / absf(projection.y.y))
	var swing := _swing(scene.get_cam_transform())
	_clock += frame_seconds
	if _clock >= _grain_until:
		_grain_until = _clock + GRAIN_SECONDS - fmod(_clock, GRAIN_SECONDS)
		_grain_at = Vector2(randi() % 512, randi() % 512)
	var light := buffers.get_color_layer(0)
	_expose_glow(light, size)
	_measure()
	_ghost_pass()
	var sweep := Vector2(swing.y / half.x, swing.x / half.y) * (-0.5 * readout / maxf(frame_seconds, 0.001))
	sweep = sweep.limit_length(LEANS_MOST / (Blur.thrown * Blur.thrown))
	var numbers := PackedFloat32Array([
		size.x, size.y, half.x, half.y,
		focal, bowing, bow, vignette,
		sweep.x, sweep.y, glow, SCATTERED * glow,
		fringe, soft_corners, sharpening, grain,
		_grain_at.x, _grain_at.y, colour, hot_pale,
		STREAK_TINT.x * STREAK, STREAK_TINT.y * STREAK, STREAK_TINT.z * STREAK, STREAK_TWO,
		darkness, greyness, lift, softness,
		0.0, 0.0, 0.0, 0.0,
	])
	_run(&"picture", [_sampled(0, _base), _sampled(1, _up[0]), _sampled(2, _texture(_dirt)), _sampled(3, _texture(_grain), true), _sampled(4, _curves),
		_sampled(5, _down[0]), _sampled(6, _streaks[0]), _stored(SET_PICTURE, light), _buffer(), _sampled(9, _streaks[2]), _sampled(10, _ghosts)], numbers, size)


## How far the camera turned since the last picture (radians): x up, y to the left. Nothing if it was put there.
func _swing(now: Transform3D) -> Vector2:
	var before := _last
	var carried := _has_last and Blur.is_carried(before, now)
	_last = now
	_has_last = true
	if not carried:
		return Vector2.ZERO
	var turned := (before.basis.orthonormalized().inverse() * now.basis.orthonormalized()).get_rotation_quaternion()
	return Vector2(turned.x, turned.y) * 2.0 * signf(turned.w)


func _expose_glow(light: RID, size: Vector2i) -> void:
	_run(&"base", [_sampled(0, light), _stored(SET_PICTURE, _base)], _padded([white_balance.x, white_balance.y, white_balance.z]), size)
	var count := _down.size()
	for index in count:
		var to := _level_sizes[index]
		_run(&"down", [_sampled(0, _base if index == 0 else _down[index - 1]), _stored(SET_PICTURE, _down[index])],
			_padded([to.x, to.y, 1.0 if index == 0 else 0.0, 0.5]), to)
	for index in range(count - 1, -1, -1):
		var to := _level_sizes[index]
		var share := GLOW_LEVELS[index]
		var below := _up[index + 1] if index < count - 1 else _down[index]
		_run(&"up", [_sampled(0, _down[index]), _sampled(1, below), _sampled(2, _texture(_dirt)), _stored(SET_PICTURE, _up[index])],
			_padded([to.x, to.y, 1.0 if index < count - 1 else 0.0, 0.0, share.x, share.y, share.z, GLOW_CARVED[index]]), to)
	for streak in 2:
		var to := _level_sizes[2]
		var from := _down[2]
		var bend := STREAK_BEND if streak == 0 else Vector2.ZERO
		for step in STREAK_STEPS.size():
			var into := _streaks[streak * 2 + (step + STREAK_STEPS.size() + 1) % 2]
			_run(&"streak", [_sampled(0, from), _stored(SET_PICTURE, into)], _padded([to.x, to.y, STREAK_STEPS[step].x, STREAK_FADE,
				deg_to_rad(STREAK_ANGLE if streak == 0 else STREAK_TWO_ANGLE), deg_to_rad(bend.x), deg_to_rad(bend.y), STREAK_STEPS[step].y]), to)
			from = into


func _measure() -> void:
	var numbers := _padded([ev_base, METER_LEVEL, METER_MAKES_UP, METER_PLAIN, ev_least, EV_MOST, TOWARDS_DARK, TOWARDS_BRIGHT,
		frame_seconds, 1.0 if _settle else 0.0, 1.0 if ev_held > 0.0 else 0.0, ev_held])
	_settle = false
	_run(&"meter", [_sampled(0, _down[3]), _buffer()], numbers, Vector2i.ONE, 1)


func _ghost_pass() -> void:
	var to := _level_sizes[2]
	_run(&"ghost", [_sampled(0, _down[3]), _sampled(1, _texture(_ghost)), _stored(SET_PICTURE, _ghosts), _buffer()],
		_padded([to.x, to.y, GHOST_RADIUS, GHOST_ACROSS, GHOST / GHOST_MEAN]), to)


func _run(version: StringName, uniforms: Array[RDUniform], numbers: PackedFloat32Array, size: Vector2i, group := 8) -> void:
	var bound := UniformSetCacheRD.get_cache(_shaders[version], 0, uniforms)
	var bytes := numbers.to_byte_array()
	var list := _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipelines[version])
	_device.compute_list_bind_uniform_set(list, bound, 0)
	_device.compute_list_set_push_constant(list, bytes, bytes.size())
	_device.compute_list_dispatch(list, ceili(float(size.x) / group), ceili(float(size.y) / group), 1)
	_device.compute_list_end()


## The shader's thirty-two numbers, the rest of them zero.
func _padded(first: Array) -> PackedFloat32Array:
	var numbers := PackedFloat32Array(first)
	numbers.resize(32)
	return numbers


func _texture(texture: Texture2D) -> RID:
	return RenderingServer.texture_get_rd_texture(texture.get_rid())


func _sampled(binding: int, texture: RID, repeat := false) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = binding
	uniform.add_id(_repeating if repeat else _smooth)
	uniform.add_id(texture)
	return uniform


func _stored(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = binding
	uniform.add_id(texture)
	return uniform


func _buffer() -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	uniform.binding = SET_SENSOR
	uniform.add_id(_sensor)
	return uniform


## The pictures in between, kept from frame to frame while the view keeps its size.
func _fit_pictures(size: Vector2i) -> void:
	if size == _size and _base.is_valid():
		return
	_free_pictures()
	_size = size
	_base = _picture(size)
	var level := Vector2(GLOW_LINES * float(size.x) / float(size.y), GLOW_LINES)
	for index in GLOW_LEVELS.size():
		var fitted := Vector2i(maxi(roundi(level.x), 2), maxi(roundi(level.y), 2))
		_level_sizes.append(fitted)
		_down.append(_picture(fitted))
		_up.append(_picture(fitted))
		level *= 0.5
	for index in 4:
		_streaks.append(_picture(_level_sizes[2]))
	_ghosts = _picture(_level_sizes[2])


func _picture(size: Vector2i) -> RID:
	var format := RDTextureFormat.new()
	format.width = size.x
	format.height = size.y
	format.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	var made := _device.texture_create(format, RDTextureView.new())
	_made.append(made)
	return made


func _free_pictures() -> void:
	for made in _made:
		if made.is_valid():
			_device.free_rid(made)
	_made.clear()
	_down.clear()
	_up.clear()
	_streaks.clear()
	_level_sizes.clear()
	_base = RID()
	_ghosts = RID()
