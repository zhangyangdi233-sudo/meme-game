shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A little clear water on the white tiles, a shade bluer than they are (`film_water.gd`). It mirrors the room (a second camera under the floor looks up,
// `mirror`), makes the tiles below it swim, throws nets of light on them and swallows some of their red. It has an edge of its own where the hall begins to
// slope. Every step spreads its rings. The same water as the church's, without its spring.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform sampler2D ring : filter_linear, repeat_disable;			// slope by distance (3.2 m) and age (4 s)
uniform sampler2D wander : filter_linear_mipmap, repeat_enable;
uniform float mirror_wide = 1.0;									// how much more than the picture the mirror sees
uniform float clock = 0.0;
uniform int drop_count = 0;
uniform vec4 drops[24];											// x, z, seconds ago, strength
uniform vec3 begins = vec3(0.0, 0.0, 0.0);						// its edge lies across the way (z of its own axes), so ragged, so soft (metres); 0: it has none
uniform float deep = 0.16;										// what the eye takes it for (metres): the tiles lie a finger below

const vec3 SWALLOWS = vec3(1.90, 0.44, 0.12);					// per metre
const vec3 THROWS_BACK = vec3(0.0030, 0.0085, 0.0125);			// of the light in the room
const float IOR = 1.333;
const float RING_METRES = 3.2;
const float RING_SECONDS = 4.0;
const vec3 WAVE[7] = {vec3(0.764842, 0.644218, 4.1), vec3(-0.999134, 0.041618, 5.9), vec3(0.708618, -0.705593, 8.4), vec3(-0.045891, 0.998946, 12.1), vec3(-0.640940, -0.767591, 17.3),
		vec3(0.979925, 0.199368, 24.9), vec3(-0.443110, 0.896467, 35.7)};
const float SPEED[7] = {3.1, 4.3, 5.9, 8.1, 11.2, 15.4, 21.0};

varying vec3 w_at;
varying vec2 own;

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX.xz;
}

vec2 slope_at(vec2 at, float far) {
	vec2 s = vec2(0.0);
	float fine = 1.0 / (1.0 + far * 0.22);
	for (int i = 0; i < 7; i++) {
		s += WAVE[i].xy * cos(dot(WAVE[i].xy, at) * WAVE[i].z - SPEED[i] * clock + float(i) * 1.9) * 0.0021 * (i < 3 ? 1.0 : fine);
	}
	s *= 0.45 + 1.0 * texture(wander, at * 0.031 + clock * 0.002).r;
	for (int i = 0; i < drop_count; i++) {
		vec2 off = at - drops[i].xy;
		float widest = 0.26 + 0.46 * drops[i].z;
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

float fresnel(float c) {
	float g = sqrt(IOR * IOR - 1.0 + c * c);
	float a = (g - c) / (g + c);
	float b = (c * (g + c) - 1.0) / (c * (g - c) + 1.0);
	return 0.5 * a * a * (1.0 + b * b);
}

vec2 on_screen(vec3 at, mat4 projection, mat4 view) {
	vec4 p = projection * view * vec4(at, 1.0);
	return p.xy / max(p.w, 1e-4) * 0.5 + 0.5;
}

// How far a place is inside the water's own edge (metres).
float inside_edge(vec2 at) {
	float ragged = (texture(wander, at * 0.19).r - 0.5) * 2.2 + (texture(wander, at * 0.83 + 0.37).g - 0.5) * 0.55 + (texture(wander, at * 3.1 + 0.71).b - 0.5) * 0.12;
	return begins.x - at.y + ragged * begins.y;
}

// Where the waves gather the light on the floor.
float net_of_light(vec2 at) {
	vec2 p = at * 0.62;
	float a = texture(wander, p + vec2(clock * 0.017, clock * 0.011)).r - texture(wander, p * 1.31 - vec2(clock * 0.013, clock * -0.015) + 0.43).g;
	float b = texture(wander, p * 2.1 - vec2(clock * 0.021, 0.0)).g - texture(wander, p * 2.6 + vec2(0.0, clock * 0.019) + 0.17).b;
	return 0.7 * pow(1.0 - smoothstep(0.0, 0.11, abs(a)), 2.0) + 0.45 * pow(1.0 - smoothstep(0.0, 0.10, abs(b)), 2.0);
}

void fragment() {
	vec3 bare = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float into = begins.z > 0.0 ? inside_edge(own) : 1.0;
	float is_wet = smoothstep(0.0, max(begins.z, 0.001), into);
	// what it has soaked before its edge is darker
	bare *= mix(vec3(1.0), vec3(0.50, 0.54, 0.58), smoothstep(-0.85, 0.05, into + 0.10 * (texture(wander, own * 1.7).r - 0.5)));
	if (is_wet <= 0.0) {
		ALBEDO = bare;
	} else {
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 way = normalize(w_at - eye);
		float far = distance(w_at, eye);
		vec2 s = slope_at(w_at.xz, far);
		vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
		float c = max(-dot(way, n), 0.02);
		vec3 bent = refract(way, n, 1.0 / IOR);
		// the tiles swim: where the light comes from that a flat water would show here
		vec3 flat_bent = refract(way, vec3(0.0, 1.0, 0.0), 1.0 / IOR);
		vec3 shift = (bent / max(-bent.y, 0.2) - flat_bent / max(-flat_bent.y, 0.2)) * deep;
		vec2 uv = clamp(SCREEN_UV + on_screen(w_at + shift, PROJECTION_MATRIX, VIEW_MATRIX) - on_screen(w_at, PROJECTION_MATRIX, VIEW_MATRIX), vec2(0.001), vec2(0.999));
		vec3 below = textureLod(screen, uv, 0.0).rgb;
		float thick = deep * smoothstep(0.0, 1.6, into);
		float path = thick * (1.0 / max(-bent.y, 0.3) + 1.15);
		below *= exp(-SWALLOWS * path) * (1.0 + (net_of_light(w_at.xz + shift.xz) - 0.16) * 0.30 / (1.0 + far * 0.16));
		below += THROWS_BACK * (1.0 - exp(-path * 2.2));
		// what stands over it, upside down
		vec3 back = reflect(way, n);
		back.y = abs(back.y);
		vec3 image = w_at + back * 4.0;
		image.y = 2.0 * w_at.y - image.y;
		vec2 at = on_screen(image, PROJECTION_MATRIX, VIEW_MATRIX);
		at = (at - 0.5) / mirror_wide + 0.5;
		vec3 above = texture(mirror, clamp(vec2(at.x, 1.0 - at.y), vec2(0.001), vec2(0.999))).rgb;
		ALBEDO = mix(bare, mix(below, above, clamp(fresnel(c), 0.0, 1.0)), is_wet);
	}
}
