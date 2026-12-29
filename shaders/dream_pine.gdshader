shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley, alpha_to_coverage;

// The conifers' needles and twigs, on cards. The trunks are `dream_bark`: solid, with nothing cut out of them.

#include "res://shaders/dream_tree.gdshaderinc"

varying float open_to_light;
varying float shade;

void vertex() {
	float own;
	VERTEX = swung(VERTEX, MODEL_MATRIX[3].xyz, COLOR, own);
	open_to_light = COLOR.b;
	shade = mix(0.72, 1.18, own);
}

void fragment() {
	vec4 base = texture(base_map, UV);
	ALBEDO = base.rgb * shade * mix(0.45, 1.0, open_to_light) * vec3(1.25, 1.10, 1.05);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	AO = mix(0.3, 1.0, open_to_light);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = ALBEDO * crown * max(dot(up, vec3(0.40, 0.72, -0.56)), 0.0) * 0.32 * open_to_light;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	BACKLIGHT = base.rgb * 0.25;
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = 0.30;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(base_map, 0));
}
