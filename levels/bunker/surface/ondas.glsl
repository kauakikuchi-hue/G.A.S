#[compute]
#version 450

// A água do chão como uma grade de alturas que se empurram (equação da onda, como na demonstração
// oficial da Godot "compute/texture/water_plane"). A grade cobre um quadrado em volta da câmera e
// se repete: o que sai por um lado do quadrado entra pelo outro já parado.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

// Vermelho: altura agora. Verde: altura no passo anterior.
layout(rgba16f, set = 0, binding = 0) uniform restrict image2D now;
layout(rgba16f, set = 0, binding = 1) uniform restrict writeonly image2D next;
// 1 onde há parede, caixa ou máquina.
layout(set = 0, binding = 2) uniform sampler2D solid;

layout(push_constant, std430) uniform Params {
	// Pancada: meio e raio em pontos da grade, e a força. Raio 0 = andar um passo.
	vec4 drop;
	// Meio do quadrado, em pontos da grade.
	vec2 focus;
	// Tamanho do mapa em pontos da grade.
	vec2 map;
}
params;

const float SPREAD = 0.2;
const float KEEP_SPEED = 0.977;
const float KEEP_HEIGHT = 0.993;

// Onde este ponto da grade está no mundo: a repetição mais perto do meio.
vec2 unwrap(vec2 at, float size) {
	return at + size * round((params.focus - at) / size);
}

float blocked(vec2 spot) {
	return textureLod(solid, (spot + 0.5) / params.map, 0.0).r;
}

float side(ivec2 at, vec2 spot, ivec2 step_by, int size, float here) {
	if (blocked(spot + vec2(step_by)) > 0.5) {
		// Bate e volta.
		return here;
	}
	return imageLoad(now, (at + step_by + size) % size).r;
}

void main() {
	int size = imageSize(now).x;
	float reach = params.drop.z;
	if (reach > 0.0) {
		vec2 spot = floor(params.drop.xy - reach * 2.0) + vec2(gl_GlobalInvocationID.xy);
		vec2 away = (spot - params.drop.xy) / reach;
		float far = dot(away, away);
		if (far > 4.0) {
			return;
		}
		ivec2 at = ivec2(mod(spot, float(size)));
		vec4 old = imageLoad(now, at);
		// Afunda no meio e sobe em volta o mesmo tanto: a pancada não tira nem põe água.
		old.r -= params.drop.w * (1.0 - far) * exp(-far);
		imageStore(now, at, old);
		return;
	}
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	vec2 spot = unwrap(vec2(at), float(size));
	if (blocked(spot) > 0.5) {
		imageStore(next, at, vec4(0.0));
		return;
	}
	vec4 old = imageLoad(now, at);
	float around = side(at, spot, ivec2(1, 0), size, old.r) + side(at, spot, ivec2(-1, 0), size, old.r)
		+ side(at, spot, ivec2(0, 1), size, old.r) + side(at, spot, ivec2(0, -1), size, old.r);
	float level = old.r + (old.r - old.g) * KEEP_SPEED + SPREAD * (around - 4.0 * old.r);
	vec2 far = abs(spot - params.focus) / (float(size) * 0.5);
	level *= KEEP_HEIGHT * (1.0 - smoothstep(0.88, 0.98, max(far.x, far.y)));
	imageStore(next, at, vec4(clamp(level, -2.0, 2.0), old.r, 0.0, 1.0));
}
