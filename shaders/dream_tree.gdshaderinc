// How the great hall's conifers move, needles and trunks alike: the whole tree leans with the gusts and every branch swings
// on its own (COLOR: red how far out on its branch, green the branch's phase, blue how open to the light). Every tree comes
// up to the player by itself (`journey`): it draws back, lies into the wind of its way a little longer than it is, and
// swings on when it stands.

#include "res://shaders/dream_common.gdshaderinc"

uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wind = 1.0;
// What all the far lamps together throw on the trees.
uniform vec3 crown = vec3(0.0);

// Where a point of the tree standing at `root` has swung to; `own` is the tree's own number.
vec3 swung(vec3 at, vec3 root, vec4 color, out float own) {
	vec2 home = root.xz;
	own = hash12(floor(home * 7.0));
	float high = max(at.y, 0.0) / 11.0;
	float gust = vnoise(home * 0.05 + vec2(clock * 0.30, clock * 0.12));
	float lean = (0.10 + 0.55 * gust * gust) * high * high * wind;
	at.x += lean + sin(clock * (0.9 + own * 0.5) + own * 6.28) * 0.11 * high * high * wind;
	at.z += lean * 0.3 + cos(clock * (0.7 + own * 0.4) + own * 9.0) * 0.08 * high * high * wind;
	vec4 go = journey(hash12(floor(home * 5.0) + 31.0));
	float on = -0.62 * go.y - 0.30 * go.z + swings_on(go.w, 2.7 * (0.85 + own * 0.35), 0.62);
	at.z += on * 2.1 * high * high;
	at.x += on * 0.25 * (own - 0.5) * high * high;
	at.y -= on * on * 0.22 * high * high * high;
	float swing = sin(clock * (1.7 + color.g * 1.6) + color.g * 40.0) * (0.04 + 0.13 * gust);
	at.y += swing * color.r * wind;
	at.x += swing * 0.5 * color.r * wind;
	// Every branch by its own weight.
	float whip = -0.62 * go.y + swings_on(max(go.w - color.g * 0.10, 0.0), 4.3 * (0.85 + color.g * 0.35), 0.62);
	at.z += whip * 0.42 * color.r;
	at.y += (whip * 0.30 - go.y * 0.12) * color.r;
	// Drawn out along its way, pressed together where it starts and stops.
	at.z = root.z + (at.z - root.z) * (1.0 + 0.24 * go.y);
	at.x = root.x + (at.x - root.x) * (1.0 - 0.07 * go.y);
	at.y *= 1.0 + 0.03 * go.y - 0.04 * go.z - 0.055 * swings_on(go.w, 9.0, 3.2);
	return at + on_the_way(root, go, own);
}
