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
	vec3 v1 = mix(mix(mix(mix(vec3(0.03, 0.03, 0.03), vec3(0.05, 0.05, 0.05), clamp((vec3(UV, 0.0).y - 0.0) / 0.4, 0.0, 1.0)), vec3(0.14, 0.14, 0.14), clamp((vec3(UV, 0.0).y - 0.4) / 0.26, 0.0, 1.0)), vec3(0.48, 0.48, 0.48), clamp((vec3(UV, 0.0).y - 0.66) / 0.2, 0.0, 1.0)), vec3(1.0, 1.0, 1.0), clamp((vec3(UV, 0.0).y - 0.86) / 0.14, 0.0, 1.0));
	float v2 = dot(v1, vec3(0.2126, 0.7152, 0.0722)) * AMOUNT;
	vec3 v3 = vec3(1.0, 0.012, 0.03) * v2;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(vec3(0.2, 0.003, 0.006), 0.0, 0.07, 0.08 * 0.5, w_n, v3, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
