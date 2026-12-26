shader_type spatial;
render_mode ambient_light_disabled;
// Peça de troféu. Ganha: metal fundido, com o reflexo de um estúdio pintado na própria conta, para
// brilhar igual em qualquer sala. Por ganhar: silhueta com um fio de luz na borda.
uniform vec3 metal : source_color = vec3(0.72, 0.5, 0.3);
uniform float won = 1.0;
uniform vec3 hole : source_color = vec3(0.03, 0.028, 0.036);
uniform vec3 edge : source_color = vec3(0.46, 0.45, 0.5);
// O relevo do corpo fundido: dobra de roupa, corte de músculo, costura.
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform float depth = 0.5;

varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 b = (texture(relief, UV).rg * 2.0 - 1.0) * depth;
	vec3 n = normalize(TANGENT * b.x + BINORMAL * b.y + NORMAL);
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	if (won < 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = hole + edge * 0.5 * pow(rim, 3.0) * smoothstep(-0.4, 0.8, n.y);
	} else {
		// Teto claro, horizonte quase preto, chão morno e três janelas de luz: é o corte seco entre
		// eles que faz parecer metal.
		vec3 r = reflect(-VIEW, n);
		float glow = 0.05 + 0.5 * smoothstep(0.12, 0.95, r.y) + 0.17 * smoothstep(-0.12, -0.7, r.y);
		glow += 1.25 * smoothstep(0.9, 0.965, dot(r, normalize(vec3(-0.5, 0.72, 0.48))));
		glow += 0.55 * smoothstep(0.9, 0.95, dot(r, normalize(vec3(0.78, 0.3, 0.55))));
		glow += 0.3 * smoothstep(0.8, 0.9, dot(r, normalize(vec3(-0.9, -0.05, 0.42))));
		// Um brilho que passa devagar por todas, de vez em quando.
		float pass = fract((w.x - w.z + w.y * 0.6) * 0.035 - TIME * 0.11);
		glow *= 1.0 + 0.7 * smoothstep(0.965, 0.985, pass) * (1.0 - smoothstep(0.985, 1.0, pass));
		vec3 tone = mix(metal, vec3(1.0, 0.97, 0.9), 0.55 * smoothstep(0.75, 1.7, glow));
		ALBEDO = metal * 0.12;
		EMISSION = tone * glow * 0.85;
	}
}
