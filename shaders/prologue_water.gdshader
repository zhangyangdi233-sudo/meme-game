shader_type spatial;
// The prologue's floor: a hand's breadth of black water over old concrete, and nothing to light it but the white door
// (planner, 2026-12-16). The door is mirrored by reckoning, not by screen space: each place asks where its ripples send
// the eye, with the waves too fine for the picture spread over several looks, so the door far off draws out into a long
// streak and close by stays a trembling shape.
render_mode cull_back;

uniform sampler2D concrete_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
// The shining frame and the doorway in it: left, right, bottom, top; where they stand; what each sends out.
uniform vec4 door = vec4(-0.70, 0.70, 0.0, 2.42);
uniform vec4 doorway = vec4(-0.53, 0.53, 0.0, 2.17);
uniform float door_at = -17.93;
uniform vec3 door_light = vec3(0.0);
uniform vec3 doorway_light = vec3(0.0);
// Rings the player's steps leave: where, how long ago (seconds, below zero for none), how strong.
const int RINGS = 10;
uniform vec4 rings[10];

const int LOOKS = 12;

varying vec3 place;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// The slope of one set of slow waves.
vec2 swell(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash(i), b = hash(i + vec2(1.0, 0.0)), c = hash(i + vec2(0.0, 1.0)), d = hash(i + vec2(1.0, 1.0));
	return du * (vec2(b - a, c - a) + (a - b - c + d) * u.yx);
}

// The slope a ring has at `off` from its middle, `age` seconds after it was struck.
vec2 ring(vec2 off, float age, float strength) {
	float r = max(length(off), 0.001);
	float from_front = r - 0.10 - age * 0.46;
	float wave = exp(-pow(from_front / (0.07 + 0.05 * age), 2.0)) * sin(from_front * (74.0 - 12.0 * min(age, 2.0)));
	return off / r * wave * strength * exp(-age * 1.15) / (0.5 + r * 1.6);
}

float within(vec2 hit, vec4 frame, float soft) {
	vec2 inside = smoothstep(vec2(-soft), vec2(soft), hit - frame.xz) * smoothstep(vec2(-soft), vec2(soft), frame.yw - hit);
	return inside.x * inside.y;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = place.xz;
	vec3 look = normalize(CAMERA_POSITION_WORLD - place);
	float span = max(length(dFdx(at)), length(dFdy(at)));

	vec2 slope = swell(at * 1.7 + vec2(TIME * 0.11, TIME * 0.07)) * 0.0090;
	slope += swell(at * 4.1 - vec2(TIME * 0.16, TIME * 0.05)) * 0.0064 * (1.0 - smoothstep(0.03, 0.20, span));
	slope += swell(at.yx * 11.0 + vec2(TIME * 0.23, -TIME * 0.19)) * 0.0040 * (1.0 - smoothstep(0.01, 0.07, span));
	float close = 1.0 - smoothstep(0.012, 0.07, span);
	for (int index = 0; index < RINGS && close > 0.0; index++) {
		if (rings[index].z >= 0.0 && rings[index].z < 4.0) {
			slope += ring(at - rings[index].xy, rings[index].z, 0.17 * rings[index].w) * close;
		}
	}

	// The concrete under the water is as good as black; only close by the door does one see that it is there.
	vec2 uv = at / 2.4;
	vec3 slab = texture(concrete_base, uv + slope * 1.6).rgb;
	vec3 bump = texture(concrete_normal, uv).rgb * 2.0 - 1.0;
	float deep = texture(masks, at / 8.3).g * 0.62 + texture(masks, at / 3.1 + 0.37).g * 0.38;
	slab = vec3(dot(slab, vec3(0.3, 0.59, 0.11)));
	vec3 base = vec3(0.0082, 0.0093, 0.0115) * (0.60 + 1.2 * slab) * mix(1.15, 0.70, smoothstep(0.35, 0.75, deep));

	// Looks: the waves the picture cannot show are spread over them, along the line of sight most of all. A few of them
	// are steep: they carry the streak on towards the eye, fainter and fainter.
	float fine = mix(0.011, 0.034, smoothstep(0.008, 0.22, span));
	vec2 away = normalize(-look.xz);
	vec2 beside = vec2(-away.y, away.x);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 mirrored = vec3(0.0);
	if (place.z > door_at) {
		for (int index = 0; index < LOOKS; index++) {
			float share = (float(index) + jitter) / float(LOOKS);
			float along = (share - 0.5) * 2.0;
			// Even shares of a bell curve.
			along = sign(along) * (pow(abs(along), 1.5) * 1.8 + pow(abs(along), 5.0) * 7.5);
			float aside = fract(share * 5.0 + jitter * 1.618) * 2.0 - 1.0;
			vec2 tilt = -slope + fine * (away * along + beside * aside * (0.30 + 0.16 * abs(along)));
			vec3 n = normalize(vec3(tilt.x, 1.0, tilt.y));
			vec3 r = reflect(-look, n);
			r.y = abs(r.y) + 0.0005;
			if (r.z < -0.0005) {
				float far = (door_at - place.z) / r.z;
				vec2 hit = place.xy + r.xy * far;
				float soft = 0.010 + far * 0.0045;
				float fresnel = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, look), 0.0, 1.0), 5.0);
				mirrored += mix(door_light, doorway_light, within(hit, doorway, soft)) * within(hit, door, soft) * fresnel;
			}
		}
		mirrored /= float(LOOKS);
	}

	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y) + vec3(bump.x, 0.0, -bump.y) * 0.25);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = base;
	ROUGHNESS = 0.3;
	SPECULAR = 0.0;
	EMISSION = mirrored;
}

// The white door's own lamps are strong, for its frame's sake: what they throw on the floor is held where the eye would
// hold it. The water's shine is reckoned above.
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 arriving = LIGHT_COLOR * ATTENUATION * nl / PI;
	DIFFUSE_LIGHT += arriving / (1.0 + 0.16 * max(arriving.r, max(arriving.g, arriving.b)));
}
