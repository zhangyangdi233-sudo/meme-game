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
	float v1 = max(w_n.z, 0.0);
	vec3 v2 = w_pos * vec3(1.0, 1.0, 1.0);
	float v3 = fbm(v2 * 55.0, 4.0, 0.5, 2.0);
	float v4 = AMOUNT_1 + (AMOUNT_2 - AMOUNT_1) * clamp(divide(v3 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v5 = v1 * v4;
	vec3 v6 = w_pos * vec3(1.0, 1.0, 1.0);
	float v7 = fbm(v6 * 3.0999999, 2.0, 0.5, 2.0);
	float v8 = 0.965 + (1.02 - 0.965) * clamp(divide(v7 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v9 = TINT * v8;
	vec3 v10 = mix(v9, vec3(0.25, 0.236, 0.212), clamp(v5, 0.0, 1.0));
	vec3 v11 = w_pos * vec3(1.0, 1.0, 1.0);
	float v12 = fbm(v11 * AMOUNT_3, 3.0, 0.5, 2.0);
	float v13 = AMOUNT_4 + (AMOUNT_5 - AMOUNT_4) * clamp(divide(v12 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v14 = v5 * 0.4;
	float v15 = v13 + v14;
	s_f0 = 0.08 * AMOUNT_6;
	s_lit = finish_surface(v10, 0.0, v15, 0.08 * AMOUNT_6, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
