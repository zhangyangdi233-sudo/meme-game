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
	float v1 = fbm(w_pos * 90.0, 2.0, 0.5, 2.0);
	float v2 = v1 * 0.2;
	float v3 = 0.9 + v2;
	float v4 = v3 * AMOUNT_1;
	vec3 v5 = TINT * v4;
	vec3 v6 = v5;
	float v7 = v1 * 0.1;
	float v8 = AMOUNT_2 + v7;
	float v9 = fbm(w_pos * 900.0, 3.0, 0.5, 2.0);
	vec3 v10 = bumped(v9, 1.0, 1e-05, w_pos, w_n);
	float v11 = v3 * AMOUNT_3;
	vec3 v12 = TINT * v11;
	float v13 = grey(v6);
	float v14 = grey(v12);
	float v15 = 0.0 + 1.0 * v13;
	float v16 = 0.0 + 0.0 * v14;
	float v17 = v16 / max(v15 + v16, 1e-5);
	vec3 v18 = v6 + v12;
	float v19 = (1.0 * v13 + 0.0 * v14) / max(v13 + v14, 1e-5);
	float v20 = mix(v8, 1.0, v17);
	float v21 = max(0.0, 0.0);
	vec3 v22 = vec3(0.0) + vec3(0.0);
	vec3 v23 = vec3(0.0) + vec3(0.0);
	s_f0 = v21;
	s_lit = finish_surface(v18, v19, v20, v21, v10, v22, v23, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
