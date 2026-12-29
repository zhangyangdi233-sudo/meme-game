uniform sampler2D t_linen : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_linen_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(6.6666665, 6.6666665, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_linen, up(v2));
	float v4 = dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)) * 1.0;
	float v5 = 0.35 + v4;
	vec3 v6 = vec3(0.62, 0.56, 0.45) * v5;
	vec2 v7 = v1.xy;
	vec4 v8 = texture(t_linen_normal, up(v7));
	vec3 v9 = mapped_normal(v8.rgb, 0.8, w_t, w_b, w_n);
	float v10 = vec3(UV, 0.0).y - AMOUNT_1;
	float v11 = divide(v10, AMOUNT_2);
	float v12 = v11 * v11;
	float v13 = 1.0 + v12;
	float v14 = divide(1.0, v13);
	float v15 = v5 * v14;
	vec3 v16 = vec3(1.0, 0.545, 0.215) * v15;
	vec3 v17 = v16 * AMOUNT_3;
	s_f0 = 0.08 * 0.2;
	s_lit = finish_surface(v6, 0.0, 0.9, 0.08 * 0.2, v9, v17, vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
