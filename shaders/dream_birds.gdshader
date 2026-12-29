shader_type spatial;
render_mode world_vertex_coords, cull_disabled, unshaded, shadows_disabled;

// A flock of dark birds that starts up out of the wood when it has come to a stop, sweeps round under the ceiling and is
// gone. UV.x is how far out on the wing a point is, UV.y which wing (-1, 1); INSTANCE_CUSTOM is (phase, lag, lane, height).

#include "res://shaders/dream_common.gdshaderinc"

uniform vec3 door = vec3(0.0);
// Seconds since they started up.
uniform float since = -1.0;
uniform vec3 tone : source_color = vec3(0.020, 0.026, 0.028);

vec3 path(float t, vec4 own) {
	float turn = t * 0.62 + own.x * 0.9;
	float wide = 9.0 + own.z * 7.0;
	return vec3(sin(turn * 1.15 - 1.5) * wide, 5.0 + own.w * 4.5 + smoothstep(0.0, 1.6, t) * 1.8 + sin(t * 1.3 + own.x * 6.28) * 0.5, -10.0 + t * 3.6 + cos(turn * 1.4) * (4.0 + own.z * 4.0));
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 local = VERTEX - MODEL_MATRIX[3].xyz;
	float t = since - own.y * 1.1;
	vec3 at = path(t, own);
	vec3 ahead = normalize(path(t + 0.06, own) - at);
	vec3 side = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, ahead);
	// They beat their wings in bursts and glide between.
	float beat = sin(since * (15.0 + own.x * 5.0) + own.x * 40.0) * mix(0.35, 1.0, smoothstep(-0.3, 0.5, sin(since * 1.1 + own.x * 20.0)));
	local.y += beat * 0.95 * UV.x * UV.x * 0.30;
	local.x *= 1.0 - abs(beat) * 0.18 * UV.x;
	float here = step(0.0, t) * (1.0 - smoothstep(5.4, 6.6, t));
	VERTEX = door + at + (side * local.x + up * local.y - ahead * local.z) * here;
}

void fragment() {
	ALBEDO = tone;
}
