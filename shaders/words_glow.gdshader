shader_type spatial;
// What a lit pane low on a wall throws on the floor before it and on the wall about it. A level's own light is painted into its surfaces and knows
// nothing of a lamp that was hung up later, so this is laid over them.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 colour : source_color = vec3(0.05, 0.80, 0.34);
uniform vec3 measure = vec3(1.0);
uniform float burns = 1.0;
uniform float strong = 0.010;
// The pane in the world: its middle, the way it looks, half its width along `side`; and how rough the ground is it falls on.
uniform vec3 pane;
uniform vec3 out_of = vec3(0.0, 0.0, 1.0);
uniform vec3 side = vec3(1.0, 0.0, 0.0);
uniform float pile = 0.0;
varying vec3 at;
varying vec3 up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float light = 0.0;
	for (int i = 0; i < 3; i++) {
		vec3 to = pane + side * (float(i) - 1.0) * 0.66 - at;
		float far = dot(to, to) + 0.0012;
		vec3 way = to / sqrt(far);
		light += max(dot(way, up), 0.0) * max(dot(-way, out_of), 0.0) / far;
	}
	vec2 thread = floor(at.xz * 420.0);
	light *= mix(1.0, 0.55 + 0.9 * hash(thread), pile);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.22), UV) * smoothstep(vec2(0.0), vec2(0.22), 1.0 - UV);
	ALBEDO = colour * light * strong * measure * burns * edge.x * edge.y;
}
