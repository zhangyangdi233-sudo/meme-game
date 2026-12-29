shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Something that shines by itself, exactly as bright as it was when the level's light was reckoned: globes, light behind doorways, slanting tubes, digits.
#include "res://shaders/film_floors/film_surface.gdshaderinc"

uniform vec3 shows = vec3(0.1);

void vertex() {
	w_place = to_plan(VERTEX);
	w_eye = eye_place(MODEL_MATRIX, INV_VIEW_MATRIX);
}

void fragment() {
	ALBEDO = through_air(shows * mix(1.0, level_here(), glow_follows));
}
