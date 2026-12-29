// The outline along which a word comes out of its page, the same for the hole, for the piece and for the hole that stays:
// a soft box round the word with the unsteady edge of torn paper. Everything in pixels of the page.
uniform vec4 piece = vec4(0.0, 0.0, 40.0, 20.0); // middle, half size
uniform float piece_seed = 0.0;
uniform float piece_rough = 1.0;   // how far the edge wanders: less round small print

float torn_hash(vec2 p) { p = fract(p * vec2(127.1, 311.7) + piece_seed * 0.0731); p += dot(p, p + 34.23); return fract(p.x * p.y); }
float torn_noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(torn_hash(i), torn_hash(i + vec2(1, 0)), f.x), mix(torn_hash(i + vec2(0, 1)), torn_hash(i + vec2(1, 1)), f.x), f.y);
}

// Below 0: the piece.
float torn_edge(vec2 at) {
	vec2 q = abs(at - piece.xy) - piece.zw + 9.0;
	float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 9.0;
	float slow = torn_noise(at * 0.035) - 0.5;
	float quick = torn_noise(at * 0.13 + 7.0) - 0.5;
	float hair = torn_noise(at * 0.6 + 21.0) - 0.5;
	return box + (slow * 13.0 + quick * 6.5 + hair * 2.2) * piece_rough;
}

// How far the white core of the paper shows beside the tear: wide here, nothing there.
float torn_core(vec2 at) {
	float wide = torn_noise(at * 0.045 + 50.0);
	return (1.5 + 11.0 * wide * wide + 5.0 * torn_noise(at * 0.21 + 60.0)) * piece_rough + 2.5 * (torn_noise(at * 0.9 + 70.0) - 0.5);
}
