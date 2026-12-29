shader_type spatial;
// The basement's modelled furniture and joinery (source_assets/basement_real_v1/make_props.py): wood under an old varnish,
// painted wood, brass. UV runs in metres (0.5 across the grain, 2.0 along it). Vertex colour: r how worn the place is,
// g how open it lies, b a number of its own for each board.
render_mode cull_back;

#include "basement_light.gdshaderinc"

// 0 varnished wood, 1 paint, 2 brass, 3 dark.
uniform int kind = 0;
uniform sampler2D wood_base : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// r height, g roughness, b scratches.
uniform sampler2D wood_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stain : source_color = vec3(1.0);
uniform vec3 paint : source_color = vec3(0.79, 0.765, 0.69);
// Rings a wet cup has left on a top: place on the floor plan, how wide, how strong.
uniform vec4 cups[4];

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	vec2 at = abs(n.y) > 0.6 ? place.xz : (abs(n.x) > abs(n.z) ? place.zy : place.xy);
	vec4 near = texture(masks, at / 0.47 + COLOR.b);
	vec4 far = texture(masks, at / 1.9 + COLOR.b * 3.0);
	float open = COLOR.g;
	vec3 base;
	float rough;
	float metal = 0.0;
	float gloss = 0.5;
	vec2 bump = vec2(0.0);
	if (kind == 0) {
		base = texture(wood_base, UV).rgb * stain;
		vec3 orm = texture(wood_orm, UV).rgb;
		bump = texture(wood_normal, UV).rg * 2.0 - 1.0;
		// Each board is of another tree.
		base *= 0.80 + 0.42 * COLOR.b;
		base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 0.88 + 0.20 * fract(COLOR.b * 7.3));
		// The varnish fills the pores, has gone matt where it is handled and is gone from the edges.
		float worn = smoothstep(0.42, 0.75, COLOR.r + 0.35 * (near.r - 0.5) + 0.15 * (orm.r - 0.7));
		rough = mix(0.34 + 0.16 * (1.0 - orm.r) + 0.14 * far.g, 0.72, worn);
		bump *= mix(0.45, 1.0, worn);
		base = mix(base, base * vec3(1.75, 1.72, 1.66) + vec3(0.010, 0.008, 0.005), worn * 0.60);
		base = mix(base, base * 1.35 + 0.010, orm.b * 0.5);
		rough = mix(rough, 0.80, orm.b * 0.6);
		if (n.y > 0.9) {
			for (int index = 0; index < 4; index++) {
				if (cups[index].z > 0.0) {
					float off = length(place.xz - cups[index].xy) + 0.0012 * (near.r - 0.5);
					float ring = exp(-pow((off - cups[index].z) / 0.0016, 2.0)) * smoothstep(0.25, 0.6, far.r + 0.3 * near.g);
					base = mix(base, base * 1.5 + 0.018, ring * cups[index].w);
					rough = mix(rough, 0.62, ring * cups[index].w);
				}
			}
		}
	} else if (kind == 1) {
		// Brushed on by hand, coat over coat, gone a little yellow; knocked down to the wood on its edges.
		vec3 strokes = texture(wood_orm, UV * vec2(1.0, 0.6)).rgb;
		bump = (texture(wood_normal, UV * vec2(1.0, 0.6)).rg * 2.0 - 1.0) * 0.22;
		base = paint * (0.94 + 0.10 * far.g);
		rough = 0.42 + 0.10 * near.r;
		float chip = smoothstep(0.66, 0.72, COLOR.r + 0.55 * (near.r - 0.5) + 0.25 * (far.g - 0.5));
		float primer = smoothstep(0.60, 0.66, COLOR.r + 0.55 * (near.r - 0.5) + 0.25 * (far.g - 0.5));
		base = mix(base, paint * vec3(0.80, 0.80, 0.78), primer);
		base = mix(base, texture(wood_base, UV).rgb * 1.5, chip);
		rough = mix(rough, 0.75, chip);
		bump *= mix(1.0, 3.5, chip);
		base *= 0.97 + 0.05 * strokes.r;
	} else if (kind == 2) {
		base = mix(vec3(0.46, 0.30, 0.12), vec3(0.72, 0.53, 0.26), smoothstep(0.3, 0.8, COLOR.r + 0.3 * (near.r - 0.5)));
		rough = mix(0.46, 0.24, smoothstep(0.3, 0.8, COLOR.r)) + 0.12 * near.g;
		metal = 1.0;
		base *= 0.75 + 0.35 * far.g;
	} else {
		base = vec3(0.012);
		rough = 0.95;
	}
	// Dirt has stayed only in the corners; a film of dust on what faces up.
	float corner = 1.0 - smoothstep(0.15, 0.75, open + 0.12 * (near.g - 0.5));
	base *= mix(vec3(1.0), vec3(0.52, 0.46, 0.38), corner * 0.75);
	float settled = smoothstep(0.80, 0.98, n.y) * (0.10 + 0.22 * near.r) * (kind == 2 ? 0.3 : 1.0);
	base = mix(base, vec3(0.20, 0.19, 0.165), settled * 0.45);
	rough = mix(rough, 0.80, settled * 0.8 + corner * 0.4);
	NORMAL_MAP = vec3(bump * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = base;
	ROUGHNESS = clamp(rough, 0.14, 1.0);
	METALLIC = metal * (1.0 - settled);
	SPECULAR = gloss;
	AO = open;
	AO_LIGHT_AFFECT = 0.25;
	IRRADIANCE = vec4(light_at(place, n) * mix(0.35, 1.0, open), 1.0);
}
