shader_type canvas_item;
// The room behind something held up to be read: out of focus and dim.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float away = 0.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 7.0 * away;
	vec3 room = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.39996;
		room += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * px * sqrt(float(i) + 0.5), 2.6 * away).rgb;
	}
	room /= 12.0;
	vec2 off = UV - 0.5;
	COLOR = vec4(room * mix(1.0, 0.34, away) * (1.0 - away * 0.9 * dot(off, off)), 1.0);
}
