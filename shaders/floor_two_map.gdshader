shader_type canvas_item;
// The phone's map: the plan of floor two (`plan`) wherever it has been seen (`seen`), black everywhere else.
render_mode unshaded;

uniform sampler2D plan : repeat_disable, filter_linear;
uniform sampler2D seen : repeat_disable, filter_linear;
// The part of the plan that is shown: its upper left corner and its size.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
// X is held: the phone goes green too.
uniform float green = 0.0;

void fragment() {
	vec2 at = part.xy + UV * part.zw;
	vec4 drawn = texture(plan, at);
	float shown = smoothstep(0.35, 0.65, texture(seen, at).r) * drawn.a;
	// Its strength is left alone, so that the map fades with the phone.
	COLOR.rgb = mix(drawn.rgb * shown, vec3(0.157, 0.471, 0.290), 0.30 * green);
}
