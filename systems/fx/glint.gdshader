shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled;

#include "res://systems/combat/fx/glow.gdshaderinc"

// Brilho de quatro pontas, sempre de frente.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = abs(UV * 2.0 - 1.0);
	float cross_line = max(0.0, 1.0 - pow(at.x, 0.5) - pow(at.y, 0.5));
	float field = cross_line * 1.6 + max(0.0, 0.3 - length(at)) * 2.2;
	field -= 0.02 + cut * 1.4;
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0) * tint.a;
}
