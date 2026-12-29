uniform sampler2D t_hall_glaze : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_film : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_hall_cement : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 soil[8];

const vec2 TILE = vec2(0.100, 0.050);
const float GAP = 0.0025;
const float SEEN = 0.00031;
const float CORNER = 0.0017;
const vec3 GLAZE = vec3(0.546, 0.500, 0.449);
const vec3 GROUT = vec3(0.350, 0.325, 0.287);

varying vec4 a_tile;

vec4 dice(vec2 p) {
	vec4 q = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

vec2 bell(vec2 u) {
	float r = sqrt(-2.0 * log(max(u.x, 1e-5)));
	return r * vec2(cos(TAU * u.y), sin(TAU * u.y));
}

float joint_sum(float x, float period, float width) {
	return floor(x / period) * width + min(mod(x, period), width);
}

float joint_share(float x, float period, float width, float reach) {
	x += 0.5 * width;
	return clamp((joint_sum(x + 0.5 * reach, period, width) - joint_sum(x - 0.5 * reach, period, width)) / reach, 0.0, 1.0);
}

#include "res://shaders/hotel_kinds/vertex_3.gdshaderinc"

void fragment() {
#ifdef CUT
	cut_away(MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	vec3 w_n = normalize(w_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 w_t = normalize(w_tangent);
	vec3 w_b = normalize(w_side);
	vec3 w_in = normalize(w_eye - w_place);
#ifdef CUT_BACK
	w_in *= FRONT_FACING ? 1.0 : 2.0;
#endif
	vec2 foot = max(fwidth(UV), vec2(1e-5));

	vec2 id = floor(UV / TILE);
	vec2 at = UV - (id + 0.5) * TILE;
	float wall = dot(floor(w_n * 3.0 + 0.5), vec3(17.0, 31.0, 47.0)) + floor(dot(w_place, w_n) * 2.0 + 0.5) * 7.0;
	vec4 r1 = dice(id + wall);
	vec4 r2 = dice(id.yx + 71.7 + wall);
	vec4 rs = dice(vec2(floor(id.x / 3.0), floor(id.y / 6.0)) + 11.3 + wall);
	vec2 g1 = bell(r1.xy);
	vec2 g2 = bell(r1.zw);
	vec2 gs = bell(rs.xy);

	vec2 middle = 0.0002 * g2 + 0.0003 * gs;
	vec2 size = 0.5 * TILE - GAP + 0.00013 * bell(r2.xy);
	vec2 q = at - middle;
	vec2 w = abs(q) - size + CORNER;
	float inset = CORNER - length(max(w, vec2(0.0))) - min(max(w.x, w.y), 0.0);
	vec2 out_dir = all(greaterThan(w, vec2(0.0))) ? normalize(w) * sign(q) : (w.x > w.y ? vec2(sign(q.x), 0.0) : vec2(0.0, sign(q.y)));
	float px = max(foot.x, foot.y);
	float near = 1.0 - smoothstep(0.0009, 0.0040, px);
	float single = 1.0 - smoothstep(0.012, 0.035, px);
	float joint_far = 1.0 - (1.0 - joint_share(UV.x, TILE.x, 2.0 * (GAP + SEEN), foot.x)) * (1.0 - joint_share(UV.y, TILE.y, 2.0 * (GAP + SEEN), foot.y));
	float joint_near = 1.0 - smoothstep(-0.5 * px, 0.5 * px, inset - SEEN);
	float joint = mix(joint_far, joint_near, near);

	vec2 lean = clamp(vec2(0.0044, 0.0068) * g1 + 0.0016 * gs + 0.0011 * vec2(sin(UV.x * 5.1 + UV.y * 2.3), sin(UV.y * 4.3 - UV.x * 3.1)), vec2(-0.012, -0.017), vec2(0.012, 0.017));
	vec2 slope = lean * single + (0.0035 + 0.0030 * r2.z) * q / size * single;
	float rim = 1.0 - smoothstep(0.0, 0.0014, inset);
	slope += out_dir * rim * mix(0.12, 0.85, near);

	vec2 glaze_uv = UV + vec2(37.7, 91.3) * r2.w;
	vec3 gl = textureGrad(t_hall_glaze, vec2(glaze_uv.x, 1.0 - glaze_uv.y), dFdx(UV), dFdy(UV)).rgb;
	float film = picture(t_hall_film, UV / 1.7 + vec2(0.3, 0.1)).r;
	float tone = 1.0 + 0.015 * bell(r2.xy).y * single + 0.006 * gs.x - 0.045 * (r1.z < 0.018 ? single : 0.0);
	vec4 s = soil[int(a_tile.z * 32.0)];
	tone *= 1.0 - 0.050 * exp(-max(UV.y - s.x, 0.0) / 0.09);
	tone *= 1.0 - 0.045 * exp(-max(s.y - UV.y, 0.0) / 0.035);
	float warm = 0.0028 * bell(rs.zw).x * single;
	vec3 colour = GLAZE * vec3(1.0 + warm, 1.0, 1.0 - 1.6 * warm) * tone * gl.b * 1.11 * mix(0.985, 1.015, clamp((fbm(pattern_place(w_place) * 0.45, 2.0, 0.5, 2.0) - 0.3) / 0.4, 0.0, 1.0));

	float rough = 0.036 + gl.g * 0.05 + film * 0.06 + rim * mix(0.04, 0.62, smoothstep(0.00012, 0.0009, px));
	vec3 n = unit(w_n + w_t * slope.x + w_b * slope.y);
	n = bumped(gl.r * (1.0 - joint), 1.0, 0.0006, w_place, n);

	vec3 ce = picture(t_hall_cement, UV / 0.72).rgb;
	float hollow = GAP + SEEN - min(abs(abs(at.x) - 0.5 * TILE.x), abs(abs(at.y) - 0.5 * TILE.y));
	vec3 cement = GROUT * tone * (1.0 + 1.3 * (ce.g - 0.5)) * (1.0 + 0.35 * (ce.b - 0.5)) * mix(0.86, 1.0, smoothstep(0.0002, 0.0018, hollow))
			* mix(0.84, 1.0, smoothstep(0.09, 0.34, UV.y));
	n = unit(mix(n, unit(w_n - (w_t * out_dir.x + w_b * out_dir.y) * 0.22 * near), joint));
	s_f0 = mix(0.04, 0.02, joint);
	s_lit = finish_surface(mix(colour, cement, joint), 0.0, mix(rough, 0.88, joint), mix(0.04, 0.02, joint), n, vec3(0.0), vec3(0.0), w_n, w_in, MODEL_MATRIX, VIEW_MATRIX,
			ALBEDO, METALLIC, ROUGHNESS, SPECULAR, NORMAL, EMISSION);
}
