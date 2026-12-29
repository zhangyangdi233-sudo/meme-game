shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_steel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_wear : filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(4.0, 4.0, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_steel, up(v2));
	float v4 = v3.rgb.r - 0.5;
	float v5 = clamp(divide(0.0 - 0.25, 0.9 - 0.25), 0.0, 1.0);
	float v6 = mix(0.09, 0.0, v5 * v5 * (3.0 - 2.0 * v5));
	float v7 = v4 * v6;
	float v8 = v7 + 1.0;
	float v9 = a_tile.a * -0.08;
	float v10 = v9 + 1.0;
	float v11 = v8 * v10;
	vec3 v12 = vec3(UV, 0.0) * vec3(0.4166667, 3.2258065, 0.0) + vec3(0.31, 0.17, 0.0);
	vec2 v13 = v12.xy;
	vec4 v14 = texture(t_hall_steel, up(v13));
	float v15 = v14.rgb.r * 0.07;
	float v16 = v15 + 0.965;
	float v17 = v11 * v16;
	vec3 v18 = vec3(0.59, 0.58, 0.558) * v17;
	float v19 = v3.rgb.g - 0.5;
	float v20 = v19 * 0.014;
	float v21 = v14.rgb.r - 0.5;
	float v22 = v21 * 0.022;
	float v23 = v20 + v22;
	vec3 v24 = vec3(UV, 0.0) * vec3(1.1764706, 1.1764706, 0.0) + vec3(0.2, 0.7, 0.0);
	vec2 v25 = v24.xy;
	vec4 v26 = texture(t_hall_film, up(v25));
	float v27 = v26.rgb.r * 0.004;
	float v28 = v26.rgb.g * a_tile.a;
	float v29 = v28 * 0.05;
	float v30 = v27 + v29;
	float v31 = v23 + v30;
	vec3 v32 = vec3(UV, 0.0) * vec3(0.4166667, 0.7142857, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v33 = v32.xy;
	vec4 v34 = texture(t_hall_wear, up(v33));
	float v35 = v34.rgb.r * 0.1;
	float v36 = v31 + v35;
	float v37 = a_tile.a * 0.12;
	float v38 = v36 + v37;
	float v39 = v38 + 0.19;
	vec3 v40 = vec3(UV, 0.0) * vec3(1.1111112, 1.1111112, 0.0) + vec3(0.6, 0.2, 0.0);
	vec2 v41 = v40.xy;
	vec3 v42 = sloped(texture(t_tower_wave_sloper, up(v41)).rg, k_tower_wave_sloper, vec2(1.1111112, 1.1111112), 1.0, 0.0002, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v18, 1.0, v39, 0.08 * 0.5, v42, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
