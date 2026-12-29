shader_type spatial;
// A sentence said behind a door: one sees that it is writing, and no more, for it is far out of focus. It comes letter by letter, as it is
// spoken; it hangs in the air before the wood it came through, so nothing of the door hides it.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D said : repeat_disable, filter_linear, hint_default_black;	// its letters, sharp
uniform vec3 light = vec3(0.8);
uniform vec2 letters = vec2(10.0, 2.0);				// the picture, in letters
uniform float apart = 1.28;							// from row to row, in letters
uniform vec2 spoken = vec2(1000.0);					// how far it has come: letters from the left, in which row
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;

const int TAPS = 26;

// Whether that place has been said, and how lately.
float is_out(vec2 at) {
	float row = floor((at.y - 0.5) / apart);
	return row < spoken.y - 0.5 ? 1.0 : (row > spoken.y + 0.5 ? 0.0 : smoothstep(0.35, -0.9, at.x - spoken.x));
}

void fragment() {
	vec2 at = UV * letters;
	// The eye tries to make it sharp and cannot.
	float wide = 0.235 + 0.030 * sin(clock * 1.7 + seed + at.x * 0.6) + 0.015 * sin(clock * 3.1 + seed * 1.3 - at.x) + 0.34 * gone;
	at += vec2(sin(clock * 0.8 + seed + at.y * 1.4), cos(clock * 0.63 + seed + at.x * 0.7)) * 0.035;
	float sum = 0.0;
	float all = 0.0;
	for (int tap = 0; tap < TAPS; tap++) {
		float share = (float(tap) + 0.5) / float(TAPS);
		float turn = float(tap) * 2.39996;
		vec2 from = at + vec2(cos(turn), sin(turn)) * sqrt(share) * wide * 1.9;
		float weight = exp(-share * 2.6);
		sum += texture(said, from / letters).r * is_out(from) * weight;
		all += weight;
	}
	float lately = 1.0 - smoothstep(0.0, 2.2, spoken.x - at.x);
	float now = abs(floor((at.y - 0.5) / apart) - spoken.y) < 0.5 ? lately : 0.0;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.35), min(at, letters - at));
	ALBEDO = light;
	ALPHA = clamp((1.0 - exp(-sum / all * 2.3)) * (0.78 + 0.35 * now), 0.0, 1.0) * edge.x * edge.y * (1.0 - smoothstep(0.0, 1.0, gone));
}
