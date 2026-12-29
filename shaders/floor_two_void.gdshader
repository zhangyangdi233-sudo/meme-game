shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Where a piece of a corridor is missing there is nothing: the dark, and whatever air the look one sees it in has.
#include "res://shaders/floor_two_looks.gdshaderinc"

uniform vec3 for_eye = vec3(0.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if ((((int(cut + 0.5) & 63) >> look_there(world, INV_VIEW_MATRIX[3].xyz)) & 1) == 0) {
		discard;
	}
	vec3 seen = vec3(0.0);
	if (looks_on > 0.5) {
		float lets_past;
		look_through(world, INV_VIEW_MATRIX[3].xyz, seen, lets_past);
	}
	ALBEDO = seen * 0.25 * (for_eye.x > 0.0 ? for_eye * 0.5 : vec3(1.0));
}
