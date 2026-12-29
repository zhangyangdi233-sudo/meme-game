shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_sash_marks : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_sash_metal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_sash_metal_normal : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_uv_Atlas;

#include "res://shaders/hotel_kinds/vertex_10.gdshaderinc"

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
	vec2 v1 = vec3(a_uv_Atlas.xy, 0.0).xy;
	vec4 v2 = inside(texture(t_sash_marks, up(v1)), v1);
	float v3 = v2.rgb.g * 0.85;
	float v4 = v2.rgb.b * 0.3;
	float v5 = v3 + v4;
	float v6 = min(v5, 1.0);
	vec3 v7 = vec3(UV, 0.0) * vec3(0.78125, 6.25, 1.0);
	vec2 v8 = v7.xy;
	vec4 v9 = texture(t_sash_metal, up(v8));
	float v10 = v9.rgb.r * 0.14;
	float v11 = 0.9 + v10;
	float v12 = v2.rgb.r * 0.12;
	float v13 = 1.0 - v12;
	float v14 = v11 * v13;
	vec3 v15 = vec3(0.775, 0.775, 0.765) * v14;
	vec3 v16 = mix(v15, vec3(0.3, 0.284, 0.255), clamp(v6, 0.0, 1.0));
	float v17 = v6 * 0.9;
	float v18 = 1.0 - v17;
	float v19 = v9.rgb.g * 0.13;
	float v20 = 0.29 + v19;
	float v21 = v2.rgb.r * -0.075;
	float v22 = v20 + v21;
	float v23 = v2.rgb.b * 0.12;
	float v24 = v22 + v23;
	float v25 = v2.rgb.g * 0.25;
	float v26 = v24 + v25;
	float v27 = max(v26, 0.28);
	vec2 v28 = v7.xy;
	vec4 v29 = texture(t_sash_metal_normal, up(v28));
	vec3 v30 = mapped_normal(v29.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v16, v18, v27, 0.08 * 0.5, v30, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
