uniform sampler2D t_metal_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_metal_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.4166667, 2.5, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_metal_rough, up(v2));
	float v4 = dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.3;
	float v5 = v4 * 0.35;
	float v6 = v5 + AMOUNT;
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * 9.0, 3.0, 0.5, 2.0);
	float v9 = -0.03 + (0.07 - -0.03) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v10 = v6 + v9;
	vec2 v11 = v1.xy;
	vec4 v12 = texture(t_metal_normal, up(v11));
	vec3 v13 = mapped_normal(v12.rgb, 0.15, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(TINT, 1.0, v10, 0.08 * 0.5, v13, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
