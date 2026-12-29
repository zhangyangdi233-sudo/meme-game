shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_steel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_film : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_tile;

#include "res://shaders/hotel_kinds/vertex_3.gdshaderinc"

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
	vec3 v1 = vec3(UV, 0.0) * vec3(4.0, 4.0, 0.0) + vec3(0.0, 0.0, 0.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_hall_steel, up(v2));
	float v4 = v3.rgb.r - 0.5;
	float v5 = clamp(divide(0.0 - 0.25, 0.9 - 0.25), 0.0, 1.0);
	float v6 = mix(0.09, 0.0, v5 * v5 * (3.0 - 2.0 * v5));
	float v7 = v4 * v6;
	float v8 = v7 + 1.0;
	float v9 = a_tile.a * -0.08;
	float v10 = v9 + 1.0;
	float v11 = v8 * v10;
	vec3 v12 = vec3(0.555, 0.548, 0.53) * v11;
	float v13 = v3.rgb.g - 0.5;
	float v14 = v3.rgb.b - 0.5;
	float v15 = v13 + v14;
	float v16 = v15 * 0.05;
	vec3 v17 = vec3(UV, 0.0) * vec3(1.8181819, 1.8181819, 0.0) + vec3(0.2, 0.7, 0.0);
	vec2 v18 = v17.xy;
	vec4 v19 = texture(t_hall_film, up(v18));
	float v20 = v19.rgb.g + v19.rgb.r;
	float v21 = v20 * 0.008;
	float v22 = v16 + v21;
	float v23 = a_tile.a * 0.15;
	float v24 = v22 + v23;
	float v25 = v24 + 0.3;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v12, 1.0, v25, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
