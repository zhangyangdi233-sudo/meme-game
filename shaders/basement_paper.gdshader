shader_type spatial;
// Wallpaper that stands off the wall: its old print on one side, its pale backing and brown paste on the other.
render_mode cull_disabled;

#include "basement_light.gdshaderinc"
#include "basement_paper.gdshaderinc"

uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	// Where it would lie on the wall.
	vec2 at = vec2(UV.x, 1.0 - UV.y) * STRIP;
	float wall = floor(COLOR.r * 32.0 + 0.5);
	float height = hung_height(vec3(place.x, at.y, place.z));
	vec4 stains = texture(masks, at / 4.0 + vec2(wall * 0.37, wall * 0.21));
	vec4 slow = texture(masks, at / 9.7 + vec2(wall * 0.13 + 0.4, 0.2));
	vec3 n = normalize(facing) * (FRONT_FACING ? 1.0 : -1.0);
	vec4 near = texture(masks, at / 0.6);
	vec4 marks = texture(paper_marks, marks_at(at, height, wall));
	marks.b *= 0.5;
	vec3 back = vec3(0.36, 0.325, 0.235) * (0.74 + 0.40 * near.r);
	back = mix(back, vec3(0.20, 0.145, 0.075), 0.40 * smoothstep(0.40, 0.85, near.g));
	ALBEDO = FRONT_FACING ? aged_print(at, height, marks, stains, slow) : back;
	ROUGHNESS = 0.86;
	SPECULAR = 0.3;
	// A little light comes through.
	BACKLIGHT = vec3(0.14, 0.12, 0.07);
	IRRADIANCE = vec4(light_at(place, n), 1.0);
}
