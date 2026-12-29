class_name ElevatorRideStandIn
extends ElevatorRideLevel
## Stands before the elevator's doors on floor two where the hotel itself (`HotelVisit`) is not at hand: a plain room in the
## basement's wallpaper and carpet, under one lamp, with a dark corridor leading on. The ride's viewer uses it.
## Its origin is the middle of the elevator's doorway on the floor; the room lies at z < 0.

const SURFACE_PATH := "res://assets/chapter1/Basement_Loop_v3b_V4_%s_%s.png"
const HALF_WIDTH := 2.7
const DEPTH := 6.4
const HEIGHT := 2.45
const CORRIDOR := 0.85
const CORRIDOR_DEPTH := 9.0
## The opening for the elevator, half as wide and as high: the wall meets its steel frame.
const DOORWAY := Vector2(0.597, 2.277)
const THICK := 0.12
const SKIRTING := Vector2(0.11, 0.018)
const LAMP_AT := Vector3(0.0, 2.37, -3.1)
const LAMP_COLOR := Color(1.0, 0.93, 0.78)
const LAMP_ENERGY := 1.7
const FAR_LAMP_AT := Vector3(0.0, 2.2, -11.2)
const FAR_LAMP_ENERGY := 0.5
const HAZE := 0.012


## What `build` loads.
static func files() -> PackedStringArray:
	var paths := PackedStringArray()
	for kind: String in ["wallpaper", "ceiling", "carpet"]:
		for picture: String in ["base", "normal", "orm"]:
			paths.append(SURFACE_PATH % [kind, picture])
	return paths


func build() -> void:
	var paper := _surface("wallpaper", 0.85)
	var plaster := _surface("ceiling", 0.7)
	var carpet := _surface("carpet", 0.9)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.62, 0.60, 0.52)
	paint.roughness = 0.45
	var far := -DEPTH - CORRIDOR_DEPTH
	_box(Vector3(-HALF_WIDTH, -THICK, far), Vector3(HALF_WIDTH, 0.0, 0.0), carpet)
	_box(Vector3(-HALF_WIDTH, HEIGHT, far), Vector3(HALF_WIDTH, HEIGHT + THICK, 0.0), plaster)
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * HALF_WIDTH, 0.0), Vector2(side * HALF_WIDTH, -DEPTH), Vector2(side, 0.0), paper, paint)
		_wall(Vector2(side * DOORWAY.x, 0.0), Vector2(side * HALF_WIDTH, 0.0), Vector2(0.0, 1.0), paper, paint)
		_wall(Vector2(side * CORRIDOR, -DEPTH), Vector2(side * HALF_WIDTH, -DEPTH), Vector2(0.0, -1.0), paper, paint)
		_wall(Vector2(side * CORRIDOR, -DEPTH), Vector2(side * CORRIDOR, far), Vector2(side, 0.0), paper, paint)
	_wall(Vector2(-CORRIDOR, far), Vector2(CORRIDOR, far), Vector2(0.0, -1.0), paper, paint)
	_box(Vector3(-DOORWAY.x, DOORWAY.y, 0.0), Vector3(DOORWAY.x, HEIGHT, THICK), paper)
	_lamp(LAMP_AT, LAMP_ENERGY, 7.5, true)
	_lamp(FAR_LAMP_AT, FAR_LAMP_ENERGY, 5.0, false)
	_build_air()


func _surface(kind: String, tiles: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(SURFACE_PATH % [kind, "base"]) as Texture2D
	material.normal_enabled = true
	material.normal_texture = load(SURFACE_PATH % [kind, "normal"]) as Texture2D
	material.roughness_texture = load(SURFACE_PATH % [kind, "orm"]) as Texture2D
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic_specular = 0.06
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_triplanar_sharpness = 8.0
	material.uv1_scale = Vector3.ONE * tiles
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


## A wall from one place to another (x, z), its thickness on the side `away`, with its skirting on the other.
func _wall(from: Vector2, to: Vector2, away: Vector2, paper: Material, paint: Material) -> void:
	var low := Vector2(minf(from.x, to.x), minf(from.y, to.y))
	var high := Vector2(maxf(from.x, to.x), maxf(from.y, to.y))
	var behind := away * THICK
	_box(Vector3(minf(low.x, low.x + behind.x), 0.0, minf(low.y, low.y + behind.y)), Vector3(maxf(high.x, high.x + behind.x), HEIGHT, maxf(high.y, high.y + behind.y)), paper)
	var before := -away * SKIRTING.y
	_box(Vector3(minf(low.x, low.x + before.x), 0.0, minf(low.y, low.y + before.y)), Vector3(maxf(high.x, high.x + before.x), SKIRTING.x, maxf(high.y, high.y + before.y)), paint, false)


func _box(low: Vector3, high: Vector3, material: Material, solid: bool = true) -> void:
	var shape := BoxMesh.new()
	shape.size = high - low
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = material
	part.position = (low + high) * 0.5
	add_child(part)
	if not solid:
		return
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = shape.size
	collision.shape = box
	body.add_child(collision)
	part.add_child(body)


func _lamp(at: Vector3, energy: float, reach: float, shadows: bool) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.9, 0.88, 0.8)
	glass.emission_enabled = true
	glass.emission = LAMP_COLOR
	glass.emission_energy_multiplier = energy * 0.9
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.17
	bowl.bottom_radius = 0.13
	bowl.height = 0.08
	var globe := MeshInstance3D.new()
	globe.mesh = bowl
	globe.material_override = glass
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	globe.position = Vector3(at.x, HEIGHT - 0.04, at.z)
	add_child(globe)
	var light := OmniLight3D.new()
	light.light_color = LAMP_COLOR
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.1
	light.light_size = 0.12
	light.shadow_enabled = shadows
	light.shadow_blur = 1.4
	light.position = at - Vector3(0.0, 0.16, 0.0)
	add_child(light)


## The basement's picture (`ChapterOneStage`), for which the car's colours are made in a building.
func _build_air() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.36, 0.40, 0.28)
	air.ambient_light_energy = 0.34
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.tonemap_exposure = ChapterOneStage.BASEMENT_EXPOSURE
	air.ssao_enabled = true
	air.ssao_intensity = 2.5
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = HAZE
	air.volumetric_fog_albedo = Color("9fb58a")
	air.volumetric_fog_length = 24.0
	air.glow_enabled = true
	air.glow_intensity = 0.35
	air.glow_hdr_threshold = 1.1
	air.adjustment_enabled = true
	air.adjustment_saturation = 0.92
	air.adjustment_contrast = 1.05
	var node := WorldEnvironment.new()
	node.environment = air
	add_child(node)
