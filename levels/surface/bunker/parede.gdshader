shader_type spatial;
// Parede do bunker: concreto com barra pintada embaixo, fio claro e topo quase preto. Com `tiled` a
// barra é de azulejo, e as pontas da parede ficam em concreto.
#include "superficie.gdshaderinc"

uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.38, 0.373, 0.384);
uniform vec3 coat : source_color = vec3(0.22, 0.21, 0.235);
uniform float coat_height = 1.02;
uniform bool tiled = false;
// Quantos metros a textura da barra cobre, e a luz média dela.
uniform float coat_tile = 2.2;
uniform float coat_mean = 0.087;
uniform float coat_grain = 0.8;

// 1 na ponta da parede: a face que olha para o lado comprido.
varying float is_end;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec2 long = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	is_end = abs(NORMAL.x) > 0.5 ? step(long.y, long.x) : abs(NORMAL.z) > 0.5 ? step(long.x, long.y) : 0.0;
}

void fragment() {
	if (is_cut(w, FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(wn);
	vec3 axis = main_axis(n);
	vec2 uv = flat_uv(w, axis);
	float level = light_of(texture(skin, uv / 3.0).rgb) / 0.237;
	vec3 color = mix(1.0, level, 1.5) * tint;
	vec3 bump = bumped(relief, uv / 3.0, n, axis, 1.4);
	float rough = 0.88;
	float drip = texture(stain, uv * vec2(0.55, 0.1)).r;
	color *= mix(0.72, 1.05, smoothstep(0.3, 0.6, drip));
	if (w.y < coat_height && axis.y < 0.5 && !(tiled && is_end > 0.5)) {
		float flat_level = light_of(texture(coat_skin, uv / coat_tile).rgb) / coat_mean;
		float chip = texture(stain, uv / 1.6).g;
		float left = smoothstep(0.26, 0.34, chip + 0.25 * smoothstep(0.0, 0.5, w.y) - 0.1);
		// Azulejo não descasca: encarde.
		vec3 dirty = coat * mix(vec3(1.0), vec3(0.72, 0.69, 0.62), 1.0 - left);
		left = tiled ? 1.0 : left;
		color = mix(color * 0.8, mix(1.0, flat_level, coat_grain) * (tiled ? dirty : coat), left);
		rough = mix(0.88, tiled ? 0.3 : 0.55, left);
		bump = mix(bump, bumped(coat_relief, uv / coat_tile, n, axis, 1.0), left);
	}
	float line = smoothstep(coat_height - 0.035, coat_height - 0.025, w.y);
	line *= 1.0 - smoothstep(coat_height + 0.015, coat_height + 0.025, w.y);
	color = mix(color, vec3(0.30, 0.285, 0.27), line * smoothstep(0.3, 0.45, texture(stain, uv / 1.1).r));
	color *= mix(0.38, 1.0, smoothstep(0.0, 0.32, w.y));
	if (axis.y > 0.5) {
		color = vec3(0.016, 0.015, 0.019) * mix(0.8, 1.2, level);
		rough = 1.0;
	}
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(bump), 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = axis.y > 0.5 ? 0.0 : 0.3;
	// Sem o céu de reflexos, que clarearia a mesma parede ao ir para a direita da tela.
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}
