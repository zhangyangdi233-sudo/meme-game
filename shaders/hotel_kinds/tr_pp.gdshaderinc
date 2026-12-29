uniform sampler2D PICTURE : filter_linear_mipmap_anisotropic, repeat_enable;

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
	float v2 = fbm(v1 * 1.7, 2.0, 0.5, 2.0);
	float v3 = 0.96 + (1.03 - 0.96) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = TINT * v3;
	vec3 v5 = vec3(UV, 0.0) * vec3(2.5, 2.5, 1.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(PICTURE, up(v6));
	float v8 = v7.rgb.r * AMOUNT_1;
	float v9 = v7.rgb.g * AMOUNT_2;
	float v10 = v8 + v9;
	float v11 = v7.rgb.b - 0.5;
	float v12 = v11 * AMOUNT_3;
	float v13 = v10 + v12;
	float v14 = v13 + AMOUNT_4;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v4, AMOUNT_5, v14, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
