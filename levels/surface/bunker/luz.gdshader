shader_type spatial;
render_mode unshaded;
// Tubo, lâmpada e tela acesos: cor pura, sem receber luz.
#include "superficie.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.52);
uniform float power = 1.0;
// Fundo de prateleira: a luz vem de cima de cada vão. Altura do primeiro e distância entre eles.
uniform float shelf_low = 0.0;
uniform float shelf_step = 0.0;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (is_cut(w, FRAGCOORD.xy)) {
		discard;
	}
	float lit = 1.0;
	if (shelf_step > 0.0) {
		float up = fract((w.y - shelf_low) / shelf_step);
		lit = mix(0.2, 1.0, up * up);
	}
	ALBEDO = tint * power * lit;
}
