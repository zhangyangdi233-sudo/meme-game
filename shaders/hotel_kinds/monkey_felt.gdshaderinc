uniform sampler2D PICTURE_1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D PICTURE_2 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D PICTURE_3 : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec2 v1 = vec3(UV, 0.0).xy;
	vec4 v2 = texture(PICTURE_1, up(v1));
	vec2 v3 = vec3(UV, 0.0).xy;
	vec4 v4 = texture(PICTURE_2, up(v3));
	vec2 v5 = vec3(UV, 0.0).xy;
	vec4 v6 = texture(PICTURE_3, up(v5));
	vec3 v7 = mapped_normal(v6.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * AMOUNT;
	s_lit = finish_surface(v2.rgb, v4.rgb.b, v4.rgb.g, 0.08 * AMOUNT, v7, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
