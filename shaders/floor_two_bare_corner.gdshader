shader_type spatial;
// A wall behind one of the three monkeys once it has been taken along: its shadow is baked into the wall's light, and here that light is
// raised again by as much as the shadow took. What is on the wall stays as it is. `raised` was measured in every look, see
// `source_assets/floor_two_models/bare_corners.py`: a row for each look, a column for each wall (two to a monkey).
render_mode unshaded, blend_mul, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/floor_two_looks.gdshaderinc"
uniform sampler2D raised : filter_linear, repeat_disable, hint_default_black;
uniform int wall = 0;
const float MANY = 6.0;
const float FINE = 64.0;
const float MOST = 8.0;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int look = look_there(place, CAMERA_POSITION_WORLD);
	vec3 more = texture(raised, (vec2(float(wall), float(look)) + clamp(UV, vec2(0.5 / FINE), vec2(1.0 - 0.5 / FINE))) / MANY).rgb;
	ALBEDO = 1.0 + MOST * more * more;
}
