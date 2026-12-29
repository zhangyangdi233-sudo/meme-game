shader_type spatial;
// A candle that words lit: a small flame that always faces the eye, and the air round it. All light is in the measure of the lens
// that films it (`measure` is white paper under the level's own lamps).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 measure = vec3(1.0);
uniform float burns : hint_range(0.0, 1.0) = 1.0;
varying float own;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	own = fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453) * 40.0;
	// Upright, and turned to whoever looks.
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 right = normalize(vec3(to.z, 0.0, -to.x));
	mat4 stands = mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(vec3(to.x, 0.0, to.z)), 0.0), vec4(at, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * stands;
}

void fragment() {
	// Metres from the wick: x across, y up. The quad is 0.8 m wide.
	vec2 at = (vec2(UV.x, 1.0 - UV.y) - vec2(0.5)) * 0.8;
	float t = TIME + own;
	float flares = 0.86 + 0.10 * sin(t * 7.3) * sin(t * 2.9 + 1.0) + 0.04 * sin(t * 23.0);
	float tall = 0.050 * flares;
	float up = clamp(at.y / tall, 0.0, 1.0);
	float leans = up * up * (0.0035 * sin(t * 2.1) + 0.0018 * sin(t * 6.7));
	float half_wide = 0.0072 * sqrt(max(up + 0.05, 0.0)) * pow(max(1.0 - up, 0.0), 0.62) * 1.75;
	float inside = smoothstep(half_wide + 0.0012, half_wide - 0.0016, abs(at.x - leans)) * step(0.0, at.y) * step(at.y, tall);
	vec3 flame = mix(vec3(0.20, 0.30, 1.0) * 0.5, vec3(1.0, 0.66, 0.26) * 26.0, smoothstep(0.06, 0.34, up)) * inside;
	float far = length(at - vec2(0.0, tall * 0.5));
	vec3 air = vec3(1.0, 0.46, 0.13) * (0.30 * exp(-far * 34.0) + 0.050 * exp(-far * 11.0)) * flares;
	air *= 1.0 - smoothstep(0.30, 0.40, far);
	ALBEDO = (flame + air) * measure * burns;
}
