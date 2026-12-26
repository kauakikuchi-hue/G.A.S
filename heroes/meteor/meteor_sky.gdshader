shader_type canvas_item;

// O céu do bunker durante a queda. `heat` esquenta a tela inteira e faz chover brasa; `blast` é a
// parede de fogo que sai do ponto da queda e cobre tudo; `ash` devolve a imagem aos poucos.
uniform sampler2D smoke : repeat_enable;
uniform float time = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float blast : hint_range(0.0, 1.0) = 0.0;
uniform float ash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.78;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float embers(vec2 uv, float columns, float speed) {
	vec2 p = vec2(uv.x * columns + uv.y * 2.0, uv.y * 3.0 - time * speed);
	vec2 cell = floor(p);
	vec2 spot = fract(p) - vec2(0.2 + 0.6 * dice(cell), 0.5);
	float on = step(0.72, dice(cell + 5.0));
	return on * smoothstep(0.1, 0.0, abs(spot.x)) * smoothstep(0.42, 0.0, abs(spot.y));
}

void fragment() {
	vec2 away = (UV - center) * vec2(aspect, 1.0);
	float far = length(away);
	float angle = atan(away.y, away.x);
	vec2 polar = vec2(angle / 6.2832 * 3.0, far * 0.9 - time * 1.5);
	float n = texture(smoke, polar).r * 0.6 + texture(smoke, polar * 2.3 + 0.3).r * 0.4;
	// Calor: vem de cima e das bordas.
	float edge = smoothstep(0.35, 1.05, length((UV - vec2(0.5, 0.62)) * vec2(1.25, 1.35)));
	vec4 c = vec4(1.0, 0.18, 0.12, heat * (0.12 + 0.6 * edge));
	float spark = embers(UV, 26.0, 7.0) + embers(UV + 0.37, 44.0, 10.0) * 0.7;
	c = mix(c, vec4(1.0, 0.74, 0.68, 1.0), clamp(spark * heat, 0.0, 1.0));
	// Parede de fogo: miolo branco, borda em línguas.
	// Já nasce do tamanho da bola de fogo.
	float reach = 0.6 + blast * 2.1;
	float inside = smoothstep(reach, reach - 0.35, far + (n - 0.5) * 0.7) * step(0.001, blast);
	vec3 fire = mix(vec3(0.72, 0.03, 0.06), vec3(1.0, 0.3, 0.2), smoothstep(0.0, 0.4, inside));
	fire = mix(fire, vec3(1.0, 0.94, 0.93), smoothstep(0.45, 0.95, inside + (n - 0.5) * 0.5));
	c = mix(c, vec4(fire, 1.0), inside);
	// Depois, o clarão se rasga e sobra a fumaça escura nas bordas.
	float torn = smoothstep(ash * 1.4 - 0.2, ash * 1.4 + 0.12, n * 0.7 + far * 0.25 + 0.08);
	vec4 smog = vec4(0.09, 0.07, 0.1, 0.5 * edge * (1.0 - ash));
	c = ash > 0.0 ? mix(smog, vec4(mix(c.rgb, vec3(0.95, 0.18, 0.12), ash), 1.0), torn * (1.0 - ash * ash)) : c;
	COLOR = c;
}
