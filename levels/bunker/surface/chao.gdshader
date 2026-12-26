shader_type spatial;
// Chão da missão: placas de concreto (ou outro piso), passarelas de chapa até as portas, contato
// escuro embaixo de parede e móvel e, nos andares fundos, carne. Uma cópia por sala.
#include "res://levels/surface/bunker/superficie.gdshaderinc"
#include "carne.gdshaderinc"

const float SIDE = 17.0;

uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate_skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
// 1 = livre, 0 = parede ou móvel em cima.
uniform sampler2D contact : repeat_disable, filter_linear;
// Luz das lâmpadas da parede, já calculada, e se elas estão acesas.
uniform sampler2D glow : repeat_disable, filter_linear, hint_default_black;
uniform float lit = 0.0;
uniform vec2 origin;
uniform vec3 tint : source_color = vec3(0.37, 0.363, 0.373);
uniform vec3 plate_tint : source_color = vec3(0.283, 0.28, 0.295);
// Luz média da textura do chão e quantos metros ela cobre.
uniform float mean = 0.0933;
uniform float tile = 3.0;
// Placas de quantos metros. Zero = a textura já tem as juntas dela.
uniform float slab = 3.0;
uniform float rough_base = 0.86;
uniform float grain = 1.0;
uniform float grime = 0.15;
// Um ponto por metro: claro onde o chão é passarela de chapa.
uniform sampler2D steel : repeat_disable, filter_nearest;

float seam(float v, float step_size, float width) {
	float f = abs(fract(v / step_size + 0.5) - 0.5) * step_size;
	return 1.0 - smoothstep(width * 0.5, width, f);
}

vec3 bump_of(vec2 raw, float strength) {
	vec2 b = (raw * 2.0 - 1.0) * strength;
	return normalize(vec3(b.x, 1.0, -b.y));
}

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w.xz - origin;
	vec2 cell_id = floor((w.xz - 1.0) / max(slab, 0.01));
	float tone = slab > 0.0 ? fract(sin(dot(cell_id, vec2(12.99, 78.23))) * 437.58) : 0.0;
	float s = texture(stain, w.xz / 7.0).r;
	float fine = texture(stain, w.xz / 1.9 + 0.3).g;
	float level = light_of(texture(skin, p / tile + tone).rgb) / mean;
	vec3 color = mix(1.0, level, 1.35 * grain) * tint * (0.93 + 0.14 * tone);
	vec3 n = bump_of(texture(relief, p / tile + tone).rg, 1.0);
	float rough = rough_base;
	// O céu de reflexos é para metal e carne: no concreto ele vira um véu cinza.
	float matte = 1.0;
	float gap = slab > 0.0 ? max(seam(p.x - 1.0, slab, 0.03), seam(p.y - 1.0, slab, 0.03)) : 0.0;
	if (texture(steel, p / SIDE).r > 0.5) {
		float g = light_of(texture(plate_skin, p / 3.0).rgb) / 0.0718;
		color = mix(1.0, g, 0.5) * plate_tint;
		n = bump_of(texture(plate_relief, p / 3.0).rg, 0.9);
		rough = clamp(0.62 - 0.14 * (g - 1.0), 0.35, 0.8);
		matte = 0.0;
		vec2 inner = fract((p - 1.0) / 1.5) * 1.5;
		vec2 edge = min(inner, 1.5 - inner);
		gap = 1.0 - smoothstep(0.013, 0.026, min(edge.x, edge.y));
		color *= 1.0 + 0.9 * (1.0 - smoothstep(0.024, 0.036, length(edge - vec2(0.12))));
	}
	color *= mix(mix(0.8, 0.45, grime), 1.04, smoothstep(0.28, 0.56 + grime * 0.1, mix(s, fine, 0.25)));
	color *= 1.0 - 0.72 * gap;
	Growth g = grow(w.xz, vec2(3.4), flesh, 0.0);
	color *= 1.0 - g.stain * 0.5;
	color = mix(color, g.color, g.cover);
	n = mix(n, normalize(vec3(g.bump.x, 1.0, g.bump.y)), g.cover);
	float near = texture(contact, p / SIDE).r;
	ALBEDO = color * mix(0.4, 1.0, smoothstep(0.42, 1.0, near));
	EMISSION = ALBEDO * texture(glow, p / SIDE).rgb * lit;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(rough, 0.32, g.cover);
	SPECULAR = 0.35;
	RADIANCE = vec4(vec3(0.0), matte * (1.0 - g.cover));
}
