shader_type spatial;
// The hand of the low-poly Emida: every plane one flat tone with a clean edge to the next, warm where it turns away from
// the lamp. The planes are found in the picture itself, so they stay flat however a finger bends.
render_mode specular_schlick_ggx, ambient_light_disabled;
uniform vec3 shade : source_color = vec3(0.60, 0.49, 0.42);
uniform vec3 fill : source_color = vec3(0.30, 0.275, 0.26);
uniform float gloss = 0.0;

void fragment() {
	vec3 plane = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(plane, -VERTEX) < 0.0 ? -plane : plane;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.1;
	EMISSION = COLOR.rgb * fill;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float ramp = smoothstep(0.25, 1.0, lit);
	DIFFUSE_LIGHT += mix(shade * 0.5, vec3(1.0), ramp) * ramp * LIGHT_COLOR * ATTENUATION / PI;
}
