shader_type spatial;
render_mode unshaded, cull_back;
// The dream's green ball in the church's light: what falls on it comes from the four wells of sky, worked out here because it moves; the wells glint in its
// lacquer. Where the red has run over it a thin film of it is left, in patches that turn with the ball.
#include "church_light.gdshaderinc"
#include "church_wells.gdshaderinc"

uniform vec3 green : source_color = vec3(0.0, 0.83, 0.06);			// DreamBall's own
uniform float soaked = 0.0;							// how much of it is wet with red, 0 to 1
uniform float red = 0.0;							// how red the water around is
uniform vec3 daylight = vec3(0.0125, 0.0120, 0.0112);	// what falls from the wells on a level place

varying vec3 own;									// a place on the ball that turns with it

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
}

float grain(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = p - cell;
	vec3 u = f * f * (3.0 - 2.0 * f);
	vec4 h = vec4(0.0, 57.0, 113.0, 170.0) + dot(cell, vec3(1.0, 57.0, 113.0));
	vec4 x = mix(fract(sin(h) * 43758.5453), fract(sin(h + 1.0) * 43758.5453), u.x);
	vec2 y = mix(x.xz, x.yw, u.y);
	return mix(y.x, y.y, u.z);
}

void fragment() {
	if (drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - w_at);
	float height = max(w_at.y - water_y, 0.0);
	float light = from_wells(w_at, n);
	vec3 below = mix(vec3(0.09, 0.12, 0.10), vec3(0.16, 0.010, 0.007), red) * (0.5 - 0.5 * n.y) * smoothstep(-0.05, 0.25, height + 0.06);		// thrown back by the water
	float film_ = smoothstep(0.0, 0.10, soaked * 0.43 - grain(own * 17.0 + 3.0) * 0.62 - grain(own * 46.0) * 0.38) * step(0.001, soaked);
	vec3 skin = mix(green, green * vec3(0.8, 0.10, 0.12) + vec3(0.13, 0.006, 0.004), film_ * 0.85);
	// a tenth of its colour shines by itself, as in the dream: it stays the one loud thing here even on its dark side
	vec3 seen = daylight * (skin * (light + 0.16) + skin * below * 3.0 + below * 0.05) + green * daylight * 0.10 * (1.0 - film_);
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float f = (0.05 + 0.95 * pow(1.0 - facing, 5.0) * 0.7) * (CAMERA_POSITION_WORLD.y < water_y ? 0.2 : 1.0);		// seen in the water it must not glitter
	vec3 way = reflect(-v, n);
	float rough = mix(0.20, 0.10, film_);
	seen += f * (sky_in(w_at, way, rough) + daylight * mix(vec3(0.10), vec3(0.12, 0.012, 0.009), red * step(way.y, 0.0)));
	ALBEDO = seen * lit * film;
}
