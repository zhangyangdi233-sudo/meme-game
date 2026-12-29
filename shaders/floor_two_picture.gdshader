shader_type canvas_item;
// The colours of the X-ray's frame and of what is round it while X is held. Over the whole screen, before anything else is
// drawn on it.
render_mode unshaded, blend_disabled;

uniform sampler2D outside : hint_screen_texture, repeat_disable, filter_nearest;
// How green and how bright it is round the frame and in it: the web version's numbers, on the light before its curve.
uniform vec2 tint_outside = vec2(0.0, 1.0);
uniform vec2 tint_inside = vec2(0.0, 1.0);
// The frame on the screen: its upper left corner and its size; without a size there is none.
uniform vec4 frame = vec4(0.0);

const vec3 GREEN = vec3(0.30, 1.0, 0.62);

// The picture is already on its curve: back to light, tinted, and on the curve again.
vec3 tinted(vec3 shown, vec2 tint) {
	if (tint.x <= 0.0 && tint.y == 1.0) {
		return shown;
	}
	vec3 y = pow(shown, vec3(2.2));
	vec3 light = (sqrt((1.0 - y) * (1.0 - y) + 0.48 * y) - (1.0 - y)) / 0.24;
	light = mix(light, GREEN * (dot(light, vec3(0.3, 0.6, 0.1)) * 1.5 + 0.006), tint.x) * tint.y;
	return pow(light * (1.0 + light * 0.12) / (1.0 + light), vec3(1.0 / 2.2));
}

void fragment() {
	vec2 at = SCREEN_UV - frame.xy;
	bool in_frame = all(greaterThanEqual(at, vec2(0.0))) && all(lessThan(at, frame.zw));
	COLOR = vec4(tinted(texture(outside, SCREEN_UV).rgb, in_frame ? tint_inside : tint_outside), 1.0);
}
