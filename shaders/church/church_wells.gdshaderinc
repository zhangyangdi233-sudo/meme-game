// The sky over the four wells as a highlight, for what shines.
uniform vec4 wells = vec4(0.0);						// how bright the sky is over the wells: right ahead, left ahead, left behind, right behind
uniform vec3 centre = vec3(0.0, -0.06, -18.8);		// under the cross, in the world

const float SKY = 7.6;
const float TURN = 0.70710678;

float window(float x, float from, float to, float soft) {
	return smoothstep(from - soft, from + soft, x) * (1.0 - smoothstep(to - soft, to + soft, x));
}

vec3 sky_in(vec3 at, vec3 way, float rough) {
	if (way.y < 0.05) {
		return vec3(0.0);
	}
	vec3 p = at - centre;
	float far = (SKY - p.y) / way.y;
	vec2 hit = p.xz + way.xz * far;
	vec2 plan = vec2(hit.x - hit.y, -hit.x - hit.y) * TURN;			// Blender's x and y
	float soft = 0.05 + rough * rough * far * 0.9;
	float much = window(plan.x, -1.02, 1.02, soft) * (window(plan.y, 2.35, 7.11, soft) * wells.x + window(-plan.y, 2.35, 7.11, soft) * wells.z)
			+ window(plan.y, -1.02, 1.02, soft) * (window(plan.x, 2.35, 7.11, soft) * wells.w + window(-plan.x, 2.35, 7.11, soft) * wells.y);
	return vec3(much);
}

// The four wells as lamps of some size: how much of their light falls on a place that looks to n, 1 for one that looks up under the cross.
float from_wells(vec3 at, vec3 n) {
	vec3 p = at - centre;
	float sum = 0.0;
	const vec2 ways[4] = {vec2(-TURN, -TURN), vec2(TURN, -TURN), vec2(TURN, TURN), vec2(-TURN, TURN)};
	float bright[4] = {wells.x, wells.w, wells.z, wells.y};
	for (int i = 0; i < 4; i++) {
		for (int j = 0; j < 2; j++) {
			vec3 to = vec3(ways[i].x, 0.0, ways[i].y) * (3.5 + 2.4 * float(j)) + vec3(0.0, SKY, 0.0) - p;
			float dd = dot(to, to);
			to *= inversesqrt(dd);
			sum += bright[i] * max(dot(n, to) * 0.85 + 0.15, 0.0) * max(to.y, 0.0) / dd;
		}
	}
	return sum * 53.0;
}
