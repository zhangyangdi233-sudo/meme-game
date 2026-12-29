shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_steel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tower_wave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tower_wave_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_tower_wave_sloper = 1.0;
uniform sampler2D t_hall_wear_slopeg : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_wear_slopeg = 1.0;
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
	float v9 = a_tile.a * -0.1;
	float v10 = v9 + 1.0;
	float v11 = v8 * v10;
	vec3 v12 = vec3(UV, 0.0) * vec3(0.4166667, 0.7142857, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v13 = v12.xy;
	vec4 v14 = texture(t_hall_wear, up(v13));
	float v15 = v14.rgb.r * -0.3;
	float v16 = v15 + 1.0;
	float v17 = v11 * v16;
	vec3 v18 = vec3(0.52, 0.512, 0.492) * v17;
	float v19 = v3.rgb.g - 0.5;
	float v20 = v19 * 0.01;
	vec3 v21 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v22 = v21.xy;
	vec4 v23 = texture(t_tower_wave, up(v22));
	float v24 = v23.rgb.g - 0.5;
	float v25 = v24 * 0.022;
	float v26 = v20 + v25;
	vec3 v27 = vec3(UV, 0.0) * vec3(1.1764706, 1.1764706, 0.0) + vec3(0.2, 0.7, 0.0);
	vec2 v28 = v27.xy;
	vec4 v29 = texture(t_hall_film, up(v28));
	float v30 = v29.rgb.g * a_tile.a;
	float v31 = v30 * 0.05;
	float v32 = v29.rgb.r * 0.005;
	float v33 = v31 + v32;
	float v34 = v26 + v33;
	float v35 = v14.rgb.r * 0.2;
	float v36 = v14.rgb.b * 0.075;
	float v37 = v35 + v36;
	float v38 = v34 + v37;
	float v39 = a_tile.a * 0.08;
	float v40 = v38 + v39;
	float v41 = v40 + 0.31;
	vec2 v42 = v21.xy;
	vec3 v43 = sloped(texture(t_tower_wave_sloper, up(v42)).rg, k_tower_wave_sloper, vec2(0.8333333, 0.8333333), 1.0, 0.002, w_t, w_b, w_n);
	vec2 v44 = v12.xy;
	vec3 v45 = sloped(texture(t_hall_wear_slopeg, up(v44)).rg, k_hall_wear_slopeg, vec2(0.4166667, 0.7142857), 1.0, 0.0042, w_t, w_b, v43);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v18, 1.0, v41, 0.08 * 0.5, v45, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
