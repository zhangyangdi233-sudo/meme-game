shader_type spatial;
// What words did to a thing whose light is baked: its own light, as if it fell on other paint. `typical` is how light the
// thing is before that.
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.0);
uniform float typical = 0.17;
// 0: all of it; 1: only what stands upright, 2: only what one could walk on, 3: only what hangs above.
uniform int only = 0;
varying vec3 out_of_it;

void vertex() {
	out_of_it = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float up = normalize(out_of_it).y;
	bool painted = only == 0 || only == 1 && abs(up) < 0.6 || only == 2 && up >= 0.6 || only == 3 && up <= -0.6;
	ALBEDO = painted ? mix(vec3(1.0), tint.rgb / typical, tint.a) : vec3(1.0);
}
