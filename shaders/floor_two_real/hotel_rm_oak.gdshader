shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_oak_even : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_oak_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_oak_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.4166667, 1.6666666, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_oak_even, up(v2));
	vec3 v4 = v3.rgb * vec3(0.86, 0.88, 0.92);
	vec3 v5 = w_pos * vec3(1.0, 1.0, 1.0);
	float v6 = fbm(v5 * 1.7, 2.0, 0.5, 2.0);
	float v7 = 0.985 + (1.012 - 0.985) * clamp(divide(v6 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v8 = v4 * v7;
	vec2 v9 = v1.xy;
	vec4 v10 = texture(t_oak_rough, up(v9));
	vec3 v11 = w_pos * vec3(1.0, 1.0, 1.0);
	float v12 = fbm(v11 * 14.0, 3.0, 0.5, 2.0);
	float v13 = -0.03 + (0.03 - -0.03) * clamp(divide(v12 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v14 = dot(v10.rgb, vec3(0.2126, 0.7152, 0.0722)) + v13;
	vec2 v15 = v1.xy;
	vec4 v16 = texture(t_oak_normal, up(v15));
	vec3 v17 = mapped_normal(v16.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v8, 0.0, v14, 0.08 * 0.5, v17, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
