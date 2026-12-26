shader_type canvas_item;
// A parede da foto de ficha, com a luz da vaga e a cor de quem escolhe.

uniform sampler2D wall : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_mix : hint_range(0.0, 1.0) = 0.0;
uniform float light = 1.12;
uniform float contrast = 1.15;
// Quanto da tela uma cópia da parede cobre, e de onde ela começa.
uniform float across = 456.0;
uniform vec2 shift = vec2(0.0);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 color = texture(wall, (at + shift) / across).rgb * light;
	color = clamp((color - 0.5) * contrast + 0.5, 0.0, 1.0);
	COLOR.rgb = mix(color, color * tint.rgb, tint_mix);
}
