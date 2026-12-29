// How a sheet of paper stands in Emida's hands: its folds, the slow waves in it, and the tent it makes where fingers pull.
// `word_reading.gd` has the same in script to know where the fingers are.
uniform vec2 page = vec2(1000.0, 1300.0);
uniform float unit = 0.0004;   // metres in one pixel of the page
uniform int fold = 0;          // 0 flat, 1 folded in four, 2 in three, 3 an open book
uniform float limp = 1.0;
uniform float phase = 0.0;
uniform float flutter = 0.0;
uniform vec2 grip = vec2(0.0);
uniform vec3 pull = vec3(0.0);
uniform float reach = 120.0;
uniform float wrinkle = 0.0;

float soft(float x, float r) { return sqrt(x * x + r * r) - r; }

vec3 leaf(vec2 at) {
	vec2 c = at - page * 0.5;
	vec2 f = c / (page * 0.5);
	vec3 p = vec3(c.x, -c.y, 0.0) * unit;
	if (fold == 1) {
		p.z += -0.020 * soft(f.x, 0.02) + 0.013 * soft(f.y, 0.02) + 0.006 * f.x * f.y;
	} else if (fold == 2) {
		float t = at.y / page.y * 3.0;
		p.z += 0.013 * (soft(t - 1.0, 0.03) - soft(t - 2.0, 0.03)) - 0.008 * (t - 1.5);
	} else if (fold == 3) {
		float a = abs(f.x);
		p.z += 0.034 * (1.0 - exp(-a * 7.0)) - 0.020 * a * a - 0.016;
		p.x *= 1.0 - 0.012 * exp(-a * 5.0);
	}
	float free = 0.35 + 0.65 * smoothstep(-0.8, 1.0, f.x);
	p.z += limp * free * (0.0040 * sin(at.x * 0.0058 + phase * 0.9 + 1.3 * sin(at.y * 0.0041)) + 0.0030 * sin(at.y * 0.0069 - phase * 0.7 + at.x * 0.0031));
	p.z += flutter * free * 0.006 * sin(at.x * 0.013 - phase * 19.0 + at.y * 0.006);
	// The fingers draw it up into a tent; from the tip, hard wrinkles run out over the sheet.
	vec2 g = (at - grip) / reach;
	float r = length(g);
	float tent = exp(-r * 1.45);
	p.xy += pull.xy * exp(-r * r * 0.8);
	p.z += pull.z * tent;
	float a = atan(g.y, g.x);
	float rays = 0.55 * sin(a * 5.0 + 1.7) + 0.35 * sin(a * 9.0 + 0.4) + 0.25 * sin(a * 14.0 + 2.9);
	p.z += wrinkle * rays * r * exp(-r * 1.15);
	return p;
}

vec3 leaf_out(vec2 at) {
	vec2 e = vec2(4.0, 0.0);
	return normalize(cross(leaf(at + e.xy) - leaf(at - e.xy), leaf(at - e.yx) - leaf(at + e.yx)));
}
