shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_paint_vary : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_paint_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = w_pos * vec3(1.0, 1.0, 1.0);
	float v2 = fbm(v1 * 0.9, 3.0, 0.5, 2.0);
	float v3 = 0.84 + (1.16 - 0.84) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = vec3(UV, 0.0) * vec3(0.3448276, 0.5882353, 1.0) + vec3(0.31, 0.12, 0.0);
	vec2 v5 = v4.xy;
	vec4 v6 = texture(t_paint_vary, up(v5));
	float v7 = dot(v6.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v8 = v7 * 0.3;
	float v9 = 1.0 + v8;
	float v10 = v3 * v9;
	vec3 v11 = vec3(0.05, 0.066, 0.118) * v10;
	vec3 v12 = vec3(UV, 0.0) * vec3(1.25, 1.25, 1.0);
	vec2 v13 = v12.xy;
	vec4 v14 = texture(t_paint_vary, up(v13));
	float v15 = dot(v14.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v16 = v15 * 0.45;
	float v17 = dot(v6.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v18 = v17 * 0.4;
	float v19 = v16 + v18;
	vec3 v20 = w_pos * vec3(1.0, 1.0, 1.0);
	float v21 = fbm(v20 * 1.7, 3.0, 0.5, 2.0);
	float v22 = 0.3 + (0.5 - 0.3) * clamp(divide(v21 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v23 = v19 + v22;
	vec2 v24 = v12.xy;
	vec4 v25 = texture(t_paint_normal, up(v24));
	vec3 v26 = mapped_normal(v25.rgb, 1.3, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(v11, 0.0, v23, 0.08 * 0.45, v26, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
