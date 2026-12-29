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
	vec3 v1 = w_pos * vec3(1.0, 1.0, 1.0);
	float v2 = fbm(v1 * 3.0999999, 2.0, 0.5, 2.0);
	float v3 = 0.965 + (1.02 - 0.965) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = TINT * v3;
	vec3 v5 = w_pos * vec3(1.0, 1.0, 1.0);
	float v6 = fbm(v5 * AMOUNT_1, 3.0, 0.5, 2.0);
	float v7 = AMOUNT_2 + (AMOUNT_3 - AMOUNT_2) * clamp(divide(v6 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	s_f0 = 0.08 * AMOUNT_4;
	s_lit = finish_surface(v4, AMOUNT_5, v7, 0.08 * AMOUNT_4, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
