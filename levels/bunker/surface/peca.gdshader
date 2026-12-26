shader_type spatial;
// Peças do kit de fábrica do Kenney com as cores trocadas: a paleta dele vira corpo, escuro, claro
// e detalhe, com chapa gasta, ferrugem e, nos andares fundos, carne por cima.
#include "res://levels/surface/bunker/superficie.gdshaderinc"
#include "carne.gdshaderinc"

uniform sampler2D colormap : source_color, filter_linear;
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform vec3 body : source_color = vec3(0.36, 0.36, 0.40);
uniform vec3 dark : source_color = vec3(0.17, 0.165, 0.185);
uniform vec3 light : source_color = vec3(0.55, 0.545, 0.57);
uniform vec3 accent : source_color = vec3(0.47, 0.30, 0.22);
uniform float tile = 1.5;
uniform float grime = 0.15;
uniform float metal = 0.35;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 axis = main_axis(n);
	vec2 uv = flat_uv(w, axis);
	vec3 raw = pow(texture(colormap, UV).rgb, vec3(0.4545));
	float v = max(raw.r, max(raw.g, raw.b));
	vec3 color = body;
	float ref = 0.8;
	if (raw.r - raw.b > 0.12) {
		color = accent;
		ref = 0.95;
	} else if (v < 0.48) {
		color = dark;
		ref = 0.36;
	} else if (raw.r > 0.55) {
		color = light;
		ref = 0.82;
	}
	color *= clamp(v / ref, 0.72, 1.28);
	float level = light_of(texture(skin, uv / tile).rgb) / 0.0718;
	float bare = smoothstep(1.45, 2.3, level);
	color *= mix(1.0, clamp(level, 0.4, 1.8), 0.55);
	color = mix(color, vec3(0.3, 0.29, 0.29), bare * 0.45);
	float spots = texture(stain, uv / 1.3).r;
	float rust = smoothstep(0.55, 0.4, spots - grime * 0.12);
	color = mix(color, vec3(0.06, 0.03, 0.018), rust * mix(0.45, 0.75, grime));
	color *= mix(0.42, 1.0, smoothstep(0.0, 0.45, w.y));
	vec3 bump = bumped(relief, uv / tile, n, axis, 0.8);
	Growth g = grow(uv, vec2(2.6, 3.4), flesh * 0.7, (1.0 - clamp(w.y, 0.0, 1.0)) * 0.3 - 0.12);
	color *= 1.0 - g.stain * 0.5;
	ALBEDO = mix(color, g.color, g.cover);
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	ROUGHNESS = mix(clamp(0.56 + 0.3 * rust - 0.2 * bare, 0.3, 0.95), 0.34, g.cover);
	METALLIC = metal * (1.0 - rust) * (1.0 - g.cover);
	SPECULAR = 0.5;
}
