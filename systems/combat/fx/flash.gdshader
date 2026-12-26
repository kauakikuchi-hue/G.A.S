shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "glow.gdshaderinc"

// Fogo na boca do cano: uma língua comprida (UV.y = 1 é o cano) e duas curtas para os lados.
float tongue(vec2 at, float lean, float far, float fat) {
	float x = at.x - at.y * lean;
	float t = clamp(at.y / far, 0.0, 1.0);
	float wide = fat * pow(t + 0.06, 0.45) * (1.0 - t);
	float inside = step(0.0, at.y) * step(at.y, far);
	return mix(-1.0, 1.0 - abs(x) / max(wide, 0.001), inside);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	at.x += rough(at * vec2(0.5, 0.9)) * 0.7 * at.y;
	float field = tongue(at, 0.0, 0.98, 0.62);
	field = max(field, tongue(at, 1.5, 0.5, 0.5));
	field = max(field, tongue(at, -1.5, 0.45, 0.5));
	field = max(field, (0.2 - length(at - vec2(0.0, 0.1))) / 0.16);
	field -= cut;
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
