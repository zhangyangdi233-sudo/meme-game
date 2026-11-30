shader_type canvas_item;
// The main menu's restart black hole (#107), drawn over the whole menu from what is already on screen.
// `formation` 0..1 grows it while START is held: a small dark core with the menu bending and turning around it.
// `swallow` 0..1 then turns everything into it, faster near the core, until the screen is black.
// `fade` 1..0 lifts the black off the menu again. Pure shader: no textures of its own.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
// In the rect's own pixels.
uniform vec2 center = vec2(0.0);
uniform vec2 rect_size = vec2(1.0);
uniform float formation : hint_range(0.0, 1.0) = 0.0;
uniform float swallow : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;

const float CORE_RADIUS = 0.035; // of the screen diagonal, once fully formed
const float LENS_RADIUS = 0.12;
const float FORM_TWIST = 1.6;
const float SWALLOW_TWIST = 9.0;

vec2 rotate(vec2 v, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}

void fragment() {
	float diag = length(rect_size);
	vec2 p = UV * rect_size;
	vec2 d = p - center;
	float r = length(d) / diag;
	float eased_swallow = swallow * swallow * (3.0 - 2.0 * swallow);
	float lens = formation * exp(-(r * r) / (LENS_RADIUS * LENS_RADIUS));
	// Twist and pull grow toward the core; the swallow takes the whole screen with it.
	float late = eased_swallow * eased_swallow * eased_swallow;
	float twist = FORM_TWIST * lens + SWALLOW_TWIST * eased_swallow / (r * 4.0 + 0.25);
	float pull = 1.0 + 0.6 * lens + 1.5 * eased_swallow + 40.0 * late;
	vec2 q = center + rotate(d, twist) * pull;
	vec2 sample_uv = SCREEN_UV + (q - p) / rect_size;
	vec3 color = textureLod(screen_texture, sample_uv, 0.0).rgb;
	// Off the screen there is nothing left to show.
	vec2 inside = step(vec2(0.0), sample_uv) * step(sample_uv, vec2(1.0));
	color *= inside.x * inside.y;
	float core = CORE_RADIUS * formation + 1.2 * late;
	float edge = 0.012 + 0.05 * eased_swallow;
	// No core at all until it starts forming, nor while the black only fades.
	float dark = (1.0 - smoothstep(core, core + edge, r)) * clamp((formation + swallow) * 10.0, 0.0, 1.0);
	// A faint pale rim where the light bends around the core.
	float rim = formation * pow(1.0 - eased_swallow, 3.0) * exp(-pow((r - core - edge) / 0.006, 2.0)) * 0.35;
	color = mix(color + rim, vec3(0.0), dark);
	color = mix(color, vec3(0.0), fade);
	COLOR = vec4(color, 1.0);
}
