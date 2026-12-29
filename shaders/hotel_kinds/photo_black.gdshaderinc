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
	float v1 = 0.0 + (1.0 - 0.0) * clamp(divide(w_n.z - 0.35, 0.95 - 0.35), 0.0, 1.0);
	vec3 v2 = w_pos * vec3(1.0, 1.0, 1.0);
	float v3 = fbm(v2 * 60.0, 3.0, 0.5, 2.0);
	float v4 = 0.55 + (1.0 - 0.55) * clamp(divide(v3 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v5 = v4 * AMOUNT_1;
	float v6 = clamp(v1 * v5, 0.0, 1.0);
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * AMOUNT_2, 3.0, 0.5, 2.0);
	float v9 = 0.0 + (1.0 - 0.0) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v10 = v9 * AMOUNT_3;
	float v11 = v10 + AMOUNT_4;
	vec3 v12 = TINT * v11;
	vec3 v13 = mix(v12, vec3(0.3, 0.284, 0.255), clamp(v6, 0.0, 1.0));
	float v14 = v9 * AMOUNT_5;
	float v15 = v14 + AMOUNT_6;
	vec3 v16 = w_pos * vec3(1.0, 1.0, 1.0);
	float v17 = fbm(v16 * 700.0, 2.0, 0.5, 2.0);
	float v18 = -0.5 + (0.5 - -0.5) * clamp(divide(v17 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v19 = v18 * 0.05;
	float v20 = v15 + v19;
	float v21 = v6 * 0.5;
	float v22 = clamp(v20 + v21, 0.0, 1.0);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v13, 0.0, v22, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
