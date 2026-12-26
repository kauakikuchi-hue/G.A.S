shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled;

// Poeira do golpe: a mesma bola, por cima de quem apanhou.
#include "puff.gdshaderinc"

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float seed = 0.0;
instance uniform float cut = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

void fragment() {
	vec4 smoke = puff(UV, seed, cut, tint.rgb);
	ALBEDO = smoke.rgb;
	ALPHA = smoke.a;
}
