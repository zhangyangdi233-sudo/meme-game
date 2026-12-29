shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D t_sash_mist : filter_linear_mipmap, repeat_disable;
uniform sampler2D win_soft : filter_linear, repeat_disable;
const vec3 TINT = vec3(0.93, 0.96, 0.945);

varying vec2 at;

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	at = CUSTOM0.xy;
}

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	float a = texture(t_sash_mist, vec2(at.x, 1.0 - at.y)).r;
	vec3 look = -(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 way = vec2(atan(-look.x, look.z) / PI + 0.5, 0.5 - asin(clamp(look.y, -1.0, 1.0)) / PI);
	ALBEDO = texture(win_soft, way).rgb * 0.85 * 0.93 * TINT;
	ALPHA = a;
}
