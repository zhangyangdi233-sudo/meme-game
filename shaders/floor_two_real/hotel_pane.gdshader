shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2DArray win_rain : filter_linear_mipmap, repeat_disable;
uniform sampler2D win_haze : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray win_air : filter_linear_mipmap, repeat_disable;
uniform sampler2D win_city : filter_linear_mipmap, repeat_disable;
uniform sampler2D win_soft : filter_linear, repeat_disable;
uniform sampler2D win_red : filter_linear_mipmap, repeat_disable;
uniform vec3 rain_at = vec3(0.0, 1.0, 0.0);
uniform float city_gain = 0.40;
uniform float street = 0.0;
uniform float frames = 76.0;
uniform float slope_most = 1.8;

const float AIR_GAIN = 0.55;
const float WATER = 1.333;
const vec3 TINT = vec3(0.93, 0.96, 0.945);
const float SWAP = 14.0;

vec3 to_window(vec3 v, vec3 inward, vec3 right) { return vec3(dot(v, inward), dot(v, right), v.z); }
vec3 from_window(vec3 v, vec3 inward, vec3 right) { return inward * v.x + right * v.y + vec3(0.0, 0.0, v.z); }
vec2 city_uv(vec3 d) { return vec2(atan(d.y, -d.x) / PI + 0.5 + street, 0.5 - asin(clamp(d.z, -1.0, 1.0)) / PI); }

vec2 slopes(vec2 uv, float f) {
	vec2 v = texture(win_rain, vec3(uv, mod(f, frames))).rg * 2.0 - 1.0;
	v -= vec2(1.0 / 255.0);
	return sign(v) * v * v * slope_most;
}

float swell(float t, float phase) {
	float c = 0.5 - 0.5 * cos(TAU * fract(t / 2.6 + phase));
	return 0.04 + 0.96 * pow(c, 1.6);
}

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	w_normal = to_plan(NORMAL);
	w_tangent = to_plan(TANGENT);
	w_lm = light_place(UV2);
	w_rect = CUSTOM3.xy;
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
	w_grown = grown(MODEL_MATRIX);
}

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec3 inward = normalize(w_normal);
	vec3 right = normalize(w_tangent);
	vec2 uv = vec2(rain_at.x + UV.x * rain_at.y, 1.0 - UV.y);

	float f = floor(TIME * 24.0 + rain_at.z);
	float patch_time = noise_at(vec3(uv * 7.0, 3.5)) * 0.9 + 0.5;
	float a = mod(f + patch_time * 9.0, frames);
	float w = smoothstep(0.0, SWAP, min(a, frames - a));
	vec2 s = mix(slopes(uv, f + floor(patch_time * 9.0) + 0.5 * frames), slopes(uv, f + floor(patch_time * 9.0)), w);
	float haze = texture(win_haze, uv).r;

	vec3 look = to_window(-w_in, inward, right);
	vec3 d1 = refract(look, vec3(1.0, 0.0, 0.0), 1.0 / WATER);
	vec3 n2 = normalize(vec3(1.0, s));
	vec3 d2 = refract(d1, n2, WATER);
	float through = step(0.5, length(d2));
	float cos_out = abs(dot(d2, n2));
	float f_out = 0.025 + 0.975 * pow(clamp(1.0 - cos_out, 0.0, 1.0), 5.0);

	vec3 bounce = reflect(d1, n2);
	vec3 d3 = refract(bounce, normalize(vec3(1.0, -s)), WATER);
	d3 = normalize(d3 + bounce * (1.0 - step(0.5, length(d3))));
	float glow = (1.0 - through) * step(d3.x, 0.66);
	float led = step(-0.01, d3.x);
	d3.x = min(d3.x, -0.02);
	f_out = f_out * through + (1.0 - through) - glow;

	vec2 at = city_uv(d2);
	vec3 soft = texture(win_soft, at).rgb;
	vec2 red = texture(win_red, at).rg;
	vec3 seen = texture(win_city, at).rgb;
	seen += vec3(1.0, 0.075, 0.030) * (red.r * swell(TIME, 0.10) + red.g * swell(TIME, 0.62));
	seen += soft * texture(win_air, vec3(at, mod(f, frames))).r * AIR_GAIN;
	seen = mix(seen, texture(win_soft, city_uv(d3)).rgb * (0.90 - 0.22 * led), glow);
	float veil = clamp(haze * 0.93, 0.0, 1.0);
	seen = mix(seen, soft * 0.85, veil);

	float inner = fresnel_glass(dot(look, vec3(1.0, 0.0, 0.0)), 1.52);
	vec3 shine = seen * (1.0 - inner) * (1.0 - f_out) * city_gain * TINT;

	vec3 thrown = reflect(-w_in, inward);
	vec2 way = normalize(thrown.xy + vec2(1e-5));
	vec3 from_eye = w_place - w_eye;
	float along = max(-dot(from_eye.xy, way), 0.0);
	float beside = length(from_eye.xy + way * along);
	float height = from_eye.z + thrown.z * along / max(length(thrown.xy), 0.05);
	float person = (1.0 - smoothstep(0.17, 0.25, beside)) * (1.0 - smoothstep(0.06, 0.16, height));
	vec3 n = from_window(normalize(vec3(1.0, s * 0.35)), inward, right);
	s_f0 = 0.0426 * (1.0 - 0.9 * person);
	s_lit = finish_surface(vec3(haze * 0.10), 0.0, 0.045, s_f0, n, shine, vec3(0.0), inward, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
