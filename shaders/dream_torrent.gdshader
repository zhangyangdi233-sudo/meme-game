shader_type spatial;
render_mode world_vertex_coords, cull_disabled;

// The red water bursting out of the elevator: a sheet lifted into a heap that stands in the doorway, breaks over the sill
// and spreads as it falls. UV.y runs from the car's back wall out into the hall, UV.x across.

#include "res://shaders/dream_common.gdshaderinc"

uniform vec3 door = vec3(0.0);
uniform float back = 1.7;
uniform float out_to = 9.0;
// How high it stands in the doorway, and how far its front has come.
uniform float head = 0.0;
uniform float front = 0.0;
// Whether it lies in the car as well. Once the elevator rides on with the player it runs before the doors only.
uniform bool in_car = true;
uniform vec3 water = vec3(0.110, 0.0005, 0.0015);

varying float thick;
varying vec2 flat_at;
varying float run;

float heap(vec2 f, out vec2 at) {
	float z = mix(-back, out_to, f.y);
	float s = f.x * 2.0 - 1.0;
	float outside = max(z, 0.0);
	float half_width = z < 0.0 ? 0.62 : 0.56 + outside * 0.55 + outside * outside * 0.02;
	at = vec2(s * half_width, z);
	float fall = exp(-outside * 0.52) * mix(1.0, 0.72, smoothstep(0.0, 0.4, outside));
	float profile = z < 0.02 ? 1.0 : pow(max(1.0 - pow(abs(s), 2.6), 0.0), 0.75);
	float coming = smoothstep(0.0, 1.1, front - z + (vnoise(vec2(s * 3.0, clock * 2.0)) - 0.5) * 1.2);
	vec2 flow = vec2(at.x * 1.6, z * 1.1 - clock * 5.2);
	float rough = vnoise(flow * 1.3) * 0.55 + vnoise(flow * 3.1 + 7.0) * 0.30 + vnoise(flow * 7.3) * 0.15;
	float lump = head * fall * profile * (0.55 + 0.95 * rough);
	lump += 0.16 * head * smoothstep(1.4, 0.0, abs(z - 1.5)) * profile * vnoise(vec2(at.x * 4.0, clock * 7.0));
	if (!in_car) {
		coming *= smoothstep(0.03, 0.30, z - 0.16 * vnoise(vec2(at.x * 5.0, clock * 0.7)));
	}
	return lump * coming;
}

void vertex() {
	vec2 at;
	vec2 other;
	float h = heap(UV, at);
	float e = 0.012;
	vec2 ax;
	vec2 az;
	float hx = heap(UV + vec2(e, 0.0), ax);
	float hz = heap(UV + vec2(0.0, e), az);
	vec3 here = vec3(at.x, h, at.y);
	vec3 n = cross(vec3(az.x, hz, az.y) - here, vec3(ax.x, hx, ax.y) - here);
	NORMAL = normalize(n.y < 0.0 ? -n : n);
	VERTEX = door + here + vec3(0.0, 0.012, 0.0);
	thick = h;
	flat_at = at;
	run = at.y;
}

void fragment() {
	if (thick < 0.018) {
		discard;
	}
	vec2 flow = vec2(flat_at.x * 5.0, run * 2.6 - clock * 11.0);
	float plain = vnoise(flow) + 0.5 * vnoise(flow * 2.3 + 11.0);
	float a = plain + 0.25 * vnoise(flow * 5.1);
	float b = vnoise(flow + vec2(0.35, 0.0)) + 0.5 * vnoise((flow + vec2(0.35, 0.0)) * 2.3 + 11.0);
	float c = vnoise(flow + vec2(0.0, 0.35)) + 0.5 * vnoise((flow + vec2(0.0, 0.35)) * 2.3 + 11.0);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(plain - b, 0.0, plain - c) * 0.55);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Once the rush is over it is only dark water lying on the sill.
	float force = smoothstep(0.18, 1.1, head);
	float foam = smoothstep(1.05, 1.5, a) * smoothstep(0.0, 1.0, run + 0.6) * clamp(head * 1.2, 0.0, 1.0);
	foam = max(foam, smoothstep(0.10, 0.02, thick) * 0.35 * force);
	ALBEDO = mix(water, vec3(0.34, 0.035, 0.030), foam * 0.75);
	ROUGHNESS = mix(0.05, 0.40, foam);
	SPECULAR = 0.5;
	// The car's lamp shines through it where it is thin and near.
	EMISSION = vec3(0.16, 0.004, 0.001) * exp(-max(run, 0.0) * 0.55) * (0.25 + 0.75 * exp(-thick * 1.6)) * (0.6 + 0.6 * plain) * mix(0.06, 1.0, force);
	BACKLIGHT = vec3(0.35, 0.01, 0.008) * exp(-thick * 3.0) * mix(0.10, 1.0, force);
}
