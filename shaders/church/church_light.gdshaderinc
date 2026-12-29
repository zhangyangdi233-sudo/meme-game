// What all surfaces of the church share. Their light was made in Blender (source_assets/church_v1/game): nothing here is lit by the engine, so the dark
// stays black. Light is measured as in the hotel, a lit wall sends out about 0.02.

uniform float lit = 1.0;							// the sky over the wells: 1 on, 0 out. Everything in the church hangs on it
uniform float water_y = -0.03;						// the level of the water, in the world
uniform vec3 film = vec3(1.4315, 0.9254, 0.5371);	// undoes the white balance of the player's camera (BodyLens), which is set for the hotel's orange lamps

varying vec3 w_at;

// The picture of the mirror in the water is taken from below the water: it must not see what stands in it.
bool drowned(vec3 eye, vec3 at) {
	return eye.y < water_y && at.y < water_y;
}

// What lies over the wells is for whoever stands under it. From further off than the doors once were one would look at it over the roof, and the water would
// mirror that: an island with lamps on it.
float under_the_wells(vec3 eye) {
	return 1.0 - smoothstep(16.0, 18.6, distance(eye.xz, vec2(0.0, -18.8)));
}
