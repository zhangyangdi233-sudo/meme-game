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
	vec3 v1 = w_pos * vec3(1.0, 1.0, 1.0);
	float v2 = fbm(v1 * 1.7, 2.0, 0.5, 2.0);
	float v3 = AMOUNT_1 + (AMOUNT_2 - AMOUNT_1) * clamp(divide(v2 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v4 = TINT * v3;
	vec3 v5 = vec3(UV, 0.0) * vec3(2.5, 2.5, 1.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(PICTURE_1, up(v6));
	float v8 = v7.rgb.r * AMOUNT_3;
	float v9 = v7.rgb.g * AMOUNT_4;
	float v10 = v8 + v9;
	float v11 = v7.rgb.b - 0.5;
	float v12 = v11 * AMOUNT_5;
	float v13 = v10 + v12;
	float v14 = v13 + AMOUNT_6;
	vec3 v15 = vec3(UV, 0.0) * vec3(20.0, 20.0, 1.0);
	vec2 v16 = v15.xy;
	vec4 v17 = texture(PICTURE_2, up(v16));
	vec3 v18 = mapped_normal(v17.rgb, AMOUNT_7, w_t, w_b, w_n);
	s_f0 = 0.08 * AMOUNT_8;
	s_lit = finish_surface(v4, 0.0, v14, 0.08 * AMOUNT_8, v18, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
