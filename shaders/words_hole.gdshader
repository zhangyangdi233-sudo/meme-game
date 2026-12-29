shader_type canvas_item;
// A hole a word left in a page, for good: printed into the page itself. Round it the white core of the paper.
render_mode blend_disabled, unshaded;
#include "res://shaders/words_torn.gdshaderinc"
uniform vec3 core : source_color = vec3(0.93, 0.91, 0.85);
uniform vec4 area = vec4(0.0, 0.0, 100.0, 60.0);

void fragment() {
	vec2 at = area.xy + UV * area.zw;
	float d = torn_edge(at);
	if (d > torn_core(at)) discard;
	COLOR = d < 0.0 ? vec4(0.0) : vec4(core * (0.88 + 0.18 * torn_noise(at * 0.8 + 3.0)) * (0.80 + 0.20 * smoothstep(0.0, 3.0, d)), 1.0);
}
