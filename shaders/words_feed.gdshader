shader_type canvas_item;
// The tube of the television on floor one: a small picture in fat dots, its glow, its lines, and the rings that run over
// it where a hand has gone in.
uniform sampler2D low : filter_nearest, repeat_disable;
uniform vec2 cells = vec2(300.0, 225.0);
// Where (0..1), how old (seconds), how strong.
uniform vec4 rings[4];
// Where the hand is in it now, and how deep (0..1).
uniform vec3 dent = vec3(0.5, 0.5, 0.0);
// How far the hand drags the picture there (0..1 of it).
uniform vec2 drag = vec2(0.0);
// Something was torn out: 1 at that moment, then less. `throw` counts how often the lines are thrown anew, `shine` is how bright the tube is.
uniform float jolt : hint_range(0.0, 1.0) = 0.0;
uniform float throw = 0.0;
uniform float shine = 1.0;
// How bright the brightest of it is: more than white paper, as a tube is in a dark room. The picture is drawn in linear light.
uniform float burns = 1.9;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec2 at = UV;
	float lift = 0.0;
	for (int i = 0; i < 4; i++) {
		if (rings[i].w <= 0.0) {
			continue;
		}
		vec2 from = (UV - rings[i].xy) * vec2(1.3333, 1.0);
		float far = length(from) + 0.0001;
		float front = far - rings[i].z * 0.62;
		float wave = sin(front * 88.0) * exp(-pow(front / 0.075, 2.0)) * rings[i].w * exp(-rings[i].z * 2.1);
		at += from / far * wave * 0.020;
		lift += wave;
	}
	vec2 in_hand = (UV - dent.xy) * vec2(1.3333, 1.0);
	float near = dent.z * exp(-dot(in_hand, in_hand) / 0.0060);
	at += in_hand * near * 0.42 + vec2(sin(UV.y * 90.0 + TIME * 11.0), 0.0) * near * 0.006;
	// What the hand holds comes along with it, and the picture round it is drawn after.
	at -= drag * dent.z * 0.85 * exp(-dot(in_hand, in_hand) / 0.022);
	if (jolt > 0.0) {
		// Whole lines are thrown aside, thick ones and thin ones, and some of it stands where it does not belong.
		float thick = floor(UV.y * cells.y / 9.0);
		float thin = floor(UV.y * cells.y / 2.0);
		float off = (hash(vec2(thick, throw)) - 0.5) * step(0.40, hash(vec2(throw, thick + 7.0))) * 0.30;
		off += (hash(vec2(thin, throw + 3.0)) - 0.5) * step(0.72, hash(vec2(throw + 5.0, thin))) * 0.16;
		at.x += off * jolt;
		vec2 block = floor(at * cells / vec2(15.0, 5.0));
		if (hash(block + throw * 0.37) > 1.0 - 0.16 * jolt) {
			at = fract(at + vec2(hash(block.yx + throw), hash(block + throw + 9.0)) * 0.7);
		}
	}
	vec3 light = texture(low, at).rgb;
	light *= light;
	vec2 cell = 1.0 / cells;
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.7854;
		vec3 there = texture(low, at + vec2(cos(turn), sin(turn)) * cell * (i % 2 == 0 ? 1.3 : 3.1)).rgb;
		halo += there * there;
	}
	light = light * 0.84 + halo * 0.066;
	light *= 0.74 + 0.26 * cos(UV.y * cells.y * TAU);
	light *= 1.0 + 0.55 * lift;
	vec2 rim = abs(UV * 2.0 - 1.0);
	light *= 1.0 - 0.34 * clamp(pow(rim.x, 5.0) + pow(rim.y, 5.0), 0.0, 1.0);
	// Where it burns most the green runs over into white.
	float much = clamp(max(light.r, max(light.g, light.b)), 0.0, 1.2);
	light = light * mix(vec3(0.34, 1.06, 0.55), vec3(0.72, 1.10, 0.82), much * much) * burns * shine + vec3(0.003, 0.018, 0.008);
	COLOR = vec4(light, 1.0);
}
