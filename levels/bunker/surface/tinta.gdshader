shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Tinta gasta no chão da missão: letra, seta, faixa e linha. A forma vem da malha.
#include "res://levels/surface/bunker/superficie.gdshaderinc"

uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform sampler2D contact : repeat_disable, filter_linear;
uniform sampler2D glow : repeat_disable, filter_linear, hint_default_black;
uniform float lit = 0.0;
uniform vec2 origin;
uniform vec3 paint : source_color = vec3(0.665, 0.654, 0.634);
// 1 = letra grande, que o pé gasta; 0 = linha e letra pequena, que têm de ficar legíveis.
uniform float worn = 1.0;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = texture(stain, w.xz / 7.0).r;
	float dust = texture(stain, w.xz / 1.9 + 0.3).g * 0.75 + texture(skin, w.xz / 1.3).g * 0.45;
	float big = smoothstep(0.34, 0.5, dust) * smoothstep(0.18, 0.42, s);
	float thin = smoothstep(0.24, 0.36, dust);
	vec2 at = (w.xz - origin) / 17.0;
	ALBEDO = paint * mix(0.4, 1.0, smoothstep(0.42, 1.0, texture(contact, at).r));
	EMISSION = ALBEDO * texture(glow, at).rgb * lit;
	ALPHA = 0.78 * mix(thin, big, worn);
	ROUGHNESS = 0.7;
	SPECULAR = 0.35;
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}
