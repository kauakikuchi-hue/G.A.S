// Carne que toma os andares fundos: sobe no chão, na parede e nas peças. Usa `light_of` de
// superficie.gdshaderinc, que precisa vir antes.
uniform float flesh = 0.0;
uniform vec3 flesh_color : source_color = vec3(0.54, 0.5, 0.54);
uniform sampler2D flesh_skin : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

struct Growth {
	vec3 color;
	// Relevo no plano da textura.
	vec2 bump;
	// 1 = carne, 0 = limpo.
	float cover;
	// Quanto a beirada suja o que está em volta.
	float stain;
};

// `lift` empurra a massa para mais (rodapé) ou para menos (topo).
Growth grow(vec2 uv, vec2 spread, float amount, float lift) {
	Growth g;
	g.color = vec3(0.0);
	g.bump = vec2(0.0);
	g.cover = 0.0;
	g.stain = 0.0;
	if (amount < 0.01) {
		return g;
	}
	vec3 meat = texture(flesh_skin, uv / spread).rgb;
	float mass = textureLod(noise, uv * 0.068, 2.0).r + dot(meat, vec3(0.5)) + lift;
	float line = 1.11 - amount * 0.56;
	g.cover = smoothstep(line, line + 0.05, mass);
	g.stain = smoothstep(line - 0.2, line, mass);
	g.color = meat * flesh_color * mix(1.5, 3.3, smoothstep(line, line + 0.3, mass));
	vec2 step_x = vec2(0.012, 0.0);
	float here = light_of(meat);
	g.bump = vec2(here - light_of(texture(flesh_skin, uv / spread + step_x).rgb),
			here - light_of(texture(flesh_skin, uv / spread + step_x.yx).rgb)) * 9.0;
	return g;
}
