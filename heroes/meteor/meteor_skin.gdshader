shader_type spatial;

// O corpo do Meteoro com pálpebras: o branco dos olhos na pintura vira pele quando ele os fecha e
// luz quando abre. `heat` acende a borda do corpo na reentrada.
// Sem repetir: a testa encosta na beira da pintura e pegava um risco escuro do outro lado.
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float glow = 0.6;
uniform float heat = 0.0;
uniform vec3 lid : source_color = vec3(0.47, 0.25, 0.16);
// Leva um ponto do corpo de agora para onde ele estaria com a cabeça em repouso.
uniform mat4 face = mat4(1.0);
uniform vec3 eye = vec3(0.0152, 0.7355, 0.0472);

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float low = min(c.r, min(c.g, c.b));
	float high = max(c.r, max(c.g, c.b));
	// Branco de verdade: o amarelo do cometa no peito não conta.
	float white = smoothstep(0.1, 0.2, low) * smoothstep(0.45, 0.65, low / max(high, 0.001));
	// Em volta do olho a pintura tem bege e cinza: ali a pálpebra cobre tudo que não é pele.
	vec3 at = (face * vec4(spot, 1.0)).xyz;
	vec2 off = vec2(abs(at.x) - eye.x, at.y - eye.y) / vec2(0.0125, 0.0075);
	float near = (1.0 - smoothstep(0.8, 1.15, length(off))) * step(0.03, at.z);
	float pale = near * smoothstep(0.14, 0.26, low / max(high, 0.001));
	vec3 closed = mix(c, lid, max(white, pale));
	ALBEDO = mix(closed, c, open);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.2);
	EMISSION = vec3(1.0, 0.94, 0.95) * white * open * glow;
	EMISSION += vec3(1.0, 0.2, 0.12) * (rim * 1.6 + 0.12) * heat;
	ROUGHNESS = 0.6;
	RIM = 0.35;
}
