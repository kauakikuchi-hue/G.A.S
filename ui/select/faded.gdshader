shader_type canvas_item;
// O que o recruta ainda não aprendeu: só a sombra da figura.

varying float fade;

void vertex() {
	fade = COLOR.a;
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	COLOR = vec4(vec3(dot(color.rgb, vec3(0.299, 0.587, 0.114)) * 0.38), color.a * fade);
}
