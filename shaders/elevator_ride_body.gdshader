shader_type spatial;
// EMIDA in the car: the website's green low poly model under the ceiling lamp. The same shader draws the sleeve behind
// the hand on the lens (`before_lens`), which lies no nearer than the lens's glass.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/elevator_ride.gdshaderinc"

uniform mat4 to_car = mat4(1.0);
uniform sampler2D skin : source_color, hint_default_white, filter_nearest_mipmap, repeat_enable;
uniform float light = 1.0;
uniform bool before_lens = false;
// The glass as a plane in the car's space.
uniform vec4 glass = vec4(0.0, 0.0, 0.0, 1.0);

varying vec3 place;
varying vec3 facing;

void vertex() {
	mat4 in_car = to_car * MODEL_MATRIX;
	place = (in_car * vec4(VERTEX, 1.0)).xyz;
	if (before_lens) {
		place -= glass.xyz * max(dot(place, glass.xyz) - glass.w, 0.0);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * inverse(to_car) * vec4(place, 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
	facing = mat3(in_car) * NORMAL;
}

void fragment() {
	// His texture is made of small flat squares: any smaller and they run into each other. (How small it is drawn is worked
	// out here, because the Compatibility renderer has no `textureQueryLod`.)
	vec2 on_skin = UV * vec2(textureSize(skin, 0));
	vec2 aside = dFdx(on_skin);
	vec2 below = dFdy(on_skin);
	float smaller = 0.5 * log2(max(max(dot(aside, aside), dot(below, below)), 0.000001));
	vec3 color = textureLod(skin, UV, clamp(smaller, 0.0, 2.0)).rgb * COLOR.rgb * HIS_COLOURS;
	vec3 normal = normalize(facing);
	if (!FRONT_FACING) {
		normal = -normal;
		color *= INSIDE_OUT;
	}
	vec3 seen = color * lamplight(place, normal) * light;
	if ((CAMERA_VISIBLE_LAYERS & EYES_LAYER) != 0u) {
		seen = vec3(0.0);
	} else if (before_lens) {
		seen = taken(seen) + vec3(OF_SLEEVE, 0.0, 0.0);
	}
	ALBEDO = seen;
}
