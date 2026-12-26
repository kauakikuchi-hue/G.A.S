shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "glow.gdshaderinc"

// Rastro: fio reto, fino nas pontas (UV.y = 0 é o alvo). Some da origem para o alvo, em pedaços.
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.04, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float wide = 0.55 * (0.25 + 0.75 * ends) * (1.0 - cut * 0.5);
	float shake = rough(vec2(0.3, UV.y * 1.4)) * 0.3;
	float field = 1.0 - (x + shake * x) / wide;
	field -= smoothstep(0.0, 0.6, cut) * (0.25 + rough(vec2(UV.x * 0.3, UV.y * 2.2)) + UV.y * cut);
	field -= smoothstep(0.7, 1.0, cut) * 1.2;
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
