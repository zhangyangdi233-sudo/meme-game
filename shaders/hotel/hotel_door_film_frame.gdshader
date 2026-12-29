shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

uniform sampler2D t_door_wear_foot : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_door_film_tone : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_door_film_fine : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_door_film_normal : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_uv_Door;
varying vec4 a_rnd;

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
	a_rnd = CUSTOM1;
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
	vec3 w_t = normalize(w_tangent);
	vec3 w_b = normalize(w_side);
	vec3 v1 = vec3(a_uv_Door.xy, 0.0) * vec3(1.4705882, 1.4705882, 1.0);
	float v2 = (a_rnd.x > 0.5 ? 1.0 : 0.0);
	float v3 = v2 * 0.5;
	vec3 v4 = vec3(v3, 0.0, 0.0);
	vec3 v5 = v1 + v4;
	vec2 v6 = v5.xy;
	vec4 v7 = inside(texture(t_door_wear_foot, up(v6)), v6);
	float v8 = v7.rgb.r * 0.85;
	float v9 = v7.rgb.b * 0.3;
	vec3 v10 = vec3(UV, 0.0) * vec3(0.4065041, 0.4854369, 1.0);
	float v11 = a_rnd.x * 7.3099999;
	float v12 = fract(v11);
	vec3 v13 = vec3(a_rnd.x, v12, 0.0);
	vec3 v14 = v10 + v13;
	vec2 v15 = v14.xy;
	vec4 v16 = texture(t_door_film_tone, up(v15));
	float v17 = dot(v16.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v18 = v17 * 0.32;
	float v19 = 1.015 + v18;
	vec3 v20 = vec3(UV, 0.0) * vec3(1.6666666, 2.7777777, 1.0);
	float v21 = a_rnd.x * 7.3099999;
	float v22 = fract(v21);
	vec3 v23 = vec3(a_rnd.x, v22, 0.0);
	vec3 v24 = v20 + v23;
	vec2 v25 = v24.xy;
	vec4 v26 = texture(t_door_film_fine, up(v25));
	float v27 = v26.rgb.r - 0.5;
	float v28 = v27 * 0.36;
	float v29 = v19 + v28;
	float v30 = v26.rgb.b * -0.2;
	float v31 = v29 + v30;
	vec3 v32 = w_pos * vec3(1.0, 1.0, 1.0);
	float v33 = fbm(v32 * 1.1, 2.0, 0.5, 2.0);
	float v34 = 0.965 + (1.035 - 0.965) * clamp(divide(v33 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v35 = v31 * v34;
	vec3 v36 = vec3(0.098, 0.0914, 0.095) * v35;
	float v37 = v7.rgb.g * 0.55;
	float v38 = 1.0 + v37;
	vec3 v39 = v36 * v38;
	vec3 v40 = mix(v39, vec3(0.15, 0.138, 0.12), clamp(v9, 0.0, 1.0));
	vec3 v41 = mix(v40, vec3(0.3, 0.285, 0.262), clamp(v8, 0.0, 1.0));
	float v42 = v26.rgb.g - 0.5;
	float v43 = v42 * 0.16;
	float v44 = 0.36 + v43;
	vec3 v45 = w_pos * vec3(1.0, 1.0, 1.0);
	float v46 = fbm(v45 * 7.0, 2.0, 0.5, 2.0);
	float v47 = -0.015 + (0.02 - -0.015) * clamp(divide(v46 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v48 = v44 + v47;
	float v49 = v7.rgb.g * 0.24;
	float v50 = v48 + v49;
	float v51 = v7.rgb.b * 0.22;
	float v52 = v50 + v51;
	float v53 = v7.rgb.r * 0.15;
	float v54 = v52 + v53;
	vec2 v55 = v24.xy;
	vec4 v56 = texture(t_door_film_normal, up(v55));
	vec3 v57 = mapped_normal(v56.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v41, 0.0, v54, 0.08 * 0.5, v57, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
