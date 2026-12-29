shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

uniform sampler2D t_door_film_tone : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_door_film_fine : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_door_wear_leaf : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_door_film_normal : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 a_rnd;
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
	a_rnd = CUSTOM0;
	a_uv_Door = CUSTOM1;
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
	vec3 v1 = vec3(UV, 0.0) * vec3(0.4065041, 0.4854369, 1.0);
	float v2 = a_rnd.x * 7.3099999;
	float v3 = fract(v2);
	vec3 v4 = vec3(a_rnd.x, v3, 0.0);
	vec3 v5 = v1 + v4;
	vec2 v6 = v5.xy;
	vec4 v7 = texture(t_door_film_tone, up(v6));
	float v8 = dot(v7.rgb, vec3(0.2126, 0.7152, 0.0722)) - 0.5;
	float v9 = v8 * 0.32;
	float v10 = 1.015 + v9;
	vec3 v11 = vec3(UV, 0.0) * vec3(1.6666666, 2.7777777, 1.0);
	float v12 = a_rnd.x * 7.3099999;
	float v13 = fract(v12);
	vec3 v14 = vec3(a_rnd.x, v13, 0.0);
	vec3 v15 = v11 + v14;
	vec2 v16 = v15.xy;
	vec4 v17 = texture(t_door_film_fine, up(v16));
	float v18 = v17.rgb.r - 0.5;
	float v19 = v18 * 0.36;
	float v20 = v10 + v19;
	float v21 = v17.rgb.b * -0.2;
	float v22 = v20 + v21;
	vec3 v23 = w_pos * vec3(1.0, 1.0, 1.0);
	float v24 = fbm(v23 * 1.1, 2.0, 0.5, 2.0);
	float v25 = 0.965 + (1.035 - 0.965) * clamp(divide(v24 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v26 = v22 * v25;
	vec3 v27 = vec3(0.079, 0.0738, 0.0775) * v26;
	vec3 v28 = vec3(a_uv_Door.xy, 0.0) * vec3(0.5882353, 0.4761905, 1.0);
	float v29 = (a_rnd.x > 0.5 ? 1.0 : 0.0);
	float v30 = v29 * 0.5;
	vec3 v31 = vec3(v30, 0.0, 0.0);
	vec3 v32 = v28 + v31;
	vec2 v33 = v32.xy;
	vec4 v34 = inside(texture(t_door_wear_leaf, up(v33)), v33);
	float v35 = v34.rgb.r * 0.45;
	float v36 = 1.0 + v35;
	float v37 = v34.rgb.g * -0.14;
	float v38 = v36 + v37;
	vec3 v39 = v27 * v38;
	float v40 = v17.rgb.g - 0.5;
	float v41 = v40 * 0.16;
	float v42 = 0.37 + v41;
	vec3 v43 = w_pos * vec3(1.0, 1.0, 1.0);
	float v44 = fbm(v43 * 7.0, 2.0, 0.5, 2.0);
	float v45 = -0.015 + (0.02 - -0.015) * clamp(divide(v44 - 0.3, 0.7 - 0.3), 0.0, 1.0);
	float v46 = v42 + v45;
	float v47 = v34.rgb.r * 0.22;
	float v48 = v46 + v47;
	float v49 = v34.rgb.g * -0.1;
	float v50 = v48 + v49;
	float v51 = v34.rgb.b - 0.5;
	float v52 = v51 * 0.1;
	float v53 = v50 + v52;
	vec2 v54 = v15.xy;
	vec4 v55 = texture(t_door_film_normal, up(v54));
	vec3 v56 = mapped_normal(v55.rgb, 1.0, w_t, w_b, w_n);
	s_f0 = 0.08 * 0.5;
	s_lit = finish_surface(v39, 0.0, v53, 0.08 * 0.5, v56, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
