shader_type sky;

// Céu de estrelas: pontos sorteados numa grade de direções, com a faixa da Via Láctea.
uniform float stretch : hint_range(0.0, 1.0) = 0.0;

float dice(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float stars(vec3 dir, float scale, float rare) {
	vec3 p = dir * scale;
	vec3 cell = floor(p);
	float pick = dice(cell);
	if (pick < rare) {
		return 0.0;
	}
	vec3 spot = vec3(dice(cell + 3.1), dice(cell + 7.7), dice(cell + 13.3)) * 0.6 + 0.2;
	float far = length(fract(p) - spot);
	return smoothstep(0.16, 0.0, far) * (0.35 + 0.65 * dice(cell + 21.0));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float band = exp(-pow(dot(dir, normalize(vec3(0.35, 0.8, 0.5))) * 3.2, 2.0));
	vec3 c = vec3(0.002, 0.003, 0.008) + vec3(0.012, 0.012, 0.024) * band;
	c += vec3(1.0, 0.96, 0.9) * stars(dir, 46.0, 0.94);
	c += vec3(0.75, 0.85, 1.0) * stars(dir, 95.0, 0.955 - 0.05 * band) * 0.7;
	COLOR = c * (1.0 - stretch);
}
