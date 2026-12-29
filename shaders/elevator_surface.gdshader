shader_type spatial;
// The elevator behind the white door. Its light is baked (`light_map`, over UV), so nothing here leaks onto the black
// water, and nothing but the light map darkens it. `to_door` takes the world into the doorway's space: x across the
// opening, y up, z out of the doorway toward the player; the car lies at z < 0.
// The car exists only through the doorway: a piece of it is drawn when the line from the eye to it passes the opening
// from the front, so whoever walks round the door finds an open door with nothing behind it. `unclipped` draws it all,
// for an eye that has gone in through the doorway.
// What a part is made of: its colour or a tiling surface laid on by place (the model's UV belongs to the light), brushed
// grain, dirt, and how much of the car it mirrors. The mirrored car is a sketch: gold walls, carpet, the lit panel.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://shaders/elevator_ride.gdshaderinc"
#include "res://shaders/elevator_grade.gdshaderinc"

uniform mat4 to_door = mat4(1.0);
uniform vec2 doorway = vec2(0.56, 2.25);
uniform bool unclipped = false;

// Linear, as the footage shows it in white light.
uniform vec3 tint = vec3(0.7);
uniform sampler2D light_map : source_color, hint_default_white, filter_linear, repeat_disable;
// How much of the car's light is on.
uniform float light_level = 1.0;
// Light of the surface's own, over the light map.
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
// The ceiling panel: brighter over the tubes behind each of its halves.
uniform bool lamp = false;

// A tiling surface whose mean is `tint`, `surface_tiles` of it to the metre.
uniform bool has_surface = false;
uniform sampler2D surface_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float surface_tiles = 1.0;
// The dark gap between two wall panels is thinner than a far pixel: it is drawn as well as built.
uniform bool gaps = false;
// Brushed steel: how strong its grain shows, which runs up and down.
uniform float brushed = 0.0;
uniform sampler2D brushed_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Dirt over the car: stains (r), scratches (g) and smears (b) of `grime_map`, each by its own amount.
uniform sampler2D grime_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grime = vec3(0.0);
// How much of the car a part mirrors seen straight on, how much at a glance, and how blurred.
uniform float mirror = 0.0;
uniform float mirror_edge = 0.0;
uniform float mirror_blur = 0.3;

// The camera notices take their picture from an atlas over UV2.
uniform bool has_sticker = false;
// Print lies on the surface as ink, and only where there is ink; a notice is its whole surface.
uniform bool printed = false;
uniform sampler2D sticker_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;

// The building it stands in grades its picture (`regraded`).
uniform bool graded = false;

// Somebody stands in the light at x, z, reaching `stander.z` and shutting out `stander.w` of it.
uniform vec4 stander = vec4(0.0);
// Its security camera's housing is not drawn: somebody looks from where it hangs.
uniform bool without_camera = false;
// The security camera itself (scripts/world/elevator_ride_view.gd) sees the car's own layer, as no other camera does. Its
// picture has no use for a building's grading, and a sign is a few points of it: a lit one is brighter to it, an unlit one
// darker, or it could not tell the one from the other.
const uint OWN_LAYER = 0x800000u;
uniform bool is_number = false;
const float SIGN_FOR_CAMERA = 2.6;
const float PRINT_FOR_CAMERA = 0.45;

// The car as it was built: where its wall panels meet, and its lit ceiling panel.
const vec2 SIDE_SEAMS = vec2(-0.7256, -1.1234);
const float REAR_SEAM = 0.141;
const vec2 LAMP_LOW = vec2(-0.148, -1.287);
const vec2 LAMP_HIGH = vec2(0.453, -0.485);
const float LAMP_Y = 2.34;
const vec3 LAMP = vec3(1.0, 1.0, 0.86);
const float FLOOR_Y = 0.022;
// The doors' inner faces and the landing's side of the model lie past these.
const float DOORS_Z = -0.2;
const float LANDING_Z = -0.11;
// The security camera's housing in the corner under the ceiling. What it hangs on is no part of it.
const vec3 HOUSING_LOW = vec3(-0.499, 2.10, -1.479);
const vec3 HOUSING_HIGH = vec3(-0.24, 2.366, -1.24);
uniform bool wall_or_ceiling = false;

varying vec3 at_door;
varying vec3 facing;
// The place on the part itself, which a sliding door takes along.
varying vec3 on_part;

// Where a tiling picture lies on a part, in metres: up is up on every wall, and each wall panel is cut from another
// piece of the sheet.
vec2 lay(vec3 p, vec3 n) {
	if (abs(n.y) > 0.6) {
		return p.xz;
	}
	float panel;
	vec2 at;
	if (abs(n.x) > abs(n.z)) {
		at = vec2(p.z * sign(n.x), -p.y);
		panel = step(p.z, SIDE_SEAMS.x) + step(p.z, SIDE_SEAMS.y) + 3.0 * step(0.0, n.x);
	} else {
		at = vec2(p.x * sign(n.z), -p.y);
		panel = p.z < -1.0 ? 6.0 + step(REAR_SEAM, p.x) : (p.z < DOORS_Z ? 8.0 : (p.z < -0.155 ? 9.0 : 10.0));
	}
	return at + vec2(0.37, 0.61) * panel;
}

// 1 in the gap between two panels, with the dirt along it, and no thinner than a pixel.
float seam(vec3 p, vec3 n) {
	float off;
	float pixel;
	if (abs(n.x) > 0.6) {
		off = min(abs(p.z - SIDE_SEAMS.x), abs(p.z - SIDE_SEAMS.y));
		pixel = fwidth(p.z);
	} else if (n.z > 0.6 && p.z < -1.4) {
		off = abs(p.x - REAR_SEAM);
		pixel = fwidth(p.x);
	} else {
		return 0.0;
	}
	float wide = max(0.0018, pixel * 0.7);
	return (1.0 - smoothstep(wide * 0.6, wide * 1.8, off)) * min(1.0, 0.0030 / wide + 0.30);
}

// What a part mirrors from `p` along `way`: the car's own colours by height, and the lit panel with edges as soft as
// the part is dull.
vec3 mirrored(vec3 p, vec3 way, float blur) {
	if (p.z > LANDING_Z && way.z > 0.0) {
		return vec3(0.05, 0.048, 0.044) + vec3(0.13) * smoothstep(-0.5, 0.7, way.y);
	}
	vec3 car = mix(vec3(0.085, 0.038, 0.013), vec3(0.34, 0.25, 0.105), smoothstep(-0.75, 0.05, way.y));
	car = mix(car, vec3(0.30, 0.28, 0.21), smoothstep(0.35, 0.85, way.y));
	if (way.y > 0.01) {
		float far = (LAMP_Y - p.y) / way.y;
		vec2 hit = p.xz + way.xz * far;
		float soft = blur * clamp(far, 0.12, 2.5) + 0.015;
		vec2 lit = smoothstep(LAMP_LOW - soft, LAMP_LOW + soft, hit) * (1.0 - smoothstep(LAMP_HIGH - soft, LAMP_HIGH + soft, hit));
		car += LAMP * lit.x * lit.y * 1.5 / (1.0 + 3.0 * blur);
	}
	return car;
}

void vertex() {
	at_door = (to_door * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_door) * mat3(MODEL_MATRIX) * NORMAL;
	on_part = VERTEX;
}

void fragment() {
	vec3 eye = (to_door * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	if (!unclipped) {
		if (eye.z <= 0.0) {
			discard;
		}
		if (at_door.z < 0.0) {
			vec3 crossing = mix(eye, at_door, eye.z / (eye.z - at_door.z));
			if (abs(crossing.x) > doorway.x || crossing.y > doorway.y) {
				discard;
			}
		}
	}
	if (without_camera && !wall_or_ceiling && all(greaterThan(on_part, HOUSING_LOW)) && all(lessThan(on_part, HOUSING_HIGH))) {
		discard;
	}
	vec3 n = normalize(facing);
	vec2 at = lay(on_part, n);
	vec3 dirt = texture(grime_map, at * 0.83 + 0.13).rgb;
	vec3 light = texture(light_map, UV).rgb;
	if (stander.w > 0.0) {
		float away = distance(at_door.xz, stander.xy);
		if (n.y > 0.6) {
			light *= 1.0 - stander.w * 0.80 * exp(-away * away / (stander.z * stander.z));
		} else if (abs(n.y) < 0.6) {
			light *= 1.0 - stander.w * 0.42 * exp(-away * away / (stander.z * stander.z * 1.7)) * (1.0 - smoothstep(1.1, 1.85, at_door.y));
		}
	}
	bool its_camera = (CAMERA_VISIBLE_LAYERS & OWN_LAYER) != 0u && CAMERA_VISIBLE_LAYERS != 0xFFFFFFFFu;
	vec3 surface = tint;
	float shines = glow_energy;
	if (is_number && its_camera) {
		surface *= shines > 0.0 ? 1.0 : PRINT_FOR_CAMERA;
		shines *= SIGN_FOR_CAMERA;
	}
	if (has_surface) {
		surface = texture(surface_map, at * surface_tiles).rgb;
		// The same sheet far larger breaks up its repeats.
		surface *= mix(vec3(1.0), texture(surface_map, at.yx * surface_tiles * 0.27 + 0.4).rgb / tint, 0.55);
	}
	if (has_sticker) {
		vec4 sticker = texture(sticker_map, UV2);
		if (sticker.a < (printed ? 0.02 : 0.5)) {
			discard;
		}
		surface = printed ? mix(surface, sticker.rgb, sticker.a) : sticker.rgb;
	}
	if (gaps) {
		surface *= 1.0 - 0.75 * seam(on_part, n);
	}
	float grain = 0.0;
	if (brushed > 0.0) {
		grain = texture(brushed_map, vec2(at.y * 0.9, at.x * 2.6)).r - 0.5;
		surface *= 1.0 + grain * brushed;
	}
	// Dirt is multiplied over the surface; feet and mops leave more of it low on the walls.
	float low = abs(n.y) > 0.6 ? 0.0 : exp(-max(on_part.y - FLOOR_Y, 0.0) / 0.16);
	surface *= 1.0 - dirt.r * grime.r * vec3(0.55, 0.66, 0.80);
	surface *= 1.0 - clamp(dirt.b * grime.b * (1.0 + 2.0 * low) + low * grime.b * 0.5, 0.0, 0.8) * vec3(0.70, 0.78, 0.86);
	surface *= 1.0 + dirt.g * grime.g;
	vec3 seen = surface * light;
	if (mirror + mirror_edge > 0.0) {
		vec3 look = normalize(at_door - eye);
		vec3 across = normalize(cross(n, vec3(0.0, 1.0, 0.001)));
		vec3 way = reflect(look, normalize(n + across * grain * 0.25 * step(0.001, brushed)));
		float glance = pow(1.0 - clamp(-dot(look, n), 0.0, 1.0), 4.0);
		float share = clamp(mirror + mirror_edge * glance, 0.0, 1.0) * (1.0 - 0.5 * dirt.b * step(0.001, grime.b));
		// A corner the light does not reach mirrors little of it.
		float open = smoothstep(0.0, 0.35, dot(light, vec3(0.333)));
		vec3 shine = mirrored(at_door, way, mirror_blur) * open;
		seen = mix(seen, shine * mix(vec3(1.0), tint * 1.6, step(0.3, mirror)), share);
	}
	seen *= light_level;
	if (lamp) {
		vec2 place = (on_part.xz - LAMP_LOW) / (LAMP_HIGH - LAMP_LOW);
		float half_way = place.y < 0.493 ? place.y / 0.493 : (place.y - 0.493) / 0.507;
		float over_tubes = exp(-pow((place.x - 0.5) / 0.46, 2.0) - pow((half_way - 0.5) / 0.40, 2.0));
		seen += glow * glow_energy * mix(0.70, 1.0, over_tubes);
	}
	if (graded && !its_camera) {
		seen = regraded(seen);
	}
	// A small sign's strong colour would burn out to white in the curve: it keeps its own strength everywhere.
	if (!lamp) {
		seen += glow * shines;
	}
	// The camera of the eyes on its walls sees none of it, only that it is in the way.
	ALBEDO = (CAMERA_VISIBLE_LAYERS & EYES_LAYER) != 0u ? vec3(0.0) : seen;
}
