shader_type canvas_item;
// O jogo atrás da bancada: fora de foco e mais escuro.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 dusk : source_color = vec4(0.035, 0.031, 0.043, 0.52);
uniform float blur = 1.6;

void fragment() {
	vec3 all = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			all += texture(screen, SCREEN_UV + vec2(float(x), float(y)) * SCREEN_PIXEL_SIZE * blur).rgb;
		}
	}
	COLOR = vec4(mix(all / 9.0, dusk.rgb, dusk.a), 1.0);
}
