// Everything the surfaces of the hotel share: baked light, relief under baked light, the highlights of the lamps, noise.
// Places and directions are in the axes of the Blender level: x right, y ahead, z up. All of it is reckoned in the mesh's own space, the one its light
// was baked in, so a piece may be put down, turned or stretched anywhere.

uniform sampler2DArray lm_light : filter_linear, repeat_disable;	// light on white paper, one page per layer
const float LIGHT_UNIT = 1.0 / 64.0;									// lm_light holds the light 64 times as bright: packed for the card, what is nearly dark would lose its shades otherwise
uniform sampler2DArray lm_dir : filter_linear, repeat_disable;		// where most of it comes from, and how open the place is; its last page, an
																	// empty one, stands for all beyond
uniform sampler3D noise_box : filter_linear, repeat_enable;			// 16 cells of Perlin noise, 0.5 + 0.5 * noise
instance uniform vec4 lm_shift = vec4(0.0, 0.0, 0.0, 1.0);			// pages, u, v and level of this copy of the mesh
instance uniform vec4 lm_rest = vec4(0.0);							// the same for what is left of the light when its own lamps are out,
instance uniform vec4 lm_lack = vec4(0.0);							// and for what the lamps of the other storeys shed here, which is missing when they are.
																	// A page below nought: pages 0 to 3, each at half its size in a quarter of that one

const float DIR_RANGE = 2.5;
const float NOISE_CELLS = 16.0;
const float ROUND_METAL = 0.5;					// how bright what stands round a metal is, against white paper in its place

varying vec3 w_place;
varying vec3 w_normal;
varying vec3 w_tangent;
varying vec3 w_side;
varying vec3 w_lm;
varying flat vec2 w_rect;						// first and last texel of the patch of light this triangle belongs to: first + 4096 * last; 0, 0: not known
varying vec3 w_eye;								// where the eye is
varying float s_f0;								// for light(), set by every fragment(): reflection straight on
varying float s_lit;							// and how bright the baked light is here
varying vec3 s_film;							// what the camera that looks makes of the hotel's light: film_of()

// The elevator's security camera (elevator_ride_view.gd) is set for the car's own light, which counts far higher than the hotel's dim lamps do in the
// measure they were baked in, and for white under them. The player's own camera (body_lens.gd) measures and balances by itself.
const uint SECURITY_LAYER = 0x800000u;							// ElevatorRideView.RIDE_LAYER: nobody else sees it
const vec3 SECURITY_FILM = 13.0 * vec3(0.699, 1.081, 1.862);

vec3 film_of(uint layers) {
	return (layers & SECURITY_LAYER) != 0u && layers != 0xFFFFFFFFu ? SECURITY_FILM : vec3(1.0);
}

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

vec3 pattern_place(vec3 p) {											// every copy of a mesh gets its own noise
	return p + vec3(lm_shift.y * 37.0, lm_shift.z * 23.0, lm_shift.x * 3.0);
}

vec3 light_place(vec2 uv2) {
	float page = floor(uv2.x);
	return vec3(uv2.x - page + lm_shift.y, uv2.y + lm_shift.z, page + lm_shift.x);
}

// Where to read the light. A pixel at the rim of a triangle is reckoned a little beyond it, and would read what is stored next to its patch.
vec3 light_spot() {
	if (w_rect.x + w_rect.y < 1.0) {
		return w_lm;
	}
	vec2 size = vec2(textureSize(lm_light, 0).xy);
	vec2 last = floor(w_rect / 4096.0);
	vec2 first = w_rect - last * 4096.0;
	return vec3(clamp(w_lm.xy, (first + 0.5) / size + lm_shift.yz, (last + 0.5) / size + lm_shift.yz), w_lm.z);
}

// And where the same place lies on another sheet. A patch of texels first to last is the patch first / 2 to last / 2 at half the size.
vec3 lm_beside(vec3 lm, vec4 sheet) {
	if (sheet.x >= 0.0) {
		return lm + sheet.yzx - lm_shift.yzx;
	}
	vec2 size = vec2(textureSize(lm_light, 0).xy);
	vec2 at = 0.5 * lm.xy * size;
	if (w_rect.x + w_rect.y >= 1.0) {
		vec2 last = floor(w_rect / 4096.0);
		at = clamp(at, floor(0.5 * (w_rect - last * 4096.0)) + 0.5, floor(0.5 * last) + 0.5);
	}
	float page = floor(lm.z + 0.5);
	return vec3(at / size + 0.5 * vec2(mod(page, 2.0), floor(0.5 * page)), -sheet.x);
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

vec4 baked_light(vec3 lm, vec3 n, vec3 geo_n) {							// a: how much of what is round it the place sees, 1 on a plain wall
	vec3 e = texture(lm_light, lm).rgb * (LIGHT_UNIT * lm_shift.w);
	vec4 d = texture(lm_dir, vec3(lm.xy, min(lm.z, float(textureSize(lm_dir, 0).z) - 1.0)));
	e *= clamp(1.0 + dot((d.rgb * 2.0 - 1.0) * DIR_RANGE, n - geo_n), 0.0, 3.0);
	if (lm_rest.w != 0.0) {
		e += texture(lm_light, lm_beside(lm, lm_rest)).rgb * (LIGHT_UNIT * lm_rest.w);
	}
	if (lm_lack.w > 0.0) {
		e -= texture(lm_light, lm_beside(lm, lm_lack)).rgb * (LIGHT_UNIT * lm_lack.w);
	}
	return vec4(max(e, vec3(0.0)), d.a);
}

// A reflection probe knows nothing of grooves: at the bottom of one, what one would see in the metal is its own dark walls.
float mirror_open(float facing, float open, float rough) {
	return clamp(pow(facing + open, exp2(-16.0 * rough - 1.0)) - 1.0 + open, 0.0, 1.0);
}

// Probes take one picture from the middle of a room; a bright thing in it that is small and near something else would be mirrored in the wrong places.
// They draw with more layers than a camera has, or with those hotel_stock.gd gives them.
float in_mirrors(uint layers, float share) {
	return layers == 0xFFFFFFFFu || layers == 0xFFFFDu ? share : 1.0;
}

// Returns how bright the baked light is; fragment() keeps it in s_lit.
float finish_surface(vec3 colour, float metal, float rough, float f0, vec3 n, vec3 glow, vec3 sheen, vec3 geo_n, vec3 to_eye, mat4 model, mat4 view,
		out vec3 o_albedo, out float o_metal, out float o_rough, out float o_spec, out vec3 o_normal, out vec3 o_glow) {
	vec4 baked = baked_light(light_spot(), n, geo_n);
	vec3 light = baked.rgb;
	// a normal that turned away from the eye would mirror what lies behind the wall
	float away = dot(n, to_eye);
	n = away < 0.02 ? unit(n + to_eye * (0.02 - away)) : n;
	float facing = clamp(dot(n, to_eye), 0.0, 1.0);
	float edge = pow(1.0 - facing, 5.0);
	float layer = f0 + (max(1.0 - rough, f0) - f0) * edge;
	// relief that is finer than a pixel makes the surface rougher instead of making it sparkle
	vec3 dx = dFdx(n);
	vec3 dy = dFdy(n);
	float spread = min(0.18, 0.25 * (dot(dx, dx) + dot(dy, dy)));
	colour = clamp(colour, vec3(0.0), vec3(1.0));
	o_metal = clamp(metal, 0.0, 1.0);
	o_rough = clamp(sqrt(sqrt(rough * rough * rough * rough + spread)), 0.03, 1.0);
	// the storeys above and below have no picture to mirror
	float open = lm_shift.x > 0.5 ? 0.0 : mirror_open(facing, baked.a, o_rough);
	o_albedo = colour * mix(1.0, open, o_metal);
	o_spec = clamp(sqrt(f0 / 0.16), 0.0, 1.0) * open;
	o_normal = seen_normal(n, model, view);
	// where the probes have nothing to show, metal shows the light that is there
	vec3 near = colour * (o_metal * (1.0 - open) * ROUND_METAL);
	o_glow = (glow + light * (colour * (1.0 - o_metal) * (1.0 - layer) + near + sheen * 0.35 * pow(1.0 - facing, 3.0))) * s_film;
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
		SPECULAR_LIGHT += c * min(d * g, 60.0) * f * min(SPECULAR_AMOUNT, 1.0) * seen * seen * (SPECULAR_AMOUNT > 1.5 ? vec3(1.0) : s_film);
		if (SPECULAR_AMOUNT > 1.5) {
			DIFFUSE_LIGHT += c * (1.0 - METALLIC) / PI;
		}
	}
}
