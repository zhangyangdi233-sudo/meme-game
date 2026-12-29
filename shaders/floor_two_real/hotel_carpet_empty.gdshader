shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex.gdshaderinc"

uniform sampler2D t_carpet_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tracks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_carpet_normal : filter_linear_mipmap_anisotropic, repeat_enable;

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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.8333333, 0.8333333, 1.0);
	vec2 v2 = v1.xy;
	vec4 v3 = texture(t_carpet_colour, up(v2));
	vec3 v4 = v3.rgb * vec3(0.97, 0.985, 0.955);
	vec3 v5 = w_pos * vec3(1.0, 1.0, 1.0);
	float v6 = fbm(v5 * 1.3, 3.0, 0.5, 2.0);
	float v7 = 0.84 + (1.14 - 0.84) * clamp(divide(v6 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	vec3 v8 = w_pos * vec3(1.0, 1.0, 1.0);
	float v9 = fbm(v8 * 5.5, 2.0, 0.5, 2.0);
	float v10 = 0.93 + (1.0700001 - 0.93) * clamp(divide(v9 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v11 = v7 * v10;
	vec3 v12 = v4 * v11;
	vec3 v13 = w_pos + vec3(4.1999998, -23.8999996, 0.0);
	vec3 v14 = v13 * vec3(0.1162791, 0.1162791, 0.0);
	vec2 v15 = v14.xy;
	vec4 v16 = texture(t_tracks, up(v15));
	float v17 = v16.rgb.x * 0.62;
	float v18 = v17 + 0.69;
	float v19 = w_pos.y - 27.6399994;
	float v20 = abs(v19);
	float v21 = clamp(divide(v20 - 0.0008, 0.0055 - 0.0008), 0.0, 1.0);
	float v22 = mix(0.52, 1.0, v21 * v21 * (3.0 - 2.0 * v21));
	float v23 = v18 * v22;
	vec3 v24 = v12 * v23;
	vec2 v25 = v1.xy;
	vec4 v26 = texture(t_carpet_normal, up(v25));
	vec3 v27 = mapped_normal(v26.rgb, 0.8, w_t, w_b, w_n);
	vec3 v28 = vec3(0.75, 0.68, 0.62) * 0.22;
	s_f0 = 0.08 * 0.1;
	s_lit = finish_surface(v24, 0.0, 0.95, 0.08 * 0.1, v27, vec3(0.0), v28, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
