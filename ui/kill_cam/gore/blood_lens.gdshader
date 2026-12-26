shader_type canvas_item;

// O mesmo líquido, agora na lente da câmera: entorta a luz na borda e escorre.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec3 bright : source_color = vec3(0.8, 0.02, 0.05);
uniform vec3 deep : source_color = vec3(0.28, 0.0, 0.015);
uniform float cell = 0.0;
uniform float edge = 0.5;
// Quanto a mancha já escorreu, em fração da altura dela.
uniform float drip = 0.0;

const float GRID = 4.0;

float tall(vec2 uv) {
	vec2 corner = vec2(mod(cell, GRID), floor(cell / GRID)) / GRID;
	return texture(sheet, corner + clamp(uv, 0.02, 0.98) / GRID).r;
}

float wet(vec2 uv) {
	// Cada coluna escorre no seu ritmo.
	float pace = 0.5 + 0.5 * sin(uv.x * 21.0) * sin(uv.x * 47.0 + 1.3);
	float h = tall(uv);
	for (int i = 1; i <= 14; i++) {
		float up = drip * pace * float(i) / 14.0;
		h = max(h, tall(uv - vec2(0.0, up)) - up * 0.25);
	}
	return h;
}

void fragment() {
	// A folha ocupa só a parte de cima; embaixo sobra lugar para escorrer.
	vec2 uv = UV * vec2(1.0, 1.35);
	float h = wet(uv);
	float soft = max(fwidth(h), 0.012);
	float light = wet(uv + vec2(-0.012, -0.012)) - h;
	vec3 c = mix(bright, deep, smoothstep(edge, 0.95, h));
	c += vec3(1.0, 0.75, 0.75) * smoothstep(0.05, 0.16, -light) * 0.5;
	COLOR = vec4(c, smoothstep(edge - soft, edge + soft, h) * 0.94);
}
