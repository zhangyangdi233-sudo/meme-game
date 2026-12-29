#[compute]
#version 450

// Reads single texels out of the pages of a layered picture, to see whether they hold what was sent (scripts/world/upload_guard.gd).

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2DArray pages;
// x, y and page of each.
layout(set = 0, binding = 1, std430) restrict readonly buffer Spots {
	ivec4 at[];
} spots;
layout(set = 0, binding = 2, std430) restrict writeonly buffer Held {
	vec4 texel[];
} held;

layout(push_constant, std430) uniform Params {
	int count;
	int unused_a;
	int unused_b;
	int unused_c;
} params;

void main() {
	int index = int(gl_GlobalInvocationID.x);
	if (index < params.count) {
		held.texel[index] = texelFetch(pages, spots.at[index].xyz, 0);
	}
}
