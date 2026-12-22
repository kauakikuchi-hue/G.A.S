shader_type canvas_item;

// Tira a cor da tela inteira.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float amount = 1.0;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	float edge = smoothstep(0.35, 0.8, length(UV - vec2(0.5)));
	COLOR = vec4(mix(c, vec3(smoothstep(0.05, 0.75, g)) * (1.0 - edge * 0.6), amount), 1.0);
}
