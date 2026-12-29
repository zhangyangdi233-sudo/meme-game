shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_tick : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tick_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(6.25, 6.25, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_tick, up(v2));
	float v4 = dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)) * 2.0;
	float v5 = v4 * 0.22;
	float v6 = 0.78 + v5;
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * 6.0, 3.0, 0.5, 2.0);
	float v9 = 0.93 + (1.0599999 - 0.93) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v10 = v6 * v9;
	vec3 v11 = vec3(0.43, 0.428, 0.432) * v10;
	vec2 v12 = v1.xy;
	vec4 v13 = texture(t_tick_normal, up(v12));
	vec3 v14 = mapped_normal(v13.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.25;
	s_lit = finish_surface(v11, 0.0, 0.5, 0.08 * 0.25, v14, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
