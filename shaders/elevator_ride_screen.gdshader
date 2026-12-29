shader_type canvas_item;
// The security camera's picture on the screen while it gives way to what the player sees for themselves
// (scripts/world/elevator_ride_taking.gd): the picture clears up, and the black beside it opens outward. Its edge is as sharp
// as the picture's was, and the softer the further it has gone.
render_mode unshaded, blend_mix;

// How much of the texture the picture takes, from its left upper corner. What is drawn beyond that lies beside the picture.
uniform vec2 picture_share = vec2(1.0);
// How much of the picture is gone, and how far the black has opened (0 to 1).
uniform float cleared = 0.0;
uniform float opened = 0.0;
// How far the screen reaches beyond the picture, in half heights of the picture: to the sides, and above and below.
uniform vec2 beyond = vec2(0.45, 0.0);

const float SOFT = 0.5;

void fragment() {
	vec2 at = UV / picture_share;
	vec2 out_of_it = (abs(at - 0.5) - 0.5) * vec2(8.0 / 3.0, 2.0);
	float away = max(out_of_it.x, out_of_it.y);
	float picture = away <= 0.0 ? 1.0 - cleared : 0.0;
	float edge = opened * max(beyond.x, beyond.y);
	float beside = away <= 0.0 ? 0.0 : smoothstep(edge - 0.0001, edge + SOFT * opened, away) * (1.0 - smoothstep(0.75, 1.0, opened));
	float covers = picture + beside * (1.0 - picture);
	COLOR = vec4(covers > 0.0 ? texture(TEXTURE, UV).rgb * (picture / covers) : vec3(0.0), covers);
}
