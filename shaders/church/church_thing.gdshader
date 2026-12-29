shader_type spatial;
render_mode unshaded, cull_back;
// Altar, linen, candles, stone, cross: their own colour is in the light already. What shines gets the wells of sky as its highlight.
#include "church_light.gdshaderinc"
#include "church_wells.gdshaderinc"

uniform sampler2D page : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stain : filter_linear, repeat_disable;
uniform float stain_now = -1.0;						// seconds since the outbreak
uniform int linen = -1;								// which material the altar cloth is
uniform vec3 shine_rough[12];						// by material: reflection straight on, roughness, metal

const float CABLES = 3.61;						// from here up there is nothing but the cables that hold the cross

varying flat float kind;

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	kind = CUSTOM0.x;
}

// The altar cloth remembers where the spring's drops hit it: the picture holds the moment of each spot (5 s to the unit), its left half the front, its
// right half the top.
float stained(vec3 at) {
	vec3 p = at - centre;
	bool top = p.y > 1.006;
	if (-p.z > 0.8 || (!top && -p.z < -0.95) || (!top && -p.z > -0.74)) {
		return 0.0;
	}
	vec2 uv = vec2((p.x + 0.8) / 3.2 + (top ? 0.5 : 0.0), (top ? -p.z + 0.8 : p.y - 0.4) / 1.6);
	float moment = texture(stain, clamp(uv, vec2(0.001), vec2(0.999))).r;
	// a drop's edge is as sharp as the picture can show it
	float inside = clamp((0.98 - moment) / max(fwidth(moment), 0.0001) + 0.5, 0.0, 1.0);
	return inside * smoothstep(0.0, 0.10, stain_now - moment * 5.0);
}

void fragment() {
	if (drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec3 seen = texture(page, UV2).rgb;
	if (stain_now > 0.0 && int(kind + 0.5) == linen) {
		seen *= mix(vec3(1.0), vec3(0.34, 0.016, 0.012), stained(w_at));
	}
	vec3 sort = shine_rough[int(kind + 0.5)];
	if (sort.x > 0.0) {
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v = normalize(CAMERA_POSITION_WORLD - w_at);
		float f = sort.x + (1.0 - sort.x) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0) * (1.0 - sort.y);
		seen += f * sky_in(w_at, reflect(-v, n), sort.y);
	}
	if (w_at.y - centre.y > CABLES && distance(w_at.xz, centre.xz) < 0.5) {
		seen = min(seen, vec3(0.012));					// the cables are thinner than a pixel: their highlight would come and go on them in white pieces
	}
	ALBEDO = seen * lit * film;
}
