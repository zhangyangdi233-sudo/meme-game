shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_lamp_shade : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_lamp_shade_n : filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec2 v1 = vec3(UV, 0.0).xy;
	vec4 v2 = texture(t_lamp_shade, up(v1));
	float v3 = v2.rgb.x * 0.5 + 0.5;
	vec3 v4 = vec3(0.64, 0.56, 0.44) * v3;
	vec2 v5 = vec3(UV, 0.0).xy;
	vec4 v6 = texture(t_lamp_shade_n, up(v5));
	vec3 v7 = mapped_normal(v6.rgb, 0.6, w_t, w_b, w_n);
	float v8 = max(1.0, 0.0);
	float v9 = 0.55 + (0.52 - 0.55) * clamp(divide(v8 - 0.0, 1.0 - 0.0), 0.0, 1.0);
	vec3 v10 = v2.rgb * v9;
	s_f0 = 0.08 * 0.2;
	s_lit = finish_surface(v4, 0.0, 0.85, 0.08 * 0.2, v7, v10, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
