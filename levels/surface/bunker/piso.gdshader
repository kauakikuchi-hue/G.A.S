shader_type spatial;
// Chão das salas do bunker: placas de concreto, passarela de chapa e tinta gasta. A conta é feita a
// partir do canto da sala, então a sala pode mudar de lugar.
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate_skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
// Vermelho: tinta grande e gasta. Verde: linha fina. Azul: sombra de contato (branco = sem sombra).
uniform sampler2D marks : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 size = vec2(10.0);
// Quando a sala tem mais de um piso: o canto deste pedaço e o tamanho da sala inteira.
uniform vec2 at = vec2(0.0);
uniform vec2 whole = vec2(0.0);
uniform vec3 tint : source_color = vec3(0.366, 0.36, 0.369);
uniform vec3 plate_tint : source_color = vec3(0.283, 0.28, 0.295);
uniform vec3 paint : source_color = vec3(0.665, 0.654, 0.634);
// Luz média da textura do chão e quantos metros ela cobre.
uniform float mean = 0.0933;
uniform float tile = 3.0;
// Placas de concreto de quantos metros. Zero = a textura já tem as juntas dela.
uniform float slab = 3.0;
uniform float rough_base = 0.86;
// Brilho das lâmpadas no chão. O céu de reflexos dos capacetes fica de fora: ele clareava o chão mais
// à direita da tela e tirava o contorno de quem veste preto.
uniform float shine = 0.08;
// Quanto do claro e escuro da textura e das manchas aparece.
uniform float grain = 1.0;
// Passarelas: x, z, largura e fundo, em metros a partir do canto. Largura zero = nenhuma.
uniform vec4 walk_a = vec4(0.0);
uniform vec4 walk_b = vec4(0.0);

varying vec2 p;

float light_of(vec3 c) {
	return dot(c, vec3(0.3, 0.58, 0.12));
}

void vertex() {
	p = UV * size + at;
}

float seam(float v, float step_size, float width) {
	float f = abs(fract(v / step_size + 0.5) - 0.5) * step_size;
	return 1.0 - smoothstep(width * 0.5, width, f);
}

bool within(vec4 r) {
	return r.z > 0.0 && p.x > r.x && p.y > r.y && p.x < r.x + r.z && p.y < r.y + r.w;
}

vec3 bump(vec2 raw, float strength) {
	vec2 b = (raw * 2.0 - 1.0) * strength;
	return normalize(vec3(b.x, 1.0, -b.y));
}

void fragment() {
	vec2 cell_id = floor(p / max(slab, 0.01));
	float tone = slab > 0.0 ? fract(sin(dot(cell_id, vec2(12.99, 78.23))) * 437.58) : 0.0;
	float s = texture(stain, p / 7.0).r;
	float fine = texture(stain, p / 1.9 + 0.3).g;
	float level = light_of(texture(skin, p / tile + tone).rgb) / mean;
	vec3 color = mix(1.0, level, 1.35 * grain) * tint * (0.93 + 0.14 * tone);
	color *= mix(1.0, mix(0.74, 1.04, smoothstep(0.28, 0.56, s)), grain);
	vec3 n = bump(texture(relief, p / tile + tone).rg, 1.0);
	float rough = rough_base;
	float gap = slab > 0.0 ? max(seam(p.x, slab, 0.03), seam(p.y, slab, 0.03)) : 0.0;
	bool on_a = within(walk_a);
	if (on_a || within(walk_b)) {
		vec4 walk = on_a ? walk_a : walk_b;
		float g = light_of(texture(plate_skin, p / 3.0).rgb) / 0.0718;
		color = mix(1.0, g, 0.5) * plate_tint;
		n = bump(texture(plate_relief, p / 3.0).rg, 0.9);
		rough = clamp(0.62 - 0.14 * (g - 1.0), 0.35, 0.8);
		// Chapas inteiras de cerca de 1,4 m, contadas da ponta da passarela.
		vec2 q = p - walk.xy;
		vec2 one = walk.zw / max(round(walk.zw / 1.4), vec2(1.0));
		vec2 inner = mod(q, one);
		vec2 edge = min(inner, one - inner);
		gap = 1.0 - smoothstep(0.013, 0.026, min(edge.x, edge.y));
		color *= 1.0 + 0.9 * (1.0 - smoothstep(0.024, 0.036, length(edge - vec2(0.12))));
	}
	color *= 1.0 - 0.72 * gap;
	vec3 mark = texture(marks, p / (whole.x > 0.0 ? whole : size)).rgb;
	float dust = fine * 0.75 + texture(skin, p / 1.3).g * 0.45;
	// Gasta, mas nunca some: a letra tem de ser lida.
	float ink = mark.r * mix(0.42, 1.0, smoothstep(0.34, 0.5, dust) * smoothstep(0.18, 0.42, s));
	ink = max(ink, mark.g * smoothstep(0.24, 0.36, dust));
	color = mix(color, paint, ink * 0.78);
	rough = mix(rough, 0.7, ink);
	ALBEDO = color * mix(0.22, 1.0, mark.b);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = shine;
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}
