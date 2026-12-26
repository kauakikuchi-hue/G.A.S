shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://systems/combat/fx/glow.gdshaderinc"

// Raio: um fio que quebra de lado a lado, com um galho. Cada sorteio é outro raio.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

float bent(float y, float pick) {
	float step_y = floor(y * 9.0);
	float a = texture(noise, vec2(step_y * 0.171 + pick, pick * 1.9)).r - 0.5;
	float b = texture(noise, vec2((step_y + 1.0) * 0.171 + pick, pick * 1.9)).r - 0.5;
	return mix(a, b, fract(y * 9.0)) * 1.1;
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, UV.y);
	float ends = smoothstep(0.0, 0.08, at.y) * smoothstep(1.0, 0.7, at.y);
	float field = 1.0 - abs(at.x - bent(at.y, seed)) / (0.012 + 0.045 * ends);
	float split = at.x - bent(0.4, seed) - (at.y - 0.4) * 1.1 - bent(at.y, seed + 0.4) * 0.5;
	float branch = 1.0 - abs(split) / (0.022 * smoothstep(0.85, 0.4, at.y) + 0.001);
	field = max(field, mix(-1.0, branch, step(0.4, at.y) * step(at.y, 0.85)));
	field -= cut * 1.1;
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
