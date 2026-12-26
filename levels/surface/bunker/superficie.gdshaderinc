// Comum aos materiais da base: textura presa ao mundo (ou à peça) sem precisar de UV, e o recorte
// pontilhado do que fica entre a câmera e o agente, igual ao das paredes da missão.

// Um lugar por jogador; só os `agent_count` primeiros valem.
uniform vec3 agent_pos[5];
uniform int agent_count = 0;
// 0 = nunca some; 1 = some quando esconde alguém.
uniform float cut = 0.0;
const vec3 TO_CAMERA = vec3(0.579, 0.574, 0.579);
const float CUT_RADIUS = 1.9;

varying vec3 w;
varying vec3 wn;

float light_of(vec3 c) {
	return dot(c, vec3(0.3, 0.58, 0.12));
}

// O eixo para onde a face olha mais.
vec3 main_axis(vec3 n) {
	vec3 k = abs(n);
	if (k.y >= k.x && k.y >= k.z) {
		return vec3(0.0, 1.0, 0.0);
	}
	return k.x > k.z ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
}

vec2 flat_uv(vec3 p, vec3 axis) {
	return vec2(p.z, -p.y) * axis.x + p.xz * axis.y + vec2(p.x, -p.y) * axis.z;
}

// Relevo da textura somado à normal, sem precisar de tangente.
vec3 bumped(sampler2D t, vec2 uv, vec3 n, vec3 axis, float strength) {
	vec2 b = (texture(t, uv).rg * 2.0 - 1.0) * strength;
	vec3 side = vec3(0.0, b.y, b.x) * axis.x + vec3(b.x, 0.0, -b.y) * axis.y + vec3(b.x, b.y, 0.0) * axis.z;
	return normalize(n + side);
}

// Verdadeiro para o pedaço que deve sumir agora.
bool is_cut(vec3 at, vec2 pixel) {
	if (cut < 0.5 || at.y < 0.45) {
		return false;
	}
	float hide = 0.0;
	for (int i = 0; i < agent_count; i++) {
		vec3 rel = at - (agent_pos[i] + vec3(0.0, 0.7, 0.0));
		float ahead = dot(rel, TO_CAMERA);
		float off = length(rel - TO_CAMERA * ahead);
		hide = max(hide, step(0.7, ahead) * smoothstep(CUT_RADIUS, CUT_RADIUS * 0.6, off));
	}
	vec2 cell = mod(floor(pixel), 4.0);
	float dither = fract((cell.x * 5.0 + cell.y * 7.0 + cell.x * cell.y * 3.0) / 16.0);
	return hide * 0.92 > dither;
}
