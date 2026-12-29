shader_type canvas_item;
// The security camera's faults, over the picture `elevator_ride_develop.gdshader` has laid in the same canvas (`seen`):
// its few lines, its barrel, its pale colours and its smeared glow, grain, torn lines, night vision and the black. What is
// on its lens lies over it: the hand's print. The eyes are no part of what it takes: they alone are red, and sharper.
render_mode unshaded, blend_disabled;

#include "res://shaders/elevator_ride_print.gdshaderinc"

uniform sampler2D eyes : hint_default_black, repeat_disable, filter_linear;
uniform vec2 picture_size = vec2(1200.0, 900.0);
uniform vec2 canvas_size = vec2(1200.0, 1542.0);
uniform vec2 half_from = vec2(300.0, 1092.0);
uniform bool has_eyes = false;
// The number of the picture, small.
uniform float frame = 0.0;
uniform float black = 0.0;
uniform float glitch = 0.0;
uniform float gain = 1.0;
uniform float night = 0.0;

const float LINES = 300.0;
// Night vision: how much of the low light it loses, how bright it is, how hard (more: the dark is darker), how much of the
// grain is left.
const vec4 NIGHT = vec4(0.046, 0.63, 1.38, 0.64);

float random(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

// The picture at `at` (0 to 1, y down), `lod` levels blurred as if it were 760 lines high.
vec3 picture(vec2 at, float lod) {
	vec2 pixel = clamp(at * picture_size, vec2(0.5), picture_size - 0.5);
	return blurred(pixel / canvas_size, lod + log2(picture_size.y / 760.0));
}

// What lies at half size below it.
vec3 half_part(vec2 at, float lod) {
	return blurred((half_from + at * picture_size * 0.5) / canvas_size, lod - 1.0 + log2(picture_size.y / 760.0));
}

// Blue goes with red and green in the eyes' own colours, and is not kept.
vec3 eyes_light(vec2 red_green) {
	return vec3(red_green, dot(red_green, vec2(0.03236, 0.99923)));
}

// One of the camera's own points: what falls on it, so that no fine pattern slips between two of them.
vec3 pick(vec2 at) {
	float lod = 1.1 + half_part(at, 4.0).b * 3.9;
	vec2 off = vec2(0.25 / LINES * 0.75, 0.25 / LINES);
	return (picture(at + off, lod) + picture(at - off, lod) + picture(at + vec2(off.x, -off.y), lod) + picture(at + vec2(-off.x, off.y), lod)) * 0.25;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	vec2 q = through_lens(p);
	float band = floor((q.y * 0.5 + 0.5) * 54.0);
	float chance = random(vec2(band, frame));
	q.x += glitch * step(1.0 - glitch * 0.35, chance) * (random(vec2(band + 7.0, frame)) - 0.5) * 0.34;
	q.x += 0.0011 * (random(vec2(floor(q.y * 150.0), frame)) - 0.5);
	vec2 at = vec2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5);

	// The camera has no more lines than LINES: what lies between them is a soft step from one to the next.
	vec2 lines = vec2(LINES * 4.0 / 3.0, LINES);
	vec2 cell = at * lines - 0.5;
	vec2 corner = floor(cell);
	vec2 between = cell - corner;
	between = between * between * (3.0 - 2.0 * between);
	vec3 color = mix(
			mix(pick((corner + vec2(0.5, 0.5)) / lines), pick((corner + vec2(1.5, 0.5)) / lines), between.x),
			mix(pick((corner + vec2(0.5, 1.5)) / lines), pick((corner + vec2(1.5, 1.5)) / lines), between.x), between.y);

	float marked = 0.0;
	if (print_strength > 0.0) {
		float bare = 1.0 - smoothstep(0.0, 0.10, half_part(at, 4.0).b);
		vec4 through = with_print(color, vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0), at * picture_size / canvas_size, picture_size.y, 1.0, true);
		color = mix(color, through.rgb, bare);
		marked = through.a * bare;
	}

	vec3 beside = picture(at + vec2(0.0022, 0.0), 3.2) * (1.0 - marked * 0.55);
	float grey = dot(color, GREY);
	vec3 v = vec3(grey) + (beside - dot(beside, GREY)) * 0.74 * (1.0 - night);
	v += max(picture(at, 5.0) - 0.42, 0.0) * 0.34;
	v *= vec3(0.965, 1.02, 0.93);
	v = pow(max(v, 0.0), vec3(0.94)) * 0.95 + vec3(0.030, 0.036, 0.034);
	v = mix(v, pow(max(v - NIGHT.x, 0.0) * NIGHT.y, vec3(NIGHT.z)), night);
	if (has_eyes) {
		float rim = 1.0 - smoothstep(0.955, 1.0, max(abs(q.x), abs(q.y)));
		vec3 eye = texture(eyes, at).rgb * rim;
		vec3 glow = eyes_light(half_part(at, 3.4).rg) * 0.75 + eyes_light(half_part(at, 5.6).rg) * 0.95;
		v = v * (1.0 - eye.b * 0.92) + eyes_light(eye.rg) * 1.42 + glow * (1.0 - 0.85 * eye.b);
	}
	float grain = random(floor(q * lines * 0.5) + frame * 1.7) - 0.5;
	float line_grain = random(vec2(floor(q.y * LINES * 0.5), frame * 3.1)) - 0.5;
	v += (grain * (0.105 - 0.05 * grey) + line_grain * 0.020) * mix(1.0, NIGHT.w, night);
	v += 0.020 * sin(q.y * 5.0 + frame * 0.21);
	v *= 1.0 - 0.34 * off_middle(p) * 1.2;
	v *= 0.985 + 0.015 * sin((q.y * 0.5 + 0.5) * LINES * PI);
	v *= 1.10 * gain;
	vec3 nothing = vec3(0.010) + 0.018 * (random(floor(q * lines * 0.25) + frame) - 0.35);
	COLOR = vec4(clamp(mix(v, max(nothing, 0.0), black), 0.0, 1.0), 1.0);
}
