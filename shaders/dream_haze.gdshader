shader_type spatial;
render_mode unshaded, world_vertex_coords, shadows_disabled;

// The bright haze outside the first room's windows. It comes only where the wall before it already stands, so that its own
// edge never shows.

#include "res://shaders/dream_common.gdshaderinc"

uniform bool loose = true;
uniform vec3 tone : source_color = vec3(0.74, 0.80, 0.78);

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float ahead = max(gather_from - place.z, 0.0);
	ALBEDO = tone;
	ALPHA = smoothstep(ahead * 0.62 + 2.6, ahead * 0.62 + 6.6, gathered);
}
