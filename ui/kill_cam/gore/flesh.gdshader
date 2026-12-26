shader_type spatial;

// Osso, carne e tripa: a cor da peça, sangue nos vãos e brilho de coisa molhada.
uniform vec3 base : source_color = vec3(0.93, 0.88, 0.74);
uniform vec3 blood : source_color = vec3(0.55, 0.015, 0.04);
uniform float stain : hint_range(0.0, 1.0) = 0.5;
uniform float gloss : hint_range(0.0, 1.0) = 0.6;
uniform float grain = 13.0;
// Raio X: a peça vira luz.
uniform vec3 glow : source_color = vec3(0.0);

varying vec3 spot;
varying float shade;

float dice(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(dice(i), dice(i + vec3(1, 0, 0)), dice(i + vec3(0, 1, 0)), dice(i + vec3(1, 1, 0)));
	vec4 top = vec4(
		dice(i + vec3(0, 0, 1)), dice(i + vec3(1, 0, 1)), dice(i + vec3(0, 1, 1)), dice(i + vec3(1))
	);
	vec4 mid = mix(low, top, f.z);
	vec2 row = mix(mid.xz, mid.yw, f.x);
	return mix(row.x, row.y, f.y);
}

void vertex() {
	spot = VERTEX;
	shade = COLOR.r;
}

void fragment() {
	float n = noise(spot * grain) * 0.65 + noise(spot * grain * 2.7) * 0.35;
	float wet = smoothstep(1.0 - stain, 1.0 - stain + 0.12, n + (1.0 - shade) * 0.35);
	wet *= step(0.001, stain);
	vec3 c = mix(base * mix(0.25, 1.0, shade), blood * mix(0.45, 1.0, shade), wet);
	float lit = step(0.001, glow.r + glow.g + glow.b);
	ALBEDO = mix(c, vec3(0.0), lit);
	EMISSION = glow * mix(0.15, 1.0, shade * shade);
	ROUGHNESS = mix(0.75, 0.2, max(gloss * 0.7, wet));
	SPECULAR = 0.6;
	RIM = 0.25 * gloss;
}
