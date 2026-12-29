shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wood_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_wood_n : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.25, 5.0, 1.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_wood, up(v2));
	vec3 v4 = w_pos * vec3(1.0, 1.0, 1.0);
	float v5 = fbm(v4 * 5.0, 3.0, 0.5, 2.0);
	float v6 = 0.88 + (1.1 - 0.88) * clamp(divide(v5 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v7 = v3.rgb * v6;
	vec2 v8 = v1.xy;
	vec4 v9 = texture(t_wood_r, up(v8));
	vec3 v10 = w_pos * vec3(1.0, 1.0, 1.0);
	float v11 = fbm(v10 * 16.0, 3.0, 0.5, 2.0);
	float v12 = -0.05 + (0.07 - -0.05) * clamp(divide(v11 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v13 = v9.rgb.x + v12;
	vec2 v14 = v1.xy;
	vec4 v15 = texture(t_wood_n, up(v14));
	vec3 v16 = mapped_normal(v15.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v7, 0.0, v13, 0.08 * 0.5, v16, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
