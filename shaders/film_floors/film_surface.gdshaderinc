// A copy of floor two's hotel_surface.gdshaderinc for the film maps, which adds a new colour, the air of a film and lamps that run (`air`, `chase`, `recolour`).
// Everything the surfaces of floor two share: baked light, relief under baked light, what shiny things mirror, noise.
// Places and directions are in the axes of the Blender level: x right, y ahead, z up. All of it is reckoned in the mesh's own space, the one its light
// was baked in, so a piece may be put down, turned or stretched anywhere.

// A piece may wear these and floor two's own shaders at once, so the numbers a copy of a mesh has (`instance uniform`) come in the same order in both.
// This one is not asked here: nothing of a film is cut by the X-ray's frames.
instance uniform float cut = 0.0;
uniform sampler2DArray lm_light : filter_linear, repeat_disable;	// light on white paper, one page per layer
const float LIGHT_UNIT = 1.0 / 64.0;									// lm_light holds the light 64 times as bright: packed for the card, what is nearly dark would lose its shades otherwise
uniform sampler2DArray lm_dir : filter_linear, repeat_disable;		// where most of it comes from
uniform sampler3D noise_box : filter_linear, repeat_enable;			// 16 cells of Perlin noise, 0.5 + 0.5 * noise
instance uniform vec4 lm_shift = vec4(0.0, 0.0, 0.0, 1.0);			// pages, u, v and level of this copy of the mesh
uniform float lit = 1.0;												// all the lamps: a blink puts them out
uniform vec4 dimmed = vec4(0.0, 0.0, 0.0, 1.0);							// one crossing whose lamps flicker: x, y, how far that reaches, how bright they are
// --- what the film maps add (scripts/world/film_floors): a surface of the hotel in the colours of a film, and the air of that film
uniform vec3 recolour = vec3(1.0);										// its own light and dark, a new hue
uniform float recolour_ref = 0.0;										// how bright the surface was on the average; 0: as it is
uniform float recolour_rough = 1.0;										// below 1: wetter
uniform vec4 air = vec4(0.0);											// light the air sends to the eye when one looks through a great deal of it, and how much of it a metre has
uniform vec4 air_glow = vec4(0.0, 0.0, 0.0, 1.0);						// where the air is brightest (a place of the map), and how far that reaches (metres)
uniform vec4 chase = vec4(0.0);											// lamps that light up one after the other: their way (x, y), how many waves a metre, how strongly
uniform float chase_time = 0.0;
uniform vec3 for_eye = vec3(0.0);										// not filmed: exposure and white balance; filmed (0), that is the lens's business
// What shiny surfaces mirror: a picture all round, taken in the middle of such a place and blurred for every roughness, laid onto the walls of the
// place the piece belongs to. It is reckoned in the mesh's own space too, so a corridor that is turned over mirrors its own lamps.
uniform samplerCubeArray mirror_pictures : filter_linear_mipmap, repeat_disable;
uniform vec4 mirror_even[9];												// light on white paper in the middle of those places by the way it faces, a place in x, y, z, w each
instance uniform vec4 mirror_at = vec4(0.0, 0.0, 0.0, -1.0);			// x, y where the place begins (or its middle), its heading in quarter turns, which picture
instance uniform vec4 mirror_size = vec4(0.8, -3.6, 2.18, 1.09);		// half its width; its half length, or minus the length after which it repeats; height; eye
// The lamps themselves are not in that picture: every mesh knows the ones it sees. A row per mesh, three texels per lamp: place and radius, the way it
// shines and the tangent of half its cone, its light straight on and the share of it that shines all round.
uniform sampler2D lamp_table : filter_nearest, repeat_disable;
// Which lamps of the mesh a place sees, two bits for each: a page like the light, but most of it is the same over wide areas. So every different square of 8 x 8 texels
// is kept once, with the row and the column beyond it, and a map says which one lies where.
uniform sampler2D lm_seen : filter_nearest, repeat_disable, hint_default_white;
uniform sampler2D lm_seen_where : filter_nearest, repeat_disable, hint_default_black;
const int SEEN_SQUARE = 8;
const int SEEN_IN_A_ROW = 455;
instance uniform vec2 lamps = vec2(0.0);								// row, how many
uniform float glow_follows = 0.0;										// 1: what glows here hangs on the same switch as the lamps
// How much of an even light a surface gives back: x root of the cosine to the eye, y roughness; r, g for paint, paper, plastic, b, a for metal (dfg.py).
uniform sampler2D back_table : filter_linear, repeat_disable;
const float BACK_SIZE = 64.0;
const float MIRROR_ROUGH = 6.0;											// copy m of a picture is what roughness m / 6 sees
const float MIRROR_LIT = 0.030;											// light on white paper in a corridor that is lit

const float DIR_RANGE = 2.5;
const float NOISE_CELLS = 16.0;

varying vec3 w_place;
varying vec3 w_normal;
varying vec3 w_tangent;
varying vec3 w_side;
varying vec3 w_lm;
varying flat vec2 w_rect;						// first and last texel of the patch of light this triangle belongs to, first + 4096 * last
varying vec3 w_eye;								// where the eye is
varying vec3 w_grown;							// how much longer than wide the model stands there: what is laid in metres stays in metres
varying float s_f0;								// for light(), set by every fragment(): reflection straight on
varying float s_lit;							// and how bright the baked light is here

vec3 to_plan(vec3 v) {
	return vec3(v.x, -v.z, v.y);
}

vec3 from_plan(vec3 v) {
	return vec3(v.x, v.z, -v.y);
}

vec3 eye_place(mat4 model, mat4 inv_view) {								// turned and stretched, not sheared
	vec3 v = inv_view[3].xyz - model[3].xyz;
	return to_plan(vec3(dot(model[0].xyz, v) / dot(model[0].xyz, model[0].xyz), dot(model[1].xyz, v) / dot(model[1].xyz, model[1].xyz),
			dot(model[2].xyz, v) / dot(model[2].xyz, model[2].xyz)));
}

vec3 seen_normal(vec3 n, mat4 model, mat4 view) {
	n = from_plan(n);
	n = model[0].xyz * (n.x / dot(model[0].xyz, model[0].xyz)) + model[1].xyz * (n.y / dot(model[1].xyz, model[1].xyz)) + model[2].xyz * (n.z / dot(model[2].xyz, model[2].xyz));
	return normalize((view * vec4(n, 0.0)).xyz);
}

vec3 grown(mat4 model) {												// 1, 1, 1 unless a room is drawn out one way only
	vec3 s = to_plan(vec3(length(model[0].xyz), length(model[1].xyz), -length(model[2].xyz)));
	return s / min(s.x, min(s.y, s.z));
}

vec2 grown_uv(vec2 uv, vec3 t, vec3 b, vec3 by) {
	return uv * vec2(length(t * by), length(b * by));
}

vec3 pattern_place(vec3 p) {											// every copy of a mesh gets its own noise
	return p * w_grown + vec3(lm_shift.y * 37.0, lm_shift.z * 23.0, lm_shift.x * 3.0);
}

vec3 light_place(vec2 uv2) {
	float page = floor(uv2.x);
	return vec3(uv2.x - page + lm_shift.y, uv2.y + lm_shift.z, page + lm_shift.x);
}

// Where to read the light. Seen edge on, a pixel lies outside its triangle and would read what is stored next to it.
vec3 light_spot() {
	vec2 size = vec2(textureSize(lm_light, 0).xy);
	vec2 last = floor(w_rect / 4096.0);
	vec2 first = w_rect - last * 4096.0;
	return vec3(clamp(w_lm.xy, (first + 0.5) / size + lm_shift.yz, (last + 0.5) / size + lm_shift.yz), w_lm.z);
}

// --- arithmetic of the Blender nodes

float divide(float a, float b) {
	return b != 0.0 ? a / b : 0.0;
}

vec3 unit(vec3 v) {
	float l = length(v);
	return l > 1e-9 ? v / l : vec3(0.0);
}

float grey(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 turn_z(vec3 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(c * v.x - s * v.y, s * v.x + c * v.y, v.z);
}

vec2 up(vec2 uv) {														// Blender counts from the bottom of a picture
	return vec2(uv.x, 1.0 - uv.y);
}

vec4 picture(sampler2D t, vec2 uv) {									// only for textures of one kind: Godot wants the same settings in every call
	return texture(t, up(uv));
}

vec4 inside(vec4 c, vec2 uv) {											// nothing beyond the edges of a picture
	return any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0))) ? vec4(0.0) : c;
}

float noise_at(vec3 p) {
	return textureLod(noise_box, p / NOISE_CELLS, 0.0).r * 2.0 - 1.0;
}

float fbm(vec3 p, float detail, float rough, float lacunarity) {
	float sum = 0.0;
	float amp = 1.0;
	float most = 0.0;
	int n = int(detail);
	for (int i = 0; i <= n; i++) {
		sum += noise_at(p) * amp;
		most += amp;
		amp *= rough;
		p *= lacunarity;
	}
	float rest = detail - float(n);
	float a = 0.5 * sum / most + 0.5;
	if (rest <= 0.0) {
		return a;
	}
	return mix(a, 0.5 * (sum + noise_at(p) * amp) / (most + amp) + 0.5, rest);
}

// How much of a pixel (foot wide) a line covers that is full up to a and gone at b on either side of it: finer than a pixel it fades, it does not flicker.
float thin(float d, float a, float b, float foot) {
	float wide = 0.5 * (a + b);
	foot = max(foot, 1e-7);
	float far = clamp((wide + 0.5 * foot - d) / foot, 0.0, 1.0) * min(2.0 * wide / foot, 1.0);
	return mix(1.0 - smoothstep(a, b, d), far, smoothstep(0.5, 1.5, foot / (b - a)));
}

float foot_of(float v) {
	return length(vec2(dFdx(v), dFdy(v)));
}

float fresnel_glass(float c, float ior) {
	c = abs(c);
	float g = ior * ior - 1.0 + c * c;
	if (g <= 0.0) {
		return 1.0;
	}
	g = sqrt(g);
	float a = (g - c) / (g + c);
	float b = (c * (g + c) - 1.0) / (c * (g - c) + 1.0);
	return 0.5 * a * a * (1.0 + b * b);
}

// --- relief

vec3 mapped_normal(vec3 c, float strength, vec3 t, vec3 b, vec3 n) {
	vec3 m = c * 2.0 - 1.0;
	vec3 r = unit(m.x * t + m.y * b + m.z * n);
	return unit(n + (r - n) * max(strength, 0.0));
}

// slope: a picture of dh/du and dh/dv per texture width, k = its value at full scale; scale = texture widths per metre
vec3 sloped(vec2 slope, float k, vec2 scale, float strength, float reach, vec3 t, vec3 b, vec3 n) {
	vec2 s = (slope * 2.0 - 1.0) * k * scale * reach;
	vec3 r = unit(n - t * s.x - b * s.y);
	return unit(mix(n, r, max(strength, 0.0)));
}

vec3 bumped(float h, float strength, float reach, vec3 p, vec3 n) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec3 rx = cross(py, n);
	vec3 ry = cross(n, px);
	float det = dot(px, rx);
	vec3 slope = dFdx(h) * rx + dFdy(h) * ry;
	vec3 r = unit(abs(det) * n - reach * sign(det) * slope);
	return unit(mix(n, r, max(strength, 0.0)));
}

// --- light

// Where r meets the walls of the place, seen from where its picture was taken; far: how long the way there is.
vec3 met(vec3 p, vec3 r, out float far) {
	float turned = mirror_at.z * PI * 0.5;
	float c = cos(turned);
	float s = sin(turned);
	vec3 a = p - vec3(mirror_at.xy, 0.0);
	a = vec3(c * a.x - s * a.y, s * a.x + c * a.y, a.z);				// x across, y along
	vec3 d = vec3(c * r.x - s * r.y, s * r.x + c * r.y, r.z);
	float span = abs(mirror_size.y);
	bool repeats = mirror_size.y < 0.0;
	a.x = clamp(a.x, -mirror_size.x + 0.01, mirror_size.x - 0.01);
	a.z = clamp(a.z, 0.01, mirror_size.z - 0.01);
	vec3 way = vec3(d.x > 0.0 ? mirror_size.x - a.x : mirror_size.x + a.x, span, d.z > 0.0 ? mirror_size.z - a.z : a.z) / max(abs(d), vec3(1e-4));
	if (!repeats) {
		a.y = clamp(a.y, -span + 0.01, span - 0.01);
		way.y = (d.y > 0.0 ? span - a.y : span + a.y) / max(abs(d.y), 1e-4);
	}
	far = repeats ? min(way.x, way.z) : min(way.x, min(way.y, way.z));
	vec3 hit = a + d * far;
	if (repeats) {
		hit.y = mod(hit.y, span) - 0.5 * span;
	}
	hit.z -= mirror_size.w;
	return hit;
}

// A corridor repeats itself. A rough surface sees more than the piece between two joints: towards one the picture goes over into that of the next piece.
float joint(float y, float zone, out float next) {
	next = y + (y > 0.0 ? mirror_size.y : -mirror_size.y);
	return mirror_size.y < 0.0 ? 0.5 * smoothstep(1.0 - zone, 1.0, abs(y) / (-0.5 * mirror_size.y)) : 0.0;
}

vec3 mirrored_there(vec3 hit, float far, float rough) {
	float lod = rough * MIRROR_ROUGH + max(log2(far / max(length(hit), 0.05)), 0.0) * step(0.04, rough);
	return textureLod(mirror_pictures, vec4(hit, mirror_at.w), lod).rgb;
}

// Light that comes back from the walls of the place along r.
vec3 mirrored(vec3 p, vec3 r, float rough) {
	float far;
	float next;
	vec3 hit = met(p, r, far);
	vec3 c = mirrored_there(hit, far, rough);
	float share = joint(hit.y, clamp(rough * 1.5, 0.001, 1.0), next);
	return share > 0.004 ? mix(c, mirrored_there(vec3(hit.x, next, hit.z), far, rough), share) : c;
}

float even_there(vec3 d, vec4 which) {
	d = normalize(d);
	return dot(which, mirror_even[0] + mirror_even[1] * d.x + mirror_even[2] * d.y + mirror_even[3] * d.z + mirror_even[4] * (d.x * d.y) + mirror_even[5] * (d.y * d.z)
			+ mirror_even[6] * (3.0 * d.z * d.z - 1.0) + mirror_even[7] * (d.x * d.z) + mirror_even[8] * (d.x * d.x - d.y * d.y));
}

// The light a sheet of white paper would get there from the walls, floor and ceiling of the place (not from its lamps) if it faced along r.
float evenly(vec3 p, vec3 r) {
	float far;
	float next;
	vec3 hit = met(p, r, far);
	vec4 which = vec4(lessThan(abs(vec4(0.0, 1.0, 2.0, 3.0) - mirror_at.w), vec4(0.5)));
	float share = joint(hit.y, 1.0, next);
	return max(mix(even_there(hit, which), even_there(vec3(hit.x, next, hit.z), which), share), 0.0);
}

vec4 back_at(float facing, float rough) {
	return texture(back_table, vec2(sqrt(facing), rough) * ((BACK_SIZE - 1.0) / BACK_SIZE) + 0.5 / BACK_SIZE);
}

// Metal: what the first glance off the rough surface loses comes out of it after a second one.
vec3 metal_back(vec3 colour, vec4 back) {
	vec3 once = colour * back.b + back.a;
	float all = back.b + back.a;
	vec3 mean = colour + (1.0 - colour) / 21.0;
	return once + once * mean * (1.0 - all) / (1.0 - mean * (1.0 - all));
}

// How bright a lamp is, seen at an angle: a cone (Cycles' spread) and the glow of its glass.
float shine(float c, float tangent, float wide) {
	float t = sqrt(max(1.0 - c * c, 0.0)) / max(c, 1e-4);
	return wide + (tangent > 0.0 ? (1.0 - wide) * max(1.0 - t / tangent, 0.0) : 0.0);
}

// What the four texels around a spot see, and how much each of them counts there, as any picture is blended.
uvec4 seen_around(vec3 spot, out vec4 near) {
	ivec2 page = textureSize(lm_light, 0).xy;
	vec2 at = spot.xy * vec2(page) - 0.5 + 1.0 / 512.0;
	ivec2 low = max(ivec2(floor(at)), ivec2(0));
	vec2 w = at - vec2(low);
	near = vec4((1.0 - w.x) * w.y, w.x * w.y, w.x * (1.0 - w.y), (1.0 - w.x) * (1.0 - w.y));
	ivec2 square = low / SEEN_SQUARE;
	vec3 which = floor(texelFetch(lm_seen_where, ivec2(square.x, square.y + int(spot.z + 0.5) * (page.y / SEEN_SQUARE)), 0).rgb * 255.0 + 0.5);
	int number = int(dot(which, vec3(1.0, 256.0, 65536.0)) + 0.5);
	ivec2 from = ivec2(number % SEEN_IN_A_ROW, number / SEEN_IN_A_ROW) * (SEEN_SQUARE + 1) + low - square * SEEN_SQUARE;
	vec2 between = (vec2(from) + 1.0) / vec2(textureSize(lm_seen, 0));			// where the four texels meet
	return uvec4(textureGather(lm_seen, between, 0) * 255.0 + 0.5) + 256u * uvec4(textureGather(lm_seen, between, 1) * 255.0 + 0.5);
}

// The lamps as this surface mirrors them, those that are seen from here (spot: where its light is stored).
// open: what they would give a sheet of white paper that lies here and leans to the side look.
vec3 lamps_mirrored(vec3 p, vec3 n, vec3 geo_n, vec3 look, vec3 to_eye, float rough, vec3 f0, vec3 spot, out float open) {
	vec3 sum = vec3(0.0);
	open = 0.0;
	float nv = max(dot(n, to_eye), 0.1);									// seen edge on a pixel lies beyond its triangle, and its normal is a guess
	float a0 = rough * rough;
	int row = int(lamps.x + 0.5);
	int many = int(lamps.y + 0.5);
	vec4 near;
	uvec4 bits = seen_around(spot, near);
	vec3 r = reflect(-to_eye, n);
	float foot = length(fwidth(r));
	for (int i = 0; i < many; i++) {
		vec4 at = texelFetch(lamp_table, ivec2(i * 3, row), 0);
		vec4 way = texelFetch(lamp_table, ivec2(i * 3 + 1, row), 0);
		vec4 light = texelFetch(lamp_table, ivec2(i * 3 + 2, row), 0);
		vec3 v = at.xyz - p;
		float d = length(v);
		vec3 l = v / d;
		float nl = dot(n, l);
		float c = dot(way.xyz, way.xyz) > 0.5 ? -dot(l, way.xyz) : 1.0;
		float seen = dot(vec4((bits >> uvec4(uint(2 * i))) & uvec4(3u)), near) / 3.0;
		if (c <= 0.0 || seen <= 0.0) {
			continue;
		}
		float size = at.w / d;
		float omega = PI * size * size * c;
		float bright = shine(c, way.w, light.w);
		open += seen * grey(light.rgb) * bright * omega / PI * max(dot(look, l), 0.0) * step(0.0, dot(geo_n, l));
		if (nl <= 0.0) {
			continue;
		}
		vec3 h = normalize(l + to_eye);
		float nh = clamp(dot(n, h), 0.0, 1.0);
		float a2 = a0 * a0 + 0.25 * size * size;								// as wide as the lamp at least
		float q = nh * nh * (a2 - 1.0) + 1.0;
		float g = 0.5 / mix(2.0 * nl * nv, nl + nv, sqrt(a2));
		vec3 f = f0 + (1.0 - f0) * pow(1.0 - clamp(dot(l, h), 0.0, 1.0), 5.0);
		float blurred = min(omega * nl * g * a2 / (PI * q * q), 1.0);
		float soft = 2.0 * a0 / size;										// how far the roughness spreads the picture of the lamp, against its radius
		if (soft < 1.0) {													// glass and polish show the lamp itself: a disc with an edge
			float t = dot(way.xyz, way.xyz) > 0.5 ? dot(v, way.xyz) / min(dot(r, way.xyz), -1e-4) : d;
			float from_middle = t > 0.0 ? length(r * t - v) / at.w : 9.0;
			float edge = clamp(soft + 0.5 * foot / size, 0.02, 1.0);
			blurred = mix((1.0 - smoothstep(1.0 - edge, 1.0 + edge, from_middle)) * min(size / max(foot, size), 1.0), blurred, smoothstep(0.5, 1.0, soft));
		}
		sum += light.rgb * f * (bright * seen * blurred);
	}
	return sum;
}

// The surface's own normal leaning to where r goes, as far as light was baked for (54.7 degrees).
vec3 leaning(vec3 r, vec3 geo_n) {
	float up_share = dot(r, geo_n);
	vec3 aside = r - geo_n * up_share;
	float wide = length(aside);
	return normalize(geo_n + aside * (min(wide / max(up_share, 1e-3), 1.4142) / max(wide, 1e-5)));
}

float chasing(vec3 p) {
	return chase.w == 0.0 ? 1.0 : 1.0 + chase.w * (2.0 * smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(TAU * (dot(p.xy, chase.xy) * chase.z - chase_time))) - 0.6);
}

// What the air between the eye and the surface does to the light that comes through it. The nearer the look goes past the place where it glows, the brighter it is.
vec3 through_air(vec3 seen) {
	if (air.a <= 0.0) {
		return seen;
	}
	vec3 way = w_place - w_eye;
	float far = length(way);
	vec3 to_glow = air_glow.xyz - w_eye;
	float along = clamp(dot(to_glow, way / far), 0.0, far);
	float aside = distance(air_glow.xyz, w_eye + way / far * along);
	float keeps = exp(-air.a * far);
	return seen * keeps + air.rgb * ((1.0 - keeps) * mix(0.10, 1.0, exp(-aside * aside / (air_glow.w * air_glow.w))) * lm_shift.w * lit);
}

float level_here() {
	float flickers = dimmed.w == 1.0 ? 1.0 : mix(dimmed.w, 1.0, smoothstep(0.25 * dimmed.z, dimmed.z, distance(w_place.xy, dimmed.xy)));
	return lm_shift.w * lit * flickers * chasing(w_place);
}

// The baked light where a storey's lamps are out: the little that falls in from elsewhere (level below 0.1) has no bright spots beside the lamps.
vec3 lit_at(vec3 baked, float level) {
	float spot = max(baked.r, max(baked.g, baked.b));
	return baked * level * (level < 0.1 ? min(1.0, 0.03 / max(spot, 1e-5)) : 1.0);
}

vec3 baked_light(vec3 lm, vec3 n, vec3 geo_n) {
	vec3 e = lit_at(texture(lm_light, lm).rgb * LIGHT_UNIT, level_here());
	vec3 d = (texture(lm_dir, lm).rgb * 2.0 - 1.0) * DIR_RANGE;
	return e * clamp(1.0 + dot(d, n - geo_n), 0.0, 3.0);
}

// Returns how bright the baked light is; fragment() keeps it in s_lit.
float finish_surface(vec3 colour, float metal, float rough, float f0, vec3 n, vec3 glow, vec3 sheen, vec3 geo_n, vec3 to_eye, mat4 model, mat4 view,
		out vec3 o_albedo, out float o_metal, out float o_rough, out float o_spec, out vec3 o_normal, out vec3 o_glow) {
	vec3 spot = light_spot();
	vec3 light = baked_light(spot, n, geo_n);
	if (recolour_ref > 0.0) {
		colour = recolour * clamp(grey(colour) / recolour_ref, 0.0, 1.6);
	}
	rough *= recolour_rough;
	// a normal that turned away from the eye would mirror what lies behind the wall
	float away = dot(n, to_eye);
	n = away < 0.02 ? unit(n + to_eye * (0.02 - away)) : n;
	float facing = clamp(dot(n, to_eye), 0.0, 1.0);
	// relief that is finer than a pixel makes the surface rougher instead of making it sparkle
	vec3 dx = dFdx(n);
	vec3 dy = dFdy(n);
	float spread = min(0.18, 0.25 * (dot(dx, dx) + dot(dy, dy)));
	colour = clamp(colour, vec3(0.0), vec3(1.0));
	o_albedo = colour;
	o_metal = clamp(metal, 0.0, 1.0);
	o_rough = clamp(sqrt(sqrt(rough * rough * rough * rough + spread)), 0.03, 1.0);
	o_spec = clamp(sqrt(f0 / 0.16), 0.0, 1.0);
	o_normal = seen_normal(n, model, view);
	vec4 back = back_at(facing, o_rough);
	float layer = clamp(f0 * back.r + back.g, 0.0, 1.0);
	vec3 shiny = mix(vec3(layer), metal_back(colour, back), o_metal);
	float level = level_here();
	o_glow = glow * mix(1.0, level, glow_follows) + light * (colour * (1.0 - o_metal) * (1.0 - layer) + sheen * (0.053 + 0.42 * pow(1.0 - facing, 1.25)));
	float straight = grey(texture(lm_light, spot).rgb * LIGHT_UNIT);
	vec3 front = mix(vec3(f0), colour, o_metal);
	vec3 r = reflect(-to_eye, unit(mix(n, geo_n, 0.8 * o_rough)));			// the picture is blurred as for a smooth surface: relief on top of that would show twice
	vec3 look = leaning(r, geo_n);
	float open = 0.0;
	if (lamps.y > 0.5) {
		o_glow += lamps_mirrored(w_place, n, geo_n, look, to_eye, o_rough, front, spot, open) * level;
	}
	if (mirror_at.w >= 0.0) {
		// In a gap, at the foot of a door, behind a frame less light comes from the mirrored side than in the open. What is mirrored there is the door, not
		// the corridor: it is as much weaker. Where the surroundings are brighter than in the picture (a drinks machine, a window) it is stronger.
		open += evenly(w_place, look) * (0.5 + 0.5 * dot(look, geo_n));
		vec3 most = (texture(lm_dir, spot).rgb * 2.0 - 1.0) * DIR_RANGE;
		float turned = 1.0 + dot(most, look - geo_n);						// away from the lamps there is still what comes back from the floor
		turned = 0.5 * (turned + sqrt(turned * turned + 0.2));
		float share = clamp(straight * turned / max(open, 1e-6), 0.0, 1.5);
		o_glow += mirrored(w_place, r, o_rough) * shiny * (share * level);
	}
	o_glow = through_air(o_glow);
	if (for_eye.x > 0.0) {
		vec3 x = o_glow * for_eye;
		o_glow = x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14);
	}
	return grey(light);
}

// The lamps of the level are baked, so they only add their highlight: light_specular 0.5. A lamp that moves or switches has light_specular 1.0
// and lights the surface as well. (SPECULAR_AMOUNT is twice light_specular for lamps.)
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (nl > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float nv = clamp(dot(NORMAL, VIEW), 0.03, 1.0);
		float a = ROUGHNESS * ROUGHNESS;
		a = clamp(a + 0.02, 0.0, 1.0);									// a lamp is a disc, not a point
		float a2 = a * a;
		float q = nh * nh * (a2 - 1.0) + 1.0;
		float d = a2 / (PI * q * q);
		float g = 0.5 / mix(2.0 * nl * nv, nl + nv, a);
		vec3 f = mix(vec3(s_f0), ALBEDO, METALLIC);
		f += (1.0 - f) * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
		vec3 c = LIGHT_COLOR * ATTENUATION * nl;
		// a baked lamp casts no shadow, but where it cannot reach the baked light is weaker than the lamp alone would make it
		float seen = SPECULAR_AMOUNT > 1.5 ? 1.0 : clamp(s_lit * PI / max(grey(c), 1e-6), 0.0, 1.0);
		SPECULAR_LIGHT += c * min(d * g, 60.0) * f * min(SPECULAR_AMOUNT, 1.0) * seen * seen;
		if (SPECULAR_AMOUNT > 1.5) {
			DIFFUSE_LIGHT += c * (1.0 - METALLIC) / PI;
		}
	}
}
