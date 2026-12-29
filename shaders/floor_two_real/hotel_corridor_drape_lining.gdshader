shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_curtain2_ground : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(6.1538463, 6.1538463, 1.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_curtain2_ground, up(v2));
	float v4 = v3.rgb.z * 0.9 + 0.55;
	vec3 v5 = vec3(0.225, 0.212, 0.16) * v4;
	s_f0 = 0.08 * 0.25;
	s_lit = finish_surface(v5, 0.0, 0.85, 0.08 * 0.25, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
