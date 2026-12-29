shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

uniform sampler2D t_door_brush : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_uv_Door;

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	w_normal = to_plan(NORMAL);
	w_tangent = to_plan(TANGENT);
	w_side = to_plan(BINORMAL);
	w_lm = light_place(UV2);
	w_rect = CUSTOM3.xy;
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
	s_film = film_of(CAMERA_VISIBLE_LAYERS);
	a_uv_Door = CUSTOM0;
}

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
	float v1 = abs(vec3(a_uv_Door.xy, 0.0).x);
	float v2 = clamp(divide(v1 - 0.375, 0.408 - 0.375), 0.0, 1.0);
	float v3 = mix(0.0, 1.0, v2 * v2 * (3.0 - 2.0 * v2));
	float v4 = clamp(divide(vec3(a_uv_Door.xy, 0.0).y - 0.023, 0.031 - 0.023), 0.0, 1.0);
	float v5 = mix(0.0, 0.6, v4 * v4 * (3.0 - 2.0 * v4));
	float v6 = max(v3, v5);
	vec3 v7 = w_pos * vec3(1.0, 1.0, 1.0);
	float v8 = fbm(v7 * 120.0, 3.0, 0.5, 2.0);
	float v9 = 0.35 + (0.95 - 0.35) * clamp(divide(v8 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v10 = v6 * v9;
	vec3 v11 = vec3(UV, 0.0) * vec3(3.125, 12.5, 1.0);
	vec2 v12 = v11.xy;
	vec4 v13 = texture(t_door_brush, up(v12));
	float v14 = dot(v13.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v15 = v14 * 0.2;
	float v16 = 1.0 + v15;
	vec3 v17 = vec3(0.27, 0.268, 0.27) * v16;
	vec3 v18 = mix(v17, vec3(0.12, 0.11, 0.096), clamp(v10, 0.0, 1.0));
	float v19 = v10 * 0.92;
	float v20 = 1.0 - v19;
	float v21 = clamp(divide(v1 - 0.16, 0.36 - 0.16), 0.0, 1.0);
	float v22 = mix(0.0, 1.0, v21 * v21 * (3.0 - 2.0 * v21));
	float v23 = v22 * 0.13;
	float v24 = 0.36 + v23;
	float v25 = v10 * 0.35;
	float v26 = v24 + v25;
	float v27 = dot(v13.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v28 = v27 * 0.12;
	float v29 = v26 + v28;
	vec3 v30 = w_pos * vec3(1.0, 1.0, 1.0);
	float v31 = fbm(v30 * 40.0, 3.0, 0.5, 2.0);
	float v32 = -0.03 + (0.05 - -0.03) * clamp(divide(v31 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v33 = v29 + v32;
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v18, v20, v33, 0.08 * 0.5, w_n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
