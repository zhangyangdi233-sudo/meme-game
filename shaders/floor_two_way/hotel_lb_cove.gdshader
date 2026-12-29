shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_lb_vinyl : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_paint_normal : filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 w_t = normalize(w_tangent);
	vec3 w_b = normalize(w_side);
	vec3 v1 = vec3(UV, 0.0) * vec3(1.6666666, 1.6666666, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_lb_vinyl, up(v2));
	vec3 v4 = w_pos * vec3(1.0, 1.0, 1.0);
	float v5 = fbm(v4 * 4.0, 3.0, 0.5, 2.0);
	float v6 = 0.86 + (1.0 - 0.86) * clamp(divide(v5 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v7 = a_tile.xyz.r * v6;
	vec3 v8 = v3.rgb * v7;
	vec3 v9 = w_pos * vec3(1.0, 1.0, 1.0);
	float v10 = fbm(v9 * 7.0, 3.0, 0.5, 2.0);
	float v11 = 0.44 + (0.56 - 0.44) * clamp(divide(v10 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v12 = vec3(UV, 0.0) * vec3(1.25, 1.25, 1.0);
	vec2 v13 = v12.xy;
	vec4 v14 = texture(t_paint_normal, up(v13));
	vec3 v15 = mapped_normal(v14.rgb, 0.5, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v8, 0.0, v11, 0.08 * 0.5, v15, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
