shader_type canvas_item;
// The bit of something a word came off with: torn newsprint, a leaf of a book, glossy card, the green glass of the
// television, a lamp's plastic. Its edge is torn by noise, never twice the same way (`seed`).
uniform vec2 size = vec2(120.0, 70.0);
uniform vec3 stock : source_color = vec3(0.78, 0.72, 0.58);
uniform vec3 core : source_color = vec3(0.95, 0.93, 0.87);
uniform float seed = 0.0;
uniform float ragged = 1.0;
uniform float gloss = 0.0;
uniform float screen = 0.0;
// A screen tears in whole dots, as large as those of its letters.
uniform float dot_size = 7.0;
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ember : source_color = vec4(1.0, 0.36, 0.06, 1.0);

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21) + seed * 0.137); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.7 + 3.0) * 0.17; }

void fragment() {
	vec2 at = UV * size;
	vec2 rim = min(at, size - at);
	float edge = min(rim.x, rim.y);
	float tear = edge - 5.0 - ragged * (7.0 * (cloud(at * 0.055) - 0.35) + 3.2 * (noise(at * 0.31) - 0.5) + 1.3 * (noise(at * 0.9) - 0.5));
	if (screen > 0.0) {
		vec2 many = max(floor(size / dot_size + 0.5), vec2(4.0));
		vec2 dot_at = clamp(floor(UV * many), vec2(0.0), many - 1.0);
		vec2 from_rim = min(dot_at, many - 1.0 - dot_at);
		// Of the outermost dots only runs of two or three are left, and no corner.
		float side = from_rim.y < 0.5 ? dot_at.x + (dot_at.y < 1.0 ? 11.0 : 47.0) : dot_at.y + (dot_at.x < 1.0 ? 83.0 : 131.0);
		float left_there = step(0.46, hash(vec2(floor((side + floor(seed) * 1.7) / 2.6), 5.0)));
		tear = min(from_rim.x, from_rim.y) > 0.5 ? 20.0 : (max(from_rim.x, from_rim.y) < 1.5 ? -5.0 : left_there * 10.0 - 5.0);
	}
	float body = smoothstep(-0.7, 0.7, tear);
	// Where it tore, the white inside of the paper shows, wider here and there.
	float white = (1.0 - smoothstep(1.0, 2.2 + 5.0 * noise(at * 0.07 + 31.0), tear)) * step(0.01, ragged) * (1.0 - screen);
	float fibre = noise(at * vec2(0.9, 0.16)) * 0.5 + noise(at * vec2(0.21, 1.1) + 9.0) * 0.5;
	vec3 paper = stock * (0.90 + 0.13 * cloud(at * 0.028) + 0.075 * (fibre - 0.5));
	paper = mix(paper, core * (0.95 + 0.1 * fibre), white);
	float crease = cloud(at * 0.017 + 11.0);
	paper *= 0.93 + 0.16 * smoothstep(0.42, 0.62, crease);
	paper += gloss * 0.22 * smoothstep(0.55, 0.0, abs(UV.x + UV.y * 0.35 - 0.62));
	if (screen > 0.0) {
		float lines = 0.80 + 0.20 * sin(UV.y * size.y * 2.1);
		paper = stock * lines * (0.8 + 0.2 * noise(vec2(at.y * 0.4, floor(TIME * 9.0))));
	}
	// The light comes from the upper left: the torn rim catches it there.
	float lift = smoothstep(4.0, 0.0, tear);
	paper *= 1.0 + lift * (0.13 * (0.5 - UV.y) + 0.10 * (0.5 - UV.x));
	float fire = cloud(at * 0.045 + 50.0) * 0.62 + (1.0 - UV.y) * 0.18 + 0.2 * noise(at * 0.2);
	float eaten = burnt * 1.15 - 0.05;
	float left = smoothstep(eaten - 0.008, eaten + 0.008, fire);
	float char_edge = smoothstep(eaten + 0.13, eaten + 0.02, fire) * step(0.001, burnt);
	paper = mix(paper, vec3(0.03, 0.022, 0.018), char_edge * 0.93);
	paper += ember.rgb * 1.7 * exp(-pow((fire - eaten - 0.012) / 0.012, 2.0)) * step(0.001, burnt) * step(burnt, 0.999);
	COLOR = vec4(paper, body * left) * COLOR;
}
