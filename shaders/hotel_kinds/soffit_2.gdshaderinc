uniform sampler2D t_wall_paper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wall_board : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_drop;

#include "res://shaders/hotel_kinds/vertex_17.gdshaderinc"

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
	vec3 w_t = normalize(w_tangent);
	vec3 w_b = normalize(w_side);
	vec3 v1 = vec3(UV, 0.0) * vec3(2.173913, 2.173913, 0.0);
	vec3 v2 = vec3(5.3099999, 9.7700005, 0.0) * a_drop.xyz.y;
	vec3 v3 = v1 + v2;
	vec2 v4 = v3.xy;
	vec4 v5 = texture(t_wall_paper, up(v4));
	float v6 = v5.rgb.z * 0.1 + 0.95;
	vec3 v7 = vec3(UV, 0.0) * vec3(0.2747253, 0.4395604, 0.0);
	vec2 v8 = v7.xy;
	vec4 v9 = texture(t_wall_board, up(v8));
	float v10 = v9.rgb.z * 0.02 + 0.99;
	float v11 = v6 * v10;
	float v12 = a_drop.xyz.y * 0.01 + 0.995;
	float v13 = v11 * v12;
	float v14 = a_drop.xyz.x - 1.0;
	float v15 = 1.92 - a_drop.xyz.x;
	float v16 = min(v14, v15);
	float v17 = abs(v16);
	float v18 = clamp(divide(v17 - 0.00012, 0.00055 - 0.00012), 0.0, 1.0);
	float v19 = mix(1.0, 0.0, v18 * v18 * (3.0 - 2.0 * v18));
	float v20 = clamp(divide(v9.rgb.z - 0.5, 0.8 - 0.5), 0.0, 1.0);
	float v21 = mix(0.07, 0.3, v20 * v20 * (3.0 - 2.0 * v20));
	float v22 = v19 * v21;
	float v23 = 1.0 - v22;
	float v24 = v13 * v23;
	float v25 = clamp(divide(a_drop.xyz.z - 0.078, 0.15 - 0.078), 0.0, 1.0);
	float v26 = mix(0.03, 0.0, v25 * v25 * (3.0 - 2.0 * v25));
	float v27 = (a_drop.xyz.x > 0.5 ? 1.0 : 0.0);
	float v28 = v26 * v27;
	float v29 = 1.0 - v28;
	float v30 = v24 * v29;
	vec3 v31 = TINT * v30;
	float v32 = v5.rgb.z * -0.1 + 0.65;
	vec3 v33 = v5.rgb - vec3(0.5, 0.5, 0.5);
	vec3 v34 = v33 * vec3(0.315, 0.315, 0.0);
	float v35 = a_drop.xyz.x - 1.46;
	float v36 = sign(v35);
	float v37 = clamp(divide(v17 - 0.0, 0.0065 - 0.0), 0.0, 1.0);
	float v38 = mix(1.0, 0.0, v37 * v37 * (3.0 - 2.0 * v37));
	float v39 = v36 * v38;
	float v40 = clamp(divide(v9.rgb.z - 0.18, 0.42 - 0.18), 0.0, 1.0);
	float v41 = mix(0.04, 0.006, v40 * v40 * (3.0 - 2.0 * v40));
	float v42 = v39 * v41;
	float v43 = v42 * -0.5;
	vec3 v44 = vec3(v43, 0.0, 0.0);
	vec3 v45 = v34 + v44;
	vec3 v46 = v9.rgb - vec3(0.5, 0.5, 0.5);
	vec3 v47 = v46 * vec3(0.06, 0.06, 0.0);
	vec3 v48 = v45 + v47;
	vec3 v49 = v48 * vec3(1.0, 1.0, 0.0);
	vec3 v50 = v49 + vec3(0.5, 0.5, 1.0);
	vec3 v51 = mapped_normal(v50, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.42;
	s_lit = finish_surface(v31, 0.0, v32, 0.08 * 0.42, v51, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
