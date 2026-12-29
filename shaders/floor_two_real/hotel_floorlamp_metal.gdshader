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
	float v1 = 0.0 + (1.0 - 0.0) * clamp(divide(w_n.z - 0.35, 0.95 - 0.35), 0.0, 1.0);
	vec3 v2 = w_pos * vec3(1.0, 1.0, 1.0);
	float v3 = fbm(v2 * 60.0, 3.0, 0.5, 2.0);
	float v4 = 0.55 + (1.0 - 0.55) * clamp(divide(v3 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v5 = v4 * 0.3;
	float v6 = clamp(v1 * v5, 0.0, 1.0);
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * 2.5999999, 3.0, 0.5, 2.0);
	float v9 = 0.0 + (1.0 - 0.0) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v10 = v9 * 0.03;
	float v11 = v10 + 0.985;
	vec3 v12 = vec3(0.4, 0.38, 0.345) * v11;
	vec3 v13 = mix(v12, vec3(0.3, 0.284, 0.255), clamp(v6, 0.0, 1.0));
	float v14 = 1.0 - v6;
	float v15 = v14 * 0.95;
	float v16 = v9 * 0.07;
	float v17 = v16 + 0.275;
	vec3 v18 = w_pos * vec3(1.0, 1.0, 1.0);
	float v19 = fbm(v18 * 700.0, 2.0, 0.5, 2.0);
	float v20 = -0.5 + (0.5 - -0.5) * clamp(divide(v19 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v21 = v20 * 0.05;
	float v22 = v17 + v21;
	float v23 = v6 * 0.5;
	float v24 = clamp(v22 + v23, 0.0, 1.0);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v13, v15, v24, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
