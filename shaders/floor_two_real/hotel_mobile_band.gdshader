shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_phone_band : filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec2 v1 = vec3(UV, 0.0).xy;
	vec4 v2 = texture(t_phone_band, up(v1));
	vec3 v3 = mix(vec3(0.56, 0.565, 0.575), vec3(0.3, 0.305, 0.312), clamp(v2.rgb.y, 0.0, 1.0));
	vec3 v4 = mix(v3, vec3(0.006, 0.006, 0.006), clamp(v2.rgb.x, 0.0, 1.0));
	float v5 = max(v2.rgb.x, v2.rgb.y);
	float v6 = 1.0 - v5;
	float v7 = v2.rgb.z * 0.16;
	float v8 = 0.3 + v7;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v4, v6, v8, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
