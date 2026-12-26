shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Anel no chão que esvazia no sentido do relógio, com a borda irregular de tinta.
uniform vec4 color : source_color = vec4(1.0, 0.2, 0.12, 1.0);
uniform float left : hint_range(0.0, 1.0) = 1.0;
uniform float width = 0.13;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float turn = fract(atan(at.x, -at.y) / TAU + 1.0);
	float rough = 0.012 * sin(turn * 61.0) + 0.009 * sin(turn * 143.0 + 1.7);
	float away = length(at);
	float edge = fwidth(away) * 1.5;
	float outer = 0.95 + rough;
	float band = smoothstep(outer + edge, outer, away);
	band *= smoothstep(outer - width - edge, outer - width, away);
	ALBEDO = color.rgb;
	ALPHA = band * (turn < left ? 0.95 : 0.16) * color.a;
}
