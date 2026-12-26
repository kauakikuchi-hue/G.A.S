shader_type spatial;
render_mode unshaded, depth_draw_never;

// A espuma que o mergulho deixa: um anel que abre e um rendado que afina até sumir.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
// Mais fundo que isto, em metros, não há piso embaixo: é o vazio do outro lado da parede.
const float FLOOR_NEAR = 0.4;

void fragment() {
	float depth = texture(scene_depth, SCREEN_UV).r;
	vec4 ground = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	if (VERTEX.z - ground.z / ground.w > FLOOR_NEAR) {
		discard;
	}
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float wide = 0.30 + 0.62 * (1.0 - pow(1.0 - age, 2.4));
	// Rendado: a linha entre duas manchas do ruído, e não a mancha inteira.
	float big = texture(noise, at * 0.8 + seed).r;
	float small = texture(noise, at * 1.9 - seed * 2.0).r;
	float lace = 1.0 - min(abs(big - 0.5), abs(small - 0.5)) * 9.0;
	float ring = 1.0 - smoothstep(0.0, mix(0.26, 0.10, age), abs(far - wide));
	float inside = 1.0 - smoothstep(wide * 0.7, wide, far);
	float amount = max(ring, inside * 0.55) * (1.0 - age);
	float shown = smoothstep(1.0 - amount, 1.25 - amount, lace + ring * 0.25);
	ALBEDO = mix(vec3(0.46, 0.58, 0.64), vec3(0.78, 0.86, 0.90), ring);
	ALPHA = clamp(shown, 0.0, 1.0) * 0.85 * step(far, 1.0);
}
