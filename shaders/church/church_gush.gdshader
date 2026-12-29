shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, blend_mix;
// The spring's water in the air: red, as thick as it looks, milky where it is torn, and the wells of sky glint on it. It is drawn after the water it rises
// from. The meshes carry each corner's velocity (CUSTOM0, 8 m/s to the unit; w is how much air there is), which bridges the time to the next one.
#include "church_light.gdshaderinc"
#include "church_wells.gdshaderinc"

uniform bool mound = false;							// the heap at its foot, made here, instead of a simulated mesh
uniform float between = 0.0;						// seconds since this mesh was right
uniform float seconds = 0.0;						// since the water began to swell
uniform float pulse = 0.0;
uniform float loop_seconds = 1.75;
uniform float loop_from = 2.0;
uniform vec3 daylight = vec3(0.0125, 0.0120, 0.0112);	// what falls on it from the wells, straight down

const float SWELL = 0.45;

varying float air;
varying vec3 ride;									// a place that goes along with the water: its bubbles and wrinkles stay on it

float heap(vec2 at) {
	float grown = smoothstep(0.0, SWELL, seconds);
	float high = 0.005 + 0.125 * grown + 0.05 * pulse;
	float wide = 0.13 + 0.15 * grown + 0.06 * step(SWELL, seconds);
	float a = atan(at.y, at.x);
	float r = length(at) / (wide * (1.0 + 0.16 * sin(3.0 * a + 5.0 * seconds) + 0.10 * sin(5.0 * a - 7.0 * seconds + 1.0)));
	float boil = 0.0;
	const vec4 waves[6] = {vec4(21.0, 0.22, 9.0, 0.4), vec4(27.0, 0.20, 11.0, 2.2), vec4(34.0, 0.16, 14.0, 4.0), vec4(43.0, 0.12, 17.0, 5.3),
			vec4(58.0, 0.08, 21.0, 1.3), vec4(71.0, 0.05, 26.0, 3.1)};
	for (int i = 0; i < 6; i++) {
		boil += waves[i].y * sin(waves[i].x * dot(at, vec2(cos(waves[i].w), sin(waves[i].w))) - waves[i].z * seconds + waves[i].w * 3.0);
	}
	// Outside its rim it dives under, or a trough would lay the edge of the mesh bare.
	float rim = (0.40 + 0.30 * grown) * (1.0 + 0.13 * sin(2.0 * a + 1.3 * seconds) + 0.15 * sin(3.0 * a - 2.0 * seconds + 2.0) + 0.10 * sin(5.0 * a + 3.0 * seconds)
			+ 0.07 * sin(8.0 * a - 4.0 * seconds + 1.0));
	return 0.020 + high * exp(-r * r) * (1.0 + 0.42 * boil) - 0.16 * pow(clamp((length(at) - 0.45 * rim) / 0.5, 0.0, 1.0), 1.5);
}

void vertex() {
	if (mound) {
		vec2 at = VERTEX.xz;
		VERTEX.y = heap(at);
		const float NEAR = 0.008;
		NORMAL = normalize(vec3(heap(at - vec2(NEAR, 0.0)) - heap(at + vec2(NEAR, 0.0)), 2.0 * NEAR, heap(at - vec2(0.0, NEAR)) - heap(at + vec2(0.0, NEAR))));
		air = 0.16 + 0.22 * step(SWELL, seconds);
	} else {
		VERTEX += CUSTOM0.xyz * 8.0 * between;
		air = CUSTOM0.w;
	}
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ride = VERTEX - vec3(0.0, mound ? 0.0 : 3.2 * mod(seconds, loop_seconds * 4.0), 0.0);
}

// Smooth noise (x) and its slope (yzw), in one go.
vec4 grain(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = p - cell;
	vec3 u = f * f * (3.0 - 2.0 * f);
	vec3 du = 6.0 * f * (1.0 - f);
	vec4 h = vec4(0.0, 57.0, 113.0, 170.0) + dot(cell, vec3(1.0, 57.0, 113.0));
	vec4 low = fract(sin(h) * 43758.5453);
	vec4 high = fract(sin(h + 1.0) * 43758.5453);
	vec4 x = mix(low, high, u.x);
	vec4 dx = high - low;
	vec2 y = mix(x.xz, x.yw, u.y);
	vec2 dxy = mix(dx.xz, dx.yw, u.y);
	return vec4(mix(y.x, y.y, u.z), mix(dxy.x, dxy.y, u.z) * du.x, mix(x.y - x.x, x.w - x.z, u.z) * du.y, (y.y - y.x) * du.z);
}

vec4 wrinkles(vec3 p) {
	return grain(p * 19.0) * vec4(0.6, vec3(11.4)) + grain(p * 43.0 + 7.0) * vec4(0.28, vec3(12.04)) + grain(p * 97.0 + 3.0) * vec4(0.12, vec3(5.8));
}

void fragment() {
	if (w_at.y < water_y || drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - w_at);
	float rough = 0.46;
	if (CAMERA_POSITION_WORLD.y > water_y) {							// upside down in the water nobody sees them
		vec4 w = wrinkles(ride);
		rough = w.x;
		n = normalize(n - (w.yzw - n * dot(w.yzw, n)) * (mound ? 0.017 : 0.031));		// the mesh is coarse, the water is not
	}
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float mirrored = (0.02 + 0.98 * pow(1.0 - facing, 5.0)) * (CAMERA_POSITION_WORLD.y < water_y ? 0.2 : 1.0);			// seen in the water it must not glitter
	vec3 way = reflect(-v, n);
	float milk = clamp(air * 0.45 + (rough - 0.46) * 1.5, 0.05, 0.62);
	// milky water: light from above on it and through it
	vec3 body = vec3(0.36, 0.020, 0.013) * daylight * (0.40 + 0.60 * n.y) * 1.25 + vec3(0.50, 0.026, 0.016) * daylight * (0.40 + 0.25 * (1.0 - facing));
	// clear water: what is behind it, swallowed by the way through
	float thick = 0.012 + 0.10 * facing * facing;
	float gone = 1.0 - exp(-42.0 * thick * 1.4);
	vec3 deep = vec3(0.0010, 0.00003, 0.00002) * (0.55 + 0.9 * (1.0 - facing));
	vec3 seen = mix(deep, body, milk);
	float solid = mix(gone, 1.0, milk);
	vec3 glint = sky_in(w_at, way, 0.20) * mirrored + daylight * 0.35 * max(way.y, 0.0) * mirrored;
	ALPHA = clamp(solid + mirrored * 0.6, 0.0, 1.0);
	ALBEDO = (seen * solid + glint) / max(ALPHA, 0.05) * lit * film;
}
