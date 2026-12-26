shader_type spatial;
render_mode depth_draw_never;
// Água parada nas salas do bunker. O que a faz ler como água, e não como piso sujo:
// - cor pela profundidade e linha clara em tudo que encosta nela, achada comparando a profundidade
//   da cena com a da água (Alexander Ameye, "Stylized Water Shader"). Assim ela segue a forma de
//   cada coisa, fixa, solta ou andando, sem ninguém precisar avisar a água;
// - as ondas de quem anda, cai e bate nela, que chegam prontas em `ripples` (`WaterGrid`);
// - anéis de goteira (Sébastien Lagarde, "Water drop 2b");
// - as lâmpadas da parede refletidas. A câmera nunca gira, então o reflexo sai de uma conta.

const float SIDE = 17.0;
// Altura do tubo da lâmpada e metade do comprimento dele.
const float TUBE_UP = 1.86;
const float TUBE_HALF = 0.55;
// Largura da linha d'água em volta das coisas, em metros.
const float SHORE = 0.1;
// Altura em que a coisa é procurada: o que é mais baixo que isso está no fundo, e não furando a água.
const float SHORE_UP = 0.025;
// Mais longe que isto atrás do que se vê, o ponto só está escondido, e não dentro da coisa.
const float SHORE_DEEP = 0.35;
const int SHORE_TAPS = 8;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D glow : repeat_disable, filter_linear, hint_default_black;
uniform float lit = 0.0;
uniform vec2 origin;
uniform vec3 tone : source_color = vec3(1.0);
// Altura da água em volta da câmera, num quadrado de 32 metros que se repete.
uniform sampler2D ripples : repeat_enable, filter_linear, hint_default_black;
uniform vec2 ripple_focus;
uniform vec4 tubes[8];
uniform int tube_count = 0;
uniform vec3 shallow : source_color = vec3(0.27, 0.31, 0.3);
uniform vec3 deep : source_color = vec3(0.1, 0.135, 0.135);
uniform vec3 foam : source_color = vec3(0.68, 0.74, 0.72);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope(vec2 at) {
	const float STEP = 0.012;
	float here = texture(noise, at).r;
	return vec2(texture(noise, at + vec2(STEP, 0.0)).r, texture(noise, at + vec2(0.0, STEP)).r) - here;
}

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.99, 78.23))) * 437.58);
}

// Anel de uma goteira que abre e some. Devolve a inclinação da onda em xy e a crista em z.
vec3 drip(vec2 at, float size, float shift) {
	vec2 cell = floor(at / size);
	float luck = chance(cell + shift);
	float age = fract(TIME * (0.22 + 0.1 * luck) + luck * 7.0);
	vec2 middle = (cell + 0.35 + 0.3 * vec2(luck, chance(cell + shift + 3.0))) * size;
	vec2 away = at - middle;
	float far = length(away);
	float ring = far - age * 0.62;
	float wave = exp(-ring * ring * 420.0) * (1.0 - age) * step(luck, 0.6);
	return vec3(away / max(far, 0.01) * wave, wave);
}

// Inclinação da onda em xy e altura dela em z.
vec3 wake(vec2 at) {
	const float SQUARE = 32.0;
	const float NEAR = 1.0 / 512.0;
	vec2 far = abs(at - ripple_focus);
	if (max(far.x, far.y) > SQUARE * 0.5) {
		return vec3(0.0);
	}
	vec2 uv = at / SQUARE + NEAR * 0.5;
	float up = texture(ripples, uv).r;
	vec2 rise = vec2(
			texture(ripples, uv + vec2(NEAR, 0.0)).r - texture(ripples, uv - vec2(NEAR, 0.0)).r,
			texture(ripples, uv + vec2(0.0, NEAR)).r - texture(ripples, uv - vec2(0.0, NEAR)).r);
	return vec3(rise, up);
}

// 1 se este ponto do mundo está dentro de alguma coisa.
float inside(vec3 spot, mat4 view, mat4 projection, mat4 from_clip) {
	vec4 eye = view * vec4(spot, 1.0);
	vec4 clip = projection * eye;
	vec2 screen = clip.xy / clip.w * 0.5 + 0.5;
	float depth = texture(scene_depth, screen).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 seen = from_clip * vec4(clip.xy / clip.w, depth, 1.0);
	float ahead = seen.z / seen.w - eye.z;
	return step(0.0, ahead) * (1.0 - smoothstep(SHORE_DEEP * 0.8, SHORE_DEEP, ahead));
}

void fragment() {
	vec2 at = world_pos.xz;
	vec2 p = at - origin;
	vec2 tilt = slope(at * 0.23 + TIME * vec2(0.062, 0.041)) + slope(at * 0.37 - TIME * vec2(0.047, 0.07));
	// O piso todo está coberto; só o fundo varia.
	float depth = smoothstep(0.0, 0.34, 0.7 - texture(noise, at * 0.047).r);
	vec3 rings = drip(at, 2.6, 0.0) + drip(at + 1.3, 3.7, 5.0);
	tilt += rings.xy * 0.35;
	vec3 wave = wake(at);
	tilt += wave.xy * 2.0;

	// Linha d'água: procura coisa em volta deste ponto, em dois círculos.
	float width = SHORE * (1.0 + 0.2 * sin(TIME * 1.1 + at.x * 1.7 + at.y * 1.3) + clamp(tilt.x * 2.0, -0.2, 0.2));
	float line = 0.0;
	for (int i = 0; i < SHORE_TAPS; i++) {
		float turn = TAU * (float(i) + 0.5) / float(SHORE_TAPS);
		vec3 away = vec3(cos(turn), 0.0, sin(turn)) * width;
		vec3 spot = vec3(at.x, world_pos.y + SHORE_UP, at.y);
		line += inside(spot + away, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		line += inside(spot + away * 0.5, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	}
	line = smoothstep(0.02, 0.2, line / float(SHORE_TAPS * 2));
	// O lado da onda virado para a luz clareia e o outro escurece; é isso que mostra o relevo.
	float slant = dot(tilt, vec2(-0.7, -0.7));
	float crest = smoothstep(0.05, 0.5, slant) * 0.34 + smoothstep(0.03, 0.25, wave.z) * 0.36;
	float edge = max(line * 0.7, crest) + rings.z * 0.22;

	// Do chão, o olhar rebate para o fundo: anda o mesmo tanto em x, em z e para cima.
	float mirror = 0.0;
	for (int i = 0; i < tube_count; i++) {
		vec2 away = p - tubes[i].xy;
		bool flat_wall = tubes[i].z > 0.5;
		float back = flat_wall ? away.y : away.x;
		float along = (flat_wall ? away.x : away.y) - back;
		float up = back - TUBE_UP + tilt.y * 0.3;
		float side = abs(along + tilt.x * 0.3) - TUBE_HALF;
		// O reflexo estica na direção de quem olha.
		mirror += step(0.0, back) * exp(-up * up * 16.0) * (1.0 - smoothstep(-0.2, 0.16, side));
	}
	mirror = min(mirror, 1.0) * lit;

	vec3 body = mix(shallow, deep, depth);
	body *= 1.0 - 0.45 * smoothstep(0.05, 0.4, -slant);
	ALBEDO = mix(body, foam, clamp(edge, 0.0, 1.0));
	ALPHA = clamp(mix(0.42, 0.62, depth) + edge * 0.5 + mirror * 0.4, 0.0, 0.95);
	EMISSION = tone * mirror * 0.42 + ALBEDO * texture(glow, p / SIDE).rgb * lit;
	vec3 n = normalize(vec3(-tilt.x * 0.55, 1.0, -tilt.y * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.6;
	// O brilho do motor sai fora do lugar com câmera sem perspectiva: caía longe da lâmpada, como um
	// caco solto. O reflexo certo é o calculado acima.
	SPECULAR = 0.0;
}
