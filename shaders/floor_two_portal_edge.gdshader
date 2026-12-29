shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;
// The edge of a portal: a thin bright line round it with a little light beside it, seen from both of the looks it stands between.
#include "res://shaders/floor_two_looks.gdshaderinc"

uniform vec3 for_eye = vec3(0.0);
instance uniform vec4 edge = vec4(1.0, 2.0, 0.0, 1.0);					// how wide and high the portal is, how old, how bright
varying vec3 world;
varying vec2 at;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = VERTEX.xy * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
}

void fragment() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float far = distance(world, eye);
	// Its own portal ends right behind it: it is looked for a little before that.
	if ((((int(cut + 0.5) & 63) >> look_there(mix(world, eye, min(0.03 / far, 0.5)), eye)) & 1) == 0) {
		discard;
	}
	vec2 off = abs(at) - edge.xy * 0.5;
	float beside = off.x > 0.0 || off.y > 0.0 ? length(max(off, vec2(0.0))) : -max(off.x, off.y);
	float fine = max(0.0022, far * 0.0011);
	float runs = fract(edge.z * 0.35 + (at.x + at.y) * 0.21);
	float shines = exp(-beside * beside / (fine * fine)) + 0.11 * exp(-beside * 38.0) + 0.02 * exp(-beside * 9.0);
	shines *= 0.8 + 0.2 * sin(edge.z * 5.0 + at.y * 3.0) + 0.6 * smoothstep(0.94, 1.0, runs);
	vec3 seen = vec3(0.060, 0.074, 0.071) * shines * edge.w * smoothstep(0.22, 0.10, beside);
	ALBEDO = for_eye.x > 0.0 ? min(seen * for_eye * 0.6, vec3(1.0)) : seen;
}
