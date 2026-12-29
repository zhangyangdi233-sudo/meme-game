shader_type spatial;
// The television on, with nothing to show: the green of the model's standby glass as a tube gives it, brightest in the
// middle, in lines, through a mask of stripes, with a little noise crawling in it.
render_mode unshaded, cull_back;

uniform vec3 phosphor : source_color = vec3(0.30, 1.0, 0.44);
uniform float strength = 1.15;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 off = (UV - 0.5) * 2.0;
	float bowl = 1.0 - 0.62 * dot(off * off, vec2(0.55, 0.62)) - 0.22 * pow(max(abs(off.x), abs(off.y)), 9.0);
	float lines = UV.y * 240.0;
	float drawn = 1.0 - smoothstep(0.22, 0.55, fwidth(lines));
	float line = 0.86 + 0.14 * cos(lines * TAU);
	float stripes = UV.x * 420.0;
	float close = 1.0 - smoothstep(0.18, 0.45, fwidth(stripes));
	float third = fract(stripes) * 3.0;
	vec3 mask = vec3(smoothstep(0.95, 0.65, abs(third - 0.5)), smoothstep(0.95, 0.65, abs(third - 1.5)), smoothstep(0.95, 0.65, abs(third - 2.5)));
	float snow = hash(floor(UV * vec2(320.0, 240.0)) + floor(TIME * 25.0) * 17.0);
	float hum = 0.975 + 0.025 * sin((UV.y + TIME * 0.11) * TAU);
	// A vertical blank that creeps through now and then.
	float bar = exp(-pow((fract(UV.y - TIME * 0.071) - 0.5) * 22.0, 2.0)) * 0.05;
	vec3 color = phosphor * bowl * hum * (1.0 + bar);
	color *= mix(1.0, line, drawn);
	color *= 0.94 + 0.12 * mix(0.5, snow, drawn);
	// Where the picture is brightest the phosphor goes pale.
	color += vec3(0.16, 0.10, 0.12) * pow(max(bowl, 0.0), 4.0) * 0.6;
	color *= mix(vec3(1.0), 0.55 + 1.15 * mask, close);
	ALBEDO = color * strength;
}
