shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

// Poça que se espalha e se desfaz. A borda sai de duas camadas de ruído multiplicadas.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 thin : source_color = vec3(0.33, 0.33, 0.2);
uniform vec3 thick : source_color = vec3(0.5, 0.47, 0.33);
uniform float seed = 0.0;
uniform float spread : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;

float layers(vec2 at) {
	float a = texture(noise, at * 0.32 + seed).r;
	float b = texture(noise, at * 0.71 + seed * 1.7 + 0.31).r;
	return a * b * 4.0;
}

float body(vec2 at) {
	float edge = spread * (0.5 + 0.36 * layers(at));
	return edge - length(at) * 2.0;
}

float lump(vec2 at) {
	return smoothstep(1.05, 1.55, layers(at * 2.4 + 0.6));
}

float height(vec2 at) {
	float here = body(at);
	return smoothstep(0.0, 0.16, here) * 0.03 + lump(at) * smoothstep(0.1, 0.3, here) * 0.016;
}

void fragment() {
	vec2 at = UV - 0.5;
	float here = body(at);
	// O esfregão leva primeiro o que é ralo.
	float left = here * 2.4 + 0.3 + layers(at * 1.6 + 0.17) * 0.35 - gone * 2.4;
	float soft = max(fwidth(here), 0.004);
	float shape = smoothstep(0.0, soft * 1.5, here) * smoothstep(0.0, 0.1, left);
	float step_out = 0.012;
	float up = height(at);
	vec2 slope = vec2(height(at + vec2(step_out, 0.0)) - up, height(at + vec2(0.0, step_out)) - up) / step_out;
	float bits = lump(at) * smoothstep(0.1, 0.3, here);
	ALBEDO = mix(thin, thick, clamp(bits * 0.8 + here * 0.5, 0.0, 1.0));
	vec3 lift = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(lift, 0.0)).xyz);
	ROUGHNESS = 0.42;
	SPECULAR = 0.22;
	ALPHA = shape * mix(0.8, 0.96, clamp(here * 2.0 + bits, 0.0, 1.0));
}
