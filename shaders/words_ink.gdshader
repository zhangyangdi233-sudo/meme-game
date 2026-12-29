shader_type canvas_item;
// Printer's ink on that paper: it never lies quite even, sinks into the pulp and wears off where hands have been.
uniform float worn = 0.35;
uniform float seed = 0.0;
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21) + seed * 0.137); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }

void fragment() {
	float grain = noise(at * 0.85) * 0.6 + noise(at * 0.31 + 5.0) * 0.4;
	float hand = noise(at * 0.013 + 17.0) * 0.6 + noise(at * 0.04 + 30.0) * 0.4;
	COLOR.a *= clamp(1.0 - worn * (0.95 * smoothstep(0.40, 0.92, grain) * (0.35 + 0.9 * hand) + 0.25 * hand), 0.0, 1.0);
}
