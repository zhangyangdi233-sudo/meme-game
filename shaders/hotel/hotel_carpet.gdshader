shader_type spatial;
render_mode cull_disabled, specular_occlusion_disabled;
#include "res://shaders/hotel/hotel_surface.gdshaderinc"

uniform sampler2D t_carpet_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_carpet_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_pile_look : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_pile_height : filter_linear_mipmap, repeat_enable;

const float TILE = 0.40;
const float TOP = 0.0115;
const int STEPS = 14;

#include "res://shaders/hotel_kinds/vertex_2.gdshaderinc"

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w_t = normalize(w_tangent);
	vec3 w_b = normalize(w_side);
	vec3 eye = w_eye - w_place;
	float away = length(eye);
	vec3 w_in = eye / away;
	vec2 at = w_place.xy / TILE;
	vec2 gx = dFdx(at);
	vec2 gy = dFdy(at);
	float foot = max(length(gx), length(gy)) * TILE;
	float yarn = 1.0 - smoothstep(0.0020, 0.0110, foot);

	float depth = 0.0;
	if (yarn > 0.0 && away < 3.0) {
		vec2 run = -w_in.xy / max(w_in.z, 0.16) * TOP / TILE;
		float lod = clamp(log2(foot / TILE * 2048.0), 0.0, 5.0);
		float layer = 1.0 / float(STEPS);
		float before = 1.0;
		float gap = 1.0;
		for (int i = 0; i < STEPS; i++) {
			gap = 1.0 - depth - textureLod(t_pile_height, vec2(at.x + run.x * depth, -(at.y + run.y * depth)), lod).r;
			if (gap <= 0.0) {
				break;
			}
			before = gap;
			depth += layer;
		}
		if (gap <= 0.0) {
			depth = max(depth + layer * gap / max(before - gap, 1e-4), 0.0);
		}
		at += run * depth;
	}
	vec3 look = textureGrad(t_pile_look, vec2(at.x, -at.y), vec2(gx.x, -gx.y), vec2(gy.x, -gy.y)).rgb;
	vec2 slope = (look.gb * 2.0 - 1.0) * 3.0;

	vec3 grain = picture(t_carpet_colour, UV / 1.2).rgb;
	vec3 even = textureLod(t_carpet_colour, vec2(UV.x, 1.0 - UV.y) / 1.2, 7.0).rgb;
	vec3 colour = mix(grain, even * mix(1.0, look.r * 5.0, 0.92), yarn) * vec3(0.97, 0.985, 0.955);
	float slow = mix(0.84, 1.14, clamp((fbm(pattern_place(w_place) * 1.3, 3.0, 0.5, 2.0) - 0.3) / 0.4, 0.0, 1.0));
	slow *= mix(0.93, 1.07, clamp((fbm(pattern_place(w_place) * 5.5, 2.0, 0.5, 2.0) - 0.3) / 0.4, 0.0, 1.0));
	slow *= 1.0 + 0.07 * w_in.y * (1.0 - w_in.z);
	vec3 flat_n = mapped_normal(picture(t_carpet_normal, UV / 1.2).rgb, 0.8, w_t, w_b, w_n);
	vec3 yarn_n = unit(w_n - vec3(slope, 0.0) * 0.22);
	vec3 n = unit(mix(flat_n, yarn_n, yarn));
	s_f0 = 0.008;
	s_lit = finish_surface(colour * slow, 0.0, 0.95, 0.008, n, vec3(0.0), vec3(0.75, 0.68, 0.62) * 0.22, w_n, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
