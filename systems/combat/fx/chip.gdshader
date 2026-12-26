shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "glow.gdshaderinc"

// Fagulha: risco que aponta para onde voa (eixo Y da partícula) e encara a câmera.
void vertex() {
	vec3 along = normalize(MODEL_MATRIX[1].xyz);
	vec3 side = normalize(cross(along, INV_VIEW_MATRIX[2].xyz) + vec3(0.0001));
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + (side * VERTEX.x * 0.22 + along * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float wide = smoothstep(0.0, 0.75, up) * smoothstep(1.0, 0.8, up);
	float field = 1.0 - abs(UV.x * 2.0 - 1.0) / max(wide, 0.001);
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0);
}
