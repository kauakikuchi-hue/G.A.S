shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "glow.gdshaderinc"

// Corte: meia-lua fina que engrossa até a ponta da lâmina. UV.x corre pelo arco; UV.y vai da lâmina
// (0) para dentro (1). O rastro se rasga em fios, de trás para a frente.
void fragment() {
	float along = UV.x;
	float thick = 0.72 * pow(along, 0.7) * smoothstep(1.0, 0.8, along) + 0.001;
	float threads = rough(vec2(along * 0.35, UV.y * 1.6));
	float fine = rough(vec2(along * 0.8, UV.y * 4.2));
	float inside = UV.y / thick;
	float field = min(UV.y * 9.0, 1.0 - inside);
	// Na lâmina ele é inteiro; para dentro e para trás, só fios.
	float torn = clamp(inside * 0.8 + (1.0 - along) * 0.7, 0.0, 1.0);
	field += (threads * 1.5 + fine * 0.9) * torn - torn * 0.12;
	field -= smoothstep(0.12, 0.0, along) + cut * (1.5 - along * 0.75) + smoothstep(0.75, 1.0, cut);
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
