shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "glow.gdshaderinc"

// Onda no chão: a frente é um aro inteiro, na distância certa do efeito; atrás dela, fios.
void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float away = length(at);
	vec2 way = at / max(away, 0.001);
	float threads = rough(way * 0.55 + away * 0.12) + 0.5 * rough(way * 1.4 - away * 0.2);
	float behind = (0.98 - away) / mix(0.34, 0.1, cut);
	float field = min((0.99 - away) * 26.0, 1.0 - behind);
	field += threads * 1.5 * smoothstep(0.1, 0.7, behind);
	field -= cut * (0.5 + threads) + smoothstep(0.7, 1.0, cut);
	ALBEDO = heat(1.0 - behind * 1.9);
	ALPHA = edge(field, 0.0) * step(away, 1.0);
}
