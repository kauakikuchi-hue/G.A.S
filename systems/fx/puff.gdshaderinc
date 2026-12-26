// Fumaça como a do RiME: bolas com volume de verdade, um lado claro e um escuro, que somem se
// abrindo em buracos em vez de ficar transparentes.
uniform sampler2D noise : repeat_enable, filter_linear;
// De onde vem a luz, na tela.
uniform vec3 light_way = vec3(-0.45, 0.8, 0.45);
// Cor do lado de baixo: o fogo por perto. Alfa = quanto.
uniform vec4 below : source_color = vec4(1.0, 0.35, 0.1, 0.0);

const int LOBES = 7;

// `worn`: 0 = nuvem cheia; 1 = sumiu. Devolve a cor e, no alfa, onde há fumaça.
vec4 puff(vec2 uv, float seed, float worn, vec3 tint) {
	vec2 at = (uv * 2.0 - 1.0) * vec2(1.0, -1.0);
	vec2 wave = vec2(
		texture(noise, at * 0.16 + seed).r, texture(noise, at * 0.16 + seed + 0.41).r
	) - 0.5;
	at += wave * 0.22;
	float tall = -1.0;
	vec3 normal = vec3(0.0, 0.0, 0.001);
	for (int i = 0; i < LOBES; i++) {
		// Uma bola no meio e as outras em volta, de tamanhos sorteados.
		float n = float(i);
		vec2 dice = texture(noise, vec2(n * 0.173 + seed * 3.1, seed * 5.3 + n * 0.39)).rr;
		dice.y = texture(noise, vec2(seed * 2.3 - n * 0.27, n * 0.119)).r;
		float turn = n * 1.047 + seed * 20.0;
		vec2 middle = i == 0 ? vec2(0.0) : vec2(cos(turn), sin(turn)) * (0.34 + 0.16 * dice.x);
		float size = i == 0 ? 0.52 : 0.24 + 0.22 * dice.y;
		vec2 off = (at - middle) / size;
		float inside = 1.0 - dot(off, off);
		float up = sqrt(max(inside, 0.0)) * size + (i == 0 ? 0.0 : 0.12);
		if (inside > 0.0) {
			tall = max(tall, up);
			// A mais alta manda, sem quina onde duas se encontram.
			normal += vec3(off, sqrt(inside)) * exp(up * 16.0);
		}
	}
	// Cada bola segue um pouco a forma da nuvem inteira: a luz vem de um lado só.
	normal = normalize(normalize(normal) * 0.55 + vec3(at, 0.5) * 0.75);
	float lit = dot(normal, normalize(light_way));
	float shade = mix(0.62, 0.84, smoothstep(0.1, 0.2, lit));
	shade = mix(shade, 1.0, smoothstep(0.62, 0.72, lit));
	vec3 paint = tint * shade;
	paint = mix(paint, below.rgb, below.a * smoothstep(0.0, 0.75, -normal.y) * (1.0 - worn));
	float holes = texture(noise, at * 0.32 + seed * 2.1).r;
	float left = holes + clamp(1.0 - length(at), 0.0, 1.0) * 0.5 + 0.1 - worn * 1.65;
	float soft = clamp(fwidth(holes), 0.01, 0.1);
	return vec4(paint, step(0.0, tall) * smoothstep(-soft, soft, left));
}
