uniform sampler2D t_lb_wear : filter_linear_mipmap_anisotropic, repeat_disable;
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
	float v3 = 0.96 + (1.03 - 0.96) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v4 = a_tile.xyz.r * v3;
	vec3 v5 = vec3(UV, 0.0) * vec3(1.1111112, 0.4761905, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_lb_wear, up(v6));
	float v8 = v7.rgb.r * -AMOUNT_1;
	float v9 = v8 + 1.0;
	float v10 = v4 * v9;
	float v11 = v7.rgb.g * -AMOUNT_2;
	float v12 = v11 + 1.0;
	float v13 = v10 * v12;
	vec3 v14 = vec3(UV, 0.0) * vec3(0.9090909, 0.9090909, 0.0) + vec3(0.4, 0.1, 0.0);
	vec2 v15 = v14.xy;
	vec4 v16 = texture(t_hall_film, up(v15));
	float v17 = v16.rgb.r * -AMOUNT_3;
	float v18 = v17 + 1.015;
	float v19 = v13 * v18;
	vec3 v20 = TINT * v19;
	vec3 v21 = vec3(UV, 0.0) * vec3(1.25, 1.25, 1.0);
	vec2 v22 = v21.xy;
	vec4 v23 = texture(t_paint_vary, up(v22));
	float v24 = dot(v23.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v25 = v24 * 0.2;
	float v26 = v16.rgb.r * AMOUNT_4;
	float v27 = v25 + v26;
	float v28 = v7.rgb.r * AMOUNT_4;
	float v29 = v7.rgb.b * -AMOUNT_5;
	float v30 = v28 + v29;
	float v31 = v27 + v30;
	float v32 = v7.rgb.g * 0.15;
	float v33 = v31 + v32;
	float v34 = v33 + AMOUNT_6;
	vec2 v35 = v21.xy;
	vec4 v36 = texture(t_paint_normal, up(v35));
	vec3 v37 = mapped_normal(v36.rgb, AMOUNT_7, w_t, w_b, w_n);
	vec3 v38 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 0.0) + vec3(0.3, 0.6, 0.0);
	vec2 v39 = v38.xy;
	vec3 v40 = sloped(texture(t_tower_wave_sloper, up(v39)).rg, k_tower_wave_sloper, vec2(0.8333333, 0.8333333), 1.0, 0.0006, w_t, w_b, v37);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v20, 0.0, v34, 0.08 * 0.5, v40, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
