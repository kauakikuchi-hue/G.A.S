shader_type spatial;
render_mode depth_draw_never;
// Água rasa do alagamento: escurece o piso e espelha as lâmpadas, sem risco claro por cima. Nas
// partes baixas do chão ela junta e vira poça; no resto é só piso molhado. Referência: piso
// molhado, margem e poça de "Water drop 2b", de Sébastien Lagarde.
// `shock` clareia tudo quando a corrente vai passar.

uniform vec4 color : source_color = vec4(0.12, 0.11, 0.15, 0.5);
uniform float shock = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope(vec2 at) {
	const float STEP = 0.012;
	float here = texture(noise, at).r;
	return vec2(texture(noise, at + vec2(STEP, 0.0)).r, texture(noise, at + vec2(0.0, STEP)).r) - here;
}

void fragment() {
	vec2 at = world_pos.xz;
	float pool = smoothstep(0.58, 0.44, texture(noise, at * 0.047).r);
	vec2 tilt = slope(at * 0.23 + TIME * vec2(0.021, 0.014)) + slope(at * 0.37 - TIME * vec2(0.016, 0.024));
	vec3 n = normalize(vec3(-tilt.x * 0.55, 1.0, -tilt.y * 0.55));
	ALBEDO = mix(color.rgb * 0.7, vec3(0.74, 0.71, 0.82), shock * 0.4);
	ALPHA = color.a * mix(0.5, 1.0, pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Nunca espelho perfeito: a lâmpada vira mancha de luz, e não lasca branca.
	ROUGHNESS = mix(0.4, 0.2, pool);
	// Um pouco mais que a água de verdade (0.25), para a onda aparecer de longe.
	SPECULAR = 0.4;
}
