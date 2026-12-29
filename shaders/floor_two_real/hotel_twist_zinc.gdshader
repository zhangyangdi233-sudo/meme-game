shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_zinc : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(6.25, 6.25, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_zinc, up(v2));
	float v4 = v3.rgb.b * 0.72;
	float v5 = v3.rgb.r - 0.5;
	float v6 = v5 * 0.9;
	float v7 = 1.0 + v6;
	vec3 v8 = vec3(0.52, 0.502, 0.47) * v7;
	vec3 v9 = mix(v8, vec3(0.52, 0.49, 0.44), clamp(v4, 0.0, 1.0));
	float v10 = 0.8 - v4;
	float v11 = v3.rgb.g - 0.5;
	float v12 = v11 * 0.5;
	float v13 = 0.44 + v12;
	float v14 = v4 * 0.4;
	float v15 = v13 + v14;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v9, v10, v15, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
