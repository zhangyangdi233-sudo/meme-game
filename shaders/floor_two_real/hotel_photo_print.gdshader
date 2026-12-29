shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec2 v1 = vec3(UV, 0.0).xy;
	vec4 v2 = texture(t_photo, up(v1));
	vec3 v3 = w_pos * vec3(1.0, 1.0, 1.0);
	float v4 = fbm(v3 * 3.2, 4.0, 0.5, 2.0);
	float v5 = 0.015 + (0.075 - 0.015) * clamp(divide(v4 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v6 = max(v5, 0.03);
	s_f0 = 0.08516 * 0.5;
	s_lit = finish_surface(v2.rgb, 0.0, v6, 0.08516 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
