// Everything the surfaces of floor two share: baked light, relief under baked light, what shiny things mirror, noise.
// Places and directions are in the axes of the Blender level: x right, y ahead, z up. All of it is reckoned in the mesh's own space, the one its light
// was baked in, so a piece may be put down, turned or stretched anywhere.
// What is there only in some of the floor's looks wears a twin of its shader with CUT defined, and a wall's twin CUT_BACK as well (`FloorTwoPieces`).

#include "res://shaders/floor_two_looks.gdshaderinc"

uniform sampler2DArray lm_light : filter_linear, repeat_disable;	// light on white paper, in pages
uniform sampler2DArray lm_dir : filter_linear, repeat_disable;		// where most of it comes from
uniform sampler2DArray lm_looks : filter_linear, repeat_disable, hint_default_black;	// the light of the five other looks, half as fine
// Most of a page is empty. Only squares with something in them are kept, each with the texels beyond its right and its lower edge, side by side on sheets
// (`tools/cut_light_pages.gd`). These say in which column, row and sheet a square lies; the first of all is an empty one.
uniform sampler2D lm_where : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D lm_looks_where : filter_nearest, repeat_disable, hint_default_black;
const float KEPT = 128.0;												// a side of such a square in texels
const float KEPT_ROOM = 132.0;											// and with what lies beyond its edges
uniform vec4 dyes[5];													// the colour of this material in them; a 0: it keeps its own
uniform float looks_baked = 1.0;										// 0: these pages have no light of other looks
uniform float dye_ref = 1.0;											// how bright the middle of the material is by itself
uniform sampler3D noise_box : filter_linear, repeat_enable;			// 16 cells of Perlin noise, 0.5 + 0.5 * noise
instance uniform vec4 lm_shift = vec4(0.0, 0.0, 0.0, 1.0);			// pages, u, v and level of this copy of the mesh
uniform float lit = 1.0;												// all the lamps: a blink puts them out
uniform vec4 dimmed = vec4(0.0, 0.0, 0.0, 1.0);							// one crossing whose lamps flicker: x, y, how far that reaches, how bright they are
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
uniform sampler2DArray lm_seen : filter_nearest, repeat_disable, hint_default_white;
uniform sampler2D lm_seen_where : filter_nearest, repeat_disable, hint_default_black;
const float SEEN_SQUARE = 8.0;
const float SEEN_ROOM = 9.0;
const float SEEN_IN_A_ROW = 455.0;
instance uniform vec2 lamps = vec2(0.0);								// row, how many
uniform float glow_follows = 0.0;										// 1: what glows here hangs on the same switch as the lamps; 2: it is a lamp, and dark altogether when it is out; -1: it is to be read, also in the dark look
// How much of an even light a surface gives back: x root of the cosine to the eye, y roughness; r, g for paint, paper, plastic, b, a for metal (dfg.py).
uniform sampler2D back_table : filter_linear, repeat_disable;
const float BACK_SIZE = 64.0;
const float MIRROR_ROUGH = 6.0;											// copy m of a picture is what roughness m / 6 sees
const float MIRROR_LIT = 0.030;											// light on white paper in a corridor that is lit

const vec3 BACK = vec3(0.33, 0.31, 0.28);								// the bare board of a wall that ends in the middle of it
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

#ifdef CUT
// First of all in fragment(): what is not there in the look it would be seen in.
void cut_away(mat4 model, mat4 inv_view) {
	if (is_cut_off((model * vec4(from_plan(w_place), 1.0)).xyz, inv_view[3].xyz)) {
		discard;
	}
}
#endif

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

// A page of light in texels: twice as wide as high.
vec2 page_size() {
	return vec2(float(textureSize(lm_where, 0).x)) * vec2(KEPT, 0.5 * KEPT);
}

// Where a place of a page lies on the sheets. The same four texels are blended there, by the same shares.
vec3 on_sheet(vec3 spot, vec2 page, sampler2D where, vec2 sheet) {
	vec2 at = spot.xy * page - 0.5;
	vec2 low = floor(at + 1.0 / 2048.0);
	vec2 square = floor(low / KEPT);
	vec3 place = floor(texelFetch(where, ivec2(square + vec2(0.0, floor(spot.z + 0.5) * page.y / KEPT)), 0).rgb * 255.0 + 0.5);
	return vec3((place.xy * KEPT_ROOM + low - square * KEPT + 0.5 + max(at - low, vec2(1.0 / 2048.0))) / sheet, place.z);
}

// Where to read the light. Seen edge on, a pixel lies outside its triangle and would read what is stored next to it.
vec3 light_spot() {
	vec2 size = page_size();
	vec2 last = floor(w_rect / 4096.0);
	vec2 first = w_rect - last * 4096.0;
	return vec3(clamp(w_lm.xy, (first + 0.5) / size + lm_shift.yz, (last + 0.5) / size + lm_shift.yz), w_lm.z);
}

// The light of another look: its pages are half as fine, and a texel of theirs holds four of one and the same patch. Where a page has no light of that look
// there is that of the hotel, in the look's own tint.
vec3 light_in_look(vec3 spot, vec3 as_it_is, int look) {
	int page = int(spot.z + 0.5);
	vec4 four = texelFetch(looks_table, ivec2((page / 4) % 8, PAGE_ROWS + page / 32), 0);
	int layer = looks_baked < 0.5 ? 0 : int(four[page % 4] + 0.5);
	vec4 always = texelFetch(looks_table, ivec2(3, LOOK_ROWS + look), 0);
	if (layer == 0) {
		return as_it_is * texelFetch(looks_table, ivec2(5, LOOK_ROWS + look), 0).rgb + always.rgb;
	}
	vec2 whole = page_size();
	vec2 size = 0.5 * whole;
	vec2 last = floor(w_rect / 4096.0);
	vec2 first = w_rect - last * 4096.0;
	vec2 shift = floor(lm_shift.yz * whole + 0.5);
	vec2 at = clamp(w_lm.xy, (floor((first + shift) * 0.5) + 0.5) / size, (floor((last + shift) * 0.5) + 0.5) / size);
	vec3 there = on_sheet(vec3(at, float(layer - 1 + look - 1)), size, lm_looks_where, vec2(textureSize(lm_looks, 0).xy));
	return texture(lm_looks, there).rgb * always.a + always.rgb;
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
	vec2 page = page_size();
	vec2 at = spot.xy * page - 0.5 + 1.0 / 512.0;
	vec2 low = max(floor(at), vec2(0.0));
	vec2 w = at - low;
	near = vec4((1.0 - w.x) * w.y, w.x * w.y, w.x * (1.0 - w.y), (1.0 - w.x) * (1.0 - w.y));
	vec2 square = floor(low / SEEN_SQUARE);
	vec3 which = floor(texelFetch(lm_seen_where, ivec2(square + vec2(0.0, floor(spot.z + 0.5) * page.y / SEEN_SQUARE)), 0).rgb * 255.0 + 0.5);
	float number = dot(which, vec3(1.0, 256.0, 65536.0));
	vec2 sheet = vec2(textureSize(lm_seen, 0).xy);
	float rows = floor(sheet.y / SEEN_ROOM + 0.5);								// of squares on one sheet
	float row = floor((number + 0.5) / SEEN_IN_A_ROW);
	float layer = floor((row + 0.5) / rows);
	vec2 from = vec2(number - row * SEEN_IN_A_ROW, row - layer * rows) * SEEN_ROOM + low - square * SEEN_SQUARE;
	vec3 between = vec3((from + 1.0) / sheet, layer);							// where the four texels meet
	return uvec4(textureGather(lm_seen, between, 0) * 255.0 + 0.5) + 256u * uvec4(textureGather(lm_seen, between, 1) * 255.0 + 0.5);
}

// The lamps as this surface mirrors them, those that are seen from here (spot: where its light is stored).
// open: what they would give a sheet of white paper that lies here and leans to the side look.
vec3 lamps_mirrored(vec3 p, vec3 n, vec3 geo_n, vec3 look, vec3 to_eye, float rough, vec3 f0, vec3 spot, int film, mat4 model, out float open) {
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
			float edge = clamp(soft + 0.5 * foot / size, way.w < 0.0 ? 0.65 : 0.02, 1.0);	// below nought: a screen, which is no disc and shows no rim
			blurred = mix((1.0 - smoothstep(1.0 - edge, 1.0 + edge, from_middle)) * min(size / max(foot, size), 1.0), blurred, smoothstep(0.5, 1.0, soft));
		}
		vec3 burns = film == 0 ? vec3(1.0) : lamp_in_look(film, on_plan((model * vec4(from_plan(at.xyz), 1.0)).xyz));
		sum += light.rgb * burns * f * (bright * seen * blurred);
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

float level_here() {
	float flickers = dimmed.w == 1.0 ? 1.0 : mix(dimmed.w, 1.0, smoothstep(0.25 * dimmed.z, dimmed.z, distance(w_place.xy, dimmed.xy)));
	return lm_shift.w * lit * flickers;
}

float level_in(int look) {
#ifdef CUT
	return level_here() * beside_gap(look, w_place);
#else
	return level_here();
#endif
}

// The baked light where a storey's lamps are out: the little that falls in from elsewhere (level below 0.1) has no bright spots beside the lamps.
vec3 lit_at(vec3 baked, float level) {
	float spot = max(baked.r, max(baked.g, baked.b));
	return baked * level * (level < 0.1 ? min(1.0, 0.03 / max(spot, 1e-5)) : 1.0);
}

// The light that is stored for a place, and where most of it comes from.
vec3 stored_light(vec3 spot, out vec3 most) {
	vec3 there = on_sheet(spot, page_size(), lm_where, vec2(textureSize(lm_light, 0).xy));
	most = texture(lm_dir, there).rgb * 2.0 - 1.0;
	return texture(lm_light, there).rgb;
}

// The light of a look as it falls on the relief of a surface.
vec3 on_relief(vec3 in_look, vec3 most, vec3 n, vec3 geo_n, int look) {
	float relief = look > 0 ? DIR_RANGE * texelFetch(looks_table, ivec2(1, LOOK_ROWS + look), 0).w : DIR_RANGE;
	return lit_at(in_look, level_in(look)) * clamp(1.0 + dot(most * relief, n - geo_n), 0.0, 3.0);
}

// What white paper would send out here, in the look it is seen in: for those that mix their light themselves.
vec3 paper_here(vec3 spot, vec3 n, vec3 geo_n, mat4 model, mat4 inv_view) {
	vec3 most;
	vec3 stored = stored_light(spot, most);
	if (looks_on < 0.5) {
		return on_relief(stored, most, n, geo_n, 0);
	}
	vec3 air;
	float lets_past;
	int look = look_through((model * vec4(from_plan(w_place), 1.0)).xyz, inv_view[3].xyz, air, lets_past);
	return lets_past * graded(look, on_relief(look > 0 ? light_in_look(spot, stored, look) : stored, most, n, geo_n, look));
}

// The lights that make the air glow, as this surface mirrors them.
vec3 glows_mirrored(vec3 in_world, vec3 n, vec3 geo_n, vec3 to_eye, float rough, vec3 f0, int look, mat4 model) {
	vec3 sum = vec3(0.0);
	int many = int(texelFetch(looks_table, ivec2(0, 0), 0).z + 0.5);
	vec3 r = reflect(-to_eye, n);
	for (int i = 0; i < many; i++) {
		vec4 at = texelFetch(looks_table, ivec2(i * 2, GLOW_ROW), 0);
		if (int(at.w + 0.5) != look) {
			continue;
		}
		vec4 light = texelFetch(looks_table, ivec2(i * 2 + 1, GLOW_ROW), 0);
		vec3 v = to_plan(transpose(mat3(model)) * (at.xyz - in_world));
		float faces = smoothstep(0.15, 0.5, dot(geo_n, v));				// the wall that the sheet hangs on never sees it
		if (faces <= 0.0) {
			continue;
		}
		vec3 aside = r * dot(v, r) - v;
		v += aside * min(light.a / max(length(aside), 1e-4), 1.0);		// the point of it that is mirrored
		float d = length(v);
		vec3 l = v / d;
		float nl = dot(n, l);
		if (nl <= 0.0) {
			continue;
		}
		vec3 h = normalize(l + to_eye);
		float nh = clamp(dot(n, h), 0.0, 1.0);
		float nv = max(dot(n, to_eye), 0.1);
		float a = max(rough * rough, 0.02);
		float wide = min(a + 0.5 * light.a / d, 1.0);
		float q = nh * nh * (a * a - 1.0) + 1.0;
		float g = 0.5 / mix(2.0 * nl * nv, nl + nv, a);
		vec3 f = f0 + (1.0 - f0) * pow(1.0 - clamp(dot(l, h), 0.0, 1.0), 5.0);
		sum += light.rgb * f * (faces * nl * g * a * a / (PI * q * q) * (a * a) / (wide * wide) / (d * d + 0.3));
	}
	return sum;
}

// Returns how bright the baked light is; fragment() keeps it in s_lit.
float finish_surface(vec3 colour, float metal, float dull, float f0, vec3 n, vec3 glow, vec3 sheen, vec3 geo_n, vec3 to_eye, mat4 model, mat4 view,
		out vec3 o_albedo, out float o_metal, out float o_rough, out float o_spec, out vec3 o_normal, out vec3 o_glow) {
#ifdef CUT_BACK
	if (dot(to_eye, to_eye) > 2.0) {									// a wall that a frame has cut open, from behind: its twin says so by this one's length
		to_eye *= 0.5;
		n = geo_n;
		colour = BACK;
		metal = 0.0;
		dull = 0.95;
		f0 = 0.02;
		glow = vec3(0.0);
		sheen = vec3(0.0);
	}
#endif
	int look = 0;
	vec3 air = vec3(0.0);
	float lets_past = 1.0;
	vec3 in_world = vec3(0.0);
	if (looks_on > 0.5) {
		in_world = (model * vec4(from_plan(w_place), 1.0)).xyz;
		look = look_through(in_world, -(transpose(mat3(view)) * view[3].xyz), air, lets_past);
		if (look > 0 && dyes[look - 1].a > 0.5) {
			colour = dyes[look - 1].rgb * min(grey(colour) / dye_ref, 1.6);
		}
	}
	vec3 spot = light_spot();
	vec3 most;
	vec3 stored = stored_light(spot, most);
	vec3 in_look = look > 0 ? light_in_look(spot, stored, look) : stored;
	vec3 light = on_relief(in_look, most, n, geo_n, look);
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
	o_rough = clamp(sqrt(sqrt(dull * dull * dull * dull + spread)), 0.03, 1.0);
	o_spec = clamp(sqrt(f0 / 0.16), 0.0, 1.0);
	o_normal = seen_normal(n, model, view);
	vec4 back = back_at(facing, o_rough);
	float layer = clamp(f0 * back.r + back.g, 0.0, 1.0);
	vec3 shiny = mix(vec3(layer), metal_back(colour, back), o_metal);
	float level = level_in(look);
	o_glow = glow * (glow_follows > 1.5 ? level * smoothstep(0.045, 0.3, level) : glow_follows < 0.0 ? (look == 4 ? 0.10 : 1.0) : mix(1.0, level, glow_follows)) + light * (colour * (1.0 - o_metal) * (1.0 - layer) + sheen * (0.053 + 0.42 * pow(1.0 - facing, 1.25)));
	float straight = grey(stored);
	vec3 front = mix(vec3(f0), colour, o_metal);
	vec3 r = reflect(-to_eye, unit(mix(n, geo_n, 0.8 * o_rough)));			// the picture is blurred as for a smooth surface: relief on top of that would show twice
	vec3 leans = leaning(r, geo_n);
	float open = 0.0;
	if (lamps.y > 0.5) {
		o_glow += lamps_mirrored(w_place, n, geo_n, leans, to_eye, o_rough, front, spot, look, model, open) * level;
	}
	if (mirror_at.w >= 0.0) {
		// In a gap, at the foot of a door, behind a frame less light comes from the mirrored side than in the open. What is mirrored there is the door, not
		// the corridor: it is as much weaker. Where the surroundings are brighter than in the picture (a drinks machine, a window) it is stronger.
		open += evenly(w_place, leans) * (0.5 + 0.5 * dot(leans, geo_n));
		float turned = 1.0 + dot(most * DIR_RANGE, leans - geo_n);						// away from the lamps there is still what comes back from the floor
		turned = 0.5 * (turned + sqrt(turned * turned + 0.2));
		float share = clamp(straight * turned / max(open, 1e-6), 0.0, 1.5);
		vec3 there = mirrored(w_place, r, o_rough) * shiny * (share * level);
		if (look > 0) {													// what is mirrored is lit there as this is here
			there *= min(in_look / max(stored, vec3(0.2 * straight + 1e-5)), vec3(12.0));
		}
		o_glow += there;
	}
	if (looks_on > 0.5) {
		if (look > 0) {
			o_glow += glows_mirrored(in_world, n, geo_n, to_eye, o_rough, front, look, model) * level;
		}
		o_glow = air + lets_past * graded(look, o_glow);
	}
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
