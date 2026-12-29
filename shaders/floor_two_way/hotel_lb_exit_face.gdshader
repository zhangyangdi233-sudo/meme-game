shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_exit_face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec4 v2 = texture(t_exit_face, up(v1));
	float v3 = max(1.0, 0.0);
	float v4 = max(v3, 0.0);
	float v5 = v4 * 0.12;
	float v6 = v5 + 0.05;
	vec3 v7 = v2.rgb * v6;
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(v2.rgb, 0.0, 0.32, 0.08 * 0.45, w_n, v7, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
