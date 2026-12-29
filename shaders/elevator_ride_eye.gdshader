shader_type spatial;
// One crimson eye on a wall of the car, made of characters: black pupil, red and white iris, veins, lashes, and far round
// it a patch of dark red characters. Only the camera that sees nothing but the eyes takes it (ElevatorRideView), so its
// colour is not light: r and g are the picture's red and green, and b is how much of the wall it covers.
//
// After crimson-ascii-eye (https://github.com/Deathmetal-1/crimson-ascii-eye), Copyright (c) 2026 larp.archive, MIT
// License: assets/elevator_ride/LICENSE-crimson-ascii-eye.txt. The same characters and the same drawing, worked out here
// for each character by itself.
//
// Places in the eye: x right, y down, the corners of its lids at x = -1.46 and 1.46.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/elevator_ride.gdshaderinc"

// The characters from faint to dense, one to a layer; the last two ("=" and "\") are only used far out.
uniform sampler2DArray glyphs : filter_linear_mipmap, repeat_disable;

// Where it lies (ElevatorRideEyes.laid): in the car, and as thrown from the lens onto its wall. `lens` is the camera's
// frame it was laid out for (ElevatorRideEyes.frame).
uniform vec3 centre;
uniform vec3 right;
uniform vec3 down;
uniform vec2 spot;
uniform vec4 axes;
uniform vec4 wall;
uniform float flat_on_wall = 0.0;
uniform mat4 lens = mat4(1.0);

uniform float columns = 40.0;
uniform float mirrored = 1.0;
uniform float large = 0.0;
uniform float seed = 0.0;
// How it is now (ElevatorRideEyes.seen).
uniform vec2 look = vec2(0.0);
uniform float lid = 0.6;
uniform float pupil = 1.0;
uniform float wide = 1.0;
uniform float strength = 1.0;
uniform float tick = 0.0;
uniform float tear = 0.0;

// It is drawn a little before the wall it lies on.
const float BEFORE_WALL = 0.992;
const float BALL = 1.18;
const int FIELD[9] = int[9](13, 15, 57, 14, 17, 47, 48, 53, 51);

varying vec2 place;

void vertex() {
	place = VERTEX.xy * vec2(2.1, 1.62) * wide;
	vec2 at = spot + axes.xy * place.x + axes.zw * place.y;
	at = through_lens(at);
	vec3 way = lens[2].xyz + lens[0].xyz * at.x + lens[1].xyz * at.y;
	float far = wall.w - dot(wall.xyz, lens[3].xyz);
	vec3 thrown = lens[3].xyz + way * abs(far) / max(dot(wall.xyz, way) * sign(far), 0.02);
	vec3 laid = centre + right * place.x + down * place.y;
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(mix(thrown, laid, flat_on_wall), 1.0);
	POSITION = PROJECTION_MATRIX * vec4(seen.xyz * BEFORE_WALL, 1.0);
}

float chance(float x) {
	return fract(sin(x * 12.9898 + seed * 4.137) * 43758.5453);
}

float ripple(vec2 p, float s) {
	return 0.5 + 0.5 * (sin(p.x * 2.3 + p.y * 3.1 + s) * 0.45 + cos(p.x * 5.7 - p.y * 4.9 + s * 1.6) * 0.30
			+ sin(p.x * 13.1 + p.y * 11.7 - s * 2.1) * 0.15 + cos(p.x * 27.3 - p.y * 23.9 + s * 0.7) * 0.10);
}

float ripples(vec2 at) {
	return 0.52 * ripple(at * 6.5, 1.3) + 0.32 * ripple(at * 14.0, 3.7) + 0.16 * ripple(at * 29.0, 7.1);
}

vec3 iris(vec2 from_pupil) {
	float far = length(from_pupil);
	float turn = atan(from_pupil.y, from_pupil.x);
	float uneven = ripple((from_pupil + 0.5) * 6.5, 1.3);
	float ring = far - 0.17;
	float rays = 0.48 * pow(abs(sin(turn * 8.0 + uneven * 1.4)), 3.0) + 0.36 * pow(abs(cos(turn * 15.0 - far * 18.0)), 4.0)
			+ 0.28 * pow(abs(sin(turn * 27.0 + sin(far * 22.0) * 1.8)), 2.0);
	float bright = clamp(0.28 + 0.52 * ripples(from_pupil + 0.5) + 0.42 * rays - 0.38 * exp(-ring * ring / 0.008), 0.0, 1.0);
	return clamp(vec3(0.42 + 0.58 * bright, (bright - 0.24) * 1.05, (bright - 0.22) * 1.08), 0.0, 1.0);
}

vec3 skin(vec2 at) {
	vec2 a = at - vec2(0.26, 0.78);
	vec2 b = at - vec2(0.72, 0.22);
	float light = clamp(ripples(at) * 0.88 + exp(-a.x * a.x / 0.08 - a.y * a.y / 0.06) * 0.42
			+ exp(-b.x * b.x / 0.10 - b.y * b.y / 0.05) * 0.24 - 0.16, 0.0, 1.0);
	return clamp(vec3(light * 1.12, (light - 0.28) * 1.25, (light - 0.26) * 1.25), 0.0, 1.0);
}

void fragment() {
	vec2 cell = vec2(4.2 / columns);
	cell.y *= 1.46;
	vec2 at_cell = place / cell;
	vec2 grad_x = dFdx(at_cell) * 0.72;
	vec2 grad_y = dFdy(at_cell) * 0.72;
	// Now and then a row of characters slips aside.
	float row = floor(at_cell.y);
	at_cell.x += tear * step(0.62, chance(row + tick * 7.31)) * (chance(row * 3.7 + tick) - 0.5) * 14.0;
	vec2 own = floor(at_cell);
	vec2 within = at_cell - own;
	vec2 a = (own + 0.5) * cell;
	a.x *= mirrored;

	float grain = (chance(own.x * 1.37 + own.y * 57.31) - 0.5) * 0.62 * 0.14 * 1.6;
	float tx = a.x * 0.97 + a.y * 0.20;
	float ty = -a.x * 0.20 + a.y * 0.97;
	float ab = abs(tx);
	float arch = ab < 1.46 ? pow(max(0.0, 1.0 - tx * tx / 2.1316), 0.86) : 0.0;
	float shift = look.y * 0.30;
	float middle = shift * 0.22 + shift * 0.38 * arch * min(1.0, lid / 0.30);
	float upper = middle - lid * 0.90 * arch;
	float lower = middle + lid * 0.78 * arch;
	// What a character is: its tone (0 white, 1 red, 2 between), how light, how white, which one (-1: by its lightness),
	// how much of the wall it covers, and how much of its cell is filled behind it.
	int tone = 0;
	int glyph = -1;
	float light = 0.02;
	float white = 0.0;
	float ink = 0.0;
	float filled = 0.0;
	float pick = chance(own.x * 2.3 + own.y * 9.1);

	if (lid > 0.012 && ty > upper && ty < lower && ab < 1.46) {
		// The ball, turned to where it looks.
		ink = 1.0;
		float square = dot(a, a);
		float depth = square < BALL * BALL ? sqrt(BALL * BALL - square) / BALL : 0.0;
		vec3 n = vec3(a / BALL, depth);
		float cy = cos(look.x);
		float sy = -sin(look.x);
		float cp = cos(look.y);
		float sp = sin(look.y);
		float x1 = n.x * cy + n.z * sy;
		float z1 = -n.x * sy + n.z * cy;
		float y2 = n.y * cp - z1 * sp;
		float z2 = n.y * sp + z1 * cp;
		vec2 d = vec2(x1, y2) * 0.54 / max(0.35, z2 + 0.50) / mix(0.70, 0.92, large);
		float far = length(d);
		float turn = atan(d.y, d.x);
		float edge_of_pupil = 0.132 * pupil;
		if (far >= 0.34) {
			// The white, with its veins.
			float vein = min(1.0, (pow(abs(sin(turn * 15.0 + sin(far * 24.0) * 2.3)), 10.0)
					+ 0.55 * pow(abs(sin(turn * 31.0 - cos(far * 36.0) * 1.9)), 12.0)) * smoothstep(0.34, 0.52, far));
			float speck = ripple((d + 0.5) * 28.0, 3.1);
			float shade = clamp(mix(0.98, 0.90, large) - (far - 0.34) * mix(0.62, 1.05, large) - 0.20 * (1.0 - depth), 0.20, 0.92);
			if (speck > 0.88) {
				light = 0.02;
			} else if (vein > 0.26) {
				tone = 1;
				light = min(0.85, shade * 0.80 + vein * 0.32);
			} else if (vein > 0.14) {
				tone = 2;
				light = shade * 0.90;
				white = max(0.0, 1.0 - vein * 2.4);
			} else {
				light = shade;
			}
		} else if (far < edge_of_pupil) {
			light = 0.01;
		} else {
			float widened = far * (1.0 + (1.0 - smoothstep(0.06, 0.34, far)) * (1.0 / max(0.48, pupil) - 1.0) * 0.52);
			vec3 stuff = iris(vec2(cos(turn), sin(turn)) * widened);
			float lit = dot(stuff, vec3(0.30, 0.59, 0.11));
			float shards = pow(abs(sin(turn * 7.0 + 0.35)), 11.0) * 0.82 + pow(abs(cos(turn * 15.0 - 0.8)), 14.0) * 0.68
					+ pow(abs(sin(turn * 29.0 + far * 24.0)), 7.0) * 0.52 + pow(abs(cos(turn * 54.0 - far * 18.0)), 9.0) * 0.32;
			float from_collar = far - edge_of_pupil - 0.045;
			float from_rim = far - 0.288;
			float collar = exp(-from_collar * from_collar / 0.00055) * (0.45 + 0.55 * sin(turn * 22.0 + far * 40.0));
			float rim = exp(-from_rim * from_rim / 0.0018) * (0.45 + 0.85 * ripple(vec2(turn * 6.0, far * 26.0), 1.7));
			float whiteness = min(1.0, (lit > 0.39 ? 0.90 : 0.0) + shards * 0.78 + rim * 0.85 + collar * 0.40) - mix(0.20, 0.06, large);
			float spokes = (pow(abs(sin(turn * 9.0 + 0.25)), 6.0) * 0.72 + pow(abs(cos(turn * 17.0 - 0.6)), 8.0) * 0.45)
					* (1.0 - smoothstep(edge_of_pupil + 0.03, 0.32, far));
			float fibre = 0.36 + 0.64 * abs(sin(turn * 42.0 + sin(far * 34.0) * 1.8));
			float accent = min(0.95, (0.38 + 0.48 * stuff.r + 0.32 * fibre + spokes * 0.55) * 1.2);
			if (whiteness >= 0.62 && spokes < 0.46) {
				light = min(0.94, 0.55 + whiteness * 0.38);
			} else if (whiteness > 0.36 && spokes < 0.52) {
				tone = 2;
				light = max(accent, whiteness * 0.88);
				white = min(1.0, (whiteness - 0.28) * 1.35);
			} else {
				tone = 1;
				light = accent * 0.86;
			}
			if (far >= 0.31) {
				light *= 0.20;
				tone = 1;
			}
		}
		// The gleams on it, and the lids' shadow.
		vec2 g1 = a + vec2(0.18, 0.16) - look * 0.45;
		vec2 g2 = a - vec2(0.24, 0.12) - look * 0.35;
		float gleam = min(1.0, exp(-dot(g1, g1) / 0.0040) + 0.88 * exp(-dot(g2, g2) / 0.0016));
		if (gleam > 0.28) {
			tone = 0;
			light = min(1.0, max(light, gleam * 1.05));
		}
		light *= 0.26 + 0.74 * smoothstep(0.0, 0.14, ty - upper) * smoothstep(0.0, 0.06, lower - ty);
		filled = 0.24 * smoothstep(0.10, 0.55, light);
		if (light > 0.42) {
			glyph = tone == 1 ? 49 + int(pick * 4.0) : 50 + int(pick * 7.0);
		}
	} else {
		// Lids, lashes, the black hollow round them, and the characters scattered over the wall.
		float thick = 0.65 + 0.35 * arch;
		float lash_up = sin(tx * 28.0 + sin(ty * 17.0) * 2.2) + 0.62 * cos(tx * 53.0 - ty * 12.0) + 0.25 * sin(tx * 89.0 + ty * 7.0);
		float lash_low = sin(tx * 24.0 - cos(ty * 15.0) * 1.9) + 0.55 * cos(tx * 47.0 + ty * 11.0);
		bool dark = false;
		if (ab < 1.48) {
			if (abs(ty - upper) < 0.042 * thick || abs(ty - lower) < 0.032 * thick) {
				dark = true;
			} else if (ty <= upper + 0.04 && ty > upper - 0.38 * (0.35 + 0.65 * arch) && ab < 1.42) {
				dark = lash_up > 0.28 + (upper - ty) * 1.95;
			} else if (ty >= lower - 0.03 && ty < lower + 0.30 * (0.35 + 0.65 * arch) && ab < 1.40) {
				dark = lash_low > 0.38 + (ty - lower) * 2.25;
			}
		}
		float edge = 1.0 - smoothstep(mix(0.50, 0.55, large), mix(0.86, 1.0, large),
				length(vec2(tx / 2.05, ty / mix(1.20, 1.50, large))) + (ripple(a * 1.9, seed) - 0.5) * 0.46);
		float skin_noise = ripple(a * vec2(7.8, 8.8), 2.4);
		float away = length(vec2(tx / 2.05, ty / 1.58)) / wide;
		float gap = length(max(vec2(ab - 1.30, max(upper - ty, ty - lower)), 0.0)) + (ripple(a * 4.3, seed + 2.0) - 0.5) * mix(0.18, 0.22, large);
		float hollow = (1.0 - smoothstep(mix(0.14, 0.06, large), mix(0.36, 0.24, large), gap)) * step(0.012, lid);
		if (hollow > 0.5) {
			dark = true;
		}
		// The farther out, the more characters are missing; each comes and goes by itself.
		float island = 0.62 * ripple(a * vec2(0.95, 1.25), seed * 1.7 + 0.6) + 0.38 * skin_noise;
		float clot = 0.55 * ripple(a * vec2(2.3, 3.4), seed + 5.2) + 0.45 * skin_noise;
		float close = 1.0 - smoothstep(0.22, 1.0, away + (island - 0.5) * 0.95);
		float beat = floor(tick * 0.15 + chance(own.x * 3.1 + own.y * 7.7) * 9.0);
		float stays = step(chance(own.x * 0.73 + own.y * 19.19 + beat * 5.3), close * 1.6 - 0.10) * step(0.30, clot + close * 0.10);
		float raw = dot(skin(clamp(0.5 + a * vec2(0.30, 0.40), 0.02, 0.98)).rg, vec2(0.35, 0.50)) + 0.35 * skin_noise;
		// Two pale patches of skin, only round the largest pair.
		float pale = large * smoothstep(0.45, 0.60, lid)
				* (1.0 - smoothstep(0.62, 1.02, length(vec2(tx / 2.05, ty / 1.55)) + (ripple(a * 1.9, seed) - 0.5) * 0.30));
		ink = max(max(edge * (dark ? 1.0 : 0.72), close * (0.40 + 0.22 * stays)), hollow);
		if (!dark) {
			float much = max(raw * edge, mix(0.19, 0.84, smoothstep(0.40, 0.80, clot)) * stays * step(0.02, close) * (1.0 - edge) * (0.72 + 0.28 * close));
			if (raw > 0.63 && pale > 0.25) {
				tone = 0;
				light = 0.86 * mix(0.72, 1.0, pale);
				glyph = 49 + int(pick * 4.0);
				filled = 0.14 * pale;
				ink = max(ink, 0.72 * pale);
			} else if (much > 0.19) {
				tone = 1;
				light = clamp(much * mix(1.05, 0.86, edge), 0.14, 0.78);
				float dense = clamp((light + grain - 0.12) / 0.60, 0.0, 0.999);
				float slant = ripple(a * vec2(0.85, 1.15), seed * 2.3 + 4.0);
				glyph = dense < 0.42 && slant > 0.60 ? 58 : (dense < 0.42 && slant < 0.38 ? 26 : FIELD[int(dense * 9.0)]);
			}
		}
	}

	float density = clamp(light + grain, 0.0, 1.0);
	float drawn = density > 0.10 ? min(1.0, textureGrad(glyphs, vec3(within, glyph < 0 ? floor(density * 56.0) : float(glyph)), grad_x, grad_y).r * 1.3) : 0.0;
	drawn = max(drawn, filled);
	const vec3 RED = vec3(0.62, 0.08, 0.10);
	vec3 color;
	if (tone == 0) {
		color = vec3(0.95, 0.96, 0.99) * (0.16 + light * 0.78);
	} else if (tone == 1 || light < 0.48) {
		color = RED * mix(1.55, 1.30, ink) * (0.14 + light * 0.88);
	} else {
		color = mix(RED * 1.15, vec3(0.88, 0.89, 0.92), white * min(1.0, (light - 0.35) / 0.65));
	}
	color = min(color * drawn * strength, vec3(1.0));
	ALPHA = ink * min(1.0, strength);
	ALBEDO = vec3(color.rg, ALPHA);
}
