uniform vec3 paint = vec3(0.5);
uniform float paint_metal = 0.0;
uniform float paint_rough = 0.5;
uniform float paint_f0 = 0.04;

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	s_f0 = paint_f0;
	s_lit = finish_surface(paint, paint_metal, paint_rough, paint_f0, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
