shader_type canvas_item;

// Borda vermelha quando o jogador leva dano; pulsa fraca com pouca vida.
uniform float strength = 0.0;

void fragment() {
	float edge = smoothstep(0.3, 0.75, length((UV - vec2(0.5)) * vec2(1.0, 0.95)));
	COLOR = vec4(0.95, 0.06, 0.04, edge * strength);
}
