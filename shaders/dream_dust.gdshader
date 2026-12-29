shader_type spatial;
render_mode world_vertex_coords, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Dust hanging in the air of the first room: every mote turns to the eye, drifts, and shines only where light falls on it.
// INSTANCE_CUSTOM is (phase, size, pace, brightness).

#include "res://shaders/dream_common.gdshaderinc"

// The room the motes keep to, and how tall the picture is in points.
uniform vec3 low = vec3(-2.5, 0.05, -19.0);
uniform vec3 high = vec3(2.5, 3.6, 1.5);
uniform vec3 walker = vec3(0.0);

varying float strength;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 span = high - low;
	// They sink slowly, and the warm air under the window takes them up again.
	vec3 drift = vec3(sin(clock * 0.11 + own.x * 19.0) * 0.5 + clock * 0.012, sin(clock * 0.17 + own.x * 31.0) * 0.25 - clock * 0.016 * own.z, cos(clock * 0.09 + own.x * 47.0) * 0.6);
	vec3 at = low + mod(root + drift - low, span);
	vec3 off = at - walker;
	at.xz += normalize(off.xz + vec2(0.001)) * smoothstep(0.9, 0.0, length(off.xz)) * 0.35;
	float away = distance(at, CAMERA_POSITION_WORLD);
	float size = mix(0.0016, 0.0046, own.y * own.y);
	// Never smaller than about a point of the picture: farther away it gets fainter instead.
	float shown = max(size, away * 0.00115);
	vec2 corner = (UV - 0.5) * 2.0;
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y) * shown;
	NORMAL = INV_VIEW_MATRIX[2].xyz;
	float here = smoothstep(2.5, 4.5, gathered - max(gather_from - at.z, 0.0) * 0.62);
	strength = (size * size) / (shown * shown) * own.w * here * smoothstep(0.20, 0.55, away) * smoothstep(15.0, 7.0, away);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(1.0);
	ALPHA = smoothstep(1.0, 0.25, d) * strength;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.55;
}
