shader_type canvas_item;
// A gravura da capa quase apagada: o corredor continua lá atrás das fichas.

void fragment() {
	vec3 color = texture(TEXTURE, UV).rgb * 0.42;
	color = mix(vec3(dot(color, vec3(0.213, 0.715, 0.072))), color, 0.8);
	float down = SCREEN_UV.y;
	float dusk = down < 0.3 ? mix(0.8, 0.2, down / 0.3) : mix(0.2, 0.4, (down - 0.3) / 0.7);
	COLOR.rgb = mix(color, vec3(0.035, 0.031, 0.043), dusk);
}
