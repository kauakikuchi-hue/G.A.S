shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled;

#include "glow.gdshaderinc"

// Impacto: miolo claro e pontas de comprimentos diferentes. Ao sumir, abre um vazio no meio e as
// pontas correm para fora.
void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float away = length(at);
	float turn = atan(at.y, at.x);
	float tips = -1.0;
	for (int i = 0; i < 9; i++) {
		float way = float(i) * 0.6981 + rough(vec2(float(i) * 0.31, 0.2)) * 0.9;
		float far = 0.6 + 0.9 * abs(rough(vec2(0.7, float(i) * 0.23)));
		float off = abs(atan(sin(turn - way), cos(turn - way)));
		float slim = 0.2 * (1.0 - away / far);
		tips = max(tips, (slim - off * (0.25 + away)) / 0.2);
	}
	float field = max(tips, (0.34 - away) / 0.3);
	field = min(field, (away - cut * 0.95) / 0.12 + 1.0 - step(0.001, cut) * 1.0);
	field -= cut * cut * 0.6;
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
