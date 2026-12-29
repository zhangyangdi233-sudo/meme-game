shader_type spatial;
render_mode world_vertex_coords;

// Flat faces of the dream passage (tiles, concrete, plaster, steel), textured by where they stand when the room is whole,
// so that neighbouring pieces join up and a piece keeps its own part of the picture while it flies.

#include "res://shaders/dream_common.gdshaderinc"

uniform bool loose = false;
// The mesh is many broken pieces: CUSTOM0 is each one's middle and size, UV.x is 1 on a piece's broken rim, and CUSTOM1 is
// the way each point still goes once its piece rests, until the cracks have closed (UV.y: how much of the rim turns into
// plain wall by that).
uniform bool shards = false;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_map : filter_linear_mipmap, repeat_enable;
uniform float metres = 1.6;
uniform vec3 tint = vec3(1.0);
uniform float bump = 1.0;
// How far the picture's own blotches are smoothed away (0..1).
uniform float plain = 0.0;
uniform float wet = 0.0;
// Dirt that climbs from the floor and hangs from the ceiling.
uniform float stained = 0.5;
uniform float foot = 0.0;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
uniform float metal = 0.0;
// Pillars and walls of the great hall come up to the player by themselves (`journey`): `goes` is the middle of what a face
// belongs to (x, z) and its number.
uniform bool travels = false;
instance uniform vec3 goes = vec3(0.0);

varying vec3 place;
varying vec3 side_way;
varying vec3 up_way;
varying vec3 out_way;
varying flat int axis;
varying float broken;

void vertex() {
	vec3 n = abs(NORMAL);
	axis = n.y > 0.7 ? 1 : (n.x > n.z ? 0 : 2);
	place = VERTEX;
	broken = shards ? UV.x : 0.0;
	mat3 turned = mat3(1.0);
	float closed = shards ? closed_up(CUSTOM0.xyz, CUSTOM0.w) : 0.0;
	broken *= 1.0 - UV.y * closed;
	if (shards) {
		VERTEX += CUSTOM1.xyz * closed;
		place = VERTEX;
	}
	if (loose) {
		VERTEX = shards ? gather(VERTEX, CUSTOM0.xyz, CUSTOM0.w, turned) : gather(VERTEX, MODEL_MATRIX[3].xyz, 0.3, turned);
	}
	if (travels) {
		vec4 go = journey(goes.z);
		float high = VERTEX.y / 13.5;
		// Like something heavy and not quite hard: the top comes after the foot, runs on past it and back.
		float lean = -1.30 * go.y - 0.60 * go.z + 1.15 * swings_on(go.w, 7.5, 2.4);
		VERTEX.z = goes.y + (VERTEX.z - goes.y) * (1.0 + 0.30 * go.y) + lean * high * high;
		VERTEX.x = goes.x + (VERTEX.x - goes.x) * (1.0 - 0.07 * go.y + 0.05 * swings_on(go.w, 9.0, 3.2));
		VERTEX.y *= 1.0 + 0.03 * go.y - 0.035 * go.z - 0.045 * swings_on(go.w, 9.0, 3.2);
		VERTEX += on_the_way(vec3(goes.x, 0.0, goes.y), go, goes.z);
	}
	side_way = turned * (axis == 0 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
	up_way = turned * (axis == 1 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0));
	vec3 facing = axis == 0 ? vec3(sign(NORMAL.x), 0.0, 0.0) : (axis == 1 ? vec3(0.0, sign(NORMAL.y), 0.0) : vec3(0.0, 0.0, sign(NORMAL.z)));
	out_way = turned * (shards ? normalize(mix(NORMAL, facing, UV.y * closed)) : NORMAL);
	NORMAL = out_way;
}

void fragment() {
	vec2 at = axis == 0 ? vec2(place.z, -place.y) : (axis == 1 ? place.xz : vec2(place.x, -place.y));
	vec2 uv = at / metres;
	vec3 base = texture(base_map, uv).rgb;
	base = mix(base, textureLod(base_map, uv, 7.0).rgb, plain);
	vec3 orm = texture(orm_map, uv).rgb;
	vec3 slope = texture(normal_map, uv).xyz * 2.0 - 1.0;
	// Broad stains, so the surface never shows its repeat.
	float broad = texture(ground_map, at * 0.071 + 0.31).r;
	float fine = texture(ground_map, at * 0.43).g;
	float low = axis == 1 ? 0.0 : exp(-max(place.y - foot, 0.0) * 2.6);
	float dirt = clamp(stained * (smoothstep(0.45, 0.9, broad) * 0.75 + low * (0.45 + 0.6 * fine)), 0.0, 0.92);
	base *= tint;
	// Where it broke, the bare mortar shows.
	base = mix(base, vec3(0.30, 0.285, 0.25) * (0.55 + 0.75 * fine), broken * 0.85);
	base = mix(base, base * vec3(0.34, 0.30, 0.22), dirt);
	float damp = wet * smoothstep(0.25, 0.65, broad * 0.6 + fine * 0.5);
	ALBEDO = base * mix(1.0, 0.62, damp);
	METALLIC = metal;
	ROUGHNESS = broken > 0.5 ? 0.95 : mix(clamp(orm.g + dirt * 0.22, 0.05, 1.0), 0.06, damp);
	AO = orm.r;
	slope.xy *= bump * mix(1.0, 0.45, damp);
	NORMAL = normalize((VIEW_MATRIX * vec4(side_way * slope.x + up_way * slope.y + out_way * max(slope.z, 0.05), 0.0)).xyz);
	EMISSION = glow * glow_energy * mix(1.0, 0.55, dirt);
}
