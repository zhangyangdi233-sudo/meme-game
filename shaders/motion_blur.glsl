#[compute]
#version 450

// The blur a moving camera leaves while its shutter is open (scripts/world/motion_blur.gd). Every point of the picture is
// put back where the camera saw it a frame ago, from how far away it is, so a turn smears the whole view alike and a step
// forward smears what is near more than what is far. Works on the light itself, before the lens's glow and tone mapping.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2D source;
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(rgba16f, set = 0, binding = 2) uniform restrict writeonly image2D target;

layout(push_constant, std430) uniform Params {
	// This view's space to the last one's, by rows.
	vec4 row_x;
	vec4 row_y;
	vec4 row_z;
	// Half the view's width and height at one metre, and the two numbers the projection makes depth from distance with.
	vec4 lens;
	// The shutter's share of a frame, the longest streak (of the picture's height), a number that changes every frame,
	// 1 to only copy or -1 to sample as densely as a long streak needs.
	vec4 more;
} params;

const int TAPS = 15;
// A bright point drawn out over many pixels falls apart into dots when the samples lie further apart than it is wide.
const ivec2 FINE_TAPS = ivec2(10, 44);
const float FINE_STEP = 2.0;

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = textureSize(source, 0);
	if (any(greaterThanEqual(at, size))) {
		return;
	}
	vec4 here = texelFetch(source, at, 0);
	if (params.more.w > 0.5) {
		imageStore(target, at, here);
		return;
	}
	vec2 uv = (vec2(at) + 0.5) / vec2(size);
	// The depth buffer holds w / distance - z: 1 close to the eye, 0 far off.
	float away = params.lens.w / max(texelFetch(depth, at, 0).r + params.lens.z, 0.000001);
	vec2 on_glass = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	vec4 place = vec4(on_glass * params.lens.xy * away, -away, 1.0);
	vec3 was = vec3(dot(params.row_x, place), dot(params.row_y, place), dot(params.row_z, place));
	vec2 then = was.xy / max(-was.z, 0.02) / params.lens.xy;
	vec2 streak = (uv - vec2(then.x * 0.5 + 0.5, 0.5 - then.y * 0.5)) * params.more.x;
	float aspect = float(size.x) / float(size.y);
	float reach = length(vec2(streak.x * aspect, streak.y));
	if (reach * float(size.y) < 0.75) {
		imageStore(target, at, here);
		return;
	}
	streak *= min(1.0, params.more.y / reach);
	int taps = params.more.w > -0.5 ? TAPS : clamp(int(min(reach, params.more.y) * float(size.y) / FINE_STEP), FINE_TAPS.x, FINE_TAPS.y);
	// Each pixel starts a little off its neighbours: fifteen taps look like many.
	float jitter = fract(52.9829189 * fract(dot(vec2(at) + params.more.z * 5.588238, vec2(0.06711056, 0.00583715)))) - 0.5;
	vec3 sum = vec3(0.0);
	for (int index = 0; index < taps; index++) {
		float share = (float(index) + 0.5 + jitter) / float(taps) - 0.5;
		sum += textureLod(source, clamp(uv + streak * share, vec2(0.0), vec2(1.0)), 0.0).rgb;
	}
	imageStore(target, at, vec4(sum / float(taps), here.a));
}
