shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_sash_sill : filter_linear_mipmap_anisotropic, repeat_disable;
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
	vec2 v1 = vec3(a_uv_Atlas.xy, 0.0).xy;
	vec4 v2 = texture(t_sash_sill, up(v1));
	float v3 = clamp(v2.rgb.x * 0.8, 0.0, 1.0);
	vec3 v4 = w_pos * vec3(1.0, 1.0, 1.0);
	float v5 = fbm(v4 * 700.0, 2.0, 0.5, 2.0);
	float v6 = 0.0 + (1.0 - 0.0) * clamp(divide(v5 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v7 = v6 * 0.06 + 0.965;
	float v8 = v2.rgb.z * -0.4 + 1.0;
	float v9 = v7 * v8;
	vec3 v10 = vec3(0.66, 0.61, 0.535) * v9;
	vec3 v11 = mix(v10, vec3(0.3, 0.284, 0.255), clamp(v3, 0.0, 1.0));
	float v12 = v2.rgb.y * 0.22 + 0.3;
	float v13 = v2.rgb.x * 0.3;
	float v14 = clamp(v12 + v13, 0.0, 1.0);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v11, 0.0, v14, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
