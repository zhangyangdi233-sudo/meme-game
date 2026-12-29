shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_mc_pills : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_mc_pills_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_mc_pills_n : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_mc_pills, up(v2));
	vec3 v4 = v3.rgb * vec3(0.86, 0.8, 0.7);
	vec3 v5 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_mc_pills_r, up(v6));
	vec3 v8 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	vec2 v9 = v8.xy;
	vec4 v10 = texture(t_mc_pills_n, up(v9));
	vec3 v11 = mapped_normal(v10.rgb, 0.8, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v4, 0.0, v7.rgb.r, 0.08 * 0.5, v11, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
