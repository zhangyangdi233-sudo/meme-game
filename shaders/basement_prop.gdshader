shader_type spatial;
// The basement's furniture and woodwork: each part's own pictures, under the room's baked light, with the dust of years on
// what faces up and dirt in what does not.
render_mode cull_back;

#include "basement_light.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal = false;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength = 1.0;
// g roughness, b metal.
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float roughness = 1.0;
uniform float metallic = 0.0;
uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
// How dirty it is, how dusty.
uniform float dirt = 0.5;
uniform float dust = 0.5;
// How much of its paint has come off the wood.
uniform float chipped = 0.0;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 base = albedo.rgb * texture(albedo_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 n = normalize(facing);
	vec2 at = abs(n.y) > 0.6 ? place.xz : (abs(n.x) > abs(n.z) ? place.zy : place.xy);
	vec4 near = texture(masks, at / 0.71);
	vec4 far = texture(masks, at / 2.3 + 0.31);
	float smudge = smoothstep(0.35, 0.9, 0.55 * near.g + 0.45 * far.g);
	float low = exp(-max(place.y, 0.0) * 9.0) * step(place.y, 0.6);
	base *= mix(vec3(1.0), vec3(0.50, 0.43, 0.33), clamp(dirt * (0.30 * smudge + 0.15 * near.a + 0.12 * far.b * step(abs(n.y), 0.5) + 0.45 * low), 0.0, 1.0));
	float rough = orm.g * roughness;
	float bare = 0.0;
	if (chipped > 0.0) {
		float flakes = texture(masks, at / 0.23 + place.zx * 0.11).g * 0.6 + texture(masks, at / 0.061).r * 0.4;
		bare = smoothstep(0.0, 0.03, flakes - (1.0 - chipped));
		float rim = smoothstep(-0.04, 0.0, flakes - (1.0 - chipped)) * (1.0 - bare);
		base *= 1.0 - 0.25 * rim;
		base = mix(base, vec3(0.135, 0.100, 0.066) * (0.6 + 0.8 * near.r), bare);
		rough = mix(rough, 0.9, bare);
	}
	float settled = dust * smoothstep(0.75, 0.98, n.y) * (0.35 + 0.65 * near.r);
	base = mix(base, vec3(0.27, 0.245, 0.20), settled * 0.40);
	ROUGHNESS = clamp(mix(rough + 0.12 * smudge * dirt, 0.85, settled), 0.12, 1.0);
	METALLIC = orm.b * metallic;
	ALBEDO = base;
	if (has_normal) {
		NORMAL_MAP = texture(normal_map, UV).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	IRRADIANCE = vec4(light_at(place, n), 1.0);
}
