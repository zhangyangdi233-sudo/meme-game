shader_type spatial;
render_mode world_vertex_coords, cull_disabled;

// The great hall's ceiling, far up: a grid of light panels, most of them out, some gone. They come on row after row from
// the entrance (`lit`, metres), and then burn as low as the reference clip: the lamps under `lamps` carry the light.

#include "res://shaders/dream_common.gdshaderinc"

uniform sampler2D ground_map : filter_linear_mipmap, repeat_enable;
uniform float period = 160.0;
uniform float entrance = 0.0;
uniform float lit = 0.0;
// What the lamps glimmer with before anyone has set foot in the hall.
uniform float glimmer = 0.0;
uniform float energy = 0.10;
// In the first seconds a few more of them burn (`blaze`), until one after the other fails (`failing`, 0..1).
uniform float blaze = 0.0;
uniform float failing = 0.0;
uniform float lamp_energy = 1.2;
// One lamp to every `lamp_cell` square of the period: its place inside it.
uniform float lamp_cell = 16.0;
uniform sampler2D lamps : filter_nearest, repeat_enable;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 home = place.xz;
	vec2 cell = floor(home);
	vec2 wrapped = mod(cell, period);
	vec2 in_cell = fract(home);
	float edge = min(min(in_cell.x, 1.0 - in_cell.x), min(in_cell.y, 1.0 - in_cell.y));
	float panel = smoothstep(0.018, 0.030, edge);
	float own = hash12(wrapped + 3.0);
	vec2 square = floor(home / lamp_cell);
	vec2 lamp = (square + texelFetch(lamps, ivec2(mod(square, period / lamp_cell)), 0).rg) * lamp_cell;
	float at_lamp = 1.0 - step(1.6, max(abs(cell.x + 0.5 - lamp.x), abs(cell.y + 0.5 - lamp.y)));
	float row = floor((entrance - place.z) / 5.0) * 5.0;
	float since = (lit - row) / 12.0;
	float on = smoothstep(0.0, 0.05, since);
	// A tube catches twice before it burns.
	on *= since > 0.5 ? 1.0 : step(0.35, hash12(vec2(floor(since * 24.0), own * 91.0 + row)));
	float faint = step(own, 0.30) * mix(0.35, 1.0, hash12(wrapped + 41.0));
	float dies = hash12(wrapped + 17.0);
	float burns = blaze * (failing < dies ? 1.0 : step(failing, dies + 0.10) * step(0.5, hash12(vec2(floor(clock * 22.0), dies * 57.0))));
	float full = step(own, 0.17) * mix(0.25, 1.0, hash12(wrapped + 41.0)) * 0.20;
	float dirt = texture(ground_map, home / 3.1).r * 0.5 + 0.5;
	float soft = mix(0.75, 1.0, smoothstep(0.0, 0.35, edge));
	float glow = max(max(mix(faint * energy, full, burns), at_lamp * step(0.2, own) * lamp_energy) * on, at_lamp * step(0.2, own) * lamp_energy * glimmer) * panel * dirt * soft;
	float gone = step(0.93, own);
	ALBEDO = mix(vec3(0.02), vec3(0.16, 0.17, 0.165) * dirt, panel) * (1.0 - gone * 0.9);
	ROUGHNESS = 0.9;
	EMISSION = vec3(0.70, 0.93, 1.0) * glow * (1.0 - gone);
}
