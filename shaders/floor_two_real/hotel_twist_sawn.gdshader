shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_sawn_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_sawn_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_sawn_data_slopeg : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_sawn_data_slopeg = 1.0;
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
	vec3 v1 = w_pos * vec3(1.0, 1.0, 1.0);
	float v2 = fbm(v1 * 38.0, 3.0, 0.5, 2.0);
	float v3 = 0.55 + (1.15 - 0.55) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	float v5 = a_rnd.x * 7.3099999;
	float v6 = fract(v5);
	vec3 v7 = vec3(a_rnd.x, v6, 0.0);
	vec3 v8 = v4 + v7;
	vec2 v9 = v8.xy;
	vec4 v10 = texture(t_sawn_data, up(v9));
	float v11 = v10.rgb.b * 0.35;
	float v12 = v3 - v11;
	float v13 = a_tile.xyz.g * v12;
	vec2 v14 = v8.xy;
	vec4 v15 = texture(t_sawn_colour, up(v14));
	float v16 = a_tile.xyz.r * 1.3200001;
	vec3 v17 = w_pos * vec3(1.0, 1.0, 1.0);
	float v18 = fbm(v17 * 0.9, 3.0, 0.5, 2.0);
	float v19 = 0.92 + (1.05 - 0.92) * clamp(divide(v18 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v20 = w_pos * vec3(1.0, 1.0, 1.0);
	float v21 = fbm(v20 * 6.0, 2.0, 0.5, 2.0);
	float v22 = 0.97 + (1.03 - 0.97) * clamp(divide(v21 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v23 = v19 * v22;
	float v24 = v16 * v23;
	vec3 v25 = v15.rgb * v24;
	vec3 v26 = mix(v25, vec3(0.15, 0.082, 0.042), clamp(v13, 0.0, 1.0));
	float v27 = v13 * 0.1;
	float v28 = v10.rgb.r + v27;
	vec3 v29 = w_pos * vec3(1.0, 1.0, 1.0);
	float v30 = fbm(v29 * 3.0, 3.0, 0.5, 2.0);
	float v31 = -0.05 + (0.05 - -0.05) * clamp(divide(v30 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v32 = v28 + v31;
	vec2 v33 = v8.xy;
	vec3 v34 = sloped(texture(t_sawn_data_slopeg, up(v33)).rg, k_sawn_data_slopeg, vec2(1.0, 1.0), 1.0, 0.0004, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.4;
	s_lit = finish_surface(v26, 0.0, v32, 0.08 * 0.4, v34, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
