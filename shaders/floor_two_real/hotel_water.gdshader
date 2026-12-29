shader_type spatial;
render_mode cull_back, blend_premul_alpha, depth_draw_never, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform sampler2D t_water : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float share = 1.0;
uniform vec3 dye = vec3(0.115, 0.0032, 0.0026);
uniform float dense = 2.7;
uniform float deep = 0.0012;
uniform float rough = 0.05;
uniform float runs = 1.0;
uniform float pile = 0.0;

uniform vec4 window = vec4(0.0);
uniform float window_y = 0.0;
uniform vec3 window_light = vec3(0.0);

vec3 window_in(vec3 n, vec3 geo, vec3 to_eye) {
	if (window.z <= window.x) {
		return vec3(0.0);
	}
	vec3 r = reflect(-to_eye, unit(mix(n, geo, 0.55)));
	float far = (window_y - w_place.y) / max(r.y, 0.02);
	vec3 met = w_place + r * far;
	float soft = 0.012 + 0.10 * far;
	vec2 past = smoothstep(window.xy - soft, window.xy + soft, met.xz) * (1.0 - smoothstep(window.zw - soft, window.zw + soft, met.xz));
	float skims = 0.021 + 0.979 * pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 5.0);

	float shelf = 0.5 - 0.5 * cos(6.2832 * 3.0 * (met.z - window.y) / (window.w - window.y) + 0.9);
	return window_light * (past.x * past.y * skims * step(0.02, r.y) * mix(0.5 + 0.75 * shelf, 0.875, smoothstep(0.08, 0.30, soft)));
}

#include "res://shaders/hotel_kinds/vertex_7.gdshaderinc"

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 geo = normalize(w_normal);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec3 m = picture(t_water, UV).rgb;
	float there = share * 1.06 - m.r + (m.b - 0.5) * 0.02;
	float thick = m.g * smoothstep(0.0, 0.05, there);

	thick *= 1.0 + 0.5 * runs * (1.0 - smoothstep(0.0, 0.16, there)) * step(share, 0.999);
	if (thick < 0.012) {
		discard;
	}
	float ripple = noise_at(vec3(w_place.x * 130.0, w_place.z * 42.0 + TIME * 3.1, w_place.y * 130.0)) * 0.22 * runs;
	float hairs = noise_at(vec3(w_place.xy * 620.0, 3.0));
	float swell = noise_at(vec3(w_place.xy * 11.0, TIME * 0.55)) * 0.7 * (1.0 - runs);
	float height = sqrt(clamp(thick, 0.0, 1.0)) * (1.0 + ripple + swell) - pile * 0.35 * max(hairs, 0.0);
	vec3 n = bumped(height, 1.0, deep, w_place, geo);
	float cover = 1.0 - exp(-thick * dense);
	cover *= 1.0 - pile * 0.35 * smoothstep(0.15, 0.7, hairs);
	vec3 seen;
	s_f0 = 0.021;
	vec3 glow = window_in(n, geo, w_in) * smoothstep(0.08, 0.6, thick) * (1.0 - pile * smoothstep(0.1, 0.6, hairs));
	s_lit = finish_surface(dye, 0.0, rough + pile * 0.16, 0.021 * smoothstep(0.02, 0.25, thick), n, glow, vec3(0.0), geo, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, seen);
	vec3 body = paper_here(light_spot(), n, geo, MODEL_MATRIX, INV_VIEW_MATRIX) * dye;
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = max(seen - body, vec3(0.0)) + body * cover;
	ALPHA = cover;
}
