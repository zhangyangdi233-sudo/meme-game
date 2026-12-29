shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_cement_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_cement_sloper = 1.0;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.3888888, 1.3888888, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_cement, up(v2));
	float v4 = v3.rgb.g - 0.5;
	float v5 = v4 * 0.55;
	float v6 = 1.0 + v5;
	float v7 = v3.rgb.b - 0.5;
	float v8 = v7 * 0.5;
	float v9 = v6 + v8;
	vec3 v10 = w_pos * vec3(1.0, 1.0, 1.0);
	float v11 = fbm(v10 * 2.0, 3.0, 0.5, 2.0);
	float v12 = 0.93 + (1.05 - 0.93) * clamp(divide(v11 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v13 = v9 * v12;
	vec3 v14 = vec3(0.372, 0.326, 0.266) * v13;
	float v15 = v3.rgb.g - 0.5;
	float v16 = v15 * 0.2;
	float v17 = 0.8 + v16;
	vec2 v18 = v1.xy;
	vec3 v19 = sloped(texture(t_hall_cement_sloper, up(v18)).rg, k_hall_cement_sloper, vec2(1.3888888, 1.3888888), 1.0, 0.00016, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.3;
	s_lit = finish_surface(v14, 0.0, v17, 0.08 * 0.3, v19, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
