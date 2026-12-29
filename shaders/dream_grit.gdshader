shader_type spatial;
render_mode world_vertex_coords, diffuse_burley;

// Crumbs of plaster and small stones that hang in the first room, each turning about itself, and draw back from whoever
// walks through them. INSTANCE_CUSTOM is (phase, pace, tone, -).

#include "res://shaders/dream_common.gdshaderinc"

uniform sampler2D grain_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 walker = vec3(0.0);

varying float tone;
varying vec3 place;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - root;
	mat3 turned = spun(vec3(own.x * 6.28 + clock * 0.21 * own.y, own.x * 17.0 + clock * 0.16 * own.y, own.x * 41.0 - clock * 0.12 * own.y));
	float come = clamp((gathered - max(gather_from - root.z, 0.0) * 0.62 - 1.2 - own.x * 2.0) / 3.6, 0.0, 1.0);
	float left = pow(1.0 - come, 3.0);
	vec3 at = root;
	at += vec3(sin(clock * 0.23 + own.x * 23.0) * 0.05, sin(clock * 0.31 + own.x * 37.0) * 0.07, cos(clock * 0.19 + own.x * 29.0) * 0.05);
	at += vec3(sign(root.x) * 3.0, 1.5 - own.x * 4.0, 2.0) * left;
	vec3 off = at - (walker + vec3(0.0, 1.0, 0.0));
	off.y *= 0.5;
	at += normalize(off + vec3(0.001)) * smoothstep(1.0, 0.1, length(off)) * 0.45;
	place = local * 9.0 + own.x * 5.0;
	VERTEX = at + turned * local * step(0.001, come);
	NORMAL = turned * NORMAL;
	tone = mix(0.45, 1.0, own.z);
}

void fragment() {
	vec3 grain = texture(grain_map, place.xy + place.z).rgb;
	ALBEDO = grain * vec3(2.2, 2.1, 1.9) * tone;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
