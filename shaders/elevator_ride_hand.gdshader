shader_type spatial;
// The palm on the security camera's lens. The mesh lies in the glass's space: x right, y up, z to the lens, the glass at
// z = 0. What would go through the glass is pressed flat on it, and goes pale.
// The mesh carries (source_assets/elevator_ride_v1/export_hand.py): COLOR.r the lamp's light on the resting hand, half of
// it; COLOR.g 1 on the cuff; COLOR.b how far the skin faces the lens; UV2.x how open to light, UV2.y how much flesh the
// light has to come through.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://shaders/elevator_ride.gdshaderinc"

uniform mat4 to_car = mat4(1.0);
// The palm's creases (r), blood (g) and veins (b), over UV: 24 cm square.
uniform sampler2D palm : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
// The hand's middle, in the car.
uniform vec3 middle;
uniform float light = 1.0;
uniform float infrared = 0.0;
// 0 while it still flies, 1 as it was lit when its light was baked.
uniform float at_rest = 0.0;
uniform float held = 0.0;

varying vec3 place;
varying vec3 facing;
varying float gap;
varying float lamp_on_it;
varying float cloth;
varying float to_lens;

void vertex() {
	vec3 out_of_skin = normalize(NORMAL);
	gap = -VERTEX.z;
	if (gap < 0.0) {
		VERTEX.xy += out_of_skin.xy * min(-gap, 0.004) * 0.4;
		VERTEX.z = 0.0;
	}
	mat4 in_car = to_car * MODEL_MATRIX;
	place = (in_car * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(in_car) * out_of_skin;
	lamp_on_it = COLOR.r * 2.0;
	cloth = COLOR.g;
	to_lens = COLOR.b * 2.0 - 1.0;
}

void fragment() {
	vec3 lens_way = normalize(mat3(to_car) * mat3(MODEL_MATRIX) * vec3(0.0, 0.0, 1.0));
	vec3 normal = normalize(facing);
	float along = 0.195 - UV.y * 0.24;
	float inner = smoothstep(0.0, 0.35, to_lens) * (1.0 - cloth);
	vec3 drawn = texture(palm, UV).rgb;
	float crease = drawn.r * inner;
	float blood = mix(0.45, drawn.g, inner);
	float open_to_light = UV2.x;
	float flesh = UV2.y * 0.030;

	// How deep the skin is pressed into the glass: the deeper, the less blood is left in it; what is squeezed out stands
	// round the edge. A crease is hollow and does not touch.
	float deep = -gap - crease * 0.0024 + (drawn.g - 0.42) * 0.0009 * inner;
	float flush = smoothstep(-0.0004, 0.0006, deep) * inner;
	float pressed = smoothstep(-0.0004, 0.0029, deep) * inner;
	float off_rim = (deep + 0.0006) / 0.0011;
	float rim = exp(-off_rim * off_rim) * inner;
	vec3 skin = mix(vec3(0.72, 0.60, 0.52), vec3(0.74, 0.50, 0.42), blood * 0.75);
	skin *= mix(vec3(1.0), vec3(0.98, 0.85, 0.80), (1.0 - smoothstep(-0.030, 0.055, along)) * 0.8);
	skin *= mix(vec3(1.0), vec3(0.62, 0.46, 0.42), crease * (0.95 - 0.40 * flush));
	skin *= mix(vec3(1.0), vec3(1.0, 0.88, 0.84), rim * held * (1.0 - crease * 0.7));
	skin = mix(skin, vec3(0.95, 0.77, 0.65), pressed * 0.88);
	skin = mix(skin, vec3(0.19, 0.355, 0.285), cloth);
	normal = normalize(mix(normal, lens_way, flush * 0.75));

	// The lamp hangs beside the lens and rakes over the back of the hand; the lit wall on the right gives light back.
	float facing_lamp = dot(normal, normalize(LAMP_PLACE - place));
	float flying = pow(max(facing_lamp * 0.80 + 0.20, 0.0), 1.5) * mix(0.5, 1.0, open_to_light);
	float lamp = mix(flying, lamp_on_it / (1.0 + 0.9 * lamp_on_it * lamp_on_it), at_rest);
	float shaded = mix(1.0, mix(0.66, 1.0, smoothstep(0.010, 0.095, distance(place, middle))), held * (1.0 - flush * 0.5));
	vec3 wall_way = normalize(mat3(to_car) * mat3(MODEL_MATRIX) * vec3(0.52, -0.10, 0.85));
	vec3 fill = vec3(0.61, 0.475, 0.34) * (0.26 + 0.74 * max(dot(normal, wall_way), 0.0));
	fill = (fill + vec3(0.12, 0.11, 0.09) * (normal.y * 0.5 + 0.5)) * mix(0.40, 1.0, open_to_light) * shaded;
	// Light that has gone into the skin comes out red where it fades, and through the thin edges of the fingers.
	vec3 key = mix(vec3(1.0, 0.70, 0.54), vec3(1.0, 0.97, 0.84), max(smoothstep(0.0, 0.55, lamp), cloth));
	key = lamp * (key + vec3(1.0, 0.98, 0.88) * (0.3 + 0.5 * at_rest) * pow(1.0 - clamp(dot(normal, lens_way), 0.0, 1.0), 3.0));
	vec3 through = exp(-flesh * vec3(190.0, 370.0, 500.0)) * vec3(1.0, 0.70, 0.52) * 0.58 * (1.0 - cloth);
	vec3 seen = skin * (fill + key * (1.0 - flush * 0.75) + through * (1.0 - flush * 0.5));
	seen *= mix(vec3(1.0), vec3(0.80, 0.69, 0.65), held * (1.0 - smoothstep(0.0002, 0.0060, gap)) * (1.0 - flush) * (1.0 - crease * 0.7) * inner * 0.55);

	// In the dark only the camera's own infrared is left: skin goes white, veins black, and it fades fast with distance.
	vec3 off = place - (to_car * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float night = infrared / (1.0 + pow(dot(off, off) / 0.0033, 1.25)) * (0.30 + 0.70 * max(dot(normal, lens_way), 0.0));
	night *= mix(0.50, 1.0, open_to_light);
	night *= mix(0.50 - 0.24 * drawn.b * inner - 0.24 * crease + 0.34 * pressed - 0.10 * rim, 0.30, cloth);

	if ((CAMERA_VISIBLE_LAYERS & EYES_LAYER) != 0u) {
		ALBEDO = vec3(0.0);
	} else {
		ALBEDO = taken(seen * light + vec3(night)) + vec3(OF_HAND, 0.0, 0.0);
	}
}
