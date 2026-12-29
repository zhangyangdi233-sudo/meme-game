// What paper looks like from close by: creased by every hand that had it, fibres on the surface, light coming through.
uniform float creased = 0.6;
uniform float seed = 0.0;
uniform vec3 core : source_color = vec3(0.93, 0.91, 0.85);
uniform float sheen = 0.0;
uniform float bright = 1.8;

float grain_hash(vec2 p) { p = fract(p * vec2(123.34, 456.21) + seed * 0.137); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float grain(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain_hash(i), grain_hash(i + vec2(1, 0)), f.x), mix(grain_hash(i + vec2(0, 1)), grain_hash(i + vec2(1, 1)), f.x), f.y);
}
// Paper creases in straight lines, and between them it is flat: cells that each lean their own way, `wide` pixels across.
vec2 facets(vec2 p, float wide, float soften) {
	vec2 q = p / wide;
	vec2 cell = floor(q);
	float first = 9.0; float second = 9.0; vec2 lean_a = vec2(0.0); vec2 lean_b = vec2(0.0); vec2 at_a = vec2(0.0); vec2 at_b = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = cell + vec2(float(x), float(y));
		vec2 spot = c + vec2(grain_hash(c + 1.7), grain_hash(c + 19.3));
		float d = distance(q, spot);
		vec2 lean = vec2(grain_hash(c + 41.0), grain_hash(c + 67.0)) - 0.5;
		if (d < first) { second = first; lean_b = lean_a; at_b = at_a; first = d; lean_a = lean; at_a = spot; }
		else if (d < second) { second = d; lean_b = lean; at_b = spot; }
	}
	// How far it is to the line between the two nearest.
	float line = dot((at_a + at_b) * 0.5 - q, normalize(at_b - at_a + 0.0001)) * wide;
	return mix(lean_a, (lean_a + lean_b) * 0.5, 1.0 - smoothstep(0.0, soften, line));
}
float fibres(vec2 p) { return grain(p * vec2(1.10, 0.27)) + grain(p * vec2(0.24, 0.95) + 17.0); }

vec2 paper_slope(vec2 at) {
	// Here it was handled a lot, there hardly.
	float used = smoothstep(0.30, 0.72, grain(at * 0.0052 + 5.0));
	vec2 warp = 9.0 * vec2(grain(at * 0.021 + 3.0), grain(at * 0.021 + 40.0));
	vec2 big = facets(at + warp, 176.0, 7.0) * 0.17 + facets(at + warp * 0.7 + 300.0, 61.0, 4.0) * 0.15 * used;
	vec2 soft_ = vec2(grain(at * 0.011 + 8.0), grain(at * 0.011 + 71.0)) - 0.5;
	float k = fibres(at);
	vec2 small = vec2(fibres(at + vec2(0.8, 0.0)) - k, fibres(at + vec2(0.0, 0.8)) - k);
	return (big + soft_ * 0.10) * creased + small * 0.075;
}

void light() {
	float l = dot(NORMAL, LIGHT);
	float faced = clamp((l + 0.10) / 1.10, 0.0, 1.0);
	vec3 through = vec3(1.0, 0.80, 0.52) * clamp(-l, 0.0, 1.0) * 0.34;
	DIFFUSE_LIGHT += (vec3(faced) + through) * bright * ATTENUATION * LIGHT_COLOR / PI;
	if (sheen > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 34.0) * sheen * ATTENUATION * LIGHT_COLOR * 0.35;
	}
}
