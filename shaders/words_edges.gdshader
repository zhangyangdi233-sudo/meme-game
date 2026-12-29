shader_type canvas_item;
// The picture closes in from its edges, as it does when one holds one's breath to hear something.
uniform float closing : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 at = (UV - 0.5) * vec2(1.78, 1.0);
	float out_there = length(at * vec2(0.86, 1.0));
	float dark = smoothstep(0.72 - 0.38 * closing, 1.12 - 0.24 * closing, out_there + 0.012 * sin(TIME * 1.1) * closing);
	COLOR = vec4(0.004, 0.004, 0.006, dark * closing * 0.95);
}
