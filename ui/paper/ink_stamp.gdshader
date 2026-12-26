shader_type canvas_item;
// Tinta de carimbo: falha onde a borracha não encostou no papel.

uniform sampler2D worn : source_color, filter_linear_mipmap, repeat_enable;
// Pixels da tela que uma cópia da falha cobre.
uniform float spread = 330.0;
uniform vec2 shift = vec2(0.0);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR.a *= texture(worn, at / spread + shift).a;
}
