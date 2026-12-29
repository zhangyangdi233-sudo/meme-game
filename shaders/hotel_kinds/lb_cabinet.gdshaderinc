uniform sampler2D t_hall_film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_paint_vary : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_paint_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tower_wave_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_tower_wave_sloper = 1.0;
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
	vec3 v1 = w_pos * vec3(1.0, 1.0, 1.0);
	float v2 = fbm(v1 * 0.9, 3.0, 0.5, 2.0);
	float v3 = AMOUNT_1 + (AMOUNT_2 - AMOUNT_1) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v4 = a_tile.xyz.r * v3;
	vec3 v5 = vec3(UV, 0.0) * vec3(0.9090909, 0.9090909, 0.0) + vec3(0.4, 0.1, 0.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_hall_film, up(v6));
	float v8 = v7.rgb.r * -0.05;
	float v9 = v8 + 1.015;
	float v10 = v4 * v9;
	vec3 v11 = TINT * v10;
	vec3 v12 = vec3(UV, 0.0) * vec3(1.25, 1.25, 1.0);
	vec2 v13 = v12.xy;
	vec4 v14 = texture(t_paint_vary, up(v13));
	float v15 = dot(v14.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v16 = v15 * 0.26;
	float v17 = v7.rgb.r * 0.1;
	float v18 = v16 + v17;
	float v19 = v18 + AMOUNT_3;
	vec2 v20 = v12.xy;
	vec4 v21 = texture(t_paint_normal, up(v20));
	vec3 v22 = mapped_normal(v21.rgb, AMOUNT_4, w_t, w_b, w_n);
	vec3 v23 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 0.0) + vec3(0.3, 0.6, 0.0);
	vec2 v24 = v23.xy;
	vec3 v25 = sloped(texture(t_tower_wave_sloper, up(v24)).rg, k_tower_wave_sloper, vec2(0.8333333, 0.8333333), 1.0, AMOUNT_5, w_t, w_b, v22);
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(v11, 0.0, v19, 0.08 * 0.45, v25, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
