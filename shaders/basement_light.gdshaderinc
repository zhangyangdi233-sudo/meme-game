// The light the basement's lamps throw back off its surfaces, baked lamp by lamp (`source_assets/basement_real_v1`), so
// that a lamp that goes out takes its own with it. The lamps' direct light is the game's own. Values are Godot's, for a
// lamp of energy 1. Everything is laid out in the stage's space.

uniform mat4 to_stage = mat4(1.0);
// How strong each lamp burns now: the main one, the rear one, the CRT, the elevator.
uniform vec4 lamps = vec4(1.0);
uniform sampler3D light_cubes : filter_linear, repeat_disable;
uniform vec3 cubes_from = vec3(-3.1, 0.06, -4.1);
uniform vec3 cubes_step = vec3(0.248, 0.2525, 0.2485);
uniform vec3 cubes_count = vec3(26.0, 21.0, 34.0);

// What colour the light has once it has been round the room.
const vec3 BACK_MAIN = vec3(0.60, 0.62, 0.34);
const vec3 BACK_REAR = vec3(0.60, 0.64, 0.35);
const vec3 BACK_CRT = vec3(0.055, 1.0, 0.077);
const vec3 BACK_LIFT = vec3(1.0, 0.670, 0.196);

vec4 cube_side(vec3 cell, float side) {
	vec3 at = clamp(cell, vec3(0.5), cubes_count - 0.5);
	return texture(light_cubes, vec3(at.x / cubes_count.x, at.y / cubes_count.y, (at.z + side * cubes_count.z) / (cubes_count.z * 6.0)));
}

// Light from all round at a place in the stage, for a surface that faces `n` there.
vec3 light_at(vec3 place, vec3 n) {
	vec3 cell = (place + n * 0.10 - cubes_from) / cubes_step + 0.5;
	vec3 share = n * n;
	vec4 got = cube_side(cell, n.x > 0.0 ? 0.0 : 1.0) * share.x
		+ cube_side(cell, n.y > 0.0 ? 2.0 : 3.0) * share.y
		+ cube_side(cell, n.z > 0.0 ? 4.0 : 5.0) * share.z;
	got *= lamps;
	return BACK_MAIN * got.x + BACK_REAR * got.y + BACK_CRT * got.z + BACK_LIFT * got.w;
}
