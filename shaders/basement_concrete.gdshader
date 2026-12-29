shader_type spatial;
// The basement's shell: cast concrete, scanned (ambientCG, CC0), laid on by place, so no wall shows the model's UV. A wall
// is cast in panels, each from another part of the scan, with the ties' holes in them, and is papered: the old green
// wallpaper still covers it, and the concrete shows where a seam has opened or a corner hangs. The ceiling is the
// old textured plaster, with rings where water has dried; the floor is the slab under the carpet.
render_mode cull_back;

#include "basement_light.gdshaderinc"
#include "basement_paper.gdshaderinc"

// 0 a wall, 1 the ceiling, 2 the slab.
uniform int kind = 0;
uniform sampler2D base_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Height, roughness and openness come blue-last from the scan: r openness, g roughness, b height.
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// 4 m of wall: r how well the paper holds, g damp, b runs, a mould.
uniform sampler2D masks : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paper_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D light_main : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D light_rear : hint_default_black, filter_linear, repeat_disable;
// r the CRT's, g the elevator's, b how open the place is.
uniform sampler2D light_other : hint_default_white, filter_linear, repeat_disable;
// A part without a light map takes the room's ambient cubes.
uniform bool mapped = true;

// Whether the wall is papered.
uniform bool papered = true;

const float SCAN = 2.3;
const vec2 PANEL = vec2(1.22, 0.92);

varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	place = (to_stage * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_stage) * mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 side;
	vec3 up;
	vec2 at;
	float wall = 0.0;
	vec3 flat_n = abs(n.y) > 0.7 ? vec3(0.0, sign(n.y), 0.0) : (abs(n.x) > abs(n.z) ? vec3(sign(n.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(n.z)));
	if (abs(n.y) > 0.7) {
		side = vec3(1.0, 0.0, 0.0);
		up = vec3(0.0, 0.0, -sign(n.y));
		at = vec2(place.x, dot(place, up));
	} else {
		side = cross(vec3(0.0, 1.0, 0.0), flat_n);
		up = vec3(0.0, 1.0, 0.0);
		at = vec2(dot(place, side), place.y);
		wall = floor(dot(flat_n, vec3(4.1, 0.0, 7.0)) + dot(place, abs(flat_n)) * 0.9 + 20.5);
	}

	vec2 shift = vec2(0.0);
	float tone = 1.0;
	float line = 0.0;
	float hole = 0.0;
	float rust = 0.0;
	vec2 dent = vec2(0.0);
	if (kind == 0) {
		vec2 cell = floor((at + vec2(wall * 0.31, 0.0)) / PANEL);
		vec2 in_panel = (at + vec2(wall * 0.31, 0.0)) - cell * PANEL;
		shift = vec2(hash(cell + wall), hash(cell.yx + wall * 3.1));
		tone = 0.88 + 0.24 * hash(cell * 1.7 + wall);
		vec2 to_edge = min(in_panel, PANEL - in_panel);
		float nearest = min(to_edge.x, to_edge.y);
		float wide = max(0.0022, fwidth(at.x) * 0.6 + fwidth(at.y) * 0.6);
		line = (1.0 - smoothstep(wide * 0.5, wide * 1.6, nearest)) * min(1.0, 0.0035 / wide);
		// The ties: two to a panel side, a cone pressed into the wall.
		vec2 tie = abs(in_panel - PANEL * 0.5) - vec2(PANEL.x * 0.25, PANEL.y * 0.30);
		float off = length(tie);
		hole = 1.0 - smoothstep(0.0105, 0.0135, off);
		dent = off < 0.016 ? (in_panel - PANEL * 0.5 - sign(in_panel - PANEL * 0.5) * vec2(PANEL.x * 0.25, PANEL.y * 0.30)) / 0.0135 * smoothstep(0.016, 0.011, off) : vec2(0.0);
		float below = (abs(in_panel.y - PANEL.y * 0.5) - PANEL.y * 0.30) * sign(PANEL.y * 0.5 - in_panel.y);
		float drop = in_panel.y < PANEL.y * 0.5 ? PANEL.y * 0.20 - in_panel.y : PANEL.y * 0.80 - in_panel.y;
		rust = step(0.0, drop) * exp(-drop * 7.0) * exp(-pow(abs(tie.x) / (0.006 + drop * 0.02), 2.0)) * step(0.45, hash(cell + sign(in_panel - PANEL * 0.5) + wall));
	}

	vec2 uv = vec2(at.x, -at.y) / (kind == 1 ? 1.0 : SCAN) + shift;
	vec3 base = texture(base_map, uv).rgb;
	vec3 orm = texture(orm_map, uv).rgb;
	vec3 bump = texture(normal_map, uv).rgb * 2.0 - 1.0;
	bump.z = sqrt(max(1.0 - dot(bump.xy, bump.xy), 0.0));
	vec4 stains = texture(masks, at / 4.0 + vec2(wall * 0.37, wall * 0.21));
	vec4 slow = texture(masks, at / 9.7 + vec2(wall * 0.13 + 0.4, 0.2));
	base *= tone;
	float rough = orm.g;
	float open = orm.r;

	if (kind == 0) {
		base = mix(base, vec3(0.16, 0.065, 0.022), rust * 0.65);
		base *= 1.0 - (0.22 + 0.45 * smoothstep(0.35, 0.8, stains.g)) * line;
		base *= 1.0 - 0.72 * hole;
		open *= (1.0 - 0.75 * hole) * (1.0 - 0.5 * line);
		bump.xy += dent * 0.8;

		// Damp: it climbs from the floor to a ragged height and leaves salt where it dries.
		float climbs = 0.06 + 0.40 * slow.g * slow.g + 0.10 * stains.g;
		float high = place.y / climbs;
		float damp = 1.0 - smoothstep(0.72, 1.0, high);
		float salt = smoothstep(0.80, 0.98, high) * (1.0 - smoothstep(1.0, 1.35, high)) * smoothstep(0.35, 0.75, stains.r + stains.a);
		base = mix(base, base * vec3(0.50, 0.47, 0.42), damp * 0.85);
		rough = mix(rough, 0.46, damp * 0.7);
		base = mix(base, vec3(0.50, 0.49, 0.45), salt * 0.40);
		// Runs from above, dark and a little brown.
		float ceiling = place.y > 2.76 ? 5.15 : 2.75;
		float runs = stains.b * smoothstep(2.1, 0.0, ceiling - place.y) * smoothstep(0.30, 0.75, slow.r);
		base *= mix(vec3(1.0), vec3(0.40, 0.35, 0.28), runs * 0.85);
		base = mix(base, base * vec3(0.46, 0.47, 0.38), stains.a * 0.30);

		if (papered) {
			float height = hung_height(place);
			vec2 on_marks = marks_at(at, height, wall);
			vec4 marks = texture(paper_marks, on_marks);
			float depth = (textureLod(paper_marks, on_marks, 0.0).r - 0.5) * 0.064;
			const float EPS = 0.004;
			vec2 slope = vec2(textureLod(paper_marks, on_marks + vec2(EPS, 0.0) / MARKS, 0.0).r, textureLod(paper_marks, on_marks - vec2(0.0, EPS) / MARKS, 0.0).r) - (depth / 0.064 + 0.5);
			vec2 away_from = -slope * 0.064 / EPS;
			float soft = max(fwidth(at.x) + fwidth(at.y), 0.0006) * 0.7;
			float paper = smoothstep(-soft, soft, depth);
			// Behind it the wall has kept the paste, and the paper's lifted edge shades it.
			float paste = smoothstep(0.42, 0.66, texture(masks, at / 0.83).r + 0.15 * stains.g);
			base = mix(base, vec3(0.30, 0.265, 0.180) * (0.75 + 0.5 * orm.b), paste * 0.45);
			float shadow = smoothstep(-0.014, 0.0, depth) * (1.0 - paper);
			base *= 1.0 - 0.40 * shadow;
			open *= 1.0 - 0.50 * shadow;

			vec3 print = aged_print(at, height, marks, stains, slow);
			// Torn paper shows its pale core.
			float core = marks.g * (1.0 - smoothstep(0.0010, 0.0030 + 0.004 * stains.r, depth));
			print = mix(print, vec3(0.44, 0.40, 0.30) * (0.82 + 0.3 * stains.r), core * 0.85);
			vec3 weave = texture(paper_normal, vec2(at.x, -at.y) / STRIP).rgb * 2.0 - 1.0;
			weave.z = sqrt(max(1.0 - dot(weave.xy, weave.xy), 0.0));
			// Damp has raised it in long, shallow blisters; the concrete's own unevenness comes through; the strips overlap.
			float b0 = texture(masks, at / vec2(1.3, 2.6) + 0.3).g;
			vec2 blister = vec2(b0 - texture(masks, (at + vec2(0.014, 0.0)) / vec2(1.3, 2.6) + 0.3).g, b0 - texture(masks, (at + vec2(0.0, 0.014)) / vec2(1.3, 2.6) + 0.3).g) * 2.6;
			float from_seam = mod(at.x + STRIP * 0.5, STRIP) - STRIP * 0.5;
			float ridge = -sign(from_seam) * exp(-abs(from_seam) / 0.004) * 0.22;
			vec3 paper_bump = normalize(vec3(weave.xy * 0.7 + blister + bump.xy * 0.35 + vec2(ridge, 0.0) - away_from * 0.55 * exp(-max(depth, 0.0) / 0.012), weave.z));
			base = mix(base, print, paper);
			bump = normalize(mix(bump, paper_bump, paper));
			// Hands leave it shiny.
			rough = mix(rough, mix(0.72, 0.52, marks.b * smoothstep(0.7, 1.1, height)), paper);
			open = mix(open, 1.0, paper);
		}
	} else if (kind == 1) {
		// Rings where water came through and dried.
		float level = slow.g + 0.12 * (stains.g - 0.5);
		float wet = smoothstep(0.84, 0.92, level);
		float ring = 0.6 * exp(-pow((level - 0.88) / 0.020, 2.0)) + 0.35 * exp(-pow((level - 0.97) / 0.014, 2.0));
		base = mix(base, base * vec3(0.72, 0.60, 0.43), wet * 0.45);
		base = mix(base, vec3(0.085, 0.050, 0.024), ring * 0.32);
		base = mix(base, base * vec3(0.5, 0.5, 0.42), stains.a * 0.06);
	} else {
		// The slab: old glue, dust, and dark where the damp sits.
		base = mix(base * 0.80, vec3(0.20, 0.155, 0.085), 0.45 * smoothstep(0.45, 0.8, stains.r));
		base = mix(base, base * 0.45, smoothstep(0.55, 0.9, slow.g) * 0.7);
	}

	vec3 bounced;
	float openness = 1.0;
	if (mapped) {
		vec4 other = texture(light_other, UV2);
		bounced = texture(light_main, UV2).rgb * lamps.x + texture(light_rear, UV2).rgb * lamps.y
			+ BACK_CRT * (other.r * lamps.z) + BACK_LIFT * (other.g * lamps.w);
		openness = clamp(other.b, 0.0, 1.0);
	} else {
		bounced = light_at(place, n);
	}
	// Dirt has gathered where nobody reaches.
	base *= mix(vec3(0.78, 0.74, 0.66), vec3(1.0), smoothstep(0.25, 0.85, openness + (stains.g - 0.5) * 0.3));

	vec3 stage_n = normalize(side * bump.x + up * bump.y + flat_n * bump.z + (n - flat_n));
	NORMAL = normalize((VIEW_MATRIX * vec4(inverse(mat3(to_stage)) * stage_n, 0.0)).xyz);
	ALBEDO = base;
	ROUGHNESS = clamp(rough, 0.25, 1.0);
	SPECULAR = 0.42;
	AO = open;
	AO_LIGHT_AFFECT = 0.55;
	IRRADIANCE = vec4(bounced, 1.0);
}
