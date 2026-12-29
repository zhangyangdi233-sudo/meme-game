shader_type canvas_item;
// The one moment in which the player's own sight goes over into the security camera's picture (scripts/world/elevator_ride_tear.gd; planner,
// 2026-12-26: 「撕裂一格（像素glitch质感）」): the screen falls into square pieces. Whole runs of them slip aside, pieces stand still in points as
// large as a fingernail, the colours come apart, and piece by piece what is shown is already the other picture.
render_mode unshaded, blend_disabled;

uniform sampler2D own : hint_screen_texture, repeat_disable, filter_nearest;
// The security camera's picture, where it lies on the screen (left, top, width, height; 0 to 1), and how much of the texture it takes.
uniform sampler2D taken : hint_default_black, repeat_disable, filter_linear;
uniform vec4 lies_at = vec4(0.125, 0.0, 0.75, 1.0);
uniform vec2 taken_share = vec2(1.0);
// How much of the screen is the other picture already, how hard it is torn (0 to 1 each), a number that changes with every step, the
// screen's width by its height, and how many of the smallest pieces its height takes.
uniform float gone = 0.0;
uniform float torn = 0.0;
uniform float step_of = 0.0;
uniform float aspect = 1.7778;
uniform float pieces = 36.0;

float chance(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 seen(vec2 at, bool other) {
	if (!other) {
		return texture(own, clamp(at, vec2(0.0005), vec2(0.9995))).rgb;
	}
	vec2 in_it = (at - lies_at.xy) / lies_at.zw;
	if (any(lessThan(in_it, vec2(0.0))) || any(greaterThan(in_it, vec2(1.0)))) {
		return vec3(0.0);
	}
	return texture(taken, in_it * taken_share).rgb;
}

void fragment() {
	vec2 grid = vec2(floor(pieces * aspect), pieces);
	vec2 at = SCREEN_UV;
	vec2 small = floor(at * grid);
	// A piece is one, two or four of the smallest ones wide: the same place belongs to the larger one if that one has been drawn.
	vec2 middle = floor(small / vec2(4.0, 2.0));
	vec2 large = floor(small / vec2(10.0, 4.0));
	float of_large = chance(large + step_of * 17.0);
	float of_middle = chance(middle + 91.0 + step_of * 11.0);
	float of_small = chance(small + 37.0 + step_of * 7.0);
	vec2 piece = of_large < 0.34 ? large * vec2(10.0, 4.0) : of_middle < 0.55 ? middle * vec2(4.0, 2.0) : small;
	float lot = of_large < 0.34 ? chance(large + 5.0 + step_of) : of_middle < 0.55 ? chance(middle + 6.0 + step_of) : of_small;

	// Whole runs of pieces slip aside; a few are torn from somewhere else.
	float row = floor(small.y / (1.0 + floor(3.0 * chance(vec2(floor(small.y / 3.0), step_of)))));
	float slips = step(chance(vec2(row, step_of + 3.0)), torn * 0.55);
	vec2 from = at;
	from.x += slips * (floor((chance(vec2(row + 9.0, step_of)) - 0.5) * 22.0) + 0.5) / grid.x;
	bool astray = lot < torn * 0.16;
	if (astray) {
		from += (floor((vec2(chance(piece + 1.0), chance(piece + 2.0)) - 0.5) * vec2(26.0, 12.0))) / grid;
	}
	// Pieces that stand in large points.
	bool coarse = chance(piece + 21.0 + step_of) < torn * 0.42;
	if (coarse) {
		vec2 points = grid * (of_large < 0.34 ? 1.0 : 3.0);
		from = (floor(from * points) + 0.5) / points;
	}
	// Those that have gone over stay gone over: only the order is by chance, not by the step.
	bool other = chance(piece + 63.0) < gone * 1.02 - 0.01;
	float apart = torn * (coarse ? 0.0065 : 0.0028) * (1.0 + 1.5 * slips);
	vec3 color = vec3(seen(from + vec2(apart, 0.0), other).r, seen(from, other).g, seen(from - vec2(apart, 0.0), other).b);
	if (coarse) {
		// Too few steps from dark to light.
		color = floor(color * 11.0 + 0.5) / 11.0;
	}
	if (astray && lot < torn * 0.035) {
		// A piece without its picture: only its brightness is left, in the wrong place of the colours.
		float grey = dot(color, vec3(0.299, 0.587, 0.114));
		color = mix(vec3(grey * 0.35, grey * 1.15 + 0.02, grey * 0.8), vec3(grey * 1.2 + 0.03, grey * 0.2, grey * 0.55), step(0.5, chance(piece + 8.0)));
	}
	COLOR = vec4(color, 1.0);
}
