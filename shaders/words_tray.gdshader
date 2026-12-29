shader_type spatial;
// The white tray behind a lighted panel, where the part with the word on it was broken out: a flat sheet that looks as deep as the tray is, for every
// eye by itself. Its strip of diodes is dead; what light there is comes in from the panel beside it, which still burns, and from the room.
render_mode unshaded, cull_back, shadows_disabled;
uniform vec2 gap_size = vec2(0.19, 0.103);
uniform float gap_deep = 0.020;
// How bright white paper is in this room, and the panel beside the gap (both linear); the panel is on this side of it: -1 left, 1 right.
uniform vec3 gap_room = vec3(0.3);
uniform vec3 gap_panel = vec3(0.36, 0.42, 0.38);
uniform float gap_side = -1.0;
instance uniform float gap_burns = 1.0;
// (Names of their own: a floor may put its own functions into this.)
varying vec3 on_sheet;
varying vec3 seen_from;

void vertex() {
	on_sheet = VERTEX;
	seen_from = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}

float speck(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float jagged(float along) {
	float n = along * 260.0;
	return mix(speck(floor(n)), speck(floor(n) + 1.0), fract(n));
}

void fragment() {
	vec3 to = normalize(on_sheet - seen_from);
	vec2 half_size = gap_size * 0.5;
	vec2 safe = mix(vec2(-1.0), vec2(1.0), greaterThanEqual(to.xy, vec2(0.0))) * max(abs(to.xy), vec2(1e-5));
	vec2 sides = (sign(safe) * half_size - on_sheet.xy) / safe;
	float back = gap_deep / max(-to.z, 1e-4);
	float t = min(back, min(sides.x, sides.y));
	vec3 on = on_sheet + to * t;
	float down = clamp(-on.z / gap_deep, 0.0, 1.0);
	bool ground = back <= min(sides.x, sides.y);
	// how near a corner of the tray is: less light gets there
	vec2 off = half_size - abs(on.xy);
	float corner = ground ? smoothstep(0.0, 0.020, off.x) * 0.45 + smoothstep(0.0, 0.020, off.y) * 0.55 : mix(1.0, 0.55, down);
	float from_panel = clamp(0.5 + gap_side * on.x / gap_size.x, 0.0, 1.0);
	from_panel = 0.10 + 0.90 * from_panel * from_panel * from_panel;
	vec3 white = vec3(0.74, 0.73, 0.68);
	if (ground) {
		// the strip and what is on it
		vec2 strip = abs(on.xy) - vec2(half_size.x - 0.014, 0.0062);
		if (max(strip.x, strip.y) < 0.0) {
			white = vec3(0.80, 0.80, 0.77);
			float along = (on.x + half_size.x - 0.014) / (gap_size.x - 0.028) * 6.0;
			vec2 diode = vec2((fract(along) - 0.5) * (gap_size.x - 0.028) / 6.0, on.y);
			if (abs(diode.x) < 0.0027 && abs(diode.y) < 0.0023) {
				white = vec3(0.74, 0.58, 0.16) * (abs(diode.x) < 0.0017 && abs(diode.y) < 0.0014 ? 1.0 : 1.25);
			} else if (abs(on.y) > 0.0050) {
				white *= 0.93;
			}
		} else {
			white *= mix(1.0, 0.62, smoothstep(0.0035, 0.0, max(strip.x, strip.y)) * step(on.y, 0.0));	// its shadow
		}
		float smear = speck(floor(on.x * 90.0) + floor(on.y * 40.0) * 17.0);
		white *= 0.96 + 0.04 * smear;
	}
	vec3 lit_panel = gap_panel * mix(0.10, 1.0, gap_burns);
	vec3 seen = white * corner * (gap_room * 0.34 * (1.0 - 0.45 * down) + lit_panel * from_panel * 0.20);
	// the broken edge of the panel: the plate itself, seen from its side, with light in it
	vec2 edge = half_size - abs(on_sheet.xy);
	float chipped = 0.0008 + 0.0013 * jagged(edge.x < edge.y ? on_sheet.y : on_sheet.x);
	float near_edge = min(edge.x, edge.y);
	if (near_edge < chipped) {
		seen = mix(lit_panel * 0.62, gap_room * 0.55, smoothstep(0.0, chipped, near_edge) * 0.5);
	}
	ALBEDO = seen;
}
