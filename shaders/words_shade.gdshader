shader_type spatial;
// The soft shadow under something small that lies on a ground whose own light is painted on and throws none.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Half of what lies there, how far its shadow runs out (metres) and how dark it is.
uniform vec2 half_size = vec2(0.05);
uniform float soft = 0.012;
uniform float strength = 0.5;
varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	vec2 beyond = abs(at) - half_size;
	float off = length(max(beyond, 0.0)) + min(max(beyond.x, beyond.y), 0.0);
	ALBEDO = vec3(0.0);
	ALPHA = strength * (1.0 - smoothstep(-0.6 * soft, soft, off));
}
