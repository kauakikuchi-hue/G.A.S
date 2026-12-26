shader_type canvas_item;
// O fundo de uma foto ou da bancada: mais claro que a figura original e escuro nas beiradas.

uniform vec2 size = vec2(384.0, 364.0);
uniform float light = 1.0;
uniform float lift = 0.0;
// Até onde a sombra das beiradas entra, e o quanto ela escurece.
uniform float edge = 36.0;
uniform float dark = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX / size;
}

void fragment() {
	vec3 paint = texture(TEXTURE, UV).rgb * light + lift;
	vec2 off = min(at, 1.0 - at) * size;
	vec2 near = 1.0 - smoothstep(vec2(-edge), vec2(edge), off);
	float shade = 1.0 - (1.0 - near.x) * (1.0 - near.y);
	COLOR = vec4(max(paint, vec3(0.0)) * (1.0 - shade * dark), 1.0);
}
