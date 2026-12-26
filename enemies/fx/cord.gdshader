shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://systems/combat/fx/glow.gdshaderinc"

// Tendão vivo entre dois corpos: dois fios trançados e um pulso que corre por eles.
uniform float half_width = 0.3;
instance uniform float length_m = 1.0;
instance uniform float age = 0.0;
// Quanto o pulso engrossa o fio.
instance uniform float pull = 1.0;

varying vec2 at;

void vertex() {
	vec3 along = normalize(MODEL_MATRIX[2].xyz);
	vec3 across = normalize(cross(along, INV_VIEW_MATRIX[2].xyz));
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 spot = middle + across * VERTEX.x * 2.0 * half_width + along * VERTEX.z * length_m;
	at = vec2(VERTEX.x * 2.0 * half_width, (0.5 + VERTEX.z) * length_m);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spot, 1.0);
}

void fragment() {
	float ends = clamp(min(at.y, length_m - at.y) / 0.5, 0.0, 1.0);
	float beat = smoothstep(0.82, 1.0, fract(at.y * 0.35 - age * 0.9));
	float drift = rough(vec2(0.2, at.y * 0.12 - age * 0.05)) * 0.28 * ends;
	float field = -1.0;
	for (int i = 0; i < 2; i++) {
		float wave = sin(at.y * 4.2 + float(i) * 3.14159 - age * 3.0) * 0.07 * ends;
		float thick = (0.03 + 0.012 * float(i)) * (1.0 + beat * pull * 1.4);
		field = max(field, 1.0 - abs(at.x - drift - wave) / thick);
	}
	field -= cut * 1.2;
	ALBEDO = mix(heat(field * 0.6), heat(field), beat);
	ALPHA = edge(field, 0.0);
}
