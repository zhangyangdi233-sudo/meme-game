#[compute]
#version 450

// The edges of a picture with lamps before the dark (scripts/world/smooth_edges.gd). The engine takes the plain mean of the light in a pixel's samples:
// where one of four lies on a lamp, a quarter of that light is still far beyond white, so a slanting edge comes out in hard steps and a thin bright line in
// dashes. Here each sample counts as much as the camera will show of it, which is the mean of the finished picture instead of the light.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2DMS samples;
layout(rgba16f, set = 0, binding = 1) uniform restrict writeonly image2D target;
// BodyLens's meter: the exposure of the picture before this one in stops, and three numbers of its own.
layout(set = 0, binding = 2, std430) restrict readonly buffer Sensor {
	float ev;
	float aim;
	float started;
	float level;
} sensor;

layout(push_constant, std430) uniform Params {
	// How many samples a pixel has, and how early the camera's curve bends towards white.
	float count;
	float shoulder;
	float unused_a;
	float unused_b;
} params;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, textureSize(samples)))) {
		return;
	}
	vec4 first = texelFetch(samples, at, 0);
	float bends = exp2(sensor.ev) * params.shoulder;
	vec4 sum = vec4(0.0);
	float weights = 0.0;
	bool alike = true;
	for (int index = 0; index < int(params.count); index++) {
		vec4 light = index == 0 ? first : texelFetch(samples, at, index);
		alike = alike && light == first;
		float weight = 1.0 / (1.0 + max(dot(light.rgb, LUMA), 0.0) * bends);
		sum += light * weight;
		weights += weight;
	}
	// Inside a surface all samples are the same, and the engine's mean is right.
	if (!alike) {
		imageStore(target, at, sum / weights);
	}
}
