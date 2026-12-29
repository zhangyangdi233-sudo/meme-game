shader_type spatial;
render_mode cull_back, blend_premul_alpha, depth_draw_never, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_7.gdshaderinc"

uniform sampler2D t_ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform vec3 through = vec3(0.985, 0.99, 0.99);
uniform vec3 edgeways = vec3(0.82, 0.85, 0.85);
uniform float rough = 0.05;
uniform float ior = 0.0;
uniform float milk = 0.0;
uniform vec3 milky = vec3(0.74, 0.70, 0.63);

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 n = normalize(w_normal);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec3 glance;
	s_f0 = 0.0;
	s_lit = finish_surface(vec3(1.0), 1.0, rough, 0.04, n, vec3(0.0), vec3(0.0), n, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, glance);
	float straight = abs(dot(n, w_in));
	float flat_on = 1.0 - pow(straight, 0.76);
	float back = ior > 1.0 ? fresnel_glass(straight, ior) : 0.035 + 0.45 * flat_on * flat_on * flat_on;
	vec4 ink = picture(t_ink, UV);
	vec3 light_here = paper_here(light_spot(), n, n, MODEL_MATRIX, INV_VIEW_MATRIX);
	float clear = grey(mix(through, edgeways, flat_on)) * (1.0 - milk) * (1.0 - ink.a);
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = glance * back + light_here * (milky * milk * (1.0 - ink.a) + ink.rgb * ink.a) * (1.0 - back);
	ALPHA = 1.0 - (1.0 - back) * clear;
}
