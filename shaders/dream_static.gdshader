shader_type spatial;
render_mode unshaded;

// The drifting television's screen: an empty channel.

#include "res://shaders/dream_common.gdshaderinc"

uniform float energy = 0.5;

void fragment() {
	vec2 cell = floor(UV * vec2(220.0, 160.0));
	float tick = mod(floor(clock * 24.0), 211.0);
	float snow = hash12(cell + tick * vec2(17.0, 29.0));
	float band = 0.75 + 0.35 * smoothstep(0.35, 0.0, abs(fract(UV.y - clock * 0.23) - 0.5));
	ALBEDO = vec3(0.62, 0.78, 0.86) * snow * snow * band * energy;
}
