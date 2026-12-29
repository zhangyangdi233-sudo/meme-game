shader_type spatial;
// The piece with the word on it. Left of `front` it still is part of the page and lies in it; right of it, it bends from
// the tear to the fingers. Once it is off (`loose`) it hangs from them.
render_mode cull_disabled, specular_disabled;
#include "res://shaders/words_torn.gdshaderinc"
#include "res://shaders/words_leaf.gdshaderinc"
#include "res://shaders/words_paperlight.gdshaderinc"
uniform sampler2D print : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 stock : source_color = vec4(0.78, 0.74, 0.62, 1.0);
uniform vec4 area = vec4(0.0, 0.0, 100.0, 60.0); // the corner of the mesh on the page, and its size
uniform float front = 0.0;
uniform vec2 pinched = vec2(0.0);     // where on the page the fingers hold it
uniform vec3 held = vec3(0.0);        // where that is now
uniform vec3 along = vec3(1.0, 0.0, 0.0);
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform float loose = 0.0;
uniform float curl = 0.0;
uniform vec3 trail = vec3(0.0);
uniform float gone = 0.0;
uniform float grows = 1.0;
varying vec2 at;

vec3 stand(vec2 p) {
	vec3 lies = leaf(vec2(min(p.x, front), p.y));
	vec3 out_ = normalize(cross(along, up));
	vec3 bent = lies;
	if (p.x > front) {
		float whole = max((pinched.x - front) * unit, 0.0005);
		float s = (p.x - front) * unit / whole;
		vec3 flat_ = normalize(leaf(vec2(front, p.y)) - leaf(vec2(front - 8.0, p.y)));
		vec3 rise = leaf_out(vec2(front, p.y));
		vec3 end_ = held - up * (p.y - pinched.y) * unit;
		vec3 b1 = lies + normalize(flat_ * 0.7 + rise * 0.7) * whole * 0.40;
		vec3 b2 = end_ - along * whole * 0.34;
		if (s <= 1.0) {
			float k = 1.0 - s;
			bent = lies * k * k * k + b1 * 3.0 * k * k * s + b2 * 3.0 * k * s * s + end_ * s * s * s;
		} else {
			bent = end_ + normalize(end_ - b2) * (s - 1.0) * whole;
		}
	}
	vec2 from = (p - pinched) * unit * grows;
	float far = clamp(-from.x / max(area.z * unit, 0.001), 0.0, 1.2);
	vec3 free = held + along * from.x - up * from.y + out_ * (curl * far * far + 0.0022 * sin(p.y * 0.09 + 2.0) * far) + trail * far * far;
	return mix(bent, free, loose);
}

void vertex() {
	at = area.xy + UV * area.zw;
	vec3 here = stand(at);
	vec3 across = stand(at + vec2(3.0, 0.0)) - stand(at - vec2(3.0, 0.0));
	vec3 high = stand(at - vec2(0.0, 3.0)) - stand(at + vec2(0.0, 3.0));
	VERTEX = here;
	NORMAL = normalize(cross(across, high));
	TANGENT = normalize(across);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	float d = torn_edge(at);
	if (d > 0.0 || gone > 0.5) discard;
	vec4 ink = texture(print, at / page);
	if (ink.a < 0.5) discard;
	vec3 colour = ink.rgb;
	vec2 slope = paper_slope(at);
	bool off = at.x > front || loose > 0.0;
	float bare = 0.55 * torn_core(at + 300.0);
	if (off && -d < bare) {
		colour = core * (0.92 + 0.14 * grain(at * 0.8 + 3.0));
		slope += normalize(at - piece.xy + 0.001) * 0.42 * (1.0 + d / bare);
	}
	if (!FRONT_FACING) {
		vec4 behind = texture(print, vec2(1.0 - at.x / page.x, at.y / page.y));
		colour = mix(stock.rgb * 0.98, behind.rgb, 0.45);
	}
	ALBEDO = colour;
	ROUGHNESS = 0.95;
	NORMAL = normalize(NORMAL - TANGENT * slope.x * (FRONT_FACING ? 1.0 : -1.0) + BINORMAL * slope.y * (FRONT_FACING ? 1.0 : -1.0));
}
