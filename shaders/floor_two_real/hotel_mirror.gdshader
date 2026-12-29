shader_type spatial;
render_mode cull_back, specular_occlusion_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
#include "res://shaders/hotel_kinds/vertex_7.gdshaderinc"

uniform sampler2D view : filter_linear, repeat_disable;
uniform float viewed = 0.0;
uniform vec3 silver = vec3(0.83, 0.86, 0.845);
uniform vec4 glass = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 geo = normalize(w_normal);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec3 seen;
	s_f0 = 0.04;
	s_lit = finish_surface(silver, 1.0, 0.03, 0.04, geo, vec3(0.0), vec3(0.0), geo, w_in, MODEL_MATRIX, VIEW_MATRIX, ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, seen);

	vec2 at = (UV - glass.xy) / glass.zw;
	vec2 bent = vec2(noise_at(vec3(at * 5.0, 1.0)), noise_at(vec3(at * 5.0, 7.0))) * 0.0012;
	vec3 there = texture(view, vec2(1.0) - at + bent).rgb;
	vec2 rim = min(at, 1.0 - at) * vec2(0.62, 1.70);
	float gone = (1.0 - smoothstep(0.0, 0.022 + 0.018 * noise_at(vec3(at * vec2(9.0, 26.0), 2.0)), min(rim.x, rim.y))) * 0.5;
	float dust = 0.0035 + 0.004 * max(noise_at(vec3(at * vec2(3.0, 7.0), 4.0)), 0.0);
	vec3 haze = paper_here(light_spot(), geo, geo, MODEL_MATRIX, INV_VIEW_MATRIX);
	EMISSION = mix(mix(seen, there * silver, viewed), haze * vec3(0.05, 0.045, 0.04), gone) + haze * dust;
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
