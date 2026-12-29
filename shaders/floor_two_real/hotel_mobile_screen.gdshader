shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_phone_touch : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_phone : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec4 v2 = texture(t_phone_touch, up(v1));
	vec3 v3 = mix(vec3(0.006, 0.006, 0.007), vec3(0.3, 0.284, 0.255), clamp(v2.rgb.y, 0.0, 1.0));
	float v4 = v2.rgb.x * 0.34;
	float v5 = v4 + 0.004;
	vec2 v6 = vec3(UV, 0.0).xy;
	vec4 v7 = texture(t_phone, up(v6));
	vec3 v8 = v7.rgb * 0.48;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v3, 0.0, v5, 0.08 * 0.5, w_n, v8, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
