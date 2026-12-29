shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_wall_paper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wall_board : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wall_marks : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_drop;
varying vec4 a_mark;

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	w_normal = to_plan(NORMAL);
	w_tangent = to_plan(TANGENT);
	w_side = to_plan(BINORMAL);
	w_lm = light_place(UV2);
	w_rect = CUSTOM3.xy;
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
	w_grown = grown(MODEL_MATRIX);
	a_drop = CUSTOM0;
	a_mark = CUSTOM1;
}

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
	float v6 = v5.rgb.z * 0.13 + 0.935;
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
	float v19 = thin(v17, 0.00012, 0.00055, foot_of(a_drop.x));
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
	vec3 v31 = vec3(0.8, 0.724, 0.625) * v30;
	vec2 v32 = a_mark.xyz.xy;
	vec4 v33 = texture(t_wall_marks, up(v32));
	float v34 = max(a_mark.xyz.z, 0.0);
	float v35 = v33.rgb.y * v34;
	float v36 = v35 * 0.07;
	float v37 = 1.0 - v36;
	vec3 v38 = v31 * v37;
	float v39 = v33.rgb.x * v34;
	float v40 = clamp(divide(v5.rgb.z - 0.3, 0.68 - 0.3), 0.0, 1.0);
	float v41 = mix(0.35, 1.0, v40 * v40 * (3.0 - 2.0 * v40));
	float v42 = clamp(v39 * v41, 0.0, 1.0);
	float v43 = 1.0 - v42;
	vec3 v44 = v38 * v43;
	vec3 v45 = vec3(0.205, 0.196, 0.183) * v42;
	vec3 v46 = v44 + v45;
	float v47 = v5.rgb.z * -0.1 + 0.65;
	float v48 = v42 * -0.12 + v47;
	float v49 = v35 * -0.17 + v48;
	vec3 v50 = v5.rgb - vec3(0.5, 0.5, 0.5);
	float v51 = min(a_mark.xyz.z, 0.0);
	float v52 = v51 * 0.6 + 1.0;
	float v53 = v52 * 0.45;
	vec3 v54 = v50 * v53;
	float v55 = a_drop.xyz.x - 1.46;
	float v56 = sign(v55);
	float v58 = thin(v17, 0.0, 0.0065, foot_of(a_drop.x));
	float v59 = v56 * v58;
	float v60 = clamp(divide(v9.rgb.z - 0.18, 0.42 - 0.18), 0.0, 1.0);
	float v61 = mix(0.04, 0.006, v60 * v60 * (3.0 - 2.0 * v60));
	float v62 = v59 * v61;
	float v63 = v62 * -0.5;
	vec3 v64 = vec3(v63, 0.0, 0.0);
	vec3 v65 = v54 + v64;
	vec3 v66 = v9.rgb - vec3(0.5, 0.5, 0.5);
	vec3 v67 = v66 * vec3(0.144, 0.144, 0.0);
	vec3 v68 = v65 + v67;
	vec3 v69 = v68 * vec3(1.0, 1.0, 0.0);
	vec3 v70 = v69 + vec3(0.5, 0.5, 1.0);
	vec3 v71 = mapped_normal(v70, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.42;
	s_lit = finish_surface(v46, 0.0, v49, 0.08 * 0.42, v71, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
