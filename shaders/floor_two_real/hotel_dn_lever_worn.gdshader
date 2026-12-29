shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_lever : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_door_brush : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(6.25, 31.0559006, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_lever, up(v2));
	float v4 = v3.rgb.r * 0.7;
	vec3 v5 = vec3(UV, 0.0) * vec3(6.25, 12.5, 1.0);
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_door_brush, up(v6));
	float v8 = dot(v7.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v9 = v8 * 0.14;
	float v10 = 1.0 + v9;
	vec3 v11 = vec3(0.48, 0.485, 0.51) * v10;
	vec3 v12 = mix(v11, vec3(0.6, 0.455, 0.235), clamp(v4, 0.0, 1.0));
	float v13 = dot(v7.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v14 = v13 * 0.1;
	float v15 = 0.27 + v14;
	float v16 = v3.rgb.g * -0.11;
	float v17 = v15 + v16;
	vec3 v18 = w_pos * vec3(1.0, 1.0, 1.0);
	float v19 = fbm(v18 * 26.0, 3.0, 0.5, 2.0);
	float v20 = -0.03 + (0.05 - -0.03) * clamp(divide(v19 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v21 = v17 + v20;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v12, 1.0, v21, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
