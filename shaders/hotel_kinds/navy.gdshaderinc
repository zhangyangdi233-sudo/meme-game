uniform sampler2D t_paint_vary : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_paint_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = w_pos * vec3(1.0, 1.0, 1.0);
	float v2 = fbm(v1 * 0.9, 2.0, 0.5, 2.0);
	float v3 = AMOUNT_1 + (AMOUNT_2 - AMOUNT_1) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = TINT * v3;
	vec3 v5 = vec3(UV, 0.0) * vec3(1.25, 1.25, 1.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_paint_vary, up(v6));
	float v8 = dot(v7.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v9 = v8 * 0.35;
	float v10 = v9 + AMOUNT_3;
	vec2 v11 = v5.xy;
	vec4 v12 = texture(t_paint_normal, up(v11));
	vec3 v13 = mapped_normal(v12.rgb, AMOUNT_4, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.4;
	s_lit = finish_surface(v4, 0.0, v10, 0.08 * 0.4, v13, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
