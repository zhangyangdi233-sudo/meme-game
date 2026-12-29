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
	float v1 = fbm(w_pos * AMOUNT_1, 3.0, 0.5, 2.0);
	float v2 = v1 * 0.5;
	float v3 = fbm(w_pos * 120.0, 2.0, 0.5, 2.0);
	float v4 = v3 * 0.5;
	float v5 = v2 + v4;
	float v6 = v5 * AMOUNT_2;
	float v7 = AMOUNT_3 + v6;
	vec3 v8 = TINT * v7;
	float v9 = max(w_n.z, 0.0);
	float v10 = v9 * AMOUNT_4;
	float v11 = 0.5 + v3;
	float v12 = v10 * v11;
	float v13 = 1.0 - v12;
	vec3 v14 = v8 * v13;
	vec3 v15 = vec3(0.3, 0.284, 0.255) * v12;
	vec3 v16 = v14 + v15;
	vec3 v17 = bumped(v1, 1.0, AMOUNT_5, w_pos, w_n);
	float v18 = fresnel_glass(dot(w_in, v17), 1.5);
	float v19 = min(v18, 0.4);
	float v20 = 1.0 - v19;
	vec3 v21 = v16 * v20;
	vec3 v22 = vec3(v19, v19, v19);
	vec3 v23 = v22;
	float v24 = grey(v21);
	float v25 = grey(vec3(0.0));
	float v26 = 0.0 + 0.0 * v24;
	float v27 = 0.04 + 0.0 * v25;
	float v28 = v27 / max(v26 + v27, 1e-5);
	vec3 v29 = v21 + vec3(0.0);
	float v30 = (0.0 * v24 + 0.0 * v25) / max(v24 + v25, 1e-5);
	float v31 = mix(1.0, AMOUNT_6, v28);
	float v32 = max(0.0, 0.04);
	vec3 v33 = vec3(0.0) + vec3(0.0);
	vec3 v34 = vec3(0.0) + vec3(0.0);
	s_f0 = v32;
	s_lit = finish_surface(v29, v30, v31, v32, v17, v33, v34, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
