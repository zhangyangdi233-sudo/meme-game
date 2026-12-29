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
	float v1 = dot(w_n, vec3(0.0, 0.0, 1.0));
	float v2 = max(v1, 0.0);
	float v3 = v2 * AMOUNT_1;
	vec3 v4 = mix(TINT, vec3(0.25, 0.236, 0.212), clamp(v3, 0.0, 1.0));
	float v5 = fbm(w_pos * 42.0, 4.0, 0.5, 2.0);
	float v6 = v5 * 0.22 + AMOUNT_2;
	float v7 = v3 * 0.4;
	float v8 = clamp(v6 + v7, 0.0, 1.0);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v4, 0.0, v8, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
