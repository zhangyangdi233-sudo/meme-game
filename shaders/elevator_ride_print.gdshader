shader_type canvas_item;
// The print the hand left on the camera, still before the eyes on floor two: first as blurred as the camera had it, then
// in focus, then it dries from its edges, the fingertips last. Lies over the view, under the game's picture filter.
render_mode unshaded, blend_disabled;

#include "res://shaders/elevator_ride_print.gdshaderinc"

// That filter bows the view (shaders/vhs_screen.gdshader, whose numbers these are), fully, or not at all under a free
// pointer. The print stands where it stood on the camera all the same: it is drawn where the filter will take it from.
uniform float lens_barrel = 0.09;
uniform float lens_edge = 0.085;
uniform float lens_bow = 0.0;

// Where the filter shows what is drawn at `at` (the middle is 0, 0 and the upper right corner 1, 1) of a screen `wide`
// times as wide as high.
vec2 shown_from(vec2 at, float wide) {
	float barrel = lens_barrel * lens_bow;
	float edge = lens_edge * lens_bow;
	float whole = 1.0 + barrel + edge;
	float drawn = length(vec2(at.x * wide, at.y)) / length(vec2(wide, 1.0));
	float shown = drawn;
	for (int i = 0; i < 4; i++) {
		float square = shown * shown;
		shown -= (shown * (1.0 + square * (barrel + square * edge)) - drawn * whole) / (1.0 + square * (3.0 * barrel + 5.0 * edge * square));
	}
	return at * (drawn > 0.0001 ? shown / drawn : whole);
}

void fragment() {
	// The pane is as large as the camera's picture was, in the middle of the view.
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 share = wide >= 4.0 / 3.0 ? vec2(4.0 / 3.0 / wide, 1.0) : vec2(1.0, wide * 0.75);
	vec2 pane = shown_from(vec2(SCREEN_UV.x * 2.0 - 1.0, 1.0 - SCREEN_UV.y * 2.0), wide) / share;
	vec3 color = textureLod(seen, SCREEN_UV, 0.0).rgb;
	COLOR = vec4(with_print(color, pane, SCREEN_UV, share.y / SCREEN_PIXEL_SIZE.y, share.y, false).rgb, 1.0);
}
