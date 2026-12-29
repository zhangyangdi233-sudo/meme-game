shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
// What shines in one of the films besides the hotel's lamps: lines of light in the ceiling, doors with daylight behind them. Each is a quad of a MultiMesh that
// carries its light with it (INSTANCE_CUSTOM: r g b, and how soft its rim is; below zero it is let into the ceiling, with a lip of metal round it). Baked, all of them have lit the floor already (`source_assets/floor_two_models/bake_looks.py`).
#include "res://shaders/floor_two_looks.gdshaderinc"

uniform vec3 for_eye = vec3(0.0);
uniform float lit = 1.0;
varying vec3 world;
varying flat vec4 shines;
varying flat vec2 size;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shines = INSTANCE_CUSTOM;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
}

// The glass behind its lip: brighter along the middle, where the tube lies, and darker at the ends, where that stops.
float let_in(vec2 rim) {
	const float LIP = 0.007;
	vec2 in_from = rim * size - LIP;
	float edge = min(in_from.x, in_from.y);
	float glass = clamp(edge / max(fwidth(edge), 0.0004) + 0.5, 0.0, 1.0);
	float across = clamp(in_from.x / (size.x * 0.5 - LIP), 0.0, 1.0);
	return mix(0.012, mix(0.72, 1.22, across * (2.0 - across)) * mix(0.5, 1.0, smoothstep(0.0, 0.05, in_from.y)), glass);
}

void fragment() {
	if (is_cut_off(world, INV_VIEW_MATRIX[3].xyz)) {
		discard;
	}
	vec3 air;
	float lets_past;
	int look = look_through(world, INV_VIEW_MATRIX[3].xyz, air, lets_past);
	vec2 rim = min(UV, 1.0 - UV);
	float whole = shines.w < 0.0 ? let_in(rim) : mix(0.25, 1.0, mix(1.0, smoothstep(0.0, 0.16, rim.x) * smoothstep(0.0, 0.07, rim.y), shines.w));
	vec3 seen = air + lets_past * graded(look, shines.rgb * (lit * whole));
	if (for_eye.x > 0.0) {
		seen *= for_eye;
		seen = seen * (1.0 + seen * 0.12) / (1.0 + seen);
		vec3 shown = pow(max(seen, vec3(0.0)), vec3(1.0 / 2.2));
		seen = mix(shown / 12.92, pow((shown + 0.055) / 1.055, vec3(2.4)), step(0.04045, shown));
	}
	ALBEDO = seen;
}
