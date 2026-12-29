shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_gypsum : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(10.0, 1.0, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_gypsum, up(v2));
	vec3 v4 = w_pos * vec3(1.0, 1.0, 1.0);
	float v5 = fbm(v4 * 2.3, 3.0, 0.5, 2.0);
	float v6 = 0.93 + (1.04 - 0.93) * clamp(divide(v5 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v7 = v3.rgb * v6;
	vec3 v8 = w_pos * vec3(1.0, 1.0, 1.0);
	float v9 = fbm(v8 * 14.0, 2.0, 0.5, 2.0);
	float v10 = 0.86 + (0.97 - 0.86) * clamp(divide(v9 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	s_f0 = 0.08 * 0.25;
	s_lit = finish_surface(v7, 0.0, v10, 0.08 * 0.25, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
