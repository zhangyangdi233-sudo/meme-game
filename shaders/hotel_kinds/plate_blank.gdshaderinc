uniform sampler2D PICTURE : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(1.0, 1.0, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(PICTURE, up(v2));
	vec3 v4 = v3.rgb * vec3(1.35, 1.36, 1.42);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v4, 0.85, 0.36, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
