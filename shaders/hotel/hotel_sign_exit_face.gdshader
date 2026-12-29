shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_exit_face, up(v2));
	float v4 = max(1.0, 0.0);
	float v5 = 0.025 + (0.62 - 0.025) * clamp(divide(v4 - 0.0, 1.0 - 0.0), 0.0, 1.0);
	vec3 v6 = v3.rgb * v5;
	s_f0 = 0.08 * 0.4;
	s_lit = finish_surface(v3.rgb, 0.0, 0.42, 0.08 * 0.4, w_n, v6 * in_mirrors(CAMERA_VISIBLE_LAYERS, 0.08), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
