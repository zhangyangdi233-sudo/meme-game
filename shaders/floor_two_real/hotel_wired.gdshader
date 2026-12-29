shader_type spatial;
render_mode cull_back, blend_premul_alpha, depth_draw_never, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_lb_wire : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 pane = vec2(0.21, 0.61);
uniform vec3 through = vec3(0.90, 0.945, 0.915);
uniform vec3 wire = vec3(0.30, 0.30, 0.29);
uniform float wave = 0.00018;

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 geo = normalize(w_normal);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec2 uv = UV / pane;
	float cover = inside(picture(t_lb_wire, uv), uv).r;
	vec3 n = bumped(noise_at(vec3(UV * 22.0, 5.0)), 1.0, wave, w_place, geo);
	vec3 seen;
	s_f0 = 0.04;
	s_lit = finish_surface(wire, 0.55, mix(0.03, 0.38, cover), 0.04, n, vec3(0.0), vec3(0.0), geo, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, seen);
	vec3 steel = seen;
	vec3 glance;
	s_lit = finish_surface(vec3(1.0), 1.0, 0.03, 0.04, n, vec3(0.0), vec3(0.0), geo, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, glance);
	float back = min(fresnel_glass(dot(n, w_in), 1.52) * 1.8, 1.0);
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = mix(glance * back, steel, cover);
	ALPHA = mix(1.0 - (1.0 - back) * dot(through, vec3(1.0 / 3.0)), 1.0, cover);
}
