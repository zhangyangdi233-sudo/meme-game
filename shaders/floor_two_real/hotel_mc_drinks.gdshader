shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_mc_drinks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_mc_drinks, up(v2));
	vec3 v4 = v3.rgb * vec3(0.74, 0.7, 0.62);
	vec3 v5 = w_pos * vec3(1.0, 1.0, 1.0);
	float v6 = fbm(v5 * 7.0, 3.0, 0.5, 2.0);
	float v7 = 0.15 + (0.25 - 0.15) * clamp(divide(v6 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v8 = v3.rgb * vec3(1.0, 0.765, 0.505);
	float v9 = v3.a * 0.42;
	vec3 v10 = v8 * v9;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v4, 0.0, v7, 0.08 * 0.5, w_n, v10, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
