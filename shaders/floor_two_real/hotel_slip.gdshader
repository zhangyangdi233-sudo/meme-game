shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D paper_base : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paper_orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paper_normal : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool threads = false;

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	const vec3 CARPET = vec3(0.0, 0.0, 1.0);
	vec4 paper = texture(paper_base, UV);
	if (threads && paper.a < 0.5) {
		discard;
	}
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 orm = texture(paper_orm, UV).rgb;
	vec3 n = mapped_normal(texture(paper_normal, UV).rgb, 1.0, normalize(w_tangent), normalize(w_side), w_n);
	float ink = 1.0 - smoothstep(0.02, 0.16, grey(paper.rgb));
	s_f0 = 0.04;
	s_lit = finish_surface(paper.rgb * mix(1.0, orm.r, 0.7), 0.0, mix(orm.g, 0.56, ink), 0.04, n, vec3(0.0), vec3(0.0), CARPET, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
