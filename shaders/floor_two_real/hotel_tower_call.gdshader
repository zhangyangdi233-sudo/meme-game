shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_tower_call_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tower_call_glow : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec4 v2 = texture(t_tower_call_colour, up(v1));
	vec2 v3 = vec3(UV, 0.0).xy;
	vec4 v4 = texture(t_tower_call_glow, up(v3));
	float v5 = v4.rgb.r * 2.5999999;
	vec3 v6 = vec3(1.0, 0.135, 0.006) * v5;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v2.rgb, 0.0, 0.09, 0.08 * 0.5, w_n, v6, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
