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
	float v2 = fbm(v1 * AMOUNT_1, 3.0, 0.5, 2.0);
	float v3 = 0.0 + (1.0 - 0.0) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v4 = v3 * AMOUNT_2;
	float v5 = v4 + AMOUNT_3;
	vec3 v6 = TINT * v5;
	float v7 = v3 * AMOUNT_4;
	float v8 = v7 + AMOUNT_5;
	s_f0 = 0.08 * AMOUNT_6;
	s_lit = finish_surface(v6, AMOUNT_7, v8, 0.08 * AMOUNT_6, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
