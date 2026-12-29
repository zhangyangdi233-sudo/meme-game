shader_type spatial;
render_mode unshaded, cull_back;
// The green carpet, drowned: a plan of its light, and a pile that is there only near by.
#include "church_light.gdshaderinc"

uniform sampler2D light : filter_linear, repeat_disable;
uniform sampler2D carpet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.215, 0.245, 0.205);
uniform vec4 ball = vec4(0.0, -100.0, 0.0, 0.0);		// the green ball: where it is, and its radius

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec3 pile = texture(carpet, w_at.xz / 1.2).rgb;
	float wear = texture(carpet, w_at.xz / 7.3).b;
	float f = mix(0.80, 1.18, pile.r) * mix(0.90, 1.10, pile.g) * mix(0.78, 1.15, wear);
	vec3 to = ball.xyz - w_at;							// its soft shadow: the share of the sky it hides
	float dd = max(dot(to, to), ball.w * ball.w);
	float hidden = clamp(2.1 * max(to.y, 0.0) * inversesqrt(dd) * ball.w * ball.w / dd, 0.0, 0.88);
	ALBEDO = tint * f * texture(light, UV2).rgb * (1.0 - hidden) * lit * film;
}
