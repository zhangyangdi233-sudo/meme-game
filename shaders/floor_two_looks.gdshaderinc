// The six looks of floor two: the hotel as it is (0) and five films it can also be in (`FloorTwoLooks`). All of them stand in the same place at once. Which
// one a surface is seen in depends on the way the view takes to it: it starts in the look the eye is in, and goes over into another one wherever it passes
// through a portal (`FloorTwoPortal`), an upright rectangle between two looks that stands free in the way. So what one sees in it is what is behind it.
// Places are the world's. The table has rows of eight texels:
//   0         portals | look of the eye | lights in the air; then the world's axes to the plan's, three rows of a matrix; then the room that grows tall: the
//             plan's y of its two door walls, so many times as high, from so far before them; then in which looks a corridor has a piece missing
//   1 to 6    a look: gain r g b, saturation | contrast, its pivot, haze per metre, relief | colour of the haze | light there always is, level of the baked light | the lamps' light
//   7         lights that make the air glow, two each: place, look | light r g b, size of what shines
//   8 to 15   on which layer of `lm_looks` a page of light begins, plus one; four pages a texel
//   16 on     a portal: middle, look on one side | half its width to the right, look on the other side | half its height up, how old it is | 1 it is only held up

uniform sampler2D looks_table : filter_nearest, repeat_disable, hint_default_black;
uniform float looks_on = 0.0;											// 0: everything is as it is, no portal hangs, and nobody asks the table
instance uniform float cut = 0.0;										// in which looks this mesh is there: the sum of 2 to the look; 0 in all of them; and 128: it grows tall

const int LOOK_ROWS = 1;
const int GLOW_ROW = 7;
const int PAGE_ROWS = 8;
const int PORTAL_ROWS = 16;
const int DOORS_DEEP = 5;												// a view goes through so many portals
const float PLAN_CELL = 5.1;

vec3 on_plan(vec3 in_world) {
	vec4 at = vec4(in_world, 1.0);
	return vec3(dot(texelFetch(looks_table, ivec2(1, 0), 0), at), dot(texelFetch(looks_table, ivec2(2, 0), 0), at), dot(texelFetch(looks_table, ivec2(3, 0), 0), at));
}

float grey_of(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// The look one is in behind the next portal after `from` (0 at the eye, 1 at the place), and how far away that is. The same look: there is none.
int next_look(int look, vec3 eye, vec3 towards, int many, inout float from) {
	float next = 1.0;
	int other = look;
	for (int i = 0; i < many; i++) {
		vec4 middle = texelFetch(looks_table, ivec2(0, PORTAL_ROWS + i), 0);
		vec4 right = texelFetch(looks_table, ivec2(1, PORTAL_ROWS + i), 0);
		int a = int(middle.w + 0.5);
		int b = int(right.w + 0.5);
		if (a != look && b != look) {
			continue;
		}
		vec4 up = texelFetch(looks_table, ivec2(2, PORTAL_ROWS + i), 0);
		vec3 n = cross(right.xyz, up.xyz);
		float along = dot(towards, n);
		float t = dot(middle.xyz - eye, n) / (abs(along) > 1e-9 ? along : 1e-9);
		if (t <= from + 1e-6 || t >= next) {
			continue;
		}
		vec3 at = eye + towards * t - middle.xyz;
		if (abs(dot(at, right.xyz)) > dot(right.xyz, right.xyz) || abs(dot(at, up.xyz)) > dot(up.xyz, up.xyz)) {
			continue;
		}
		next = t;
		other = a == look ? b : a;
	}
	if (other != look) {
		from = next;
	}
	return other;
}

// The look a place in the world is seen in.
int look_there(vec3 in_world, vec3 eye) {
	if (looks_on < 0.5) {
		return 0;
	}
	vec4 all = texelFetch(looks_table, ivec2(0, 0), 0);
	int look = int(all.y + 0.5);
	float from = 0.0;
	for (int step = 0; step < DOORS_DEEP; step++) {
		int other = next_look(look, eye, in_world - eye, int(all.x + 0.5), from);
		if (other == look) {
			break;
		}
		look = other;
	}
	return look;
}

vec3 tinted(vec3 c, vec4 gain) {
	return mix(vec3(grey_of(c)), c, gain.a) * gain.rgb;
}

// What a surface sends out, as the film of that look shows it.
vec3 graded(int look, vec3 c) {
	vec4 how = texelFetch(looks_table, ivec2(1, LOOK_ROWS + look), 0);
	c = tinted(c, texelFetch(looks_table, ivec2(0, LOOK_ROWS + look), 0));
	float shine = max(grey_of(c), 1e-7);
	return c * pow(shine / how.y, how.x - 1.0);
}

// The air of one look between two places on the way to a surface: haze, and round lights that shine in it a glow.
vec3 air_between(int look, vec3 eye, vec3 towards, float from, float to, int lights, inout float lets_past) {
	float haze = texelFetch(looks_table, ivec2(1, LOOK_ROWS + look), 0).z;
	if (haze <= 0.0) {
		return vec3(0.0);
	}
	float far = length(towards);
	float stretch = (to - from) * far;
	float lets = exp(-haze * stretch);
	vec3 sum = texelFetch(looks_table, ivec2(2, LOOK_ROWS + look), 0).rgb * (1.0 - lets);
	vec3 d = towards / far;
	for (int i = 0; i < lights; i++) {
		vec4 at = texelFetch(looks_table, ivec2(i * 2, GLOW_ROW), 0);
		if (int(at.w + 0.5) != look) {
			continue;
		}
		vec4 shine = texelFetch(looks_table, ivec2(i * 2 + 1, GLOW_ROW), 0);
		vec3 v = at.xyz - eye;
		float along = dot(v, d);
		float off = sqrt(max(dot(v, v) - along * along, 0.0) + shine.a * shine.a);
		sum += shine.rgb * (haze * 0.08 / off) * (atan((to * far - along) / off) - atan((from * far - along) / off)) * mix(1.0, lets, 0.5);
	}
	vec3 seen = tinted(sum, texelFetch(looks_table, ivec2(0, LOOK_ROWS + look), 0)) * lets_past;
	lets_past *= lets;
	return seen;
}

// The same as look_there(), and the air on the way: what it adds, and how much of the surface it lets through.
int look_through(vec3 in_world, vec3 eye, out vec3 air, out float lets_past) {
	air = vec3(0.0);
	lets_past = 1.0;
	vec4 all = texelFetch(looks_table, ivec2(0, 0), 0);
	int look = int(all.y + 0.5);
	float from = 0.0;
	vec3 towards = in_world - eye;
	for (int step = 0; step < DOORS_DEEP; step++) {
		float to = from;
		int other = next_look(look, eye, towards, int(all.x + 0.5), to);
		if (other == look) {
			break;
		}
		air += air_between(look, eye, towards, from, to, int(all.z + 0.5), lets_past);
		look = other;
		from = to;
	}
	air += air_between(look, eye, towards, from, 1.0, int(all.z + 0.5), lets_past);
	return look;
}

// Which of the hotel's lamps burn in a look, and how: the same rule the light was baked with (`source_assets/floor_two_models/looks.py`).
vec3 lamp_in_look(int look, vec3 in_plan) {
	if (look == 0) {
		return vec3(1.0);
	}
	vec3 burns = texelFetch(looks_table, ivec2(4, LOOK_ROWS + look), 0).rgb;
	if (look == 4) {													// one crossing in three
		vec2 cell = floor(vec2(in_plan.x, in_plan.y - 2.55) / PLAN_CELL + 0.5);
		vec2 off = abs(vec2(in_plan.x, in_plan.y - 2.55) - cell * PLAN_CELL);
		burns *= step(mod(cell.x + 2.0 * cell.y + 300.0, 3.0), 0.5) * step(max(off.x, off.y), 1.0);
	}
	return burns;
}

// The piece that is missing in a corridor (`FloorTwoRules.GAP`): so far a place of the plan is inside of it, below zero before its edge, which is as
// `ragged` as one likes.
float so_far_into_gap(vec3 p, float ragged) {
	const vec2 GAP = vec2(20.6, 25.3);
	const vec2 GAP_WIDE = vec2(4.0, 6.2);
	if (p.x < GAP_WIDE.x || p.x > GAP_WIDE.y) {
		return -99.0;
	}
	return min(p.y - GAP.x - ragged, GAP.y - ragged - p.y);
}

float into_gap(vec3 p) {
	return so_far_into_gap(p, 0.075 * sin(p.x * 7.0 + p.z * 4.3) + 0.045 * sin(p.x * 19.0 - p.z * 13.0) + 0.022 * sin(p.z * 43.0 + p.x * 31.0));
}

int gap_looks() {
	return int(texelFetch(looks_table, ivec2(5, 0), 0).x + 0.5);
}

// Whether this mesh is not there in the look a place is seen in.
bool is_cut_off(vec3 in_world, vec3 eye) {
	int looks = int(cut + 0.5) & 63;
	int gap = gap_looks();
	if (looks == 0 && gap == 0) {
		return false;
	}
	int look = look_there(in_world, eye);
	return looks > 0 && ((looks >> look) & 1) == 0 || ((gap >> look) & 1) == 1 && into_gap(on_plan(in_world)) > 0.0;
}

// How much light is left beside the gap: it fails evenly, or the walls look smeared.
float beside_gap(int look, vec3 in_plan) {
	return ((gap_looks() >> look) & 1) == 0 ? 1.0 : mix(0.02, 1.0, smoothstep(0.0, 1.9, -so_far_into_gap(in_plan, 0.0)));
}

// A mesh that grows tall does so towards its room's two door walls. `v` is a vertex, y up. A wall and the ceiling are not divided at the same places, and
// each is straight between its own: so that none of what lies outside shows between them, the wall's upper edge is as high as the ceiling gets `behind`
// metres nearer to the door.
vec3 made_tall(vec3 v, mat4 model, float behind) {
	if ((int(cut + 0.5) & 128) == 0) {
		return v;
	}
	vec4 grows = texelFetch(looks_table, ivec2(4, 0), 0);
	float y = on_plan((model * vec4(v, 1.0)).xyz).y;
	y += v.y < 2.3 ? 0.0 : y < 0.5 * (grows.x + grows.y) ? -behind : behind;
	float near = max(smoothstep(grows.x + grows.w, grows.x + 0.25, y), smoothstep(grows.y - grows.w, grows.y - 0.25, y));
	return vec3(v.x, v.y * mix(1.0, grows.z, near), v.z);
}
