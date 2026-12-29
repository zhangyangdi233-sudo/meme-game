shader_type spatial;
render_mode unshaded, cull_disabled;
// The white glass over the wells.
#include "church_light.gdshaderinc"

varying vec3 glow;

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	glow = CUSTOM0.rgb;
}

void fragment() {
	ALBEDO = glow * lit * film * under_the_wells(CAMERA_POSITION_WORLD);
}
