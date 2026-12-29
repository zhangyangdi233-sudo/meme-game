shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_carpet_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_carpet_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_carpet_colour, up(v2));
	vec3 v4 = v3.rgb * vec3(0.42, 0.42, 0.41);
	vec2 v5 = v1.xy;
	vec4 v6 = texture(t_carpet_normal, up(v5));
	vec3 v7 = mapped_normal(v6.rgb, 0.8, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.1;
	s_lit = finish_surface(v4, 0.0, 0.95, 0.08 * 0.1, v7, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
