shader_type spatial;
// What words did to a thing, laid over whatever it is made of: a colour, a glow from inside, and the pale light that
// leaks round the edges of a way out.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.0);
uniform vec3 warmth : source_color = vec3(1.0, 0.80, 0.50);
uniform float glow = 0.0;
uniform float leads_out = 0.0;

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float drift = 0.72 + 0.28 * sin(TIME * 1.3 + FRAGCOORD.y * 0.021) * sin(TIME * 0.47 + FRAGCOORD.x * 0.013);
	float light = clamp(leads_out * (0.05 + 0.95 * edge) * drift, 0.0, 1.0);
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.3;
	EMISSION = warmth * glow * (0.35 + 0.65 * (1.0 - edge)) + vec3(0.93, 0.97, 1.0) * light * 2.2;
	ALPHA = clamp(max(tint.a, max(glow * 0.62, light)), 0.0, 1.0);
}
