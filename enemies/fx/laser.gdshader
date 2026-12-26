shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://systems/combat/fx/glow.gdshaderinc"

// Feixe do Atirador, em metros: `at.x` é a distância do eixo e `at.y`, a distância dos olhos dele.
// Uma folha só: ela gira em volta do próprio eixo para ficar de frente para a câmera.
// Metade da largura da folha.
uniform float half_width = 0.55;
instance uniform float length_m = 1.0;
// Quadros desde o começo do golpe, em segundos.
instance uniform float age = 0.0;
// 0 = mira solta; 1 = travada.
instance uniform float locked = 0.0;
// 0 = as duas linhas de lado longe; 1 = fechadas no fio.
instance uniform float closing = 0.0;
// 0 = mira; 1 = tiro.
instance uniform float fired = 0.0;

varying vec2 at;

void vertex() {
	vec3 along = normalize(MODEL_MATRIX[2].xyz);
	vec3 across = normalize(cross(along, INV_VIEW_MATRIX[2].xyz));
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 spot = middle + across * VERTEX.x * 2.0 * half_width + along * VERTEX.z * length_m;
	at = vec2(VERTEX.x * 2.0 * half_width, (0.5 + VERTEX.z) * length_m);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spot, 1.0);
}

// Fio de mira: fino, com pulsos correndo para o alvo; travado, engrossa e pisca.
float aim() {
	float thin = mix(0.022, 0.05, locked);
	float pulse = smoothstep(0.75, 1.0, fract(at.y * 0.55 - age * 2.2)) * 0.02 * (1.0 - locked);
	float field = 1.0 - abs(at.x) / (thin + pulse);
	// As duas linhas que fecham em cima do fio, em traços.
	float gap = mix(0.5, 0.0, closing);
	float side = 1.0 - abs(abs(at.x) - gap) / 0.018;
	side = min(side, step(fract(at.y * 1.4), 0.62) * 2.0 - 1.0);
	return max(field, mix(-1.0, side, step(0.001, locked) * step(0.02, gap)));
}

// Tiro: miolo grosso com energia correndo e dois fios que se enrolam nele.
float shot() {
	float run = age * 14.0;
	float shake = rough(vec2(at.x * 0.4, at.y * 0.32 - run * 0.32));
	float ends = smoothstep(0.0, 0.35, at.y) * 0.4 + 0.6;
	float field = 1.0 - abs(at.x) / (0.2 * ends * (1.0 + shake * 0.7));
	for (int i = 0; i < 2; i++) {
		float wave = sin(at.y * 2.6 - run + float(i) * 3.14159);
		float off = at.x - wave * (0.2 + 0.1 * shake);
		field = max(field, 0.62 - abs(off) / 0.05);
	}
	// Some se rasgando em pedaços ao longo do feixe.
	float torn = rough(vec2(at.x * 0.7 + 0.3, at.y * 0.5)) + 0.5;
	field -= smoothstep(0.0, 0.25, cut) * 0.45;
	return field - cut * 2.0 * torn - smoothstep(0.75, 1.0, cut);
}

void fragment() {
	float field = fired > 0.5 ? shot() : aim();
	ALBEDO = heat(field);
	ALPHA = edge(field, 0.0) * mix(0.75, 1.0, max(locked, fired));
}
