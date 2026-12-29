shader_type spatial;
// The wall or the floor where something stood: its shadow is baked into them. What is round the place is drawn on over it, as it is
// seen just now: from each side comes its light, the more the nearer it is, and the grain of the strip beside it. Where the shadow has
// left enough of the surface itself, that stays, with its light set right: what hangs on it and what is drawn on it is no shadow.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D far : hint_depth_texture, repeat_disable, filter_nearest;
// Metres.
uniform vec2 size = vec2(1.0);
// How much of it is drawn over.
uniform float over = 0.0;
// Whether the same surface goes on to the left, to the right, at its foot and above its head.
uniform vec4 sides = vec4(1.0);
// Whether there is no wall at all where the thing was.
uniform bool hole = false;
// Where it stood or hung, from corner to corner. Nobody has seen the surface there: nothing of it has to be kept.
uniform vec4 stood = vec4(1000.0, 1000.0, -1000.0, -1000.0);
// A level may know only to a hand's breadth where its walls are.
const vec2 CLOSE = vec2(0.065, 0.08);
const float SOFT = 0.12;
const float STRIP = 0.15;
// Grain, not marks: a seam or a socket in the strip must not come up again and again.
const float FINE = 0.005;
const float SPREAD = 0.07;
const int STEPS = 8;
// The part of the light it still has: below the first the surface is lost, from the second on it is all there.
const vec2 LEFT = vec2(0.28, 0.6);
// The dark line close round it goes with it.
const vec2 LINE = vec2(0.03, 0.07);
// What runs along the foot of a wall is not higher than this.
const float FOOT = 0.09;
// Along a wall: what is brighter or darker over this width is light, what is smaller is drawn on it.
const float BROAD = 0.045;
varying vec3 here;

void vertex() {
	here = VERTEX;
}

// Where what is seen there lies, in the axes of the patch: z is how far it is before it.
vec3 lies(vec2 uv, mat4 back, mat4 world, mat4 model) {
	vec4 eye = back * vec4(uv * 2.0 - 1.0, textureLod(far, uv, 0.0).r, 1.0);
	return transpose(mat3(model)) * ((world * vec4(eye.xyz / eye.w, 1.0)).xyz - model[3].xyz);
}

vec2 on_screen(vec4 eye, mat4 projection) {
	vec4 clip = projection * eye;
	return clip.xy / clip.w * 0.5 + 0.5;
}

// Nothing where the thing was, all of it a hand's breadth beside it.
float beside_it(vec2 at) {
	vec2 off = max(stood.xy - at, at - stood.zw);
	return smoothstep(LINE.x, LINE.y, max(off.x, off.y));
}

// The surface at a place, and whether it can be seen there (a). `apart`: a corner of what is blurred together there, each way; what
// stands before it may shine into that.
vec4 look(vec3 place, float blur, vec2 apart, mat4 to_eye, mat4 projection, mat4 back, mat4 world, mat4 model) {
	vec4 eye = to_eye * vec4(place, 1.0);
	if (eye.z > -0.05) {
		return vec4(0.0);
	}
	vec2 uv = on_screen(eye, projection);
	vec2 inside = smoothstep(vec2(0.0), vec2(0.04), uv) * smoothstep(vec2(0.0), vec2(0.04), 1.0 - uv);
	float same = 1.0 - smoothstep(0.012, 0.03, abs(lies(uv, back, world, model).z - place.z));
	if (apart != vec2(0.0) && same > 0.0) {
		vec2 corner = apart * exp2(blur) * (blur > 2.5 ? 1.0 : 1.6) / vec2(textureSize(seen, 0));
		float far_off = max(abs(lies(uv + corner, back, world, model).z - place.z), abs(lies(uv - corner, back, world, model).z - place.z));
		same *= mix(1.0, 0.002, smoothstep(0.012, 0.03, far_off));
	}
	return vec4(textureLod(seen, uv, blur).rgb, inside.x * inside.y * same);
}

void fragment() {
	mat4 to_eye = VIEW_MATRIX * MODEL_MATRIX;
	vec3 there = lies(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
	float on_it = 1.0 - smoothstep(CLOSE.x, CLOSE.y, abs(there.z));
	bool through = hole && there.z < -CLOSE.x;
	vec2 at = through ? here.xy : there.xy;
	vec2 reach = size * 0.5;
	bool upright = abs(MODEL_MATRIX[1].y) > 0.7;
	if (!upright) {
		// The foot of a wall is as close to the floor as that, and is none of it: it looks another way.
		float faces = abs(normalize(cross(dFdx(there), dFdy(there)) + vec3(0.0, 0.0, 1e-9)).z);
		on_it *= mix(1.0, smoothstep(0.35, 0.6, faces), smoothstep(0.015, 0.025, abs(there.z)));
	}
	vec4 off = vec4(at.x + reach.x, reach.x - at.x, at.y + reach.y, reach.y - at.y);
	vec4 light = vec4(0.0);
	vec4 grain = vec4(0.0);
	float edge = 1.0;
	// How much of it can be seen on the side where most can be: on all sides, to the left and the right.
	float known = 0.0;
	float known_beside = 0.0;
	for (int side = 0; side < 4; side++) {
		if (sides[side] < 0.5) {
			edge *= step(-0.03, off[side]);
			continue;
		}
		edge *= smoothstep(0.0, SOFT, off[side]);
		float share = 1.0 / (0.0006 + off[side] * off[side]);
		vec2 way = side < 2 ? vec2(side == 0 ? -1.0 : 1.0, 0.0) : vec2(0.0, side == 2 ? -1.0 : 1.0);
		vec3 border = side < 2 ? vec3(way.x * reach.x, at.y, there.z) : vec3(at.x, way.y * reach.y, there.z);
		if (through) {
			// The surface there is as deep as it is beside it.
			vec4 eye = to_eye * vec4(border.xy + way * 0.05, 0.0, 1.0);
			float deep = eye.z > -0.05 ? 0.0 : lies(on_screen(eye, PROJECTION_MATRIX), INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX).z;
			border.z = abs(deep) < CLOSE.y ? deep : 0.0;
		}
		// What runs along a wall, its skirting, goes on from the left and from the right at its own height. From above and below comes the
		// light only, and that of a broad stretch: one dark point of it would be drawn out into a line across the whole place.
		float spread = upright && side < 2 ? 0.0 : SPREAD;
		// Each of these places has to melt into the next one.
		float blur = 2.0;
		if (spread > 0.0) {
			float far_off = -(to_eye * vec4(border, 1.0)).z;
			blur = far_off > 0.05 ? clamp(log2(spread * PROJECTION_MATRIX[1][1] * 0.5 * float(textureSize(seen, 0).y) / far_off), 2.0, 5.0) : 3.0;
		}
		vec4 row = vec4(0.0);
		for (int step_ = 0; step_ < STEPS; step_++) {
			vec2 off_it = way * (0.02 + 0.09 * fract(float(step_) * 0.618)) + way.yx * (float(step_) - 0.5 * float(STEPS - 1)) * spread;
			vec4 one = look(border + vec3(off_it, 0.0), blur, vec2(1.0, step_ % 2 == 0 ? 1.0 : -1.0), to_eye, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
			row += vec4(one.rgb, 1.0) * one.a;
		}
		if (upright && side > 1 && light.a > 0.0001) {
			// What runs along its foot is much darker than the wall above it, and has nothing of that wall's light.
			share *= smoothstep(0.25, 0.55, dot(light.rgb, vec3(1.0)) / light.a * row.a / max(dot(row.rgb, vec3(1.0)), 0.0001));
		}
		light += row * share;
		known = max(known, row.a / float(STEPS));
		known_beside = side < 2 ? known : known_beside;
		row.rgb /= max(row.a, 0.0001);
		vec3 beside = border + vec3(way * (STRIP - abs(mod(off[side], 2.0 * STRIP) - STRIP)), 0.0);
		vec4 fine = look(beside, 0.0, vec2(0.0), to_eye, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
		// Along the strip only: what lies above or below may be something else.
		vec4 before = look(beside - vec3(way * 0.02, 0.0), 1.5, vec2(0.0), to_eye, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
		vec4 after = look(beside + vec3(way * 0.02, 0.0), 1.5, vec2(0.0), to_eye, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
		vec3 most = min(vec3(FINE), row.rgb * 0.1);
		grain += vec4(clamp(fine.rgb - (before.rgb + after.rgb) * 0.5, -most, most), 1.0) * fine.a * before.a * after.a * share;
	}
	float sure = known;
	known = smoothstep(0.0, 0.7, known);
	if (upright && sides.z < 0.5 && off.z < FOOT) {
		// Unless what runs along its foot is seen to the left or to the right, that stays as it is.
		edge *= smoothstep(0.05, 0.2, known_beside);
	} else if (known < 1.0) {
		// Something stands before all its sides, or they are out of the picture: it is as anywhere else on it or round it, then. What is
		// bright there is no shadow.
		vec4 anywhere = vec4(0.0);
		for (int step_ = 0; step_ < 25; step_++) {
			float along = (float(step_ % 4) - 1.5) * 0.5;
			float out_of = step_ / 4 % 2 == 0 ? -1.04 : 1.04;
			vec2 where_ = step_ < 8 ? vec2(out_of, along) : vec2(along, out_of);
			if (step_ > 15) {
				where_ = 0.6 * (vec2(float(step_ % 3), float((step_ - 16) / 3)) - 1.0);
			}
			where_ *= reach;
			vec4 one = look(vec3(where_, there.z), 3.0, vec2(1.0), to_eye, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
			float bright = dot(one.rgb, vec3(1.0));
			anywhere += vec4(one.rgb, 1.0) * one.a * bright * bright / (0.03 + dot(where_ - at, where_ - at));
			sure = max(sure, one.a * smoothstep(0.02, 0.1, bright));
		}
		if (anywhere.a > 0.000001) {
			light = vec4(mix(anywhere.rgb / anywhere.a, light.rgb / max(light.a, 0.0001), known), 1.0);
		}
	}
	// Nothing of it can be seen anywhere. Beside the thing it stays as it is, then; under it there may be no light at all, and what one sees
	// just there is better than a black hole.
	sure = smoothstep(0.03, 0.2, sure);
	light = mix(vec4(textureLod(seen, SCREEN_UV, 6.5).rgb, 1.0), vec4(light.rgb / max(light.a, 0.0001), 1.0), sure);
	edge *= mix(1.0 - beside_it(at), 1.0, sure);
	vec3 due = light.rgb / max(light.a, 0.0001);
	vec3 drawn = max(due + grain.rgb / max(grain.a, 0.0001), vec3(0.0));
	float owed = max(dot(due, vec3(1.0)), 0.0001);
	float close = max(dot(textureLod(seen, SCREEN_UV, 2.5).rgb, vec3(1.0)) / owed, 0.05);
	// On a floor there is nothing to be kept.
	if (upright && !hole) {
		vec4 mean = vec4(0.0);
		for (int step_ = 0; step_ < STEPS; step_++) {
			float along = (float(step_) - 0.5 * float(STEPS - 1)) * BROAD;
			// Not up and down a wall: its skirting is dark, and so is what is close above that then.
			vec2 off_it = vec2(along, 0.0);
			vec4 one = look(vec3(at + off_it, there.z), 2.0, vec2(0.0), to_eye, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
			// Beside the shadow, the shadow does not count.
			one.a *= smoothstep(LEFT.x, LEFT.y, dot(one.rgb, vec3(1.0)) / owed) * beside_it(at + off_it);
			mean += vec4(one.rgb, 1.0) * one.a;
		}
		float part = max(dot(mean.rgb, vec3(1.0)) / max(mean.a, 0.0001) / owed, 0.05);
		float set_right = mix(1.0, 1.0 / part, smoothstep(0.03, 0.12, abs(log(part))));
		// On the rim of the shadow the light changes from one finger's breadth to the next.
		set_right = mix(1.0 / close, set_right, smoothstep(0.55, 0.85, close));
		drawn = mix(drawn, textureLod(seen, SCREEN_UV, 0.0).rgb * set_right, smoothstep(LEFT.x, LEFT.y, close) * smoothstep(0.5, 2.0, mean.a) * beside_it(at));
	}
	ALBEDO = light.a > 0.0001 ? drawn : vec3(0.0);
	ALPHA = light.a > 0.0001 ? over * edge * (through ? 1.0 : on_it) : 0.0;
}
