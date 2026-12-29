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
	vec3 v1 = vec3(UV, 0.0) * TINT_1;
	vec2 v2 = v1.xy;
	vec4 v3 = texture(PICTURE_1, up(v2));
	float v4 = dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)) * 2.0;
	vec3 v5 = w_pos * vec3(1.0, 1.0, 1.0);
	float v6 = fbm(v5 * 6.0, 3.0, 0.5, 2.0);
	float v7 = AMOUNT_1 + (AMOUNT_2 - AMOUNT_1) * clamp(divide(v6 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v8 = v4 * v7;
	vec3 v9 = TINT_2 * v8;
	vec2 v10 = v1.xy;
	vec4 v11 = texture(PICTURE_2, up(v10));
	vec3 v12 = mapped_normal(v11.rgb, AMOUNT_3, w_t, w_b, w_n);
	vec3 v13 = vec3(1.0, 1.0, 1.0) * AMOUNT_4;
	s_f0 = 0.08 * 0.25;
	s_lit = finish_surface(v9, 0.0, AMOUNT_5, 0.08 * 0.25, v12, vec3(0.0), v13, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
