shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Luz que o fogo joga no ar e no chão em volta, tremendo junto.
uniform vec3 tint : source_color = vec3(1.0, 0.2, 0.08);
uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform float strength = 1.0;

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	float flicker = 0.85 + 0.1 * sin(age * 11.0 + seed * 40.0) + 0.05 * sin(age * 27.0 + seed * 90.0);
	float soft = pow(clamp(1.0 - away, 0.0, 1.0), 2.0);
	// Um grão mínimo desfaz os degraus do degradê.
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.99, 78.23))) * 43758.5) / 160.0;
	ALBEDO = tint * max(soft * flicker * strength + (grain - 0.003) * step(0.002, soft), 0.0);
}
