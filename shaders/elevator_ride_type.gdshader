shader_type canvas_item;
// The worn type of the page that falls apart (`elevator_ride_broken.gd`): one byte a pixel, how much ink is there.
varying vec4 ink;

void vertex() {
	ink = COLOR;
}

void fragment() {
	COLOR = vec4(ink.rgb, ink.a * texture(TEXTURE, UV).r);
}
