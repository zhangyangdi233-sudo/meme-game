shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

uniform sampler2D t_hall_concrete_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_concrete_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_concrete_height_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_concrete_height_sloper = 1.0;
uniform sampler2D t_hall_cement_sloper : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k_hall_cement_sloper = 1.0;
uniform float is_bed = 0.0;
instance uniform float turned = 0.0;

const vec2 AXIS = vec2(0.0, 6.05);
const vec4 SHEET = vec4(-3.22, 3.73, 6.44, 4.64);
const vec4 WELL = vec4(-3.2, 3.2, 3.75, 8.35);
const float ATLAS = 3.6;
const float BOARD = 0.36;
const float LONG = 3.0;
const vec2 TIES = vec2(1.20, 1.08);
const vec2 FIRST_TIE = vec2(0.0, 0.18);
const float TIE = 0.0168;

float dice(float n) {
	return fract(sin(n * 12.9898 + 4.1414) * 43758.5453);
}

vec2 mirrored(vec2 p, vec2 from, vec2 size, out vec2 way) {
	vec2 q = mod(p, 2.0 * size);
	way = 1.0 - 2.0 * step(size, q);
	return from + mix(q, 2.0 * size - q, step(size, q));
}

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	w_normal = to_plan(NORMAL);
	w_tangent = to_plan(TANGENT);
	w_side = to_plan(BINORMAL);
	w_rect = CUSTOM3.xy;
	vec2 there = AXIS + turn_z(vec3(w_place.xy - AXIS, 0.0), turned).xy;
	w_lm = vec3((0.5 + (there - SHEET.xy) / SHEET.zw * floor(w_rect / 4096.0)) / vec2(textureSize(lm_light, 0).xy) + lm_shift.yz, lm_shift.x);
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
	s_film = film_of(CAMERA_VISIBLE_LAYERS);
}

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float px = max(length(dx), length(dy));

	float row = floor(UV.y / BOARD);
	vec2 boards = vec2(UV.y, mod(UV.x + LONG * dice(row), LONG));
	vec2 way;
	vec2 floated = mirrored(vec2(UV.y, UV.x), vec2(0.03, 3.03), vec2(1.74, 0.54), way);
	way = mix(vec2(1.0), way, is_bed);
	vec2 at = mix(boards, floated, is_bed);
	vec2 gx = vec2(dx.y, -dx.x) * way * vec2(1.0, 1.0) / ATLAS;
	vec2 gy = vec2(dy.y, -dy.x) * way * vec2(1.0, 1.0) / ATLAS;
	vec2 full = up(at / ATLAS);
	vec3 cast = textureGrad(t_hall_concrete_colour, full, gx, gy).rgb;
	float dull = textureGrad(t_hall_concrete_rough, full, gx, gy).g;
	vec2 cement_at = UV / 0.72 + vec2(0.37, 0.21);
	vec3 cement = texture(t_hall_cement, up(cement_at)).rgb;

	float broad = fbm(w_place * 0.35 + vec3(3.0, 7.0, 11.0) * is_bed + lm_shift.x, 2.0, 0.5, 2.0);
	float cloudy = fbm(w_place * 2.6 + lm_shift.x * 5.0, 3.0, 0.55, 2.1);
	float tone = (0.8 + 0.4 * cement.g) * (0.95 + 0.1 * cement.b) * mix(0.975, 1.02, clamp((broad - 0.3) / 0.4, 0.0, 1.0));
	float rough = dull + 0.2 * (cement.g - 0.5);

	vec3 along_u = vec3(0.0, way.x, 0.0);
	vec3 along_v = vec3(way.y, 0.0, 0.0);
	vec3 n = sloped(textureGrad(t_hall_concrete_height_sloper, full, gx, gy).rg, k_hall_concrete_height_sloper, vec2(1.0 / ATLAS), mix(1.0, 0.5, is_bed), 0.004, along_u, along_v, w_n);
	n = sloped(texture(t_hall_cement_sloper, up(cement_at)).rg, k_hall_cement_sloper, vec2(1.0 / 0.72), 1.0, mix(0.00022, 0.0004, is_bed), vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), n);

	if (is_bed > 0.5) {

		tone *= mix(0.93, 1.05, clamp((cloudy - 0.32) / 0.36, 0.0, 1.0));
		float arc = length(UV - vec2(dice(floor(UV.x / 1.9)) * 3.0 - 6.0, 6.05 + 4.0 * dice(floor(UV.x / 1.9) + 9.0)));
		tone *= 1.0 + 0.012 * sin(arc * 96.0) * clamp(1.0 - px / 0.012, 0.0, 1.0) * smoothstep(0.35, 0.6, cloudy);
		rough = mix(rough, 0.72, 0.5);
	} else {

		vec2 q = UV - FIRST_TIE - floor((UV - FIRST_TIE) / TIES + 0.5) * TIES;
		float r = length(q);
		float soft = max(0.0012, 0.6 * px);
		float hole = 1.0 - smoothstep(TIE - soft, TIE + soft, r);
		float shade = 0.40 + 0.22 * smoothstep(0.0, TIE, length(q + vec2(0.004, 0.003)));
		tone *= mix(1.0 - 0.07 * exp(-max(r - TIE, 0.0) / 0.018), shade, hole);
		tone *= 1.0 + 0.05 * exp(-pow((r - 0.027) / 0.004, 2.0)) * clamp(1.0 - px / 0.006, 0.0, 1.0);
		rough = mix(rough, 0.9, hole);
	}

	vec2 out_of = abs(UV - AXIS) - vec2(WELL.y, 0.5 * (WELL.w - WELL.z));
	float edge = max(out_of.x, out_of.y);
	float worn = exp(-max(edge, 0.0) / 0.005) * clamp(1.0 - px / 0.02, 0.0, 1.0);
	tone *= 1.0 + 0.10 * worn * (0.5 + cloudy);
	vec2 outward = out_of.x > out_of.y ? vec2(-sign(UV.x - AXIS.x), 0.0) : vec2(0.0, -sign(UV.y - AXIS.y));
	n = unit(n + vec3(outward, 0.0) * 0.7 * exp(-max(edge, 0.0) / 0.003) * clamp(1.0 - px / 0.006, 0.0, 1.0));

	s_f0 = 0.08 * 0.4;
	s_lit = finish_surface(cast * tone, 0.0, rough, 0.08 * 0.4, n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
