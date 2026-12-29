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
	float v1 = fbm(w_pos * 700.0, 3.0, 0.5, 2.0);
	float v2 = v1 * 0.5;
	float v3 = fbm(w_pos * 120.0, 2.0, 0.5, 2.0);
	float v4 = v3 * 0.5;
	float v5 = v2 + v4;
	float v6 = v5 * 0.2;
	float v7 = 0.9 + v6;
	vec3 v8 = vec3(0.33, 0.322, 0.3) * v7;
	vec3 v9 = bumped(v1, 1.0, 2e-05, w_pos, w_n);
	float v10 = fresnel_glass(dot(w_in, v9), 1.5);
	float v11 = min(v10, 0.4);
	float v12 = 1.0 - v11;
	vec3 v13 = v8 * v12;
	vec3 v14 = vec3(v11, v11, v11);
	vec3 v15 = v14;
	float v16 = grey(v13);
	float v17 = grey(vec3(0.0));
	float v18 = 0.0 + 0.0 * v16;
	float v19 = 0.04 + 0.0 * v17;
	float v20 = v19 / max(v18 + v19, 1e-5);
	vec3 v21 = v13 + vec3(0.0);
	float v22 = (0.0 * v16 + 0.0 * v17) / max(v16 + v17, 1e-5);
	float v23 = mix(1.0, 0.34, v20);
	float v24 = max(0.0, 0.04);
	vec3 v25 = vec3(0.0) + vec3(0.0);
	vec3 v26 = vec3(0.0) + vec3(0.0);
	s_f0 = v24;
	s_lit = finish_surface(v21, v22, v23, v24, v9, v25, v26, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
