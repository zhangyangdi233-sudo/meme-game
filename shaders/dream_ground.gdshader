shader_type spatial;
render_mode world_vertex_coords;

// The great hall's floor: worn tiles, earth and moss where the lawn lies over them, and the red water: shallow
// pools in the low places, and the flood that runs out from the elevator and leaves them.

#include "res://shaders/dream_common.gdshaderinc"

uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_map : filter_linear_mipmap, repeat_enable;
uniform float period = 160.0;
uniform vec2 origin = vec2(0.0);
uniform vec3 water = vec3(0.085, 0.0004, 0.0012);
// How much of the floor lies under standing water once the flood has been.
uniform float pools = 0.0;
// The flood: where it comes from, how far it has run, and how deep it still stands behind its front.
uniform vec2 source = vec2(0.0);
uniform float reach = 0.0;
uniform float depth = 0.0;
// The lawn reaches as far as this (z).
uniform float edge = 1.0e6;
uniform float gloss = 0.8;
// The player's last steps: where (xz) and when.
uniform vec3 steps[8];
uniform vec3 haze = vec3(0.030, 0.026, 0.029);

varying vec3 place;

float lawn_at(vec2 p) {
	return texture(ground_map, (p - origin) / period).r;
}

float ripples(vec2 p) {
	float h = 0.45 * vnoise(p * 1.9 + vec2(clock * 0.31, clock * 0.17)) + 0.22 * vnoise(p * 5.3 - vec2(clock * 0.42, clock * -0.3));
	for (int i = 0; i < 8; i++) {
		float age = clock - steps[i].z;
		if (age < 0.0 || age > 3.0) {
			continue;
		}
		float d = distance(p, steps[i].xy);
		float front = age * 1.5;
		h += sin((d - front) * 24.0) * exp(-abs(d - front) * 4.0) * exp(-age * 1.5) * 0.30;
	}
	return h;
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 p = place.xz;
	vec2 home = p;
	vec2 uv = home / 1.6;
	vec3 base = texture(base_map, uv).rgb;
	vec3 orm = texture(orm_map, uv).rgb;
	vec3 slope = texture(normal_map, uv).xyz * 2.0 - 1.0;
	float worn = texture(ground_map, (home - origin) / period).b;
	float smear = texture(ground_map, home / 11.0).g;
	base *= mix(0.42, 0.88, smoothstep(0.2, 0.8, worn * 0.6 + smear * 0.5));
	vec3 mask = texture(ground_map, (home - origin) / period).rgb;
	float detail = texture(ground_map, home / 11.0).g;
	float fine = texture(ground_map, home / 2.7).r;
	float lawn = mask.r + (detail - 0.5) * 0.16 + (fine - 0.5) * 0.10 + (1.0 - orm.r) * 0.10;
	float earth = smoothstep(0.40, 0.52, lawn) * lawn_edge(home, edge);
	vec3 soil = texture(soil_base, home / 1.3).rgb;
	vec3 soil_slope = texture(soil_normal, home / 1.3).xyz * 2.0 - 1.0;
	base = mix(base, soil, earth);
	slope = mix(slope, soil_slope, earth);
	// A film of water lies on the tiles: the hall's lights and pillars stand in it upside down.
	float film = gloss * smoothstep(0.15, 0.55, smear * 0.5 + worn * 0.5);
	float rough = mix(mix(orm.g, 0.10, film), 0.95, earth);
	slope.xy *= 1.0 - 0.7 * film * (1.0 - earth);

	// Red water.
	float away = distance(p, source);
	float ragged = (vnoise(p * 0.55) - 0.5) * 5.0 + (vnoise(p * 2.3 + clock * 0.4) - 0.5) * 1.4;
	float behind = reach - away + ragged;
	float bed = mask.g + (detail - 0.5) * 0.12 + earth * 0.16;
	float stands = (pools - bed) * smoothstep(0.0, 1.5, behind);
	float runs = depth * smoothstep(0.0, 2.5, behind) * exp(-away * 0.012);
	float river = 0.34 * exp(-max(away - 1.0, 0.0) * 0.22) * smoothstep(0.0, 1.5, behind);
	float level = max(stands, 0.0) + runs + river - bed * 0.10 * step(0.001, runs + river);
	float under = smoothstep(0.0, 0.022, level);
	float damp = smoothstep(-0.10, 0.0, max(stands, level - 0.001)) * smoothstep(0.0, 1.5, behind);
	float deep = clamp(level * 7.0, 0.0, 1.0);

	float e = 0.02;
	float h = ripples(p);
	vec2 wave = vec2(h - ripples(p + vec2(e, 0.0)), h - ripples(p + vec2(0.0, e))) / e;
	float rush = clamp(runs * 5.0 + river * 2.2, 0.0, 1.0);
	vec2 flow = (p - source) / max(away, 0.5);
	float chop = vnoise(p * vec2(3.1) - flow * clock * 3.2);
	wave = wave * mix(0.045, 0.12, rush) + (vec2(chop) - 0.5) * 0.22 * rush;

	vec3 through = base * mix(vec3(0.55, 0.03, 0.03), water, 0.25 + 0.75 * deep);
	vec3 wet_color = mix(through, water, 0.35 + 0.60 * deep);
	float foam = rush * smoothstep(0.62, 0.92, chop * 0.7 + vnoise(p * 9.0 - flow * clock * 4.0) * 0.5) * 0.5;
	foam += smoothstep(0.9, 0.0, abs(behind - 0.5)) * step(0.02, depth) * vnoise(p * 7.0 + clock) * 0.7;
	wet_color = mix(wet_color, vec3(0.26, 0.022, 0.022), clamp(foam, 0.0, 0.7) * under);

	ALBEDO = mix(base * mix(1.0, 0.5, damp * 0.8), wet_color, under);
	ROUGHNESS = mix(mix(rough, 0.18, damp * 0.7), mix(0.035 + 0.16 * rush, 0.26, clamp(foam, 0.0, 1.0)), under);
	SPECULAR = mix(0.5, 0.45, under);

	AO = mix(orm.r, 1.0, max(under, earth));
	vec3 dry_n = normalize(vec3(slope.x, max(slope.z, 0.1), -slope.y));
	vec3 wet_n = normalize(vec3(wave.x, 1.0, wave.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(dry_n, wet_n, under), 0.0)).xyz);
	// The haze over the hall, mirrored where the water is looked along: the screen's own reflections cannot hold it.
	float along = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	EMISSION = vec3(0.009, 0.0, 0.0002) * under * (0.4 + deep) + haze * along * 0.6 * max(under, damp * 0.35);
}
