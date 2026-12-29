shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.5263158, 0.5263158, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_cement, up(v2));
	float v4 = v3.rgb.g * 0.35;
	float v5 = v4 + 0.825;
	float v6 = a_tile.xyz.r * v5;
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * 3.0, 2.0, 0.5, 2.0);
	float v9 = 0.95 + (1.04 - 0.95) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v10 = v6 * v9;
	vec3 v11 = vec3(0.19, 0.176, 0.154) * v10;
	vec2 v12 = v1.xy;
	vec3 v13 = sloped(texture(t_hall_cement_sloper, up(v12)).rg, k_hall_cement_sloper, vec2(0.5263158, 0.5263158), 1.0, 0.0003, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v11, 0.0, 0.46, 0.08 * 0.5, v13, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
