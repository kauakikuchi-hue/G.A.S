shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Pinta o civil do Kenney de cientista: jaleco, cabelo branco e óculos escuros. A figura do modelo só
// diz que peça é; a posição de repouso, guardada na cor do vértice, separa manga de mão.

uniform sampler2D colormap : source_color, filter_nearest;
uniform vec3 coat : source_color = vec3(0.56, 0.55, 0.58);
uniform vec3 dirt : source_color = vec3(0.22, 0.2, 0.22);
uniform vec3 pants : source_color = vec3(0.13, 0.125, 0.145);
uniform vec3 skin : source_color = vec3(0.47, 0.38, 0.35);
uniform vec3 hair : source_color = vec3(0.45, 0.44, 0.47);
uniform vec3 ink : source_color = vec3(0.05, 0.045, 0.055);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// 1 = a peça inteira é jaleco, como a barra costurada na cintura.
uniform float all_coat = 0.0;

vec3 hsv(vec3 c) {
	float top = max(c.r, max(c.g, c.b));
	float span = top - min(c.r, min(c.g, c.b));
	float h = 0.0;
	if (span > 0.001) {
		if (top == c.r) {
			h = mod((c.g - c.b) / span, 6.0);
		} else if (top == c.g) {
			h = (c.b - c.r) / span + 2.0;
		} else {
			h = (c.r - c.g) / span + 4.0;
		}
	}
	return vec3(h / 6.0, span / max(top, 0.001), top);
}

void fragment() {
	vec3 rest = COLOR.rgb;
	float side = abs(rest.r - 0.5);
	float grime = texture(noise, rest.xy * 2.3 + rest.z).r;
	vec3 cloth = mix(coat, dirt, smoothstep(0.35, 1.0, grime + (0.2 - rest.y) * 0.9) * 0.75);
	vec3 seen = pow(texture(colormap, UV).rgb, vec3(1.0 / 2.2));
	vec3 tone = hsv(seen);
	vec3 paint = cloth;
	if (all_coat < 0.5) {
		if (tone.y < 0.16 && tone.z < 0.4) {
			bool face = rest.b > 0.65 && rest.g < 0.465;
			paint = face ? skin * 0.95 : hair * mix(0.75, 1.1, grime);
		} else if (tone.x > 0.6 && tone.y > 0.16 && tone.y < 0.4) {
			paint = ink;
		} else if (tone.y <= 0.16) {
			paint = rest.g < 0.1 ? ink : vec3(0.5, 0.52, 0.56) * tone.z;
		} else if (tone.x > 0.55) {
			paint = pants;
		} else if (tone.x > 0.09 && tone.x < 0.2) {
			paint = ink * 1.4;
		} else if (tone.x < 0.09) {
			bool dressed = rest.g < 0.34 && side < 0.32 && (side > 0.1 || rest.g < 0.24);
			paint = dressed ? cloth : skin * mix(0.7, 1.15, tone.z);
		}
	}
	// O modelo sorri; aqui a boca é um grito.
	vec2 mouth = (rest.xy - vec2(0.5, 0.405)) / vec2(0.036, 0.026);
	if (all_coat < 0.5 && rest.b > 0.64 && length(mouth) < 1.0) {
		paint = ink;
	}
	ALBEDO = paint;
	ROUGHNESS = 0.9;
	RIM = 0.35;
	RIM_TINT = 0.25;
}
