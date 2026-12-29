// What the pictures of the elevator ride share (scripts/world/elevator_ride_view.gd). `to_car` takes the world into the
// car's space: x across the doorway, y up, z out of it.

// A camera that sees this layer is the one that takes the eyes on the walls: everything else is black to it, so that
// what stands before the eyes covers them. ElevatorRideView.EYES_LAYER.
const uint EYES_LAYER = 1u << 24u;
// A picture's red carries what the pixel is of as well: the hand on the lens and the sleeve behind it are already as the
// camera shows them, and out of focus. ElevatorRideView draws nothing else brighter than this.
const float OF_HAND = 2.0;
const float OF_SLEEVE = 4.0;

// How far a place in the camera's picture is off its middle, squared; the middle is 0, 0, the upper right corner 1, 1.
float off_middle(vec2 at) {
	vec2 from_middle = at * vec2(0.80, 0.60);
	return dot(from_middle, from_middle);
}

// The camera's lens bends its picture: what is seen at `at` came in this much farther out. `ElevatorRideEyes` lays the
// eyes by the same curve (`_bend`).
const float BARREL = 0.30;
const float UNBENT = 0.80;

vec2 through_lens(vec2 at) {
	return at * (1.0 + BARREL * off_middle(at)) / (1.0 + BARREL * UNBENT);
}

// EMIDA's texture was painted for the website's sun: it is that much darker in here, and the inside of his clothes darker still.
const float HIS_COLOURS = 0.60;
const vec3 INSIDE_OUT = vec3(0.42, 0.52, 0.58);

const vec3 LAMP_PLACE = vec3(0.15, 2.34, -0.886);

// The camera's own curve, from light to what its picture shows.
vec3 taken(vec3 shone) {
	shone *= 1.28;
	shone = shone * (1.0 + shone * 0.12) / (1.0 + shone);
	return pow(max(shone, vec3(0.0)), vec3(1.0 / 2.2));
}

// The ceiling lamp on somebody who stands in the car, with what the gold walls and the carpet give back.
vec3 lamplight(vec3 place, vec3 normal) {
	vec3 way = LAMP_PLACE - place;
	float square = dot(way, way);
	way /= sqrt(square);
	float outside = smoothstep(-0.15, 0.7, place.z);
	float key = max(dot(normal, way) * 0.86 + 0.14, 0.0) * clamp(way.y * 1.15, 0.0, 1.0) * 2.15 / (square + 1.05);
	key *= 1.0 - 0.62 * outside;
	vec3 walls = vec3(0.26, 0.205, 0.095) * (1.0 - abs(normal.y));
	vec3 around = mix(vec3(0.05, 0.03, 0.014), vec3(0.24, 0.22, 0.16), normal.y * 0.5 + 0.5);
	return vec3(1.0, 1.0, 0.93) * key + (walls + around) * mix(1.0, 0.8, outside);
}
