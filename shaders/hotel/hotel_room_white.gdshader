shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"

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
	float v1 = distance(w_pos, vec3(0.0, 0.0, -9.0));
	float v2 = v1 * 7.6923075;
	float v3 = clamp(1.0 - v2, 0.0, 1.0);
	float v4 = fbm(w_pos * 62.0, 2.0, 0.5, 2.0);
	float v5 = clamp(v4 * 7.0 + -3.2, 0.0, 1.0);
	float v6 = v3 * v5;
	float v7 = clamp(w_n.z * 1.6 + -0.6, 0.0, 1.0);
	float v8 = v7 * 0.42;
	float v9 = abs(w_n.x);
	float v10 = clamp(1.0 - v9, 0.0, 1.0);
	float v11 = v10 * 0.0;
	float v12 = max(v8, v11);
	float v13 = fbm(w_pos * 480.0, 3.0, 0.5, 2.0);
	float v14 = fbm(w_pos * 10.0, 6.0, 0.5, 2.0);
	float v15 = v13 * 0.8 + v14;
	float v16 = clamp(v15 * 1.7 + -0.85, 0.0, 1.0);
	float v17 = clamp(v12 * v16, 0.0, 1.0);
	float v18 = v6 * 0.05 + v17;
	vec3 v19 = mix(vec3(0.7, 0.69, 0.66), vec3(0.36, 0.345, 0.315), clamp(v18, 0.0, 1.0));
	vec3 v20 = w_pos * vec3(1.0, 1.0, 0.07);
	float v21 = fbm(v20 * 75.0, 3.0, 0.5, 2.0);
	float v22 = v14 * 0.4 + 0.25;
	float v23 = v22 - 0.08;
	float v24 = v21 * 0.16 + v23;
	float v25 = v6 * 0.2 + v24;
	float v26 = clamp(v18 * 0.55 + v25, 0.0, 1.0);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v19, 0.0, v26, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
