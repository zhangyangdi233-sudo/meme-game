shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

uniform sampler2D t_sash_sill : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 a_uv_Atlas;

#include "res://shaders/hotel_kinds/vertex_18.gdshaderinc"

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
	float v1 = fbm(w_pos * 700.0, 2.0, 0.5, 2.0);
	float v2 = v1 * 0.07;
	float v3 = 0.965 + v2;
	vec2 v4 = vec3(a_uv_Atlas.xy, 0.0).xy;
	vec4 v5 = texture(t_sash_sill, up(v4));
	float v6 = v5.rgb.z * 0.4;
	float v7 = 1.0 - v6;
	float v8 = v3 * v7;
	float v9 = clamp(v5.rgb.x * 0.8, 0.0, 1.0);
	float v10 = 1.0 - v9;
	float v11 = v8 * v10;
	vec3 v12 = vec3(0.64, 0.622, 0.575) * v11;
	vec3 v13 = vec3(0.3, 0.284, 0.255) * v9;
	vec3 v14 = v12 + v13;
	vec3 v15 = bumped(v1, 1.0, 2e-05, w_pos, w_n);
	float v16 = fresnel_glass(dot(w_in, v15), 1.5);
	float v17 = min(v16, 0.4);
	float v18 = 1.0 - v17;
	vec3 v19 = v14 * v18;
	vec3 v20 = vec3(v17, v17, v17);
	vec3 v21 = v20;
	float v22 = v5.rgb.y * 0.22;
	float v23 = 0.3 + v22;
	float v24 = v5.rgb.x * 0.3;
	float v25 = clamp(v23 + v24, 0.0, 1.0);
	float v26 = grey(v19);
	float v27 = grey(vec3(0.0));
	float v28 = 0.0 + 0.0 * v26;
	float v29 = 0.04 + 0.0 * v27;
	float v30 = v29 / max(v28 + v29, 1e-5);
	vec3 v31 = v19 + vec3(0.0);
	float v32 = (0.0 * v26 + 0.0 * v27) / max(v26 + v27, 1e-5);
	float v33 = mix(1.0, v25, v30);
	float v34 = max(0.0, 0.04);
	vec3 v35 = vec3(0.0) + vec3(0.0);
	vec3 v36 = vec3(0.0) + vec3(0.0);
	s_f0 = v34;
	s_lit = finish_surface(v31, v32, v33, v34, v15, v35, v36, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
