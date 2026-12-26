// O corpo de `solido` e de `solido_firme`: qualquer superfície dura ou tecido da base, de aço a lã.
// Quem inclui decide antes, com `#define CUTS`, se a peça fura na frente do agente.
#include "superficie.gdshaderinc"

uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.5);
// Luz média da textura: com ela a cor final é a de `tint`, e a textura só varia em volta.
uniform float mean = 0.2;
uniform float tile = 2.0;
// Quanto do claro e escuro da textura aparece.
uniform float grain = 1.0;
// Quanto da cor própria da textura entra.
uniform float own_color = 0.0;
uniform float depth = 1.0;
uniform float rough = 0.7;
uniform float metal = 0.0;
uniform float shine = 0.4;
// Tinta que saiu nas quinas mais claras da textura.
uniform float worn = 0.0;
uniform vec3 under : source_color = vec3(0.55, 0.54, 0.55);
uniform float dirt = 0.4;
// Escurece perto do chão.
uniform float foot = 0.4;
// A textura acompanha a peça em vez do mundo.
uniform bool follows = false;
// Gira a textura um quarto de volta.
uniform bool turned = false;
uniform float glow = 0.0;
// Quanto do céu de lâmpadas a peça reflete. Zero para o que é fosco: o motor aponta o reflexo para o
// lugar da câmera mesmo com ela paralela, e a mesma madeira clareava ao ir para a direita da tela.
uniform float mirror = 1.0;

varying vec3 at;
varying vec3 at_n;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = follows ? VERTEX * size : w;
	at_n = follows ? NORMAL : wn;
}

void fragment() {
#ifdef CUTS
	if (is_cut(w, FRAGCOORD.xy)) {
		discard;
	}
#endif
	vec3 axis = main_axis(at_n);
	vec2 uv = flat_uv(at, axis) / tile;
	if (turned) {
		uv = uv.yx;
	}
	vec3 own = texture(skin, uv).rgb;
	float level = light_of(own) / mean;
	vec3 color = tint * mix(1.0, level, grain);
	color = mix(color, own * light_of(tint) / mean, own_color);
	float bare = worn * smoothstep(1.35, 2.2, level);
	color = mix(color, under, bare);
	float spots = texture(stain, flat_uv(w, main_axis(wn)) * vec2(0.19, 0.16)).r;
	color *= mix(1.0 - 0.5 * dirt, 1.0 + 0.05 * dirt, smoothstep(0.3, 0.62, spots));
	color *= mix(1.0 - foot, 1.0, smoothstep(0.0, 0.38, w.y));
	vec3 n = bumped(relief, uv, normalize(at_n), axis, depth);
	if (follows) {
		n = normalize(MODEL_NORMAL_MATRIX * n);
	}
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = clamp(rough - 0.18 * bare, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = shine;
	EMISSION = color * glow;
	RADIANCE = vec4(vec3(0.0), 1.0 - mirror);
}
