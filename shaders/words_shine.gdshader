shader_type spatial;
// The glow from inside a thing and the pale light that leaks round the edges of a way out, on top of baked light and in the
// measure of the lens that films it.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 warmth : source_color = vec3(1.0, 0.80, 0.50);
uniform vec3 measure = vec3(1.0);
uniform float glow = 0.0;
uniform float leads_out = 0.0;

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float drift = 0.72 + 0.28 * sin(TIME * 1.3 + FRAGCOORD.y * 0.021) * sin(TIME * 0.47 + FRAGCOORD.x * 0.013);
	float leaks = clamp(leads_out * (0.05 + 0.95 * edge) * drift, 0.0, 1.0);
	ALBEDO = (warmth * glow * (0.35 + 0.65 * (1.0 - edge)) + vec3(0.93, 0.97, 1.0) * leaks * 2.2) * measure;
}
