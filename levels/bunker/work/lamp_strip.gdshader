shader_type spatial;
render_mode unshaded;
// Cinco luzes numa régua escura. Só a face da frente tem luzes.

uniform vec3 off : source_color = vec3(0.13, 0.14, 0.16);
uniform vec3 base : source_color = vec3(0.045, 0.045, 0.055);
instance uniform vec4 color : source_color = vec4(0.66, 0.84, 1.0, 1.0);
instance uniform float lit = 0.0;
instance uniform float busy = 0.0;

const float COUNT = 5.0;
varying float front;
varying vec2 at;
varying vec2 size;

void vertex() {
	front = step(0.5, NORMAL.z);
	// Do canto de baixo à esquerda da régua, em metros.
	size = abs(VERTEX.xy) * 2.0;
	at = VERTEX.xy + abs(VERTEX.xy);
}

void fragment() {
	// `size` é igual nos quatro cantos: a interpolação não a muda.
	float wide = size.x / COUNT;
	float number = floor(at.x / wide);
	vec2 from = abs(vec2(mod(at.x, wide) - wide * 0.5, at.y - size.y * 0.5));
	vec2 half_lamp = vec2(wide * 0.5 - 0.014, size.y * 0.5 - 0.026);
	vec2 out_by = max(from - half_lamp + 0.012, 0.0);
	float shape = 1.0 - smoothstep(0.009, 0.015, length(out_by));
	float blink = busy * step(abs(number - lit), 0.5) * step(0.5, fract(TIME * 1.6));
	float on = max(step(number + 0.5, lit), blink);
	ALBEDO = mix(base, mix(off, color.rgb, on), shape * front);
}
