shader_type spatial;
// The basement's television (source_assets/basement_real_v1/make_tv.py), one mesh of many stuffs. Vertex colour: r worn,
// g open, b a number of each part's own, a what it is made of / 8. VERTEX is in the set's own space.
render_mode cull_back;

#include "basement_light.gdshaderinc"

uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D print_map : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 place;
varying vec3 facing;
varying vec3 own;
varying vec3 own_facing;
varying float gloss;

// Where the picture is in the set's own space, from its middle, and half its size.
const vec4 SCREEN = vec4(-0.050, 0.319, 0.233, 0.175);
const float GLOW = 2.6;

void vertex() {
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
	own = VERTEX;
	own_facing = NORMAL;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Value noise with its slope: x the value, yzw how it changes.
vec4 bumps(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	vec3 u = f * f * (3.0 - 2.0 * f);
	vec3 du = 6.0 * f * (1.0 - f);
	float a = hash(i), b = hash(i + vec3(1, 0, 0)), c = hash(i + vec3(0, 1, 0)), d = hash(i + vec3(1, 1, 0));
	float e = hash(i + vec3(0, 0, 1)), g = hash(i + vec3(1, 0, 1)), h = hash(i + vec3(0, 1, 1)), k = hash(i + vec3(1, 1, 1));
	float k1 = b - a, k2 = c - a, k3 = e - a, k4 = a - b - c + d, k5 = a - c - e + h, k6 = a - b - e + g, k7 = -a + b + c - d + e - g - h + k;
	return vec4(a + k1 * u.x + k2 * u.y + k3 * u.z + k4 * u.x * u.y + k5 * u.y * u.z + k6 * u.z * u.x + k7 * u.x * u.y * u.z,
		du * vec3(k1 + k4 * u.y + k6 * u.z + k7 * u.y * u.z, k2 + k5 * u.z + k4 * u.x + k7 * u.z * u.x, k3 + k6 * u.x + k5 * u.y + k7 * u.x * u.y));
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 on = normalize(own_facing);
	int stuff = int(floor(COLOR.a * 8.0));
	float worn = COLOR.r;
	vec2 at = abs(on.y) > 0.6 ? own.xz : (abs(on.x) > abs(on.z) ? own.zy : own.xy);
	vec4 near = texture(masks, at / 0.31);
	vec4 far = texture(masks, at / 1.3 + 0.17);
	vec4 ink = vec4(0.0);
	bool printed = stuff == 4;
	if (printed) {
		ink = texture(print_map, UV);
		stuff = COLOR.r < 0.25 ? 1 : (COLOR.r < 0.75 ? 2 : 0);
		worn = 0.0;
	}
	vec3 base;
	float rough;
	float metal = 0.0;
	float grain = 0.0;
	if (stuff == 0) {
		// Moulded in a warm grey once; sun and smoke have yellowed it, more on top than below.
		base = mix(vec3(0.395, 0.375, 0.325), vec3(0.430, 0.385, 0.285), clamp(0.35 + 0.35 * on.y + 0.5 * (far.g - 0.5), 0.0, 1.0));
		rough = 0.47;
		grain = 0.34;
		// Handled and rubbed edges are smoother and paler, the grain worn off.
		base = mix(base, base * 1.22, worn * 0.6);
		rough = mix(rough, 0.34, worn * 0.7);
		grain *= 1.0 - 0.8 * worn;
	} else if (stuff == 1) {
		base = vec3(0.0165, 0.0160, 0.0155);
		rough = 0.40;
		grain = 0.22;
		base = mix(base, vec3(0.040, 0.038, 0.036), worn * 0.7);
		rough = mix(rough, 0.28, worn * 0.6);
		grain *= 1.0 - 0.8 * worn;
	} else if (stuff == 2) {
		// Brushed across.
		float brushed = hash(vec3(floor(own.y * 9000.0), COLOR.b * 91.0, 3.0));
		base = vec3(0.50, 0.49, 0.46) * (0.88 + 0.16 * brushed * (1.0 - smoothstep(0.2, 0.8, fwidth(own.y * 9000.0))));
		rough = 0.30 + 0.12 * near.g;
		metal = 0.45;
	} else if (stuff == 3) {
		base = vec3(0.0135);
		rough = 0.72;
		grain = 0.15;
	} else if (stuff == 5) {
		vec2 thread = own.xy * 1250.0;
		float seen = 1.0 - smoothstep(0.25, 0.8, fwidth(thread.x));
		base = vec3(0.022, 0.021, 0.020) * (1.0 + 0.7 * seen * sin(thread.x * TAU) * sin(thread.y * TAU));
		rough = 0.95;
	} else {
		// The lamp's lens, not lit.
		base = vec3(0.14, 0.006, 0.005);
		rough = 0.12;
	}
	// The spark-eroded grain of the mould, a third of a millimetre across.
	vec3 pushed = n;
	float span = length(fwidth(own));
	if (grain > 0.0) {
		float fine = 1.0 - smoothstep(0.00012, 0.00040, span);
		float coarse = 1.0 - smoothstep(0.0003, 0.0010, span);
		vec4 a = bumps(own * 2900.0);
		vec4 b = bumps(own * 1250.0 + 7.0);
		vec3 slope = a.yzw * 0.55 * fine + b.yzw * 0.60 * coarse;
		slope -= on * dot(slope, on);
		pushed = normalize(on - slope * grain);
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(pushed, 0.0)).xyz);
		base *= 1.0 + 0.16 * grain * ((a.x - 0.5) * fine + (b.x - 0.5) * coarse);
		// What the grain no longer shows by itself is still there as a duller sheen.
		rough += 0.10 * grain * (1.0 - fine);
	}
	if (printed) {
		vec3 tone = stuff == 1 ? vec3(0.46, 0.45, 0.41) : vec3(0.022, 0.021, 0.020);
		float rubbed = 1.0 - 0.45 * smoothstep(0.62, 0.85, near.g);
		base = mix(base, tone, ink.a * rubbed);
		metal *= 1.0 - ink.a;
		rough = mix(rough, 0.5, ink.a);
	}
	// Grime has gathered only in the seams, and where fingers go round the knobs.
	float corner = 1.0 - smoothstep(0.18, 0.72, COLOR.g + 0.14 * (near.g - 0.5));
	if (stuff == 0) {
		base *= mix(vec3(1.0), vec3(0.46, 0.39, 0.29), corner * 0.70);
		base *= 1.0 - 0.07 * smoothstep(0.35, 0.8, near.g);
	}
	rough = mix(rough, 0.75, corner * 0.4);
	// Dust lies on top, thin on the front edge where hands have been.
	float settled = smoothstep(0.55, 0.97, on.y) * (0.45 + 0.55 * near.r) * smoothstep(0.35, 0.9, COLOR.g);
	float film = stuff == 1 ? 0.05 + 0.10 * near.g : 0.0;
	base = mix(base, vec3(0.235, 0.220, 0.185), clamp(settled * 0.42 + film * 0.22, 0.0, 1.0));
	rough = mix(rough, 0.86, settled * 0.75 + film * 0.5);
	ALBEDO = base;
	ROUGHNESS = clamp(rough, 0.10, 1.0);
	METALLIC = metal * (1.0 - settled);
	SPECULAR = 0.5;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.30;
	IRRADIANCE = vec4(light_at(place, normalize(facing)) * mix(0.3, 1.0, COLOR.g), 1.0);
	// The picture shines on what stands round it: into the mask's steps, a little over the front.
	vec2 past = max(abs(own.xy - SCREEN.xy) - SCREEN.zw, 0.0);
	float away = length(past);
	float sees = clamp(0.5 + 0.5 * dot(on, normalize(vec3(SCREEN.xy - own.xy, 0.12))), 0.0, 1.0);
	float lit = exp(-away / 0.030) * 0.55 + 0.035 * exp(-away / 0.16);
	EMISSION = base * BACK_CRT * lamps.z * GLOW * lit * sees * step(0.2, own.z) * COLOR.g;
	gloss = rough;
}

// As the renderer's own (GGX), but for the television's own light: that stands before the glass for the room's sake, and
// would burn out the very front it is meant to come from.
void light() {
	vec3 tint = LIGHT_COLOR;
	float own_light = step(tint.r * 3.0, tint.g) * step(tint.b * 3.0, tint.g);
	vec3 arriving = tint * ATTENUATION * mix(1.0, 0.06, own_light);
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nv = max(dot(NORMAL, VIEW), 0.0001);
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float a = max(gloss * gloss, 0.01);
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float spread = a2 / (PI * d * d);
	float seen = 0.5 / max(nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2), 0.0001);
	vec3 face = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 fresnel = face + (1.0 - face) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	DIFFUSE_LIGHT += arriving * nl / PI * (1.0 - METALLIC);
	SPECULAR_LIGHT += arriving * nl * spread * seen * fresnel;
}
