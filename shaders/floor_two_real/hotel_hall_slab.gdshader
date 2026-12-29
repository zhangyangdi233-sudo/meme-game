shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_slab_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_slab_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_slab_data_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_slab_data_sloper = 1.0;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.2777778, 0.2777778, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_slab_colour, up(v2));
	vec3 v4 = vec3(UV, 0.0) * vec3(1.3888888, 1.3888888, 0.0) + vec3(0.37, 0.21, 0.0);
	vec2 v5 = v4.xy;
	vec4 v6 = texture(t_hall_cement, up(v5));
	float v7 = v6.rgb.g * 0.4;
	float v8 = v7 + 0.8;
	float v9 = a_tile.xyz.r * v8;
	float v10 = v6.rgb.b * 0.1;
	float v11 = v10 + 0.95;
	float v12 = v9 * v11;
	float v13 = a_rnd.x * 37.0;
	float v14 = a_rnd.x * 91.0;
	vec3 v15 = vec3(v13, v14, 0.0);
	vec3 v16 = vec3(UV, 0.0) + v15;
	float v17 = fbm(v16 * 1.35, 3.0, 0.5, 2.0);
	float v18 = 0.95 + (1.04 - 0.95) * clamp(divide(v17 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v19 = v12 * v18;
	vec3 v20 = v3.rgb * v19;
	vec3 v21 = vec3(UV, 0.0) * vec3(0.2777778, 0.2777778, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v22 = v21.xy;
	vec4 v23 = texture(t_hall_slab_data, up(v22));
	float v24 = v6.rgb.g - 0.5;
	float v25 = v24 * 0.18;
	float v26 = v23.rgb.g + v25;
	vec2 v27 = v21.xy;
	vec3 v28 = sloped(texture(t_hall_slab_data_sloper, up(v27)).rg, k_hall_slab_data_sloper, vec2(0.2777778, 0.2777778), 1.0, 0.0045, w_t, w_b, w_n);
	vec2 v29 = v4.xy;
	vec3 v30 = sloped(texture(t_hall_cement_sloper, up(v29)).rg, k_hall_cement_sloper, vec2(1.3888888, 1.3888888), 1.0, 0.00022, w_t, w_b, v28);
	s_f0 = 0.08 * 0.42;
	s_lit = finish_surface(v20, 0.0, v26, 0.08 * 0.42, v30, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
