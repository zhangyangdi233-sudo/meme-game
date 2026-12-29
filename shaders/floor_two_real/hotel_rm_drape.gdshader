shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_curtain2_jacquard : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_curtain2_ground : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_curtain2_figure : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_drape : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_curtain2_slub : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.5384616, 1.5384616, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_curtain2_jacquard, up(v2));
	vec3 v4 = mix(vec3(0.228, 0.212, 0.122), vec3(0.242, 0.225, 0.13), clamp(v3.rgb.r, 0.0, 1.0));
	vec3 v5 = vec3(UV, 0.0) * vec3(6.1538463, 6.1538463, 1.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_curtain2_ground, up(v6));
	vec3 v8 = vec3(UV, 0.0) * vec3(6.1538463, 6.1538463, 1.0);
	vec2 v9 = v8.xy;
	vec4 v10 = texture(t_curtain2_figure, up(v9));
	vec3 v11 = mix(v7.rgb, v10.rgb, clamp(v3.rgb.r, 0.0, 1.0));
	float v12 = v11.b * 2.0;
	float v13 = v12 * v3.rgb.g;
	float v14 = v3.rgb.b * 0.28 + 2.0;
	float v15 = v13 * v14;
	vec3 v16 = vec3(UV, 0.0) * vec3(0.5376344, 0.5524862, 1.0);
	vec2 v17 = v16.xy;
	vec4 v18 = texture(t_drape, up(v17));
	float v19 = v18.rgb.b + 0.5;
	float v20 = v15 * v19;
	vec3 v21 = v4 * v20;
	float v22 = v12 * 0.45 + 0.55;
	vec3 v23 = vec3(0.225, 0.212, 0.16) * v22;
	vec3 v24 = mix(v21, v23, clamp((FRONT_FACING ? 0.0 : 1.0), 0.0, 1.0));
	float v25 = mix(0.78, 0.58, clamp(v3.rgb.r, 0.0, 1.0));
	vec3 v26 = v11 - vec3(0.5, 0.5, 0.5);
	vec3 v27 = v26 * 1.6;
	vec3 v28 = vec3(UV, 0.0) * vec3(1.5384616, 1.5384616, 1.0);
	vec2 v29 = v28.xy;
	vec4 v30 = texture(t_curtain2_slub, up(v29));
	vec3 v31 = v30.rgb - vec3(0.5, 0.5, 0.5);
	vec3 v32 = v31 * 0.8;
	vec3 v33 = v27 + v32;
	vec3 v34 = v18.rgb - vec3(0.5, 0.5, 0.5);
	vec3 v35 = v34 * 0.5;
	vec3 v36 = v33 + v35;
	vec3 v37 = vec3(0.5, 0.5, 0.5) - vec3(0.5, 0.5, 0.5);
	vec3 v38 = v37 * 0.6;
	vec3 v39 = v36 + v38;
	vec3 v40 = v39 * vec3(0.4, 0.4, 0.0) + vec3(0.5, 0.5, 0.7);
	vec3 v41 = mapped_normal(v40, 1.0, w_t, w_b, w_n);
	float v42 = mix(0.32, 0.5, clamp(v3.rgb.r, 0.0, 1.0));
	float v43 = (FRONT_FACING ? 0.0 : 1.0) * -0.6 + 1.0;
	float v44 = v42 * v43;
	vec3 v45 = vec3(0.8, 0.74, 0.47) * v44;
	s_f0 = 0.08 * 0.3;
	s_lit = finish_surface(v24, 0.0, v25, 0.08 * 0.3, v41, vec3(0.0), v45, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
