shader_type spatial;
// A thick cut-pile carpet, built up in layers from its backing to the tips: each layer keeps only the strands that reach
// it, so the pile has depth, hides its own roots and ends in a real edge. The top layer is drawn first; what it covers is
// never lit. The room's floor has a plan (`plan`): where the carpet is gone, trodden flat, stained, and which way it has
// been brushed. The stairs' carpet (`on_stairs`) is whole.
render_mode cull_back;

#include "basement_light.gdshaderinc"

// How many layers this piece is drawn with: fewer far off.
instance uniform float layers = 26.0;
// Metres.
uniform float pile = 0.019;
uniform sampler2D pile_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plan : hint_default_white, filter_linear, repeat_disable;
uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_main : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D light_rear : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D light_other : hint_default_white, filter_linear, repeat_disable;
uniform bool on_stairs = false;
// The floor's light map, reached from the place on the floor.
uniform vec3 light_u = vec3(0.0);
uniform vec3 light_v = vec3(0.0);
uniform vec3 colour = vec3(0.079, 0.122, 0.076);
uniform vec3 speck = vec3(0.150, 0.165, 0.105);

const float ACROSS = 0.5;

varying vec3 place;
varying vec3 facing;
varying float layer;

void vertex() {
	layer = 1.0 - (float(INSTANCE_ID) + 0.5) / layers;
	VERTEX += NORMAL * (layer * pile + 0.0015);
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	vec2 at = abs(n.y) > 0.5 ? place.xz : place.xy;
	vec4 floor_plan = vec4(1.0, 0.35, 0.25, 0.5);
	if (!on_stairs) {
		floor_plan = texture(plan, (place.xz - vec2(-3.2, -4.2)) / vec2(6.4, 8.4));
	} else {
		// Trodden in the middle of each step.
		floor_plan.g = 0.75 * exp(-pow((place.x + 2.5) / 0.28, 2.0));
	}
	vec4 clouds = texture(masks, at / 1.3);
	vec4 slow = texture(masks, at / 3.7 + 0.17);
	float turn = (floor_plan.a * 0.9 + (clouds.r - 0.5) * 0.35) * 6.2832;
	vec2 brushed = vec2(cos(turn), sin(turn));
	float flat_down = floor_plan.g;
	// Tufts lean the way they were brushed and fall apart into clumps.
	vec2 leaned = at - brushed * layer * layer * (0.0035 + 0.004 * flat_down);
	vec4 root = texture(pile_map, leaned / ACROSS);
	vec2 own = (vec2(root.b, root.a) - 0.5) * 0.0022 * layer;
	vec4 strand = texture(pile_map, (leaned - own) / ACROSS);
	float clump = 0.78 + 0.44 * texture(masks, at / 0.33).r;
	float reaches = strand.r * clump * mix(1.0, 0.48, flat_down) * smoothstep(0.0, 1.0, floor_plan.r);
	// Far off the strands run together: there the pile is as high as it is on the whole.
	float far = smoothstep(0.0035, 0.0100, fwidth(at.x) + fwidth(at.y));
	reaches = mix(reaches, step(0.5, floor_plan.r) * (0.46 + 0.30 * (clouds.g - 0.5)) * mix(1.0, 0.6, flat_down), far);
	if (reaches < layer) {
		discard;
	}
	float top = max(0.62 * clump * mix(1.0, 0.48, flat_down) * smoothstep(0.0, 1.0, floor_plan.r), 0.05);
	float depth = clamp(layer / top, 0.0, 1.25);
	float shade = mix(0.10, 1.0, smoothstep(0.15, 1.0, depth));
	// Far off, what is left of the gaps between the tufts is a grain.
	shade = mix(shade, 0.60 + 0.55 * texture(pile_map, at / 2.1).r + 0.10 * (clouds.r - 0.5), far);

	vec3 base = mix(colour, speck, smoothstep(0.80, 1.0, strand.g) * 0.75);
	base *= 0.74 + 0.52 * strand.g;
	// Brushed towards the eye it looks dark, away from it light.
	vec3 eye = normalize((inverse(VIEW_MATRIX) * vec4(VIEW, 0.0)).xyz);
	base *= 1.0 + 0.13 * dot(brushed, normalize(eye.xz + vec2(0.0001))) * (1.0 - 0.5 * flat_down);
	base *= 0.88 + 0.24 * slow.g;
	base = mix(base, base * vec3(0.84, 0.82, 0.77), flat_down * 0.8);
	base *= mix(vec3(1.0), vec3(0.60, 0.50, 0.39), floor_plan.b * 0.50);
	base *= shade;

	vec3 bounced;
	float openness;
	vec2 light_at_floor = on_stairs ? UV2 : vec2(dot(light_u, vec3(place.xz, 1.0)), dot(light_v, vec3(place.xz, 1.0)));
	vec4 other = texture(light_other, light_at_floor);
	bounced = texture(light_main, light_at_floor).rgb * lamps.x + texture(light_rear, light_at_floor).rgb * lamps.y
		+ BACK_CRT * (other.r * lamps.z) + BACK_LIFT * (other.g * lamps.w);

	vec3 strands = normalize(n + (abs(n.y) > 0.5 ? vec3(brushed.x, 0.0, brushed.y) : vec3(brushed.x, brushed.y, 0.0)) * (0.28 + 0.3 * flat_down)
		+ vec3(strand.b - 0.5, 0.0, strand.a - 0.5) * 0.8 * (1.0 - far));
	NORMAL = normalize((VIEW_MATRIX * vec4(inverse(mat3(to_stage)) * strands, 0.0)).xyz);
	// Wool's bloom at a glance.
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = base * (1.0 + 0.55 * glance);
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
	AO = mix(0.5, 1.0, shade);
	AO_LIGHT_AFFECT = 0.3;
	IRRADIANCE = vec4(bounced, 1.0);
}
