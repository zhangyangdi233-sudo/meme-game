shader_type spatial;
render_mode unshaded, cull_back;
// What lies on the altar for whoever has earned it: a thing with pictures of its own in the church's light. What falls on it comes from the four wells of sky,
// worked out here because it is not in the light that was made; they stand in its lacquer and in its metal.
#include "church_light.gdshaderinc"
#include "church_wells.gdshaderinc"

uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_disable;		// hollows, roughness, metal
uniform float lacquer = 0.55;						// how much clear lacquer lies over it
uniform float red = 0.0;							// how red the water around is
uniform vec3 daylight = vec3(0.0125, 0.0120, 0.0112);	// what falls from the wells on a level place
uniform vec3 cloth = vec3(0.60, 0.585, 0.55);		// what it lies on throws light back at it
uniform float own = 1.1;							// so much of its colour shows even where no light falls: its blue has to be seen from where one stands

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// What a polished place sees in a direction: the wells above, the cloth below, the dark concrete between.
vec3 around(vec3 way, float rough) {
	vec3 under = daylight * cloth * mix(vec3(1.0), vec3(1.0, 0.45, 0.42), red * 0.5) * 0.8;
	return sky_in(w_at, way, rough) * 1.6 + mix(daylight * 0.16, under, smoothstep(0.15 + rough, -0.15 - rough, way.y));
}

void fragment() {
	if (drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec3 smooth_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 bump = texture(relief, UV).xyz * 2.0 - 1.0;
	bump.z = sqrt(max(1.0 - dot(bump.xy, bump.xy), 0.0));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(TANGENT * bump.x + BINORMAL * bump.y + NORMAL * bump.z, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - w_at);
	vec3 sort = texture(orm, UV).rgb;
	vec3 colour = texture(base, UV).rgb;
	float rough = clamp(sort.g, 0.06, 1.0);
	float metal = sort.b;
	vec3 falls = daylight * from_wells(w_at, n) + daylight * cloth * (0.5 - 0.5 * n.y) * 0.8 + daylight * 0.10;
	vec3 seen = colour * (1.0 - metal) * (falls * 1.6 + daylight * own) * sort.r;
	vec3 straight = mix(vec3(0.045), colour, metal);
	float away = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	seen += (straight + (max(vec3(1.0 - rough), straight) - straight) * away) * around(reflect(-v, n), rough) * sort.r;
	float over = lacquer * (1.0 - metal) * (0.04 + 0.96 * pow(1.0 - clamp(dot(smooth_n, v), 0.0, 1.0), 5.0));
	seen = seen * (1.0 - over) + around(reflect(-v, smooth_n), 0.06) * over;
	ALBEDO = seen * lit * film;
}
