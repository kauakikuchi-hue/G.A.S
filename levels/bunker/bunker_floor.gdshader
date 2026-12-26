shader_type spatial;

// Chão do bunker: placas com emenda, sujeira e, nos andares fundos, carne crescendo.
uniform vec4 color_a : source_color = vec4(0.42, 0.42, 0.44, 1.0);
uniform vec4 color_b : source_color = vec4(0.38, 0.38, 0.4, 1.0);
uniform vec4 seam_color : source_color = vec4(0.24, 0.24, 0.26, 1.0);
uniform vec4 flesh_color : source_color = vec4(0.3, 0.13, 0.12, 1.0);
uniform float plate = 2.0;
uniform float grime = 0.2;
uniform float flesh = 0.0;
uniform sampler2D noise : repeat_enable;
// Material de verdade: cinza médio = não muda a cor do andar.
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D flesh_skin : source_color, repeat_enable, filter_linear_mipmap;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz / plate;
	vec2 cell = floor(at);
	vec2 inside = fract(at);
	float tone = fract(sin(dot(cell, vec2(12.99, 78.23))) * 437.58);
	float n = texture(noise, world_pos.xz * 0.09).r;
	float fine = texture(noise, world_pos.xz * 0.47).r;
	vec3 base = mix(color_a.rgb, color_b.rgb, tone);
	// Cada placa mostra outro pedaço da imagem: a repetição não aparece.
	base *= texture(skin, world_pos.xz / 5.0 + vec2(tone, fract(tone * 7.0))).r * 2.0;
	vec2 edge = min(inside, 1.0 - inside) * plate;
	float seam = 1.0 - smoothstep(0.02, 0.05, min(edge.x, edge.y));
	base = mix(base, seam_color.rgb, seam * 0.8);
	float dirt = smoothstep(0.8 - grime, 1.0 - grime * 0.6, n * 0.7 + fine * 0.35);
	base *= 1.0 - dirt * 0.4;
	// Massas grandes de carne: a borda segue o músculo e suja a placa em volta.
	vec3 meat = texture(flesh_skin, world_pos.xz / 3.4).rgb;
	float mass = textureLod(noise, world_pos.xz * 0.06, 2.0).r + dot(meat, vec3(0.5));
	float line = 1.12 - flesh * 0.5;
	float grown = step(0.01, flesh) * smoothstep(line, line + 0.05, mass);
	base *= 1.0 - step(0.01, flesh) * smoothstep(line - 0.2, line, mass) * 0.5;
	base = mix(base, meat * flesh_color.rgb * mix(1.5, 3.2, smoothstep(line, line + 0.3, mass)), grown);
	ALBEDO = base;
	ROUGHNESS = mix(0.88, 0.45, grown);
	SPECULAR = 0.25;
}
