shader_type spatial;
render_mode cull_disabled;

// Desenha só a parte do corpo entre dois cortes, para a cabeça sair de cena separada. Os cortes são
// medidos no corpo parado (CUSTOM0), então acompanham qualquer pose. CUSTOM0.w diz o que é braço:
// -1 no direito, 1 no esquerdo. Braço não tem altura: vai junto com o tronco.
uniform sampler2D skin : source_color;
uniform sampler2D relief : hint_normal;
// Brilho por peça, no verde.
uniform sampler2D finish : hint_default_white;
uniform float from_y = -10.0;
uniform float to_y = 10.0;
// 0 mostra tudo; 1 esconde o braço direito; 2 mostra só ele.
uniform int right_arm = 0;
uniform vec3 burn : source_color = vec3(1.0);
uniform vec2 hole_at = vec2(0.0, -50.0);
uniform float hole = 0.0;
// O que se vê por dentro do corte: escuro, ou carne.
uniform vec3 inside : source_color = vec3(0.05, 0.05, 0.055);
// Sangue na roupa em volta do corte e do furo.
uniform float soak = 0.0;
uniform float cut_soak = 0.0;
// Raio X: do corpo só fica o contorno, e o esqueleto aparece por dentro.
uniform bool xray = false;
// De 0 a 1, o corpo tostado se desmancha de cima para baixo, com a borda em brasa.
uniform float ash : hint_range(0.0, 1.0) = 0.0;

varying vec3 local;
varying float limb;

const float ARM_HEIGHT = 0.4;

void vertex() {
	local = CUSTOM0.xyz;
	limb = CUSTOM0.w;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	vec4 high = vec4(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)));
	vec4 mid = mix(low, high, f.z);
	return mix(mix(mid.x, mid.y, f.x), mix(mid.z, mid.w, f.x), f.y);
}

void fragment() {
	bool arm = abs(limb) > 0.5;
	float height = arm ? ARM_HEIGHT : local.y;
	bool right = limb < -0.5;
	if (height < from_y || height > to_y || (right_arm == 1 && right) || (right_arm == 2 && !right)) {
		discard;
	}
	if (hole > 0.0 && length(local.xy - hole_at) < hole) {
		discard;
	}
	float ember = 0.0;
	if (ash > 0.0) {
		float crumb = 0.55 * grain(local * 26.0) + 0.45 * (1.0 - local.y);
		float left = crumb - (ash * 1.25 - 0.12);
		if (left < 0.0) {
			discard;
		}
		ember = 1.0 - smoothstep(0.0, 0.07, left);
	}
	if (xray) {
		float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
		if (facing > 0.42) {
			discard;
		}
		ALBEDO = vec3(0.0);
		EMISSION = vec3(0.35, 0.75, 1.0) * (1.0 - facing);
	} else {
		vec3 c = texture(skin, UV).rgb * burn;
		// Borda da mancha torta, como pano que chupou o líquido.
		float ragged = 0.022 * sin(local.x * 61.0 + local.z * 23.0) + 0.012 * sin(local.x * 131.0);
		float from_cut = min(abs(height - to_y), abs(height - from_y)) + ragged;
		float from_hole = length(local.xy - hole_at) - hole + ragged * 0.6;
		float red = (1.0 - smoothstep(0.03, 0.07, from_cut)) * cut_soak;
		red = max(red, (1.0 - smoothstep(0.012, 0.045, from_hole)) * soak * step(0.001, hole));
		c = mix(c, vec3(0.36, 0.004, 0.02), red);
		ALBEDO = FRONT_FACING ? c : inside;
		NORMAL_MAP = texture(relief, UV).rgb;
		ROUGHNESS = mix(texture(finish, UV).g, 0.3, red);
		EMISSION = vec3(1.0, 0.16, 0.08) * ember * 2.2;
	}
}
