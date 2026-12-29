shader_type spatial;
// What lies on the television's glass whatever it shows: the lamps in its curve, and a film of dust. Only adds light.
render_mode blend_add, depth_draw_never, cull_back;

uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;

varying float gloss;

void fragment() {
	vec4 near = texture(masks, UV * vec2(0.9, 0.7));
	vec4 far = texture(masks, UV * 0.33 + 0.4);
	// Thicker towards the corners, where no cloth reaches.
	vec2 off = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.75, 1.15, length(off * vec2(0.86, 0.92)));
	ALBEDO = vec3(0.018, 0.017, 0.015) * (0.15 + 0.30 * near.g * far.g + 0.8 * edge);
	gloss = 0.10 + 0.10 * near.g;
	ROUGHNESS = gloss;
	IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}

// The lamps' reflections; not that of the light that stands for the picture itself.
void light() {
	vec3 tint = LIGHT_COLOR * (1.0 - step(LIGHT_COLOR.r * 3.0, LIGHT_COLOR.g) * step(LIGHT_COLOR.b * 3.0, LIGHT_COLOR.g));
	vec3 h = normalize(LIGHT + VIEW);
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nh = max(dot(NORMAL, h), 0.0);
	float a2 = pow(gloss, 4.0);
	float d = nh * nh * (a2 - 1.0) + 1.0;
	DIFFUSE_LIGHT += tint * ATTENUATION * nl / PI;
	SPECULAR_LIGHT += tint * ATTENUATION * nl * 0.012 * min(a2 / (PI * d * d), 60.0);
}
