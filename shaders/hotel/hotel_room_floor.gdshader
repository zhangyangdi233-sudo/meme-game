shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"

uniform sampler2D t_floor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_floor_rough : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.2732241, 0.8223684, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_floor, up(v2));
	vec3 v4 = vec3(UV, 0.0) * vec3(0.2732241, 0.8223684, 1.0);
	vec2 v5 = v4.xy;
	vec4 v6 = texture(t_floor_rough, up(v5));
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(v3.rgb, 0.0, dot(v6.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.08 * 0.45, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
