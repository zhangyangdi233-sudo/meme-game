shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_chair_cloth_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_chair_cloth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_chair_cloth_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_wear;

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	w_normal = to_plan(NORMAL);
	w_tangent = to_plan(TANGENT);
	w_side = to_plan(BINORMAL);
	w_lm = light_place(UV2);
	w_rect = CUSTOM3.xy;
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
	w_grown = grown(MODEL_MATRIX);
	a_wear = CUSTOM0;
}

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
	vec3 v1 = vec3(UV, 0.0) * vec3(3.3333333, 3.3333333, 1.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_chair_cloth_r, up(v2));
	float v4 = v3.rgb.y * 0.55 + 0.02;
	float v5 = clamp(a_wear.x * v4, 0.0, 1.0);
	vec2 v6 = v1.xy;
	vec4 v7 = texture(t_chair_cloth, up(v6));
	vec3 v8 = w_pos * vec3(1.0, 1.0, 1.0);
	float v9 = fbm(v8 * 2.5999999, 3.0, 0.5, 2.0);
	float v10 = 0.86 + (1.12 - 0.86) * clamp(divide(v9 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v11 = v7.rgb * v10;
	float v12 = v3.rgb.z * 0.7 + 0.45;
	vec3 v13 = vec3(0.105, 0.125, 0.125) * v12;
	vec3 v14 = mix(v11, v13, clamp(v5, 0.0, 1.0));
	float v15 = a_wear.x * -0.13 + v3.rgb.x;
	vec2 v16 = v1.xy;
	vec4 v17 = texture(t_chair_cloth_n, up(v16));
	vec3 v18 = mapped_normal(v17.rgb, 0.9, w_t, w_b, w_n);
	float v19 = a_wear.x * -0.1 + 0.24;
	vec3 v20 = vec3(0.62, 0.74, 0.78) * v19;
	s_f0 = 0.08 * 0.28;
	s_lit = finish_surface(v14, 0.0, v15, 0.08 * 0.28, v18, vec3(0.0), v20, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
