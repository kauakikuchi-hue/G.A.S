shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Aviso no chão: contorno = área real do golpe; preenchimento = tempo que falta.
uniform vec4 color : source_color = vec4(1.0, 0.12, 0.08, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.85, 0.8, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Tamanho da área em metros (largura, comprimento) e contorno em metros.
uniform vec2 size = vec2(3.0);
uniform float outline = 0.1;
uniform bool lane = false;
// Golpe de alvo único: mira em cruz, para não parecer área.
uniform bool target = false;

void fragment() {
	float to_edge;
	float reached;
	if (lane) {
		vec2 inside = (vec2(0.5) - abs(UV - vec2(0.5))) * size;
		to_edge = min(inside.x, inside.y);
		reached = 1.0 - UV.y;
	} else {
		reached = length(UV - vec2(0.5)) * 2.0;
		to_edge = (1.0 - reached) * size.x * 0.5;
	}
	if (to_edge < 0.0) {
		discard;
	}
	float edge = step(to_edge, outline);
	if (target) {
		vec2 off = abs(UV - vec2(0.5)) * size;
		edge = max(edge, step(min(off.x, off.y), outline * 0.6) * step(0.55, reached));
	}
	float rim = step(to_edge, outline * 0.35);
	float filled = step(reached, progress);
	ALBEDO = mix(color.rgb, rim_color.rgb, rim);
	ALPHA = max(edge, mix(0.16, 0.6, filled));
}
