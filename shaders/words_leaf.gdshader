shader_type spatial;
// The page itself, with the word that is just being torn out of it (`word_reading.gd`).
render_mode cull_disabled, specular_disabled;
#include "res://shaders/words_torn.gdshaderinc"
#include "res://shaders/words_leaf.gdshaderinc"
#include "res://shaders/words_paperlight.gdshaderinc"
uniform sampler2D print : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 stock : source_color = vec4(0.78, 0.74, 0.62, 1.0);
uniform float open = 0.0;      // 1: the piece is another sheet now
uniform float front = 0.0;     // right of here (page pixels) it is torn
uniform vec4 looked = vec4(0.0);
uniform float looking = 0.0;
uniform float deckle = 0.0;
uniform sampler2D before : source_color, filter_linear_mipmap, repeat_disable;
uniform float half_before = 0.0; // a leaf is going over: -1 the left half still shows what it did before, 1 the right one
uniform float beneath = 0.0;   // 1: the leaf under this one, seen through its holes
varying vec2 at;

void vertex() {
	at = UV * page;
	VERTEX = leaf(at);
	NORMAL = leaf_out(at);
	TANGENT = normalize(leaf(at + vec2(4.0, 0.0)) - leaf(at - vec2(4.0, 0.0)));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	// What stands on the next leaf nobody reads: the same print from elsewhere, holes and all closed.
	vec4 ink = beneath > 0.5 ? texture(print, vec2(fract(UV.x + 0.5), 1.0 - fract(UV.y * 0.94 + 0.31))) : texture(print, UV);
	if (beneath > 0.5) ink = vec4(ink.a > 0.5 ? ink.rgb * 0.94 : stock.rgb * 0.94, 1.0);
	if (half_before != 0.0 && (at.x - page.x * 0.5) * half_before > 0.0) ink = texture(before, UV);
	vec2 rim = min(at, page - at);
	float edge = min(rim.x, rim.y);
	if (ink.a < 0.5 || edge < deckle * 5.0 * grain(at * 0.09 + 80.0)) discard;
	vec3 colour = ink.rgb;
	vec2 slope = paper_slope(at);
	// Along the folds the ink has rubbed off.
	if (fold == 1 || fold == 2) {
		vec2 off = fold == 1 ? abs(at - page * 0.5) : vec2(1e3, min(abs(at.y - page.y / 3.0), abs(at.y - page.y * 2.0 / 3.0)));
		float line = min(off.x, off.y);
		float worn = exp(-line * line / 7.0) * smoothstep(0.25, 0.7, grain(at * 0.11 + 9.0));
		colour = mix(colour, core * 0.94, worn * 0.72);
		slope += (off.x < off.y ? vec2(sign(at.x - page.x * 0.5), 0.0) : vec2(0.0, sign(at.y - page.y * 0.5))) * exp(-line / 3.0) * 0.30;
	}
	colour = mix(colour, core, 0.5 * (1.0 - smoothstep(0.0, 2.2, edge)));
	if (open > 0.5) {
		float d = torn_edge(at);
		if (d < 0.0) discard;
		float bare = torn_core(at);
		if (at.x > front - 4.0 && d < bare) {
			colour = core * (0.90 + 0.16 * grain(at * 0.8 + 3.0));
			slope += normalize(at - piece.xy + 0.001) * -0.42 * (1.0 - d / bare);
		}
	}
	if (looking > 0.0) {
		vec2 q = abs(at - looked.xy) - looked.zw;
		float in_it = 1.0 - smoothstep(-6.0, 12.0, max(q.x, q.y));
		colour *= 1.0 + 0.17 * looking * in_it;
	}
	if (!FRONT_FACING) {
		colour = mix(stock.rgb, colour, 0.12);
	}
	ALBEDO = colour;
	ROUGHNESS = 0.95;
	NORMAL = normalize(NORMAL - TANGENT * slope.x * (FRONT_FACING ? 1.0 : -1.0) + BINORMAL * slope.y * (FRONT_FACING ? 1.0 : -1.0));
}
