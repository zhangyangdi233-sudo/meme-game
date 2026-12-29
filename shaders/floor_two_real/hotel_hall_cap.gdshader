shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_concrete_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_concrete_height_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_concrete_height_sloper = 1.0;
uniform sampler2D t_hall_cement_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_cement_sloper = 1.0;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.2777778, 0.2777778, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_concrete_colour, up(v2));
	vec3 v4 = vec3(UV, 0.0) * vec3(1.3888888, 1.3888888, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v5 = v4.xy;
	vec4 v6 = texture(t_hall_cement, up(v5));
	float v7 = v6.rgb.g * 0.45;
	float v8 = v7 + 0.775;
	float v9 = a_tile.xyz.r * v8;
	float v10 = v6.rgb.b * 0.12;
	float v11 = v10 + 0.94;
	float v12 = v9 * v11;
	vec3 v13 = w_pos * vec3(1.0, 1.0, 1.0);
	float v14 = fbm(v13 * 1.1, 3.0, 0.5, 2.0);
	float v15 = 0.97 + (1.03 - 0.97) * clamp(divide(v14 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v16 = v12 * v15;
	float v17 = v16 * 1.09;
	vec3 v18 = v3.rgb * v17;
	vec3 v19 = vec3(UV, 0.0) * vec3(0.7692308, 0.7692308, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v20 = v19.xy;
	vec4 v21 = texture(t_hall_film, up(v20));
	float v22 = v21.rgb.r * 0.1;
	float v23 = v6.rgb.g * 0.24;
	float v24 = v22 + v23;
	float v25 = v24 + 0.25;
	vec2 v26 = v1.xy;
	vec3 v27 = sloped(texture(t_hall_concrete_height_sloper, up(v26)).rg, k_hall_concrete_height_sloper, vec2(0.2777778, 0.2777778), 1.0, 0.003, w_t, w_b, w_n);
	vec2 v28 = v4.xy;
	vec3 v29 = sloped(texture(t_hall_cement_sloper, up(v28)).rg, k_hall_cement_sloper, vec2(1.3888888, 1.3888888), 1.0, 0.00016, w_t, w_b, v27);
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(v18, 0.0, v25, 0.08 * 0.45, v29, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
