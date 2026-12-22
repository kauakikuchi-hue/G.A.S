shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Aviso no chão: contorno = área real do golpe; preenchimento = tempo que falta.
uniform vec4 color : source_color = vec4(1.0, 0.12, 0.08, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.85, 0.8, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float outline = 0.07;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	if (d > 1.0) {
		discard;
	}
	float edge = step(1.0 - outline, d);
	float rim = step(1.0 - outline * 0.35, d);
	float filled = step(d, progress);
	ALBEDO = mix(color.rgb, rim_color.rgb, rim);
	ALPHA = max(edge, mix(0.16, 0.6, filled));
}
