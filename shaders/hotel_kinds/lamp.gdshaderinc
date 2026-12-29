varying flat vec4 lamp_light;
varying flat float lamp_tan;

#include "res://shaders/hotel_kinds/vertex_15.gdshaderinc"

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	float c = abs(dot(normalize(w_normal), normalize(w_eye - w_place)));

	float level = lm_shift.w * lit;
	vec3 seen = lamp_light.rgb * (shine(c, lamp_tan, lamp_light.w) * level * smoothstep(0.045, 0.3, level));
	if (looks_on > 0.5) {
		vec3 in_world = (MODEL_MATRIX * vec4(from_plan(w_place), 1.0)).xyz;
		vec3 air;
		float lets_past;
		int look = look_through(in_world, INV_VIEW_MATRIX[3].xyz, air, lets_past);
#ifdef CUT
		seen *= beside_gap(look, w_place);
#endif
		seen = air + lets_past * graded(look, seen * lamp_in_look(look, on_plan(in_world)) + (look > 0 ? vec3(0.004) : vec3(0.0)));
	}
#ifdef CUT
	else {
		seen *= beside_gap(0, w_place);
	}
#endif
	if (for_eye.x > 0.0) {
		vec3 x = seen * for_eye;
		seen = x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14);
	}
	ALBEDO = seen;
}
