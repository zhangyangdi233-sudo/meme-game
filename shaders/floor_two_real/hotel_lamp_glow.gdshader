shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"

uniform vec2 pane_half = vec2(0.23, 0.028);
uniform vec3 thrown = vec3(0.80, 1.0, 0.94);
uniform float how_much = 0.045;
varying vec3 from_lamp;

void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
	from_lamp = VERTEX;
}

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif

	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 to = vec3(pane_half.x * (float(i) - 1.5) * 0.5, -pane_half.y, 0.0) - from_lamp;
		float far = dot(to, to) + 0.0016;
		sum += max(to.z, 0.0) * max(to.y, 0.0) / (far * far);
	}
	vec2 rim = smoothstep(vec2(0.0), vec2(0.25), UV) * smoothstep(vec2(0.0), vec2(0.25), 1.0 - UV);
	ALBEDO = vec3(1.0) + thrown * sum * how_much * rim.x * rim.y;
}
