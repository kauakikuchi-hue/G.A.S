shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Fogo de reentrada: corre da ponta (UV.y = 0) para a cauda e se rasga em línguas. As mesmas três
// cores chapadas das chamas do chão.
uniform sampler2D smoke : repeat_enable;
uniform float time = 0.0;
uniform float power = 1.0;
uniform vec3 hot : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 warm : source_color = vec3(1.0, 0.33, 0.12);
uniform vec3 cold : source_color = vec3(0.72, 0.05, 0.05);

float band(float field, float limit) {
	float soft = clamp(fwidth(field), 0.004, 0.12);
	return smoothstep(limit - soft, limit + soft, field);
}

void fragment() {
	// Riscos compridos: o ruído é esticado no sentido da queda.
	float a = texture(smoke, vec2(UV.x * 2.0, UV.y * 0.35 - time * 0.9)).r - 0.5;
	float b = texture(smoke, vec2(UV.x * 5.0 + 0.4, UV.y * 0.8 - time * 1.9)).r - 0.5;
	// Na ponta as listras se juntariam num bico: ali o fogo é liso.
	float torn = (a * 1.5 + b * 0.8) * smoothstep(0.02, 0.3, UV.y);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float field = 0.95 - UV.y * 1.15 + torn;
	float cover = band(field, 0.12) * band(facing + torn * 0.3, 0.12);
	// Miolo claro só onde se olha o fogo de frente; a borda é escura.
	float heat = field * 0.6 + facing * 0.65;
	vec3 paint = mix(cold, warm, band(heat, 0.62));
	paint = mix(paint, hot, band(heat - UV.y * 0.35, 1.0));
	ALBEDO = paint;
	// Casca: cheia na borda e nas línguas claras, aberta no meio, para ele aparecer lá dentro.
	float shell = mix(0.95, 0.42, smoothstep(0.45, 0.8, facing) * (1.0 - band(heat - UV.y * 0.35, 1.0)));
	ALPHA = cover * clamp(power, 0.0, 1.0) * shell;
}
