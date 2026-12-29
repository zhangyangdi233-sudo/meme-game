shader_type spatial;
render_mode world_vertex_coords, diffuse_burley;

// The conifers' trunks.

#include "res://shaders/dream_tree.gdshaderinc"

varying float open_to_light;
varying float shade;

void vertex() {
	float own;
	VERTEX = swung(VERTEX, MODEL_MATRIX[3].xyz, COLOR, own);
	open_to_light = COLOR.b;
	shade = mix(0.85, 1.25, own);
}

void fragment() {
	ALBEDO = texture(base_map, UV).rgb * shade * 1.9;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	AO = mix(0.45, 1.0, open_to_light);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = ALBEDO * crown * (0.35 + 0.65 * max(dot(up, vec3(0.5, 0.3, 0.8)), 0.0)) * 0.30;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.2;
}
