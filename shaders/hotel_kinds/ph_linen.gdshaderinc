uniform sampler2D PICTURE_1 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D PICTURE_2 : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * TINT_1;
	vec2 v2 = v1.xy;
	vec4 v3 = texture(PICTURE_1, up(v2));
	float v4 = v3.rgb.r * 0.75;
	float v5 = v4 + 0.42;
	vec3 v6 = TINT_2 * v5;
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * AMOUNT_1, 3.0, 0.5, 2.0);
	float v9 = AMOUNT_2 + (AMOUNT_3 - AMOUNT_2) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v10 = v6 * v9;
	vec2 v11 = v1.xy;
	vec4 v12 = texture(PICTURE_2, up(v11));
	vec3 v13 = mapped_normal(v12.rgb, AMOUNT_4, w_t, w_b, w_n);
	vec3 v14 = TINT_3 * AMOUNT_5;
	s_f0 = 0.08 * AMOUNT_6;
	s_lit = finish_surface(v10, 0.0, AMOUNT_7, 0.08 * AMOUNT_6, v13, vec3(0.0), v14, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
