shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_lb_vinyl : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_lb_floor : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 a_tile;

#include "res://shaders/hotel_kinds/vertex_3.gdshaderinc"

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.6666666, 1.6666666, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_lb_vinyl, up(v2));
	vec3 v4 = vec3(UV, 0.0) * vec3(0.5, 0.4166667, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v5 = v4.xy;
	vec4 v6 = texture(t_lb_floor, up(v5));
	float v7 = v6.rgb.g * 2.0;
	float v8 = a_tile.xyz.r * v7;
	vec3 v9 = v3.rgb * v8;
	vec3 v10 = bumped(v6.rgb.b, 1.0, 0.001, w_pos, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v9, 0.0, v6.rgb.r, 0.08 * 0.5, v10, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
