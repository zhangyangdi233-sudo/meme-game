// The hand's print on a pane of glass, laid over what is seen through it (`seen`): on the security camera's lens, and
// still before the eyes for a while on floor two. A film of grease blurs what lies behind it and scatters the light near
// it, so it shows before bright things and hardly before dark ones.
// Places on the pane: the middle is 0, 0 and the upper right corner 1, 1.

#include "res://shaders/elevator_ride.gdshaderinc"

uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// The print, 24 cm square. The film: ridges, the grease squeezed to their edges, and where the hand slid down in three goes.
uniform sampler2D film : hint_default_black, repeat_disable, filter_linear_mipmap;
// Its soft layers: r the mist beside the hand, g the print as a camera sees it that looks past it, b which part of it dries first.
uniform sampler2D film_soft : hint_default_black, repeat_disable, filter_linear_mipmap;
// Where the wrist lies on the glass (x, y in metres), the roll, and the size.
uniform vec4 print_place = vec4(0.0, 0.0, 0.0, 1.0);
// How strong it is; how far it has dried, or on the camera how far above its last place it still is; and how far the pane
// reaches up and down from its middle, in metres.
uniform float print_strength = 0.0;
uniform float print_dried = 0.0;
uniform float print_reach = 0.0917;
// 1 while it is still out of focus, as the camera saw it.
uniform float print_soft = 0.0;

// The smaller copies of a screen are made softer here than by plain averaging: as soft as this many levels more.
uniform float softer = 1.6;
const float FILM_TEXELS = 1536.0;
const vec3 GREY = vec3(0.3, 0.59, 0.11);

vec3 blurred(vec2 at, float lod) {
	return textureLod(seen, at, max(lod - softer, 0.0)).rgb;
}

float grease(vec2 at, float lod) {
	return textureLod(film, at, lod).r;
}

vec3 soft_layers(vec2 at, float lod) {
	return textureLod(film_soft, at, max(lod - 2.0, 0.0)).rgb;
}

// `color` is what is seen at `pane`, `at` the same place in `seen`. `lines` is how many lines high the pane is there, and
// `tall` how much of the height of `seen` it takes. Answers the colour with the print over it, and in its fourth part how
// much of the print there is.
vec4 with_print(vec3 color, vec2 pane, vec2 at, float lines, float tall, bool on_camera) {
	vec2 on_glass = through_lens(pane) * vec2(4.0 / 3.0, 1.0) * print_reach - print_place.xy;
	float across = sin(print_place.z);
	float along = cos(print_place.z);
	vec2 on_hand = vec2(on_glass.x * along + on_glass.y * across, on_glass.y * along - on_glass.x * across) / print_place.w;
	vec2 u = vec2(on_hand.x + 0.125, 0.195 - on_hand.y) / 0.24;
	if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) {
		return vec4(color, 0.0);
	}
	float lod = clamp(log2(print_reach * 2.0 / lines / print_place.w / 0.24 * FILM_TEXELS), 0.0, 5.0) + 0.35;
	float zoom = log2(lines / 900.0);
	vec3 wide = (blurred(at, 5.2 + zoom) + blurred(at, 6.6 + zoom)) * 0.5;

	// The camera is focused on the car: the print is only a faded mist, a little denser round its edge so that it reads as
	// a hand. Just after the hand has gone all of it is mist, the hollow of the palm too, which clears within a second.
	// While it still slides, the trails above the fingertips grow with it.
	vec3 milk = color;
	float misty = 0.0;
	if (on_camera || print_soft > 0.01) {
		float level = max(lod, 2.8);
		misty = soft_layers(u, level - 1.0).g;
		misty = clamp(misty + (misty - soft_layers(u, level + 2.2).g) * 0.9, 0.0, 1.0) * min(print_strength, 1.4);
		if (on_camera && print_dried > 0.0) {
			vec2 back = vec2(across, along) * print_dried * 0.55 / print_place.w;
			misty *= smoothstep(0.02, 0.09, soft_layers(u + vec2(back.x, -back.y) / 0.24, level - 1.0).g);
		}
		misty = min(1.0, misty + soft_layers(u, level - 0.6).r * max(print_strength - 1.0, 0.0) * 1.8 * float(on_camera));
		vec3 pale = mix(wide, vec3(dot(wide, GREY)), 0.55) * 0.46 + 0.52 * vec3(1.0, 0.985, 0.84);
		// His green shows through more of it.
		milk = mix(mix(color, blurred(at, 3.0 + zoom), misty * 0.6), pale, misty * (0.46 - 0.8 * clamp(color.g - color.r, 0.0, 0.22)));
		if (on_camera) {
			return vec4(milk, misty);
		}
	}

	vec2 lean_way = vec2(0.5, 0.8) * 1.2 * exp2(max(lod, 1.0)) / FILM_TEXELS;
	vec3 layers = soft_layers(u, lod);
	float left = smoothstep(print_dried - 0.34, print_dried, layers.b) * print_strength;
	float mist = max(layers.r - print_dried * 2.2, 0.0) * print_strength;
	float lean = (grease(u + lean_way, lod + 0.6) - grease(u - lean_way, lod + 0.6)) * left;
	float fat = grease(u, lod) * left;
	vec3 scattered = mix(wide, dot(wide, GREY) * vec3(1.0, 1.0, 0.93), 0.55);
	color = mix(color, blurred(at, 3.2 + zoom), min(1.0, fat * 0.55 + mist * 0.80));
	color += (1.0 - color) * (scattered * 0.80 + 0.06) * (fat + mist * 0.42) + lean * 0.34 * (scattered * 0.5 + 0.03);
	return vec4(mix(color, milk, print_soft), fat);
}
