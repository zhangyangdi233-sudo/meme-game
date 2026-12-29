shader_type spatial;
render_mode cull_back, blend_premul_alpha, depth_draw_never, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_7.gdshaderinc"

uniform sampler2D t_ph_marks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 through = vec3(0.95, 0.96, 0.95);
uniform float rough = 0.035;
uniform float dirt = 0.10;
uniform float ior = 1.49;
uniform float marks_per_metre = 1.0;

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 n = normalize(w_normal);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec2 marks = picture(t_ph_marks, UV * marks_per_metre).rg;
	vec3 glance;
	s_f0 = 0.0;
	s_lit = finish_surface(vec3(1.0), 1.0, rough + dirt * (marks.x + marks.y), 0.04, n, vec3(0.0), vec3(0.0), n, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, glance);
	float back = fresnel_glass(dot(n, w_in), ior);
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = glance * back;
	ALPHA = 1.0 - (1.0 - back) * dot(through, vec3(1.0 / 3.0));
}
