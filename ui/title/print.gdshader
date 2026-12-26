shader_type canvas_item;
// Gravura viva: o traço treme de leve, como desenho refeito à mão, e só o roxo do gás escorre.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform float shake = 1.0;
// Quantos desenhos por segundo.
uniform float rate = 5.0;

vec2 wander(vec2 uv, float seed) {
	return vec2(texture(noise, uv + seed).r, texture(noise, uv.yx + seed * 1.7).r) - 0.5;
}

void fragment() {
	float drawing = floor(TIME * rate) * 0.37;
	vec2 at = UV + wander(UV * 1.3, drawing) * 0.0022 * shake;
	vec3 wide = textureLod(TEXTURE, UV, 4.5).rgb;
	float gas = smoothstep(0.05, 0.16, min(wide.r, wide.b) - wide.g);
	float drift = floor(TIME * rate) / rate;
	at += wander(UV * vec2(1.1, 1.6) + vec2(drift * 0.035, 0.0), 0.2) * vec2(0.034, 0.016) * gas;
	COLOR = vec4(texture(TEXTURE, at).rgb, COLOR.a);
}
