shader_type spatial;
render_mode unshaded, cull_back;
// Ribs and blades under the glass, seen only by who looks straight up.
#include "church_light.gdshaderinc"

uniform sampler2D light : filter_linear_mipmap, repeat_disable;

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = texture(light, UV2).rgb * lit * film * under_the_wells(CAMERA_POSITION_WORLD);
}
