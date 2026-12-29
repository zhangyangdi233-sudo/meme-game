uniform sampler2D t_door_brush : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(6.25, 12.5, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_door_brush, up(v2));
	float v4 = dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v5 = v4 * AMOUNT_1;
	float v6 = 1.0 + v5;
	vec3 v7 = TINT * v6;
	float v8 = dot(v3.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v9 = v8 * AMOUNT_2;
	float v10 = AMOUNT_3 + v9;
	vec3 v11 = w_pos * vec3(1.0, 1.0, 1.0);
	float v12 = fbm(v11 * 26.0, 3.0, 0.5, 2.0);
	float v13 = -AMOUNT_4 + (AMOUNT_5 - -AMOUNT_4) * clamp(divide(v12 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v14 = v10 + v13;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v7, 1.0, v14, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
