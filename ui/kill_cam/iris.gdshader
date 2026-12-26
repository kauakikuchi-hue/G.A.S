shader_type canvas_item;

// Fecha a tela em círculo, como no fim de um desenho animado.
uniform float open = 1.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.78;

void fragment() {
	vec2 away = (UV - center) * vec2(aspect, 1.0);
	float edge = open * 1.25;
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(edge - 0.006, edge + 0.006, length(away)));
}
