shader_type spatial;
// Words on a pane. They are drops: they bend what is seen through them, carry a light on their
// upper rim and leave a wet track. `mask`: red the letters, green the tracks. All that shines is given in the level's own
// measure of light (`bright` is its white).
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D seen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 dots = vec2(664.0, 511.0);
uniform vec2 metres = vec2(1.0, 0.8);
uniform vec3 bright = vec3(1.0);
// They lie on dark water like the reflection of something bright: `clock` seconds since they came up.
uniform float mirrored : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform float shown : hint_range(0.0, 1.0) = 1.0;
// Where a hand went through (0..1), how long ago (seconds), how strong.
uniform vec4 rings[4];

float letters(vec2 at) {
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	return texture(mask, at).r * inside.x * inside.y;
}

void fragment() {
	vec2 at = UV;
	float lift = 0.0;
	for (int i = 0; i < 4; i++) {
		if (rings[i].w <= 0.0) {
			continue;
		}
		vec2 from = (UV - rings[i].xy) * metres;
		float far = length(from) + 0.0001;
		float front = far - rings[i].z * 0.42;
		float wave = sin(front * 150.0) * exp(-pow(front / 0.045, 2.0)) * rings[i].w * exp(-rings[i].z * 2.6);
		at += from / far / metres * wave * 0.010;
		lift += wave;
	}
	vec2 dot_size = 1.0 / dots;
	if (mirrored > 0.5) {
		// Slow swell, more of it while the words settle or blur, and each line of the picture drawn out towards the eye.
		vec2 m = (at - 0.5) * metres;
		float swell = 0.0034 + 0.040 * pow(1.0 - shown, 1.6);
		vec2 bends = vec2(sin(m.y * 41.0 + clock * 1.7 + 0.8 * sin(m.x * 7.0)) + 0.6 * sin(m.y * 77.0 - clock * 2.3 + m.x * 11.0),
				0.8 * sin(m.x * 17.0 + clock * 1.1) + 0.5 * sin(m.y * 29.0 - clock * 1.6)) * swell;
		float seen_there = 0.0;
		float weight = 0.0;
		for (int i = -6; i <= 15; i++) {
			float k = float(i) * 0.4;
			float w = exp(-k * k * (i < 0 ? 0.9 : 0.16));
			seen_there += letters(at + (bends + vec2(0.0, -k * 0.0052 * (1.0 + 3.0 * (1.0 - shown)))) / metres) * w;
			weight += w;
		}
		seen_there /= weight;
		// Small waves break it into lying strokes, the more the nearer it comes to the eye; light on dark water is never quite white.
		float waves = sin(m.y * 210.0 + clock * 3.1 + 2.2 * sin(m.x * 23.0 + clock * 0.6)) + 0.6 * sin(m.y * 131.0 - clock * 2.2 + 3.0 * sin(m.x * 9.0));
		float broken = 0.78 + 0.16 * waves - 0.10 * smoothstep(0.0, 0.5, -m.y / metres.y);
		float light = smoothstep(0.03, 0.92, seen_there);
		ALBEDO = bright * mix(vec3(0.30, 0.38, 0.42), vec3(0.60, 0.66, 0.68), light) * (1.0 + lift * 0.8);
		ALPHA = clamp(light * broken * shown, 0.0, 1.0) * 0.88;
	} else {
	// The drop's body: the letter, swollen and rounded.
	float body = 0.0;
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 12; i++) {
		float turn = float(i) * 0.5236;
		vec2 way_of = vec2(cos(turn), sin(turn));
		float near = letters(at + way_of * dot_size * 1.6);
		float far = letters(at + way_of * dot_size * 3.6);
		body += near * 0.6 + far * 0.4;
		slope += way_of * (near + far * 0.7);
	}
	body /= 12.0;
	slope /= 12.0;
	float here = letters(at);
	float drop = smoothstep(0.16, 0.42, body * 0.6 + here * 0.4);
	float track = texture(mask, at).g * (1.0 - drop);
	// Water.
	vec2 bend = slope * vec2(-0.050, 0.050) - vec2(0.0, 0.012) * drop;
	vec3 behind = textureLod(seen, SCREEN_UV + bend + lift * 0.004, 0.0).rgb;
	float upper = clamp(slope.y * 2.6 + 0.10, 0.0, 1.0);
	float lower = clamp(-slope.y * 2.6 - slope.x * 0.8, 0.0, 1.0);
	vec3 wet = behind * (1.22 - 0.62 * upper) + bright * (0.030 + 0.34 * pow(lower, 1.6) + 0.42 * smoothstep(0.55, 0.95, lower));
	vec3 trail = textureLod(seen, SCREEN_UV + vec2(0.004, -0.002) * track, 0.0).rgb * (1.0 + 0.10 * track) + bright * 0.012 * track;
	vec3 as_water = mix(trail, wet, drop);
	float covers = max(drop * 0.96, track * 0.55);
	ALBEDO = as_water;
	ALPHA = covers * shown + abs(lift) * 0.10;
	}
}
