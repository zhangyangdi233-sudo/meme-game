shader_type spatial;
// A leaf of paper in the hand's world: a torn strip of words, a newspaper, a page. It curls, trails what holds it and
// takes the light on its bends.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_opaque, shadows_disabled;
uniform sampler2D page : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(0.3, 0.1);
uniform vec2 held = vec2(0.97, 0.5);
uniform float curl = 0.02;
uniform float ripple = 0.003;
uniform vec3 trail = vec3(0.0);
uniform float daylight = 1.0;
uniform vec3 lamp = vec3(-0.35, 0.62, 0.70);
uniform float shown = 1.0;
// It is being laid down on a glass: from here (0..1, from the left) to the right it lies already, the rest still stands off. 2: it is held.
uniform float front = 2.0;

vec3 bent(vec2 uv) {
	vec2 at = (uv - 0.5) * size * vec2(1.0, -1.0);
	vec2 away = (uv - held) * size;
	float far = length(away) / max(size.x, size.y);
	float z = -curl * far * far * 1.6 + ripple * sin(uv.x * 9.0 + TIME * 1.7) * far + ripple * 0.6 * sin(uv.y * 6.0 - TIME * 1.1 + uv.x * 3.0) * far;
	if (front < 1.5) {
		float off = max(front - uv.x, 0.0) * size.x;
		z = 0.050 * (1.0 - exp(-off * off * 70.0)) + off * (0.030 * sin(uv.y * 3.0 + uv.x * 5.0 - TIME * 7.0) * ripple * 60.0);
	}
	return vec3(at, z) + trail * far * far;
}

varying vec3 face;

void vertex() {
	vec3 here = bent(UV);
	vec3 across = bent(UV + vec2(0.01, 0.0)) - here;
	vec3 down = bent(UV + vec2(0.0, 0.01)) - here;
	face = normalize(mat3(MODEL_MATRIX) * cross(down, across));
	VERTEX = here;
}

void fragment() {
	vec4 ink = texture(page, UV);
	vec3 n = normalize(face);
	if (!FRONT_FACING) {
		n = -n;
		ink.rgb = mix(ink.rgb, vec3(0.80, 0.76, 0.66), 0.86);
	}
	float light = 0.34 + 0.78 * max(dot(n, normalize(lamp)), 0.0);
	ALBEDO = ink.rgb * light * daylight;
	ALPHA = ink.a * shown;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
}
