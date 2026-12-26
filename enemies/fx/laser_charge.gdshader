shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled;

#include "res://systems/combat/fx/glow.gdshaderinc"

// Energia juntando nos olhos: riscos que entram, um miolo que cresce e um aro que fecha.
instance uniform float charge = 0.0;
instance uniform float age = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float away = length(at);
	float turn = atan(at.y, at.x) / 6.28318;
	float slot = floor(turn * 11.0);
	float across = abs(fract(turn * 11.0) - 0.5) * away;
	float start = fract(slot * 0.379 + seed);
	float run = 1.0 - fract(age * 1.6 + start);
	float streak = 1.0 - max(across / 0.05, abs(away - run) / 0.16);
	streak = mix(-1.0, streak, step(0.02, charge) * step(away, 0.95));
	float core = 1.0 - away / (0.06 + 0.2 * charge * (1.0 + 0.25 * sin(age * 40.0) * charge));
	float ring = 1.0 - abs(away - mix(0.9, 0.24, charge)) / 0.028;
	ring = mix(-1.0, ring, step(0.02, charge));
	float field = max(max(core, streak * 0.7), ring);
	field -= cut * 1.5;
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
