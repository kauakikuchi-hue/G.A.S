shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "puff.gdshaderinc"

// A mesma bola, solta por partícula: o giro sorteado escolhe o desenho, e a idade a desfaz.
varying float pick;
varying float gone;

void vertex() {
	pick = INSTANCE_CUSTOM.x * 0.37;
	gone = INSTANCE_CUSTOM.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

void fragment() {
	vec4 smoke = puff(UV, pick, smoothstep(0.35, 1.0, gone), pow(COLOR.rgb, vec3(2.2)));
	ALBEDO = smoke.rgb;
	ALPHA = smoke.a * COLOR.a;
}
