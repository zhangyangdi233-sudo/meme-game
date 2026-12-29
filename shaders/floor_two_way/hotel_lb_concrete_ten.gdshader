shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_lb_stencil : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_tower_front_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tower_front_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tower_front_data_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_tower_front_data_sloper = 1.0;
uniform sampler2D t_hall_cement_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_cement_sloper = 1.0;
varying vec4 a_tile;
varying vec4 a_rnd;

#include "res://shaders/hotel_kinds/vertex_6.gdshaderinc"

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
	vec3 v1 = vec3(UV, 0.0) * vec3(2.5, 2.5, 0.0) + vec3(-3.9275, -3.925, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_lb_stencil, up(v2));
	vec3 v4 = vec3(UV, 0.0) * vec3(0.4761905, 0.3333333, 0.0);
	vec2 v5 = v4.xy;
	vec4 v6 = texture(t_tower_front_colour, up(v5));
	vec3 v7 = vec3(UV, 0.0) * vec3(1.3888888, 1.3888888, 0.0) + vec3(0.37, 0.21, 0.0);
	vec2 v8 = v7.xy;
	vec4 v9 = texture(t_hall_cement, up(v8));
	float v10 = v9.rgb.g * 0.4;
	float v11 = v10 + 0.8;
	float v12 = a_tile.xyz.r * v11;
	float v13 = v9.rgb.b * 0.1;
	float v14 = v13 + 0.95;
	float v15 = v12 * v14;
	float v16 = a_rnd.x * 37.0;
	float v17 = a_rnd.x * 91.0;
	vec3 v18 = vec3(v16, v17, 0.0);
	vec3 v19 = vec3(UV, 0.0) + v18;
	float v20 = fbm(v19 * 1.35, 3.0, 0.5, 2.0);
	float v21 = 0.95 + (1.04 - 0.95) * clamp(divide(v20 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v22 = v15 * v21;
	vec3 v23 = v6.rgb * v22;
	vec3 v24 = mix(v23, vec3(0.04, 0.04, 0.041), clamp(dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.0, 1.0));
	vec3 v25 = vec3(UV, 0.0) * vec3(0.4761905, 0.3333333, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v26 = v25.xy;
	vec4 v27 = texture(t_tower_front_data, up(v26));
	float v28 = v9.rgb.g - 0.5;
	float v29 = v28 * 0.18;
	float v30 = v27.rgb.g + v29;
	vec3 v31 = mix(vec3(v30), vec3(0.5, 0.5, 0.5), clamp(dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.0, 1.0));
	vec2 v32 = v25.xy;
	vec3 v33 = sloped(texture(t_tower_front_data_sloper, up(v32)).rg, k_tower_front_data_sloper, vec2(0.4761905, 0.3333333), 1.0, 0.0045, w_t, w_b, w_n);
	vec2 v34 = v7.xy;
	vec3 v35 = sloped(texture(t_hall_cement_sloper, up(v34)).rg, k_hall_cement_sloper, vec2(1.3888888, 1.3888888), 1.0, 0.00022, w_t, w_b, v33);
	s_f0 = 0.08 * 0.42;
	s_lit = finish_surface(v24, 0.0, dot(v31, vec3(0.2126, 0.7152, 0.0722)), 0.08 * 0.42, v35, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
