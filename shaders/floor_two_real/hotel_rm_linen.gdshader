shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_made_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	float v2 = fbm(v1 * 3.0, 2.0, 0.5, 2.0);
	float v3 = 0.975 + (1.015 - 0.975) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = vec3(0.78, 0.785, 0.79) * v3;
	vec3 v5 = w_pos * vec3(1.0, 1.0, 1.0);
	float v6 = fbm(v5 * 9.0, 3.0, 0.5, 2.0);
	float v7 = 0.8 + (0.9 - 0.8) * clamp(divide(v6 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v8 = vec3(UV, 0.0) * vec3(0.3448276, 0.5714286, 1.0);
	vec2 v9 = v8.xy;
	vec4 v10 = texture(t_made_normal, up(v9));
	vec3 v11 = mapped_normal(v10.rgb, 1.0, w_t, w_b, w_n);
	vec3 v12 = vec3(1.0, 1.0, 1.0) * 0.12;
	s_f0 = 0.08 * 0.25;
	s_lit = finish_surface(v4, 0.0, v7, 0.08 * 0.25, v11, vec3(0.0), v12, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
