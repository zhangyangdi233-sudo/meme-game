shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"

uniform sampler2D t_sash_label : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec4 v2 = texture(t_sash_label, up(v1));
	float v3 = fresnel_glass(dot(w_in, w_n), 1.5);
	float v4 = min(v3, 0.4);
	float v5 = 1.0 - v4;
	vec3 v6 = v2.rgb * v5;
	vec3 v7 = vec3(v4, v4, v4);
	vec3 v8 = v7;
	float v9 = grey(v6);
	float v10 = grey(vec3(0.0));
	float v11 = 0.0 + 0.0 * v9;
	float v12 = 0.04 + 0.0 * v10;
	float v13 = v12 / max(v11 + v12, 1e-5);
	vec3 v14 = v6 + vec3(0.0);
	float v15 = (0.0 * v9 + 0.0 * v10) / max(v9 + v10, 1e-5);
	float v16 = mix(1.0, 0.38, v13);
	float v17 = max(0.0, 0.04);
	vec3 v18 = vec3(0.0) + vec3(0.0);
	vec3 v19 = vec3(0.0) + vec3(0.0);
	s_f0 = v17;
	s_lit = finish_surface(v14, v15, v16, v17, w_n, v18, v19, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
