shader_type canvas_item;
// O agente na frente da parede: a sombra dele cai para o lado, e o cinza é de quem é da IA.

uniform float light = 1.15;
uniform float gray : hint_range(0.0, 1.0) = 0.0;
// Para onde a sombra cai e o quanto ela se espalha, em partes da figura.
uniform vec2 drop = vec2(-0.054, 0.018);
uniform vec2 spread = vec2(0.044, 0.024);
uniform float shadow : hint_range(0.0, 1.0) = 0.6;

const int TAPS = 20;

// Só a transparência do nó: em `COLOR` ela já vem misturada com a da figura.
varying float fade;

void vertex() {
	fade = COLOR.a;
}

void fragment() {
	vec4 body = texture(TEXTURE, UV);
	float covered = 0.0;
	for (int i = 0; i < TAPS; i++) {
		float turn = float(i) * 2.39996;
		float reach = sqrt((float(i) + 0.5) / float(TAPS));
		covered += texture(TEXTURE, UV - drop + vec2(cos(turn), sin(turn)) * reach * spread).a;
	}
	covered = covered / float(TAPS) * shadow;
	vec3 lit = min(body.rgb * light, vec3(body.a));
	lit = mix(lit, vec3(dot(lit, vec3(0.299, 0.587, 0.114))), gray);
	// O corpo vem já multiplicado pela transparência dele.
	float whole = body.a + covered * (1.0 - body.a);
	COLOR = vec4(lit / max(whole, 0.001), whole * fade);
}
