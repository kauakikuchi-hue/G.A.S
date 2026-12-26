shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount = 1.0;
uniform float age = 0.0;

void fragment() {
	vec2 off = UV - vec2(0.5);
	float far = dot(off, off) * 2.2;
	// A onda que varre a tela quando o tempo quebra.
	float wave = exp(-pow((length(off) - age * 1.9) * 9.0, 2.0)) * 0.035;
	vec2 push = off * (far * 0.022 * amount + wave);
	vec3 c;
	c.r = texture(screen, SCREEN_UV - push * 0.4).r;
	c.g = texture(screen, SCREEN_UV + push * 0.5).g;
	c.b = texture(screen, SCREEN_UV + push * 1.6).b;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	// Verde e azul do uniforme dele continuam vivos; o resto esfria.
	float keep = smoothstep(0.05, 0.30, max(c.g - c.r * 1.02, c.b - c.r * 1.45));
	// Vermelho é perigo: nunca some.
	keep = max(keep, smoothstep(0.12, 0.32, c.r - max(c.g, c.b)));
	vec3 cold = vec3(g) * vec3(0.72, 0.86, 1.02);
	vec3 slow = mix(cold, c, 0.18 + 0.82 * keep) * (1.0 - far * 0.55);
	COLOR = vec4(mix(c, slow, amount), 1.0);
}
