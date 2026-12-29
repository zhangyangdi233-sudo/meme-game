shader_type spatial;
// Floor two's white box. Its light is baked: CUSTOM0 holds every vertex's lit colour, and in w what it is (`export.js`):
// 10 times the material (0 none, 1 carpet, 2 wall, 3 wood, 4 tile, 5 soffit, 6 concrete, 7 steel, 8 linen, 9 bed runner,
// 10 navy tray, 11 skirting) plus 0 lit, 1 shining by itself, 2 a window onto the rainy city, 3 an exit sign's picture,
// 4 a lamp.
// Both sides of the X-ray's frame use it, each with a material of its own; the frame's tint is laid over the picture,
// not here. The curve at the end is the web version's own: with it the environment must not grade the picture again,
// without it (`own_curve`) the environment does.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/floor_two_looks.gdshaderinc"

// All the lamps: a blink puts them out. One piece's own light: a storey further off, a ring still turned away.
uniform float lit = 1.0;
instance uniform float light = 1.0;
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// How much of the surfaces' own grain shows.
uniform float grain = 1.0;
uniform bool own_curve = true;
// Without that curve: the light as whoever films it measures it (`FloorTwoFilm`).
uniform vec3 for_film = vec3(1.0);

const vec3 DARK = vec3(0.004, 0.0035, 0.003);
const float LIGHT_UP = 1.28;

varying vec4 baked;
varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), at.x), at.y);
}

// Noise that fades into its mean before its grain is finer than a pixel. `size` is a pixel's width on the surface.
float grit(vec2 p, float scale, float size) {
	return mix(noise(p * scale), 0.5, smoothstep(0.25, 0.8, size * scale)) - 0.5;
}

// Where on its surface a place lies: up is up on every wall.
vec2 lay(vec3 p, vec3 n) {
	if (abs(n.z) > 0.6) {
		return p.xy;
	}
	return vec2(abs(n.x) > abs(n.y) ? p.y : p.x, p.z);
}

float surface(int matter, vec2 at, float size) {
	if (matter == 1) {
		return 1.0 + 0.55 * grit(at, 210.0, size) + 0.40 * grit(at + 3.7, 62.0, size) + 0.26 * grit(at, 9.0, size) + 0.12 * grit(at, 1.7, size);
	}
	if (matter == 2) {
		return 1.0 + 0.10 * grit(at * vec2(1.0, 0.06), 420.0, size) + 0.05 * grit(at, 70.0, size) + 0.07 * grit(at, 2.3, size);
	}
	if (matter == 3) {
		return 1.0 + 0.55 * grit(at * vec2(1.0, 0.035), 150.0, size) + 0.35 * grit(at * vec2(1.0, 0.09), 26.0, size);
	}
	if (matter == 4) {
		// The hall's mosaic: 95 by 45 mm tiles, 5 mm joints.
		vec2 tile = at / vec2(0.1, 0.05);
		vec2 edge = abs(fract(tile) - 0.5) * vec2(0.1, 0.05);
		float joint = max(smoothstep(0.0475 - size, 0.0475 + size, edge.x), smoothstep(0.0225 - size, 0.0225 + size, edge.y));
		float shown = 1.0 - smoothstep(0.004, 0.02, size);
		return (1.0 + 0.10 * (hash(floor(tile)) - 0.5) * shown) * (1.0 - 0.34 * mix(0.14, joint, shown));
	}
	if (matter == 5) {
		return 1.0 + 0.10 * grit(at, 130.0, size) + 0.06 * grit(at, 3.1, size);
	}
	if (matter == 6) {
		return 1.0 + 0.30 * grit(at, 90.0, size) + 0.30 * grit(at, 11.0, size) + 0.25 * grit(at, 1.9, size);
	}
	if (matter == 8 || matter == 9) {
		return 1.0 + 0.16 * grit(at, 260.0, size) + 0.10 * grit(at, 14.0, size);
	}
	return 1.0;
}

// The city behind the rain, and the rain on the glass.
vec3 city(vec2 at) {
	vec3 seen = mix(vec3(0.018, 0.023, 0.032), vec3(0.090, 0.096, 0.100), smoothstep(2.0, 0.95, at.y));
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float n = 4.6 + k * 1.3;
		float id = floor(at.x * n + k * 0.37);
		float top = 1.66 - 0.17 * k + 0.34 * (hash(vec2(id, k + 4.0)) - 0.5);
		float house = smoothstep(0.014, -0.014, at.y - top);
		seen = mix(seen, mix(vec3(0.062, 0.067, 0.072), vec3(0.013, 0.016, 0.021), k * 0.5), house * 0.92);
		vec2 grid = vec2(at.x * n * 6.0, at.y * (30.0 - k * 6.0));
		vec2 off = fract(grid) - 0.5;
		float window = hash(floor(grid) + k * 17.0);
		if (window > 0.80) {
			seen += house * mix(vec3(0.95, 0.60, 0.28), vec3(0.60, 0.78, 0.95), step(0.955, window)) * (0.045 + 0.11 * k) * exp(-dot(off, off) * 11.0);
		}
	}
	return seen;
}

vec3 pane(vec2 at) {
	vec2 bent = vec2(0.0);
	float water = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float n = 13.0 + k * 10.0;
		float cell = 1.0 / (1.1 + k * 0.4);
		float r = hash(vec2(floor(at.x * n), k));
		if (r < 0.38) {
			continue;
		}
		float x = (fract(at.x * n) - 0.5) / n + 0.003 * sin(at.y * (24.0 + 22.0 * r) + r * 9.0);
		float y = (fract(at.y / cell + TIME * (0.03 + 0.42 * r * r * r) + r * 5.0) - 0.06) * cell;
		float wide = 0.0026 + 0.0034 * r;
		float drop = smoothstep(wide, wide * 0.5, length(vec2(x, y * (y > 0.0 ? 0.5 : 1.0))));
		float trail = smoothstep(wide * 0.5, wide * 0.1, abs(x)) * step(0.0, y) * exp(-y * 4.5);
		water = max(water, max(drop, trail * 0.34));
		bent += vec2(-x, -y) * 3.0 * drop;
	}
	vec2 fine = at * 85.0;
	vec2 id = floor(fine);
	vec2 off = fract(fine) - 0.5 + 0.3 * vec2(hash(id + 1.0) - 0.5, hash(id + 2.0) - 0.5);
	float bead = hash(id);
	water = max(water, step(0.80, bead) * smoothstep(0.10 + 0.26 * (bead - 0.8) * 5.0, 0.05, length(off)) * 0.55);
	return city(at + bent) * (1.0 + 0.8 * water) + vec3(0.034, 0.038, 0.042) * water;
}

void vertex() {
	baked = CUSTOM0;
	place = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 world = (MODEL_MATRIX * vec4(place, 1.0)).xyz;
	if (is_cut_off(world, INV_VIEW_MATRIX[3].xyz)) {
		discard;
	}
	int what = int(baked.w + 0.5);
	int matter = what / 10;
	what -= matter * 10;
	float off = length(VERTEX);
	vec3 seen = baked.rgb;
	float haze = 0.026;
	if (what == 0) {
		if (matter > 0 && grain > 0.0) {
			vec2 at = lay(place, facing);
			vec2 wide = fwidth(at);
			seen *= mix(1.0, surface(matter, at, max(wide.x, wide.y)), grain);
		}
	} else {
		haze = 0.012;
	}
	if (what == 3) {
		seen = texture(signs, UV).rgb;
	}
	if (what == 4) {
		// A round frosted lamp in its square, brightest in the middle.
		float r = length(UV - 0.5) * 2.0;
		if (r > 1.0) {
			discard;
		}
		seen *= mix(1.15, 0.72, r * r);
	}
	seen *= light * lit * LIGHT_UP;
	if (what == 2) {
		seen = pane(vec2(place.x + place.y, place.z));
	}
	if (looks_on > 0.5) {
		vec3 air;
		float lets_past;
		int look = look_through(world, INV_VIEW_MATRIX[3].xyz, air, lets_past);
		seen = air + lets_past * graded(look, seen);
	}
	seen = mix(DARK, seen, exp(-off * haze));
	if (own_curve) {
		seen = seen * (1.0 + seen * 0.12) / (1.0 + seen);
		// The curve was made for a plain 2.2 gamma; the engine writes sRGB.
		vec3 shown = pow(max(seen, vec3(0.0)), vec3(1.0 / 2.2));
		seen = mix(shown / 12.92, pow((shown + 0.055) / 1.055, vec3(2.4)), step(0.04045, shown));
	} else {
		seen *= for_film;
	}
	ALBEDO = seen;
}
