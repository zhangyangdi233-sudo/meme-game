shader_type spatial;
// Tape over the sealed door, strip by strip: cloth tape with its weave under a dull plastic skin, or brown packing tape.
// UV: across the strip once, along it in strip widths. Vertex colour r: near its rim.
render_mode cull_disabled;

#include "basement_light.gdshaderinc"

uniform bool packing = false;
uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing) * (FRONT_FACING ? 1.0 : -1.0);
	vec4 near = texture(masks, UV / vec2(7.0, 7.0) + COLOR.b);
	vec4 far = texture(masks, place.zy / 0.9 + COLOR.b);
	vec3 base;
	float rough;
	vec2 bump = vec2(0.0);
	// About 1.6 threads to the millimetre each way.
	vec2 thread = UV * 48.0 / vec2(1.0, 1.0);
	float seen = 1.0 - smoothstep(0.25, 0.8, max(fwidth(thread.x), fwidth(thread.y)));
	if (packing) {
		base = vec3(0.225, 0.150, 0.080) * (0.86 + 0.25 * near.g);
		rough = 0.22 + 0.20 * near.r;
		// Where it did not stick it looks paler.
		base = mix(base, vec3(0.33, 0.25, 0.155), smoothstep(0.62, 0.78, near.g) * 0.5);
	} else {
		base = vec3(0.190, 0.188, 0.176) * (0.90 + 0.18 * near.r);
		rough = 0.44 + 0.16 * near.g;
		vec2 wave = sin(thread * TAU);
		bump = wave * vec2(0.10, 0.07) * seen;
		base *= 1.0 + 0.05 * wave.x * wave.y * seen;
		// The skin has split along a few folds and the cloth shows.
		base = mix(base, vec3(0.34, 0.33, 0.30), smoothstep(0.80, 0.9, near.b) * 0.35);
	}
	// Dust has stuck to the glue that came out along its rim.
	float rim = smoothstep(0.35, 1.0, COLOR.r + 0.4 * (near.r - 0.5));
	base = mix(base, vec3(0.085, 0.076, 0.062), rim * 0.55);
	rough = mix(rough, 0.85, rim * 0.7);
	base *= 0.88 + 0.22 * far.g;
	if (!FRONT_FACING) {
		base = packing ? base * 1.1 : vec3(0.34, 0.325, 0.28);
		rough = 0.55;
	}
	NORMAL_MAP = vec3(bump * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.2;
	IRRADIANCE = vec4(light_at(place, n), 1.0);
}
