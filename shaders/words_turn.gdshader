shader_type spatial;
// A leaf of an open book going over from one side to the other: bound at the spine, its free edge a little behind.
// `print` is what the book shows when it lies, `before` what it showed until now.
render_mode cull_disabled, specular_disabled;
#include "res://shaders/words_leaf.gdshaderinc"
#include "res://shaders/words_paperlight.gdshaderinc"
uniform sampler2D print : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D before : source_color, filter_linear_mipmap, repeat_disable;
uniform float turned = 0.0;   // 0 it lies on the right, 1 on the left
uniform float back_again = 0.0;   // 1: it goes from the left to the right
varying float along;

vec3 stand(vec2 uv) {
	float wide = page.x * 0.5 * unit;
	vec3 p = vec3(0.0, (0.5 - uv.y) * page.y * unit, 0.0);
	float free = 4.0 * turned * (1.0 - turned);
	for (int i = 0; i < 10; i++) {
		float s = (float(i) + 0.5) * 0.1;
		float share = clamp((uv.x - float(i) * 0.1) * 10.0, 0.0, 1.0);
		float angle = PI * turned + (back_again > 0.5 ? 1.0 : -1.0) * free * (0.95 * s * s - 0.35 + 0.10 * uv.y);
		p.xz += vec2(cos(angle), sin(angle)) * 0.1 * share * wide;
	}
	float side = turned < 0.5 ? 1.0 : -1.0;
	vec3 lies = leaf(vec2(page.x * 0.5 * (1.0 + side * uv.x), uv.y * page.y));
	return mix(p + vec3(0.0, 0.0, -0.010), lies + vec3(0.0, 0.0, 0.0012), pow(abs(turned * 2.0 - 1.0), 3.0));
}

void vertex() {
	along = UV.x;
	VERTEX = stand(UV);
	vec3 across = stand(UV + vec2(0.012, 0.0)) - stand(UV - vec2(0.012, 0.0));
	vec3 high = stand(UV - vec2(0.0, 0.01)) - stand(UV + vec2(0.0, 0.01));
	NORMAL = normalize(cross(across, high));
	TANGENT = normalize(across);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	vec2 right = vec2(0.5 + along * 0.5, UV.y);
	vec2 left = vec2(0.5 - along * 0.5, UV.y);
	vec4 ink;
	if (FRONT_FACING) ink = back_again > 0.5 ? texture(print, right) : texture(before, right);
	else ink = back_again > 0.5 ? texture(before, left) : texture(print, left);
	if (ink.a < 0.5) discard;
	ALBEDO = ink.rgb;
	ROUGHNESS = 0.95;
	vec2 slope = paper_slope(UV * vec2(page.x * 0.5, page.y)) * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = normalize(NORMAL - TANGENT * slope.x + BINORMAL * slope.y);
}
