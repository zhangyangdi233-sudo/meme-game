shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_sash_marks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_sash_metal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_sash_label : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_sash_metal_normal : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_uv_Atlas;

#include "res://shaders/hotel_kinds/vertex_10.gdshaderinc"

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
	float v1 = vec3(a_uv_Atlas.xy, 0.0).y * 0.64;
	float v2 = v1 - 0.248981;
	float v3 = divide(v2, 0.0085);
	float v4 = abs(v3);
	float v5 = vec3(a_uv_Atlas.xy, 0.0).x * 1.28 + -0.02;
	float v6 = v5 - 0.549;
	float v7 = divide(v6, 0.034);
	float v8 = abs(v7);
	float v9 = max(v4, v8);
	float v10 = (v9 < 1.0 ? 1.0 : 0.0);
	float v11 = vec3(a_uv_Atlas.xy, 0.0).y * 0.64;
	float v12 = v11 - 0.085081;
	float v13 = divide(v12, 0.0069);
	float v14 = abs(v13);
	float v15 = v5 - 0.4932;
	float v16 = divide(v15, 0.0011);
	float v17 = abs(v16);
	float v18 = max(v14, v17);
	float v19 = (v18 < 1.0 ? 1.0 : 0.0);
	vec2 v20 = vec3(a_uv_Atlas.xy, 0.0).xy;
	vec4 v21 = inside(texture(t_sash_marks, up(v20)), v20);
	float v22 = v21.rgb.z * 0.3;
	float v23 = clamp(v21.rgb.y * 0.85 + v22, 0.0, 1.0);
	vec3 v24 = vec3(UV, 0.0) * vec3(0.78125, 6.25, 1.0) + vec3(0.0, 0.0, 0.0);
	vec2 v25 = v24.xy;
	vec4 v26 = texture(t_sash_metal, up(v25));
	float v27 = v26.rgb.x * 0.14 + 0.93;
	float v28 = v21.rgb.x * -0.12 + 1.0;
	float v29 = v27 * v28;
	vec3 v30 = vec3(0.7, 0.7, 0.69) * v29;
	vec3 v31 = mix(v30, vec3(0.3, 0.284, 0.255), clamp(v23, 0.0, 1.0));
	vec3 v32 = mix(v31, vec3(0.27, 0.056, 0.043), clamp(v19, 0.0, 1.0));
	float v33 = v3 * -0.36 + 0.36;
	float v34 = v7 * 0.5 + 0.5;
	vec3 v35 = vec3(v33, v34, 0.0);
	vec2 v36 = v35.xy;
	vec4 v37 = texture(t_sash_label, up(v36));
	vec3 v38 = mix(v32, v37.rgb, clamp(v10, 0.0, 1.0));
	float v39 = max(v23, v19);
	float v40 = max(v39, v10);
	float v41 = v40 * -0.88 + 0.88;
	float v42 = v26.rgb.y * 0.13 + 0.32;
	float v43 = v21.rgb.x * -0.075 + v42;
	float v44 = v21.rgb.z * 0.12;
	float v45 = v23 * 0.25 + v44;
	float v46 = v43 + v45;
	float v47 = max(v46, 0.28);
	vec2 v48 = v24.xy;
	vec4 v49 = texture(t_sash_metal_normal, up(v48));
	vec3 v50 = mapped_normal(v49.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v38, v41, v47, 0.08 * 0.5, v50, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
