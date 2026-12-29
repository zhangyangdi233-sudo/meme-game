shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;
// Drops of the spring. An instance's place is where its drop left the water, the first column of its basis its velocity; INSTANCE_CUSTOM: when it left,
// how long it flies, its radius, and whether it belongs to the beats that go round (1) or to the outbreak (0).
#include "church_light.gdshaderinc"
#include "church_wells.gdshaderinc"

uniform bool mound = false;
uniform float between = 0.0;
uniform float seconds = 0.0;
uniform float pulse = 0.0;
uniform float loop_seconds = 1.75;
uniform float loop_from = 2.0;
uniform vec3 daylight = vec3(0.0125, 0.0120, 0.0112);

const float SHUTTER = 0.012;

void vertex() {
	float age = seconds - INSTANCE_CUSTOM.x;
	if (INSTANCE_CUSTOM.w > 0.5 && age > 0.0) {
		age = mod(age, loop_seconds);
	}
	vec3 start = MODEL_MATRIX[0].xyz;
	vec3 at = MODEL_MATRIX[3].xyz + start * age + vec3(0.0, -4.905, 0.0) * age * age;
	vec3 fast = start + vec3(0.0, -9.81, 0.0) * age;
	float alive = step(0.0, age) * step(age, INSTANCE_CUSTOM.y);
	alive *= smoothstep(0.35, 1.3, distance(at, CAMERA_POSITION_WORLD));				// none is seen as large as a hand
	vec3 ball = VERTEX * INSTANCE_CUSTOM.z * alive;
	vec3 along = normalize(fast + vec3(0.0, 1e-4, 0.0));
	vec3 out_ = normalize(VERTEX);
	ball += along * dot(out_, along) * length(fast) * SHUTTER * 0.5 * alive;			// drawn out as a camera sees it
	w_at = at + ball;
	NORMAL = normalize((VIEW_MATRIX * vec4(out_, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w_at, 1.0);
}

void fragment() {
	if (w_at.y < water_y || drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - w_at);
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float mirrored = (0.02 + 0.98 * pow(1.0 - facing, 5.0)) * (CAMERA_POSITION_WORLD.y < water_y ? 0.2 : 1.0);			// seen in the water it must not glitter
	vec3 seen = vec3(0.21, 0.012, 0.008) * daylight * (0.6 + 0.6 * n.y) + sky_in(w_at, reflect(-v, n), 0.25) * mirrored;
	ALBEDO = seen * lit * film;
}
