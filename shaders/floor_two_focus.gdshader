shader_type canvas_item;
// Leads the eye to one part of the picture: what lies round it grows darker, greyer and a little out of focus, the more
// the further off. Over the whole screen, after the picture and before everything that is written on it.
render_mode unshaded, blend_disabled;

uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// The part that stays as it is: its corners in screen heights, clockwise from the upper left one.
uniform vec2 corners[4];
// The screen's width over its height.
uniform float aspect = 1.7778;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// Over so many screen heights it comes to its full strength.
uniform float softly = 0.42;

const float DARKER = 0.62;
const float GREYER = 0.55;
const float BLURRED = 2.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// How far outside the four corners a place lies; below zero within them.
float outside(vec2 at) {
	float nearest = dot(at - corners[0], at - corners[0]);
	float side = 1.0;
	int j = 3;
	for (int i = 0; i < 4; i++) {
		vec2 edge = corners[j] - corners[i];
		vec2 way = at - corners[i];
		vec2 off = way - edge * clamp(dot(way, edge) / max(dot(edge, edge), 0.000001), 0.0, 1.0);
		nearest = min(nearest, dot(off, off));
		bool above = at.y >= corners[i].y;
		bool below = at.y < corners[j].y;
		bool left = edge.x * way.y > edge.y * way.x;
		if ((above && below && left) || (!above && !below && !left)) {
			side = -side;
		}
		j = i;
	}
	return side * sqrt(nearest);
}

void fragment() {
	float off = outside(vec2(SCREEN_UV.x * aspect, SCREEN_UV.y));
	float much = smoothstep(0.0, softly, off) * strength;
	float level = BLURRED * much;
	// Four looks beside each other hide the steps of the smaller pictures.
	vec2 beside = SCREEN_PIXEL_SIZE * exp2(level) * 0.5 * step(0.01, level);
	vec3 shown = (textureLod(seen, SCREEN_UV + beside * vec2(-1.0, -0.4), level).rgb
		+ textureLod(seen, SCREEN_UV + beside * vec2(0.4, -1.0), level).rgb
		+ textureLod(seen, SCREEN_UV + beside * vec2(1.0, 0.4), level).rgb
		+ textureLod(seen, SCREEN_UV + beside * vec2(-0.4, 1.0), level).rgb) * 0.25;
	shown = mix(shown, vec3(dot(shown, vec3(0.2126, 0.7152, 0.0722))), GREYER * much) * (1.0 - DARKER * much);
	// Dark slopes would show their steps.
	COLOR = vec4(shown + (hash(FRAGCOORD.xy) - 0.5) / 255.0 * step(0.001, much), 1.0);
}
