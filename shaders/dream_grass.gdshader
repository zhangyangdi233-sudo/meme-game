shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley;

// Lawn growing through the tiles. One instance is a tuft; INSTANCE_CUSTOM is (dryness, phase, thickness, -).
// It bows to the wind and away from the player, and before the wood that comes up to the player (`rush`); the first room's tufts fly in with their piece of floor (`loose`: COLOR is the piece's middle and size).

#include "res://shaders/dream_common.gdshaderinc"

uniform bool loose = false;
// Small flowers instead of blades: UV.x is 0 on the stem, 0.5 in the flower's middle and 1 on its petals.
uniform bool flower = false;
// The hall's lawn reaches as far as this (z).
uniform float edge = 1.0e6;
// How hard the trees rush (0..1), and for how many seconds they have stood.
uniform float rush = 0.0;
uniform float stood = 1000.0;
uniform float wind = 1.0;
uniform vec3 walker = vec3(0.0, -50.0, 0.0);

varying float along;
varying vec3 tone;
varying float petal;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec4 own = INSTANCE_CUSTOM;
	along = UV.y;
	float bend = along * along;
	vec2 home = root.xz;
	if (!loose) {
		VERTEX = root + (VERTEX - root) * lawn_edge(home, edge);
	}
	// Gusts run over the lawn; every tuft trembles a little by itself.
	float gust = vnoise(home * 0.16 + vec2(clock * 0.55, clock * 0.22));
	float sway = (gust * gust * 0.34 + 0.02) * wind;
	VERTEX.x += (sway + sin(clock * 2.3 + own.y * 6.28 + root.x) * 0.018 * wind) * bend;
	VERTEX.z += (sway * 0.35 + cos(clock * 1.9 + own.y * 9.0) * 0.014 * wind) * bend;
	VERTEX.y -= sway * 0.30 * bend;
	if (!loose) {
		// The wind of it lays the blades down towards the player, in waves; then they spring back.
		float wave = rush * (0.45 + 0.55 * sin(home.y * 0.55 - clock * 17.0 + own.y * 1.6));
		float on = wave - 0.6 * step(0.0, stood) * swings_on(max(stood, 0.0), 5.2 * (0.85 + own.y * 0.35), 0.9);
		VERTEX.z += on * 0.34 * bend;
		VERTEX.x += sign(root.x) * wave * 0.08 * bend;
		VERTEX.y -= abs(on) * 0.13 * bend;
	}
	vec3 off = root - walker;
	float near = smoothstep(0.75, 0.15, length(off.xz)) * step(abs(off.y), 1.0);
	VERTEX.xz += normalize(off.xz + vec2(0.001)) * near * 0.22 * bend;
	VERTEX.y -= near * 0.12 * bend;
	if (loose) {
		mat3 turned;
		VERTEX = gather(VERTEX, COLOR.xyz, COLOR.w, turned);
		NORMAL = turned * NORMAL;
	}
	NORMAL = normalize(NORMAL + vec3(0.0, 0.9, 0.0));
	vec3 green = mix(vec3(0.075, 0.140, 0.050), vec3(0.130, 0.195, 0.060), own.y);
	tone = mix(green, vec3(0.150, 0.125, 0.055), own.x * own.x * 0.85);
	petal = flower ? smoothstep(0.3, 0.45, UV.x) : 0.0;
	if (petal > 0.5) {
		vec3 white = vec3(0.86, 0.85, 0.80);
		vec3 kind = own.z < 0.52 ? white : (own.z < 0.74 ? vec3(0.88, 0.62, 0.10) : (own.z < 0.90 ? vec3(0.56, 0.42, 0.80) : vec3(0.82, 0.22, 0.20)));
		tone = UV.x > 0.75 ? kind * mix(0.8, 1.0, own.x) : vec3(0.75, 0.46, 0.05);
		NORMAL = normalize(NORMAL + vec3(0.0, 1.4, 0.0));
	}
}

void fragment() {
	ALBEDO = tone * mix(mix(0.25, 1.55, along), 1.0, petal);
	ROUGHNESS = mix(0.85, 0.50, along);
	SPECULAR = 0.35;
	BACKLIGHT = tone * mix(1.3 * along, 0.5, petal);
	AO = mix(mix(0.25, 1.0, along), 1.0, petal);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
