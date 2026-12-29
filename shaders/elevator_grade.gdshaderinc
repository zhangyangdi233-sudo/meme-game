// A building grades its picture its own way (scripts/world/elevator_car.gd, `graded`): what stands in the car's light goes through
// `grade_in`, `grade` (what each step from 0 to `grade_reach` has to be there) and `grade_out`, and looks as it does without it.
uniform mat3 grade_in = mat3(1.0);
uniform float grade[17];
uniform float grade_reach = 1.2;
uniform mat3 grade_out = mat3(1.0);

float regrade(float value) {
	float at = clamp(value / grade_reach, 0.0, 1.0) * 16.0;
	int step_below = min(int(at), 15);
	return mix(grade[step_below], grade[step_below + 1], at - float(step_below));
}

vec3 regraded(vec3 seen) {
	seen = grade_in * seen;
	return max(grade_out * vec3(regrade(seen.r), regrade(seen.g), regrade(seen.b)), vec3(0.0));
}
