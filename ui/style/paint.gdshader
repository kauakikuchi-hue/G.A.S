shader_type canvas_item;
// Tinta de capacete: a letra é cheia, mas lascada aqui e ali.

uniform float wear : hint_range(0.0, 1.0) = 0.8;
uniform float scale = 0.11;

varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = at * scale;
	float patch = noise(p) * 0.55 + noise(p * 2.7 + 9.0) * 0.3 + noise(p * 7.0) * 0.15;
	float scratch = noise(vec2(p.x * 0.7 + p.y * 0.9, (p.y - p.x) * 7.0));
	float gone = smoothstep(0.715, 0.735, patch + 0.05 * scratch);
	COLOR.a *= 1.0 - gone * wear;
}
