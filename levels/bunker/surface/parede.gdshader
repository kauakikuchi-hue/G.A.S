shader_type spatial;
// Parede da missão: concreto com barra pintada embaixo, fio claro e topo quase preto, para a sala
// aparecer e a parede não. Descendo o nó, ela parece cortada, porque a pintura é presa ao mundo.
#include "res://levels/surface/bunker/superficie.gdshaderinc"
#include "carne.gdshaderinc"

uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.38, 0.373, 0.384);
uniform vec3 coat : source_color = vec3(0.22, 0.21, 0.235);
uniform vec3 trim : source_color = vec3(0.584, 0.571, 0.557);
uniform vec3 top : source_color = vec3(0.13, 0.126, 0.144);
uniform float coat_height = 1.02;
uniform float grime = 0.15;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Parede que desceu termina no chão: na beirada do mapa não há piso para esconder o resto.
	VERTEX.y -= min(w.y, 0.0);
	w.y = max(w.y, 0.0);
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 axis = main_axis(n);
	vec2 uv = flat_uv(w, axis);
	float level = light_of(texture(skin, uv / 3.0).rgb) / 0.237;
	vec3 color;
	vec3 bump = n;
	float rough = 0.95;
	if (axis.y > 0.5) {
		color = top * mix(0.8, 1.2, level);
	} else {
		color = mix(1.0, level, 1.5) * tint;
		bump = bumped(relief, uv / 3.0, n, axis, 1.4);
		rough = 0.88;
		float drip = texture(stain, uv * vec2(0.55, 0.1)).r;
		color *= mix(mix(0.8, 0.42, grime), 1.05, smoothstep(0.3, 0.6 + grime * 0.12, drip));
		if (w.y < coat_height) {
			float flat_level = light_of(texture(coat_skin, uv / 2.2).rgb) / 0.087;
			float chip = texture(stain, uv / 1.6).g;
			float edge = 0.26 + grime * 0.12;
			float left = smoothstep(edge, edge + 0.08, chip + 0.25 * smoothstep(0.0, 0.5, w.y) - 0.1);
			color = mix(color * 0.8, mix(1.0, flat_level, 0.8) * coat, left);
			rough = mix(0.88, 0.55, left);
			bump = mix(bump, bumped(coat_relief, uv / 2.2, n, axis, 1.0), left);
		}
		float line = smoothstep(coat_height - 0.035, coat_height - 0.025, w.y);
		line *= 1.0 - smoothstep(coat_height + 0.015, coat_height + 0.025, w.y);
		color = mix(color, trim, line * smoothstep(0.3, 0.45, texture(stain, uv / 1.1).r));
		color *= mix(0.38, 1.0, smoothstep(0.0, 0.32, w.y));
	}
	float low = 1.0 - clamp(w.y, 0.0, 1.0);
	Growth g = grow(uv, vec2(3.4, 4.4), flesh, axis.y > 0.5 ? -0.2 : low * 0.34 - 0.1);
	color *= 1.0 - g.stain * 0.55;
	color = mix(color, g.color, g.cover);
	bump = mix(bump, normalize(n + (axis.y > 0.5 ? vec3(g.bump.x, 0.0, g.bump.y)
			: vec3(axis.z * g.bump.x, -g.bump.y, axis.x * g.bump.x))), g.cover);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(bump), 0.0)).xyz);
	ROUGHNESS = mix(rough, 0.32, g.cover);
	SPECULAR = axis.y > 0.5 ? 0.4 * g.cover : 0.3;
	// Concreto e tinta não espelham o céu de reflexos; a carne molhada, sim.
	RADIANCE = vec4(vec3(0.0), 1.0 - g.cover);
}
