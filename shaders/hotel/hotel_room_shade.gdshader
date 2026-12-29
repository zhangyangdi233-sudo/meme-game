shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

const float LOW = 0.680;
const float HIGH = 0.850;

#include "res://shaders/hotel_kinds/vertex_14.gdshaderinc"

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	float h = clamp((w_place.z - LOW) / (HIGH - LOW), 0.0, 1.0);
	float strong = mix(0.62, 1.55, smoothstep(0.05, 0.50, h));
	float weave = 1.0 + 0.05 * (fbm(vec3(w_place.xy * 260.0, w_place.z * 900.0), 1.0, 0.5, 2.0) - 0.5);
	vec3 glow = vec3(1.0, 0.505, 0.190) * strong * weave * lm_shift.w;
	s_f0 = 0.016;
	s_lit = finish_surface(vec3(0.72, 0.64, 0.50), 0.0, 0.9, 0.016, w_n, glow, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
