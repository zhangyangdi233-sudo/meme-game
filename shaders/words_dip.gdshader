shader_type spatial;
// What a glass makes of the hand that reaches through it: all that is behind the plane z = 0 of the hand's world is seen
// as the glass shows things -- in dots on a screen, dull and wet behind a window. A bright line runs where it goes in.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 ink : source_color = vec4(0.62, 1.0, 0.72, 1.0);
uniform vec4 ground : source_color = vec4(0.01, 0.10, 0.05, 1.0);
uniform vec4 rim : source_color = vec4(0.80, 1.0, 0.86, 1.0);
uniform float dots : hint_range(0.0, 1.0) = 1.0;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float grain = 5.0;
varying vec3 at;
varying vec3 across;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	across = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float wave = 0.0012 * sin(at.x * 420.0 + TIME * 7.0) + 0.0009 * sin(at.y * 610.0 - TIME * 9.0);
	float behind = smoothstep(0.0012, -0.0012, at.z + wave);
	float light = clamp(dot(normalize(across), normalize(vec3(-0.30, 0.78, 0.55))) * 0.55 + 0.45, 0.0, 1.0);
	vec2 cell = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * FRAGCOORD.xy / grain;
	float spot = length(fract(cell) - 0.5);
	float printed = smoothstep(0.09, -0.09, spot - sqrt(light) * 0.60);
	vec3 seen = mix(ground.rgb, ink.rgb, mix(light, printed, dots));
	float line = exp(-pow((at.z + wave) / 0.0016, 2.0));
	ALBEDO = mix(seen, rim.rgb, line);
	ALPHA = max(behind * amount, line * rim.a);
}
