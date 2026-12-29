shader_type spatial;
// What candles that words lit throw on the cloth they stand on: warm, strongest at their feet, gone within an arm's length. The level's own light is
// painted into its surfaces, so this is laid over them. `measure` as in words_flame.gdshader.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 measure = vec3(1.0);
uniform float burns : hint_range(0.0, 1.0) = 1.0;
// Where the flames are, in the world; the fourth number is 1 for one that is there.
uniform vec4 flames[4];
uniform float strong = 0.020;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float light = 0.0;
	for (int i = 0; i < 4; i++) {
		if (flames[i].w < 0.5) {
			continue;
		}
		vec3 to = flames[i].xyz - at;
		float own = fract(sin(dot(flames[i].xz, vec2(12.9898, 78.233))) * 43758.5453) * 40.0;
		float t = TIME + own;
		float flares = 0.90 + 0.07 * sin(t * 7.3) * sin(t * 2.9 + 1.0) + 0.03 * sin(t * 23.0);
		// The candle stands in its own light: right at its foot there is a small round shadow.
		float foot = smoothstep(0.030, 0.075, length(to.xz));
		light += flares * to.y / pow(dot(to, to), 1.5) * mix(0.35, 1.0, foot);
	}
	ALBEDO = vec3(1.0, 0.56, 0.24) * light * strong * measure * burns;
}
