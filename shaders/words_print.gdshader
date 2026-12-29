shader_type canvas_item;
// The paper a page is printed on, flat, before any light falls on it: its colour and pulp, the yellowing from the edges
// in, foxing, the ring a cup left. `size` in pixels of the page.
uniform vec2 size = vec2(1000.0, 1300.0);
uniform vec3 stock : source_color = vec3(0.80, 0.76, 0.66);
uniform vec3 aged : source_color = vec3(0.62, 0.49, 0.30);
uniform float pulp = 1.0;
uniform float age = 0.5;
uniform float spots = 0.3;
uniform vec4 ring = vec4(0.0);
uniform float gutter = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21) + seed * 0.137); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// Foxing: round freckles, a few big and many small, brown in the middle and paler out.
float freckles(vec2 p, float wide, float share) {
	vec2 cell = floor(p / wide); float most = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = cell + vec2(float(x), float(y));
		if (hash(c + 3.1) > share) continue;
		float r = wide * (0.10 + 0.26 * hash(c + 9.7) * hash(c + 5.3));
		float away = length(p - (c + vec2(hash(c), hash(c + 17.0))) * wide) + r * 0.7 * (noise(p * 0.16) - 0.5);
		most = max(most, (0.35 + 0.65 * hash(c + 2.0)) * (0.6 * (1.0 - smoothstep(r * 0.25, r, away)) + 0.4 * (1.0 - smoothstep(r * 0.6, r * 1.7, away))));
	}
	return most;
}
float cloud(vec2 p) { return noise(p) * 0.52 + noise(p * 2.13 + 7.0) * 0.27 + noise(p * 4.7 + 3.0) * 0.14 + noise(p * 9.1 + 1.0) * 0.07; }

void fragment() {
	vec2 at = UV * size;
	vec3 paper = stock;
	// Pulp: short fibres both ways, and the odd dark splinter that newsprint keeps.
	float fibre = noise(at * vec2(0.62, 0.11)) * 0.5 + noise(at * vec2(0.13, 0.71) + 9.0) * 0.5;
	float fine = noise(at * 1.3 + 3.0);
	paper *= 1.0 + pulp * (0.085 * (fibre - 0.5) + 0.05 * (fine - 0.5));
	float splinter = smoothstep(0.93, 0.99, noise(at * vec2(0.05, 0.36) + 40.0)) * smoothstep(0.55, 0.8, noise(at * 0.09 + 2.0));
	paper = mix(paper, stock * 0.55, splinter * 0.55 * pulp);
	paper *= 0.965 + 0.07 * cloud(at * 0.006 + 5.0);
	vec2 rim = min(at, size - at);
	float edge = min(rim.x, rim.y);
	float yellow = exp(-edge / (46.0 + 70.0 * cloud(at * 0.009))) + 0.55 * smoothstep(0.55, 0.85, cloud(at * 0.004 + 20.0));
	paper = mix(paper, aged, clamp(yellow * age * 0.62, 0.0, 0.8));
	float old_side = smoothstep(0.38, 0.70, cloud(at * 0.0035 + 60.0));
	float fox = max(freckles(at, 128.0, 0.34) , freckles(at + 400.0, 46.0, 0.22) * 0.8) * (0.25 + 0.75 * old_side);
	paper = mix(paper, aged * 0.78, fox * spots * 0.62);
	if (ring.z > 0.0) {
		float away = length(at - ring.xy) + 5.0 * (cloud(at * 0.03) - 0.5);
		float stain = exp(-pow((away - ring.z) / 5.5, 2.0)) * (0.45 + 0.55 * noise(at * 0.02 + 80.0)) + 0.10 * smoothstep(ring.z, ring.z * 0.4, away);
		paper = mix(paper, vec3(0.30, 0.17, 0.07), stain * ring.w);
	}
	if (gutter > 0.0) {
		float inner = abs(UV.x - 0.5) * size.x;
		paper *= 1.0 - gutter * (0.55 * exp(-inner / 26.0) + 0.25 * exp(-inner / 95.0));
	}
	COLOR = vec4(paper, 1.0);
}
