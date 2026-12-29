uniform sampler2D t_floor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_floor_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_floor_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.3663004, 0.8333333, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_floor, up(v2));
	vec3 v4 = w_pos * vec3(1.0, 1.0, 1.0);
	float v5 = fbm(v4 * 0.8, 3.0, 0.5, 2.0);
	float v6 = 0.56 + (0.66 - 0.56) * clamp(divide(v5 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v7 = v3.rgb * v6;
	vec2 v8 = v1.xy;
	vec4 v9 = texture(t_floor_rough, up(v8));
	vec3 v10 = w_pos * vec3(1.0, 1.0, 1.0);
	float v11 = fbm(v10 * 0.8, 2.0, 0.5, 2.0);
	float v12 = 0.055 + (0.095 - 0.055) * clamp(divide(v11 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v13 = dot(v9.rgb, vec3(0.2126, 0.7152, 0.0722)) + v12;
	vec2 v14 = v1.xy;
	vec4 v15 = texture(t_floor_normal, up(v14));
	vec3 v16 = mapped_normal(v15.rgb, 0.8, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.28;
	s_lit = finish_surface(v7, 0.0, v13, 0.08 * 0.28, v16, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
