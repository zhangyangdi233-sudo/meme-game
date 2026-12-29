shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled;
#include "res://shaders/floor_two_real/hotel_surface.gdshaderinc"
void vertex() {
#ifdef CUT
	VERTEX = made_tall(VERTEX, MODEL_MATRIX, CUT);
#endif
	w_place = to_plan(VERTEX);
}

uniform sampler2D shade : filter_linear, repeat_disable, hint_default_black;
uniform float deep = 0.85;

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	ALBEDO = vec3(1.0 - deep * texture(shade, UV).r);
}
