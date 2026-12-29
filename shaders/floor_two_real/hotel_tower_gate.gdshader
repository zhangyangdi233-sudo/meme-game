shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_zinc : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_zinc_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_zinc_sloper = 1.0;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.6666666, 1.6666666, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_zinc, up(v2));
	float v4 = v3.rgb.r * 0.24;
	float v5 = v4 + 0.88;
	float v6 = a_tile.xyz.r * v5;
	vec3 v7 = vec3(UV, 0.0) * vec3(4.347826, 4.347826, 0.0) + vec3(0.31, 0.62, 0.0);
	vec2 v8 = v7.xy;
	vec4 v9 = texture(t_hall_zinc, up(v8));
	float v10 = v9.rgb.r * 0.1;
	float v11 = v10 + 0.95;
	float v12 = v6 * v11;
	float v13 = v3.rgb.g * 0.35;
	float v14 = v13 + 0.825;
	float v15 = v12 * v14;
	float v16 = v3.rgb.b * 0.55;
	float v17 = clamp(divide(w_n.z - 0.75, 0.97 - 0.75), 0.0, 1.0);
	float v18 = mix(0.0, 1.0, v17 * v17 * (3.0 - 2.0 * v17));
	float v19 = v18 * 0.7;
	float v20 = max(v16, v19);
	float v21 = v20 * -0.18;
	float v22 = v21 + 1.0;
	float v23 = v15 * v22;
	vec3 v24 = vec3(0.47, 0.468, 0.452) * v23;
	float v25 = v20 * 0.55;
	float v26 = 0.9 - v25;
	float v27 = v3.rgb.r - 0.5;
	float v28 = v27 * 0.17;
	float v29 = v9.rgb.r - 0.5;
	float v30 = v29 * 0.08;
	float v31 = v28 + v30;
	float v32 = v20 * 0.26;
	float v33 = v31 + v32;
	float v34 = v33 + 0.43;
	vec2 v35 = v1.xy;
	vec3 v36 = sloped(texture(t_hall_zinc_sloper, up(v35)).rg, k_hall_zinc_sloper, vec2(1.6666666, 1.6666666), 1.0, 3e-05, w_t, w_b, w_n);
	vec3 v37 = vec3(UV, 0.0) * vec3(2.0, 2.0, 0.0) + vec3(0.1, 0.8, 0.0);
	vec2 v38 = v37.xy;
	vec3 v39 = sloped(texture(t_tower_wave_sloper, up(v38)).rg, k_tower_wave_sloper, vec2(2.0, 2.0), 1.0, 0.0007, w_t, w_b, v36);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v24, v26, v34, 0.08 * 0.5, v39, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
