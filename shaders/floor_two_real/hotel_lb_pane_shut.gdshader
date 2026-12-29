shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_lb_wire : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_tower_wave_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_tower_wave_sloper = 1.0;
uniform sampler2D t_lb_behind : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(4.7619047, 1.6393442, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_lb_wire, up(v2));
	vec3 v4 = mix(vec3(0.01, 0.012, 0.011), vec3(0.2, 0.2, 0.19), clamp(v3.rgb.r, 0.0, 1.0));
	float v5 = v3.rgb.r * 0.38;
	float v6 = v5 + 0.03;
	vec3 v7 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v8 = v7.xy;
	vec3 v9 = sloped(texture(t_tower_wave_sloper, up(v8)).rg, k_tower_wave_sloper, vec2(0.8333333, 0.8333333), 1.0, 0.00018, w_t, w_b, w_n);
	vec3 v10 = vec3(UV, 0.0) * vec3(-4.7619047, 1.6393442, 0.0) + vec3(1.0, 0.0, 0.0);
	vec2 v11 = v10.xy;
	vec4 v12 = texture(t_lb_behind, up(v11));
	float v13 = 1.0 - v3.rgb.r;
	float v14 = v13 * 0.0034;
	vec3 v15 = v12.rgb * v14;
	s_f0 = 0.08 * 0.55;
	s_lit = finish_surface(v4, 0.0, v6, 0.08 * 0.55, v9, v15, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
