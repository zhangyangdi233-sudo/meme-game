// The old green wallpaper, shared by the wall and by the paper that stands off it. `paper_marks` is what the years have
// done to it, strip by strip (source_assets/basement_real_v1/make_wallpaper.py); every wall starts at another strip.

uniform sampler2D paper_base : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// r metres to the paper's edge, g whether it was torn there, b dirt from use, a where it has stayed fresh.
uniform sampler2D paper_marks : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

const float STRIP = 0.53;
const vec2 MARKS = vec2(8.48, 4.24);
const float CEILING = 2.75;

// The stairwell's ceiling is 2.40 m higher; its paper was hung from there.
float hung_height(vec3 place) {
	bool in_stairwell = place.z > -2.5 && place.z < 2.62 && place.x < -1.58 && (place.y > CEILING || (place.x < -3.05 && place.z > -1.36));
	return place.y - (in_stairwell ? 2.40 : 0.0);
}

vec2 marks_at(vec2 at, float height, float wall) {
	return vec2(at.x + mod(wall * 5.0, 16.0) * STRIP, -height) / MARKS;
}

// `stains` and `slow` are the wall's own clouds (Real_Wall_masks): g damp, b runs.
vec3 aged_print(vec2 at, float height, vec4 marks, vec4 stains, vec4 slow) {
	vec3 print = texture(paper_base, vec2(at.x, -at.y) / STRIP).rgb;
	float grey = dot(print, vec3(0.30, 0.59, 0.11));
	vec3 fresh = mix(vec3(grey), print, 0.86) * vec3(1.00, 1.00, 0.80);
	// Faded and gone yellow, unevenly; a hung picture has kept what was behind it.
	print = mix(vec3(grey), print, 0.84) * vec3(1.08, 1.02, 0.80);
	print = mix(print, vec3(grey) * vec3(1.18, 1.10, 0.76), 0.22 * smoothstep(0.35, 0.85, slow.r));
	print *= 0.93 + 0.14 * slow.g;
	print = mix(print, fresh, marks.a * 0.45);
	// Smoke has settled under the ceiling, dirt above the skirting.
	print *= mix(vec3(1.0), vec3(0.90, 0.86, 0.76), smoothstep(CEILING - 0.9, CEILING, height) * (0.55 + 0.45 * stains.g));
	print *= mix(vec3(1.0), vec3(0.84, 0.79, 0.69), smoothstep(0.75, 0.15, height) * (0.45 + 0.55 * stains.g));
	// Where water came down once and dried, with its brown tide mark.
	float level = slow.g + 0.10 * (stains.g - 0.5) + 0.10 * smoothstep(1.4, 2.7, height);
	float wet = smoothstep(0.90, 0.96, level);
	print *= mix(vec3(1.0), vec3(0.86, 0.79, 0.64), wet * 0.6);
	print = mix(print, vec3(0.125, 0.085, 0.036), 0.16 * exp(-pow((level - 0.93) / 0.014, 2.0)));
	print *= mix(vec3(1.0), vec3(0.62, 0.54, 0.41), stains.b * smoothstep(1.5, 0.0, CEILING - height) * smoothstep(0.60, 0.95, slow.r) * 0.5);
	print *= mix(vec3(1.0), vec3(0.58, 0.51, 0.39), marks.b * 0.50);
	// The joint between two strips holds a thread of dirt.
	float seam = abs(mod(at.x + STRIP * 0.5, STRIP) - STRIP * 0.5);
	float wide = max(0.0011, (fwidth(at.x) + fwidth(at.y)) * 0.7);
	print *= 1.0 - 0.42 * smoothstep(wide * 1.5, wide * 0.4, seam) * min(1.0, 0.0016 / wide);
	print *= 1.0 - 0.10 * exp(-seam / 0.012) * (0.4 + stains.g);
	return print;
}
