shader_type canvas_item;
// The security camera's picture before its own faults: the car's light through the camera's curve. The canvas is taller
// than the picture (`picture_size`): below it, from `half_from` on, lies at half its size what has to be seen blurred
// besides it: the eyes' light (r, g) and how far out of focus each place is (b). Both reach a little past their own edges,
// so that nothing foreign bleeds in where they are blurred. `elevator_ride_camera.gdshader` makes the final picture of it.
render_mode unshaded, blend_disabled;

#include "res://shaders/elevator_ride.gdshaderinc"

uniform sampler2D raw : hint_default_black, repeat_disable, filter_nearest;
uniform sampler2D eyes : hint_default_black, repeat_disable, filter_linear;
uniform vec2 picture_size = vec2(1200.0, 900.0);
// Where the half-size part begins (x, y), in the canvas's pixels.
uniform vec2 half_from = vec2(300.0, 1092.0);
// The hand lies before the lens, this far out of focus, and the sleeve behind it more so. Without it nothing is.
uniform bool has_hand = false;
uniform float hand_blur = 0.0;
uniform bool has_eyes = false;

// The car's air is a little dull: about 1.7 m of it lie before the lens.
const vec3 AIR = vec3(0.004, 0.0035, 0.003);
const float CLEAR = 0.957;

float out_of_focus(float red) {
	return red >= OF_SLEEVE ? min(1.0, hand_blur + 0.12) : (red >= OF_HAND ? hand_blur : 0.0);
}

void fragment() {
	vec2 pixel = FRAGCOORD.xy;
	if (pixel.y < half_from.y - (half_from.y - picture_size.y) * 0.5) {
		vec3 light = texelFetch(raw, ivec2(clamp(pixel, vec2(0.0), picture_size - 1.0)), 0).rgb;
		if (has_hand && light.r >= OF_HAND) {
			light.r -= light.r >= OF_SLEEVE ? OF_SLEEVE : OF_HAND;
			COLOR = vec4(light, 1.0);
		} else {
			COLOR = vec4(taken(mix(AIR, light, CLEAR)), 1.0);
		}
	} else {
		vec2 at = clamp((pixel - half_from) * 2.0, vec2(1.0), picture_size - 1.0);
		vec3 kept = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 corner = at + vec2(float(i & 1), float(i >> 1)) - 0.5;
			if (has_hand) {
				kept.b += out_of_focus(texelFetch(raw, ivec2(clamp(corner, vec2(0.0), picture_size - 1.0)), 0).r) * 0.25;
			}
			if (has_eyes) {
				kept.rg += texture(eyes, corner / picture_size).rg * 0.25;
			}
		}
		COLOR = vec4(kept, 1.0);
	}
}
