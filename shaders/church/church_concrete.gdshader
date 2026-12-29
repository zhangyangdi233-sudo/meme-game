shader_type spatial;
render_mode unshaded, cull_back;
// Concrete with the print of the boards it was cast in. The light was baked three times, for walls leaning three ways; the relief picks among them.
#include "church_light.gdshaderinc"

uniform sampler2D light_a : filter_linear, repeat_disable;
uniform sampler2D light_b : filter_linear, repeat_disable;
uniform sampler2D light_c : filter_linear, repeat_disable;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wander : filter_linear_mipmap, repeat_enable;

uniform float landing = 0.0;						// the step before the elevator's doors stands so far from where its light was made

const float DIM = 0.0003;							// as much light as the outer walls have
const float METRES = 5.0;							// one picture of concrete

void vertex() {
	if (VERTEX.z > -2.0) {							// nothing else of the church comes so near to the doors
		VERTEX.z += landing;
	}
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec2 uv = vec2(UV.x, -UV.y) / METRES;
	vec3 c = texture(colour, uv).rgb;
	vec3 n = vec3(texture(relief, uv).rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
	vec3 share = max(vec3(dot(n, vec3(0.81650, 0.0, 0.57735)), dot(n, vec3(-0.40825, 0.70711, 0.57735)), dot(n, vec3(-0.40825, -0.70711, 0.57735))), 0.0);
	share *= share;
	vec3 light = (texture(light_a, UV2).rgb * share.x + texture(light_b, UV2).rgb * share.y + texture(light_c, UV2).rgb * share.z) / (share.x + share.y + share.z);
	float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float height = w_at.y - water_y + (texture(wander, vec2(w_at.x + w_at.z * 0.71, w_at.y + w_at.z * 0.37) * 0.32).g - 0.5) * 0.10;
	float wet = 1.0 - smoothstep(0.035, 0.12, height);
	vec3 seen = c * pow(grey / 0.375, 0.55) * (1.0 - 0.58 * wet) * light;
	// From far outside, slits under the edge of the roof would show a few points of the lit walls behind the outer ones, like lamps: out there they stay as dim as the rest.
	float bright = dot(seen, vec3(0.2126, 0.7152, 0.0722));
	float slit = smoothstep(7.5, 7.9, distance(w_at.xz, vec2(0.0, -18.8))) * smoothstep(-19.3, -18.3, w_at.z) * smoothstep(1.75, 1.85, w_at.y) * (1.0 - under_the_wells(CAMERA_POSITION_WORLD));
	seen *= mix(1.0, min(1.0, DIM / max(bright, 1e-6)), slit);
	ALBEDO = seen * lit * film;
}
