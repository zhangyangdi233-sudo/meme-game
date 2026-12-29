shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The water: 35 cm over the carpet, black where nothing is lit. It mirrors the church (a second camera under the water looks up, `mirror`), bends what lies
// below, and swallows light by its depth. `red` lets the red come from the spring before the altar; every drop and every step spreads its own rings.
#include "church_light.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform sampler2D ring : filter_linear, repeat_disable;			// slope by distance (3.2 m) and age (4 s)
uniform sampler2D wander : filter_linear_mipmap, repeat_enable;
uniform float mirror_wide = 1.0;									// how much more than the picture the mirror sees
uniform vec3 spring = vec3(0.08, -0.06, -16.75);					// where the red wells up
uniform float broken = -1.0;										// seconds since it broke out
uniform float red : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform float calm = 1.0;										// how much the water moves by itself
uniform int drop_count = 0;
uniform vec4 drops[48];											// x, z, seconds ago, strength

const vec3 CLEAR_WATER = vec3(0.34, 0.057, 0.009);				// swallowed per metre
const vec3 RED_WATER = vec3(1.8, 32.0, 40.0);
const float IOR = 1.333;
const float RING_METRES = 3.2;
const float RING_SECONDS = 4.0;

// Nine waves that are always there: which way (x, z), how many radians a metre; and how many a second (deep 0.35 m).
const vec3 WAVE[9] = {vec3(0.764842, 0.644218, 3.20000), vec3(-0.999134, 0.041618, 4.54400), vec3(0.708618, -0.705593, 6.45248), vec3(-0.045891, 0.998946, 9.16252), vec3(-0.640940, -0.767591, 13.01078), vec3(0.991110, 0.133049, 18.47531), vec3(-0.820686, 0.571379, 26.23494), vec3(0.219187, -0.975683, 37.25361), vec3(0.497443, 0.867497, 52.90013)};
const float SPEED[9] = {5.03519, 6.40517, 7.87082, 9.46816, 11.30344, 13.47965, 16.08351, 19.21515, 23.01581};

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope_at(vec2 at, float far) {
	vec2 s = vec2(0.0);
	float fine = 1.0 / (1.0 + far * 0.10);
	for (int i = 0; i < 9; i++) {
		s += WAVE[i].xy * cos(dot(WAVE[i].xy, at) * WAVE[i].z - SPEED[i] * clock + float(i) * 1.9) * 0.0019 * (i < 5 ? 1.0 : fine);
	}
	s *= calm * (0.55 + 0.9 * texture(wander, at * 0.021 + clock * 0.002).r);
	for (int i = 0; i < drop_count; i++) {
		vec2 off = at - drops[i].xy;
		float widest = 0.26 + 0.46 * drops[i].z;						// a ring is a narrow band: most of the water lies inside or outside of it
		float r = dot(off, off);
		if (r < widest * widest && r > 1e-8) {
			r = sqrt(r);
			if (r > 0.19 * drops[i].z - 0.16) {
				float age = drops[i].z / RING_SECONDS;
				s += off / r * textureLod(ring, vec2(r / RING_METRES, age), 0.0).r * drops[i].w * (1.0 - smoothstep(0.7, 1.0, age)) * (1.0 - smoothstep(widest * 0.88, widest, r));
			}
		}
	}
	return s;
}

// How far the red has come: it shoots out from the spring, here further than there, frays, and at last is everywhere.
float red_at(vec2 at) {
	if (red <= 0.0 || red >= 1.0) {									// clear, or red all over: nothing to work out
		return step(1.0, red);
	}
	vec2 p = at - spring.xz;
	float turn = atan(-p.y, p.x);
	float jets = 0.5 * sin(3.0 * turn + 1.1) + 0.35 * sin(5.0 * turn + 4.0 + 0.3 * clock) + 0.25 * sin(9.0 * turn + 2.2);
	float round_ = length(p);
	float reach = -1.2 + 20.0 * red;
	vec2 bend = (texture(wander, p * 0.034 + clock * 0.0012).rg - 0.5) * 1.9;
	p += bend;
	float grow = clamp(reach / 3.0, 0.0, 1.0);
	vec3 a = texture(wander, p * 0.052 - clock * 0.0010).rgb - 0.5;
	vec3 b = texture(wander, p * 0.171 + clock * 0.0021).rgb - 0.5;
	float front = reach + grow * (a.r * 4.4 + a.g * 1.8 + b.r * 0.55 + b.g * 0.35 + jets * 0.70) - mix(round_, length(p), clamp(round_ - 0.4, 0.0, 1.0));
	float c = clamp(front / (0.70 + 0.16 * max(reach, 0.0)) + 0.5, 0.0, 1.0);
	return max(c * c * (3.0 - 2.0 * c), smoothstep(0.90, 1.0, red));
}

// Bubbles that well up around the column and are carried outwards, thickest behind each beat.
float froth_at(vec2 at) {
	vec2 p = at - spring.xz;
	float r = length(p);
	if (broken < 0.0 || r > 2.2) {
		return 0.0;
	}
	float much = 1.15 * exp(-pow(r / (0.30 + 0.55 * min(1.0, broken / 0.8)), 2.0));
	for (int i = 0; i < 2; i++) {
		float u = mod(broken, 0.875) + 0.875 * float(i);
		if (u <= broken) {
			much += 0.75 * exp(-u / 0.55) * exp(-pow((r - 0.25 - 1.25 * u) / (0.10 + 0.22 * u), 2.0));
		}
	}
	float q = 0.0;
	for (int i = 0; i < 2; i++) {									// two pictures in turn, each carried only a little way
		float u = broken / 0.7 + 0.5 * float(i);
		vec2 from = p - p / max(r, 0.05) * (fract(u) - 0.5) * 0.52 * min(r / 0.25, 1.0) + vec2(7.3, 6.1) * floor(u);
		float w = sin(PI * fract(u));
		q += w * w * (texture(wander, from * 1.13).r * 0.45 + texture(wander, from * 2.9).g * 0.35 + texture(wander, from * 7.1).b * 0.30);
	}
	return clamp((q * 3.4 - 2.55 + 1.9 * much) * 1.5, 0.0, 1.0) * clamp(much * 2.2, 0.0, 1.0) * smoothstep(2.1, 1.6, r);
}

float fresnel(float c) {
	float g = sqrt(IOR * IOR - 1.0 + c * c);
	float a = (g - c) / (g + c);
	float b = (c * (g + c) - 1.0) / (c * (g - c) + 1.0);
	return 0.5 * a * a * (1.0 + b * b);
}

// How high what is seen there lies.
float height_at(vec2 uv, mat4 inv_projection, vec4 up) {
	vec4 p = inv_projection * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0);
	return dot(up, vec4(p.xyz / p.w, 1.0));
}

vec2 on_screen(vec3 at, mat4 projection, mat4 view) {
	vec4 p = projection * view * vec4(at, 1.0);
	return p.xy / max(p.w, 1e-4) * 0.5 + 0.5;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 way = normalize(w_at - eye);
	float far = distance(w_at, eye);
	vec2 s = slope_at(w_at.xz, far);
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	float c = max(-dot(way, n), 0.02);
	// what lies below
	vec3 bent = refract(way, n, 1.0 / IOR);
	vec4 up = vec4(INV_VIEW_MATRIX[0].y, INV_VIEW_MATRIX[1].y, INV_VIEW_MATRIX[2].y, INV_VIEW_MATRIX[3].y);
	float deep = max(w_at.y - height_at(SCREEN_UV, INV_PROJECTION_MATRIX, up), 0.0);
	vec2 uv = SCREEN_UV;
	float share = 1.0;
	for (int i = 0; i < 4; i++) {
		vec2 to = on_screen(w_at + bent * (min(deep, 0.5) / max(-bent.y, 0.2)), PROJECTION_MATRIX, VIEW_MATRIX);
		vec2 shift = to - SCREEN_UV;									// near the edge of the picture it bends less: there is nothing beyond
		vec2 room = mix(SCREEN_UV, 1.0 - SCREEN_UV, step(0.0, shift));
		to = SCREEN_UV + shift * share * min(1.0, min(room.x / (abs(shift.x) * 1.6 + 1e-5), room.y / (abs(shift.y) * 1.6 + 1e-5)));
		float under = w_at.y - height_at(to, INV_PROJECTION_MATRIX, up);
		if (under > 0.0) {
			uv = to;
			deep = under;
		} else {
			share *= 0.5;											// that is something standing out of the water before it: it bends as far as there is none
		}
	}
	float through = min(deep, 0.6) / max(-bent.y, 0.2);
	vec3 land = w_at + bent * through;
	float dye = 0.5 * (red_at(w_at.xz) + red_at(land.xz));
	vec3 below = textureLod(screen, uv, 0.0).rgb * exp(-(CLEAR_WATER + (RED_WATER - CLEAR_WATER) * dye) * (through + min(deep, 0.6) * 1.15));
	below *= 1.0 - 0.45 * dye;															// it is not clean: even a finger deep it dims the light platform
	// what stands over it, upside down
	vec3 back = reflect(way, n);
	back.y = abs(back.y);
	vec3 image = w_at + back * 7.0;
	image.y = 2.0 * w_at.y - image.y;
	vec2 at = on_screen(image, PROJECTION_MATRIX, VIEW_MATRIX);
	at = (at - 0.5) / mirror_wide + 0.5;
	vec3 above = texture(mirror, clamp(vec2(at.x, 1.0 - at.y), vec2(0.001), vec2(0.999))).rgb;
	vec3 seen = mix(below, above, clamp(fresnel(c), 0.0, 1.0));
	ALBEDO = mix(seen, vec3(0.40, 0.030, 0.020) * vec3(0.0125, 0.0120, 0.0112) * lit * film, froth_at(w_at.xz) * 0.72);
}
