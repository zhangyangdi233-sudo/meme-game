uniform sampler2D PICTURE : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_signs_touch : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_signs_n : filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec4 v2 = texture(PICTURE, up(v1));
	vec2 v3 = vec3(UV, 0.0).xy;
	vec4 v4 = texture(t_signs_touch, up(v3));
	float v5 = v4.rgb.x * 0.42 + 0.17;
	float v6 = v4.rgb.z * 0.1 + v5;
	vec2 v7 = vec3(UV, 0.0).xy;
	vec4 v8 = texture(t_signs_n, up(v7));
	vec3 v9 = mapped_normal(v8.rgb, 1.0, w_t, w_b, w_n);
	float v10 = max(1.0, 0.0);
	float v11 = 0.025 + (0.38 - 0.025) * clamp(divide(v10 - 0.0, 1.0 - 0.0), 0.0, 1.0);
	vec3 v12 = v2.rgb * v11;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v2.rgb, 0.0, v6, 0.08 * 0.5, v9, v12, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
