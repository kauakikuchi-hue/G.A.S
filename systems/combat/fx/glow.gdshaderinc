// Base dos efeitos de combate: a forma sai de uma conta, o ruído rasga a borda e a cor vem em três
// degraus, do miolo quase branco à borda escura. Somem se rasgando, sem ficar transparentes.
uniform sampler2D noise : repeat_enable, filter_linear;
instance uniform vec4 tint : source_color = vec4(1.0);
// 0 = inteiro; 1 = sumiu.
instance uniform float cut = 0.0;
// Cada peça começa noutro ponto do ruído.
instance uniform float seed = 0.0;

float rough(vec2 at) {
	return texture(noise, at + vec2(seed, seed * 0.37)).r - 0.5;
}

float edge(float field, float limit) {
	// Onde a conta dá um salto, a borda não pode virar um risco.
	float soft = clamp(fwidth(field), 0.005, 0.12);
	return smoothstep(limit - soft, limit + soft, field);
}

// `field`: 0 na borda, 1 no meio.
vec3 heat(float field) {
	vec3 paint = mix(tint.rgb * 0.62, tint.rgb, edge(field, 0.2));
	return mix(paint, mix(tint.rgb, vec3(1.0), 0.72), edge(field, 0.55));
}
