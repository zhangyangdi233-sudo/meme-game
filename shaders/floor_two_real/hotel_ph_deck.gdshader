shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_carpet_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_deck_wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_carpet_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_carpet_colour, up(v2));
	vec3 v4 = v3.rgb * vec3(1.05, 0.25, 0.27);
	vec3 v5 = vec3(UV, 0.0) * vec3(0.78125, 1.5625, 1.0) + vec3(0.5, 0.5, 0.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_deck_wear, up(v6));
	float v8 = v7.rgb.g * 0.75;
	float v9 = v7.rgb.r * 0.2;
	float v10 = 0.62 - v9;
	float v11 = v8 + v10;
	vec3 v12 = v4 * v11;
	vec3 v13 = w_pos * vec3(1.0, 1.0, 1.0);
	float v14 = fbm(v13 * 3.0, 3.0, 0.5, 2.0);
	float v15 = 0.9 + (1.08 - 0.9) * clamp(divide(v14 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v16 = v12 * v15;
	vec3 v17 = vec3(0.075, 0.066, 0.056) * v7.rgb.b;
	vec3 v18 = v16 + v17;
	float v19 = v7.rgb.r * 0.16;
	float v20 = 0.95 - v19;
	vec2 v21 = v1.xy;
	vec4 v22 = texture(t_carpet_normal, up(v21));
	vec3 v23 = mapped_normal(v22.rgb, 0.7, w_t, w_b, w_n);
	float v24 = v7.rgb.g * 0.5;
	vec3 v25 = vec3(0.55, 0.2, 0.18) * v24;
	s_f0 = 0.08 * 0.16;
	s_lit = finish_surface(v18, 0.0, v20, 0.08 * 0.16, v23, vec3(0.0), v25, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
