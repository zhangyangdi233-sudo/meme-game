shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_pos = pattern_place(w_place);
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	float v1 = max(1.0, 0.0);
	float v2 = max(v1, 0.0);
	float v3 = v2 * 0.14;
	float v4 = v3 + 0.03;
	vec3 v5 = vec3(0.3, 0.95, 0.42) * v4;
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(vec3(0.3, 0.95, 0.42), 0.0, 0.32, 0.08 * 0.45, w_n, v5, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
