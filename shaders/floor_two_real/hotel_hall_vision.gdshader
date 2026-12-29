shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_tower_wave_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_tower_wave_sloper = 1.0;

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
	float v1 = abs(fract((vec3(UV, 0.0).x - 0.00625) / (0.00625 * 2.0)) * 0.00625 * 2.0 - 0.00625);
	float v2 = abs(fract((vec3(UV, 0.0).y - 0.00625) / (0.00625 * 2.0)) * 0.00625 * 2.0 - 0.00625);
	float v3 = min(v1, v2);
	float v4 = 1.0 + (0.0 - 1.0) * clamp(divide(v3 - 0.0002, 0.00042 - 0.0002), 0.0, 1.0);
	float v5 = v4 * 0.95;
	float v6 = v5 + 0.05;
	vec3 v7 = vec3(0.135, 0.13, 0.118) * v6;
	vec3 v8 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v9 = v8.xy;
	vec3 v10 = sloped(texture(t_tower_wave_sloper, up(v9)).rg, k_tower_wave_sloper, vec2(0.8333333, 0.8333333), 1.0, 0.0002, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.55;
	s_lit = finish_surface(v7, 0.0, 0.045, 0.08 * 0.55, v10, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
