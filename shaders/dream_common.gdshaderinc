// Shared by the dream passage's shaders: its own clock (so a capture can step it), noise, and the gathering of the first
// room out of loose pieces.

uniform float clock = 0.0;
// How far the first room has come together, in its own units (`DreamPassage.GATHER_WHOLE` is all of it).
uniform float gathered = 1000.0;
// The end of the room the pieces come together from (world z); they go on towards -z.
uniform float gather_from = 0.0;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 hash33(vec3 p) {
	vec3 q = fract(p * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yxx) * q.zyx);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

mat3 spun(vec3 a) {
	vec3 s = sin(a);
	vec3 c = cos(a);
	mat3 x = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
	mat3 y = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y));
	mat3 z = mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
	return y * x * z;
}

// Where a point of the piece standing at `piece` is now, and how the piece is turned. Pieces near the start come first,
// the big ones (`span`, metres) before the small ones that fill in between them; they come from outside the room,
// tumbling, and settle without a bounce.
vec3 gather(vec3 place, vec3 piece, float span, out mat3 turned) {
	vec3 seed = hash33(floor(piece * 10.0 + 0.5) + 71.0);
	vec3 more = hash33(floor(piece * 10.0 + 0.5) + 213.0);
	float ahead = max(gather_from - piece.z, 0.0);
	float small = 1.0 - clamp(span / 0.7, 0.0, 1.0);
	float t = clamp((gathered - ahead * 0.62 - small * 1.6 - seed.x * 2.2) / mix(4.4, 3.0, small), 0.0, 1.0);
	float left = pow(1.0 - t, 3.0);
	vec2 outward = normalize(vec2(piece.x, piece.y - 1.2) + vec2(0.001));
	vec3 away = vec3(outward, 0.0) * mix(3.0, 8.0, seed.y) + vec3(more.x * 3.0 - 1.5, more.y * 3.0, more.z * 6.0 - 5.0);
	turned = spun((seed.zxy * 4.0 - 2.0) * left * mix(1.0, 1.9, small));
	float size = t <= 0.0 ? 0.0 : 1.0;
	return piece + away * left + turned * (place - piece) * size;
}

// How far the cracks round a piece have closed since it came to rest (0..1).
float closed_up(vec3 piece, float span) {
	float first = hash33(floor(piece * 10.0 + 0.5) + 71.0).x * 2.2;
	float small = 1.0 - clamp(span / 0.7, 0.0, 1.0);
	float rests = max(gather_from - piece.z, 0.0) * 0.62 + small * 1.6 + first + mix(4.4, 3.0, small);
	return smoothstep(-0.1, 0.9, gathered - rests);
}

// Where the hall's lawn begins: a ragged line across the way at `edge` (0 before it, 1 behind).
float lawn_edge(vec2 home, float edge) {
	return smoothstep(-2.0, 4.0, edge - home.y + (vnoise(home * 0.4) - 0.5) * 7.0);
}

// How the things in the great hall come up to the player, every one by itself, while floor, ceiling, lamps and lawn stay
// where they are. `show` is the seconds since the first of them set off, `travel` how far they come, how long one is on
// its way and how far apart they set off (`DreamPassage.FAR`, `ON_THE_WAY`, `APART`).
uniform float show = 1000.0;
uniform vec3 travel = vec3(48.0, 1.6, 0.5);

// For the thing with the number `own` (0..1): the part of its way still before it, its speed (0..1), how far it draws back
// before it sets off (0..1), and the seconds it has stood. `DreamPassage._journey` is the same in GDScript.
vec4 journey(float own) {
	float t = (show - own * travel.z) / travel.y;
	float u = clamp(t, 0.0, 1.0);
	const float off = 0.36;
	const float stop = 0.18;
	const float top = 1.0 / (1.0 - off * 0.5 - stop * 0.5);
	float way = u < off ? top * u * u / (2.0 * off) : (u < 1.0 - stop ? top * (u - off * 0.5) : 1.0 - top * (1.0 - u) * (1.0 - u) / (2.0 * stop));
	float speed = min(min(u / off, (1.0 - u) / stop), 1.0);
	float back = smoothstep(-0.28, -0.04, t) * (1.0 - smoothstep(0.0, 0.22, t));
	return vec4(1.0 - way, speed, back, max(t - 1.0, 0.0) * travel.y);
}

// Where it is on its way, from the place `root` it comes to. They start closer together and part to both sides.
vec3 on_the_way(vec3 root, vec4 go, float own) {
	float aside = sin(own * 43.0) * 2.0 * go.x * (1.0 - go.x);
	return vec3(-root.x * 0.20 * go.x + aside, 0.0, -travel.x * (0.88 + 0.24 * own) * go.x - 0.5 * go.z);
}

// What has stopped swings on, less and less: -1..1 along the way.
float swings_on(float stood, float pace, float calm) {
	return exp(-stood * calm) * sin(stood * pace);
}
