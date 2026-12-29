uniform sampler2D t_wall_skirting : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.2747253, 12.5, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_wall_skirting, up(v2));
	float v4 = v3.rgb.z * 0.16 + 0.92;
	vec3 v5 = TINT * v4;
	float v6 = clamp(divide(w_n.z - 0.55, 0.95 - 0.55), 0.0, 1.0);
	float v7 = mix(0.0, 0.75, v6 * v6 * (3.0 - 2.0 * v6));
	float v8 = max(v3.rgb.x, v7);
	float v9 = v8 * 0.42;
	float v10 = 1.0 - v9;
	vec3 v11 = v5 * v10;
	vec3 v12 = vec3(0.3, 0.28, 0.246) * v9;
	vec3 v13 = v11 + v12;
	float v14 = v3.rgb.y * 0.5;
	float v15 = 1.0 - v14;
	vec3 v16 = v13 * v15;
	vec3 v17 = vec3(0.3, 0.29, 0.272) * v14;
	vec3 v18 = v16 + v17;
	float v19 = clamp(divide(v3.rgb.z - 0.02, 0.3 - 0.02), 0.0, 1.0);
	float v20 = mix(0.16, 1.0, v19 * v19 * (3.0 - 2.0 * v19));
	vec3 v21 = v18 * v20;
	float v22 = v3.rgb.z * 0.24 + 0.34;
	float v23 = v14 * 0.1;
	float v24 = v9 * 0.4 + v23;
	float v25 = v22 + v24;
	s_f0 = 0.08 * 0.45;
	s_lit = finish_surface(v21, 0.0, v25, 0.08 * 0.45, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
