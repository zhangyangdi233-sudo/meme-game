shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.3888888, 1.3888888, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_cement, up(v2));
	float v4 = v3.rgb.g * 1.3;
	float v5 = v4 + 0.35;
	float v6 = a_tile.xyz.r * v5;
	float v7 = v3.rgb.b * 0.35;
	float v8 = v7 + 0.825;
	float v9 = v6 * v8;
	float v10 = abs(fract((vec3(UV, 0.0).x - 0.05) / (0.05 * 2.0)) * 0.05 * 2.0 - 0.05);
	float v11 = v10 * 1.0;
	float v12 = abs(fract((vec3(UV, 0.0).y - 0.025) / (0.025 * 2.0)) * 0.025 * 2.0 - 0.025);
	float v13 = v12 * 1.0;
	float v14 = min(v11, v13);
	float v15 = clamp(divide(v14 - 0.001, 0.0026 - 0.001), 0.0, 1.0);
	float v16 = mix(1.0, 0.86, v15 * v15 * (3.0 - 2.0 * v15));
	float v17 = v9 * v16;
	float v18 = clamp(divide(vec3(UV, 0.0).y - 0.09, 0.34 - 0.09), 0.0, 1.0);
	float v19 = mix(0.84, 1.0, v18 * v18 * (3.0 - 2.0 * v18));
	float v20 = v17 * v19;
	vec3 v21 = w_pos * vec3(1.0, 1.0, 1.0);
	float v22 = fbm(v21 * 1.7, 3.0, 0.5, 2.0);
	float v23 = 0.94 + (1.05 - 0.94) * clamp(divide(v22 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v24 = v20 * v23;
	vec3 v25 = vec3(0.35, 0.325, 0.287) * v24;
	float v26 = v3.rgb.r * 0.0005;
	float v27 = v14 * v14;
	float v28 = v27 * 55.0;
	float v29 = v26 + v28;
	vec3 v30 = bumped(v29, 1.0, 1.0, w_pos, w_n);
	s_f0 = 0.08 * 0.25;
	s_lit = finish_surface(v25, 0.0, 0.88, 0.08 * 0.25, v30, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
