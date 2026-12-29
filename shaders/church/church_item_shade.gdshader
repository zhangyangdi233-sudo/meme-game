shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled;
// Where a thing lies on the cloth less light gets to it: darkest right under it, gone a finger's breadth further out. The quad lies on the cloth.
#include "church_light.gdshaderinc"

uniform vec4 lies = vec4(-0.06, 0.0, 0.06, 0.0);	// from end to end of the thing, in the quad's own metres (x, z)
uniform vec2 thick = vec2(0.0052, 0.0046);			// how thick it is at either end
uniform float dark = 0.80;

varying vec2 own;

void vertex() {
	w_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX.xz;
	// The cloth is not quite flat: this lies a few millimetres nearer to the eye than it, on the same spot of the picture.
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.xyz *= 1.0 - 0.006 / length(seen.xyz);
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	if (drowned(CAMERA_POSITION_WORLD, w_at)) {
		discard;
	}
	vec2 along = lies.zw - lies.xy;
	float share = clamp(dot(own - lies.xy, along) / dot(along, along), 0.0, 1.0);
	float off = distance(own, lies.xy + along * share);
	float r = mix(thick.x, thick.y, share);
	float near = 1.0 - smoothstep(r * 0.2, r * 1.9, off);
	float far = 1.0 - smoothstep(r, r * 6.0, off);
	ALBEDO = vec3(1.0 - dark * near * near) * (1.0 - 0.26 * far * far);
}
