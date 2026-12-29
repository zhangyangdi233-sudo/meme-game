shader_type spatial;
// A word taken hold of. It hangs in the narrator's line by its edges (`tied`) while the fingers draw it away at `grip`,
// so it stretches like something that does not want to come; let go of, the rest follows the hand and wraps round it.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D word : source_color, filter_linear_mipmap;
uniform vec2 size = vec2(0.05, 0.02);
uniform vec2 grip = vec2(0.5, 0.5);
uniform vec3 pull = vec3(0.0);
uniform vec3 trail = vec3(0.0);
uniform float tied = 1.0;
uniform float crushed = 0.0;
uniform float shown = 1.0;
uniform float heat = 0.0;
// 1: the plane z = 0 is a glass the word is drawn out of; what is behind it yet is seen through it.
uniform float glass = 0.0;
// 1: it is a strip between two ends, drawn out like gum: `near_end` is in the fingers, `far_end` still sticks to the
// glass. `freed` (0..1 and over) is how far it has come round to hang from the fingers and be read, `since` the seconds
// after it came off, `strip` how long and how tall it is. The node then stands in the middle of its world.
uniform float ribbon = 0.0;
uniform vec3 near_end = vec3(0.0);
uniform vec3 far_end = vec3(0.0);
uniform float freed = 0.0;
uniform float since = 0.0;
uniform vec2 strip = vec2(0.10, 0.05);
uniform float eye_at = 0.62;
varying float depth_of_it;

vec3 drawn(float s) {
	float t = max(s, 0.0);
	vec3 at = near_end + (far_end - near_end) * s;
	at.z = near_end.z + (far_end.z - near_end.z) * (s < 0.0 ? s : pow(t, 0.82));
	at.y -= 0.075 * max(near_end.z, 0.0) * sin(PI * clamp(s, 0.0, 1.0));
	return at;
}

vec3 hanging(float s) {
	float x = s * strip.x;
	float wave = strip.x * (0.085 * exp(-1.7 * since) * sin(s * 4.6 - since * 14.4) + 0.012 * sin(s * 4.2 - since * 6.0)) * s;
	return near_end + vec3(-x * 0.975, x * 0.075, -0.07 * x + wave + 0.40 * x * x / max(strip.x, 0.001) * 0.16);
}

vec3 along(float s) { return mix(drawn(s), hanging(s), freed); }

void vertex() {
	if (ribbon > 0.5) {
		float s = (grip.x - UV.x) / max(grip.x, 0.01);
		vec3 at = along(s);
		vec3 runs = normalize(along(s + 0.02) - along(s - 0.02));
		vec3 up = normalize(cross(vec3(0.0, 0.0, eye_at) - at, runs));
		up *= up.y < 0.0 ? -1.0 : 1.0;
		// Drawn out it grows narrow in the middle; at the fingers it is pinched.
		float narrow = 1.0 - (1.0 - clamp(freed, 0.0, 1.0)) * 0.30 * sin(PI * clamp(s, 0.0, 1.0));
		narrow *= mix(1.0, 0.62 + 0.38 * smoothstep(-0.02, 0.16, abs(s)), crushed);
		VERTEX = at + up * (0.5 - UV.y) * strip.y * narrow;
	} else {
	vec2 from = (UV - grip) * size;
	float far = clamp(length(from / (size * 0.5)), 0.0, 1.0);
	float near = 1.0 - far;
	float follows = mix(1.0, pow(near, 1.25), tied);
	VERTEX += pull * follows + trail * far * (1.0 - tied);
	// The fingers bunch it up; the further from them, the less.
	float bunch = crushed * mix(0.30 + 0.70 * near, near, tied);
	vec3 fold = vec3(from.x, -from.y, 0.0);
	VERTEX.xy -= fold.xy * bunch * 0.62;
	VERTEX.z += crushed * 0.0035 * sin(from.x * 900.0 + from.y * 500.0) * (0.4 + near);
	}
	depth_of_it = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec4 ink = texture(word, UV);
	ALBEDO = mix(ink.rgb, vec3(1.0, 0.42, 0.12), heat);
	float behind = glass * smoothstep(0.001, -0.001, depth_of_it);
	ALBEDO *= 1.0 - 0.45 * behind;
	ALPHA = ink.a * shown * (1.0 - 0.35 * behind);
}
