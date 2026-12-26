shader_type canvas_item;
// Emblema de borracha costurado, como o do braço dos agentes: aro alto, vinco e linha à volta.
// Tudo calculado aqui, então fica nítido em qualquer tamanho de tela.

uniform vec2 size = vec2(400.0, 300.0);
uniform float radius = 16.0;
uniform float rim = 6.0;
uniform float inset = 13.0;
uniform vec4 rubber : source_color = vec4(0.056, 0.051, 0.063, 0.97);
uniform vec4 thread : source_color = vec4(0.47, 0.44, 0.51, 1.0);
uniform float stitch = 1.0;
// Riscos e gasto de verdade: cinza médio = não muda nada.
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;

varying vec2 at;

const vec2 SHINE = vec2(-0.45, -0.89);
const float STEP = 14.0;

float plate(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

// Quanto já se andou pela costura, em pontos inteiros por lado.
float along(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	if (q.x > 0.0 && q.y > 0.0) {
		float arc = atan(q.y, q.x) * r;
		float whole = max(round(r * 1.5708 / STEP), 1.0);
		return arc / (r * 1.5708) * whole;
	}
	bool side = q.x > q.y;
	float length_here = side ? (half_size.y - r) * 2.0 : (half_size.x - r) * 2.0;
	float place = side ? p.y + half_size.y - r : p.x + half_size.x - r;
	return place / length_here * max(round(length_here / STEP), 1.0);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 half_size = size * 0.5;
	vec2 p = at - half_size;
	float soft = max(fwidth(at.x), 0.001);
	float d = plate(p, half_size, radius);
	vec2 away = normalize(vec2(
		plate(p + vec2(1.0, 0.0), half_size, radius) - plate(p - vec2(1.0, 0.0), half_size, radius),
		plate(p + vec2(0.0, 1.0), half_size, radius) - plate(p - vec2(0.0, 1.0), half_size, radius)
	) + vec2(0.0001));
	float facing = dot(away, SHINE);
	// O aro sobe da beirada e desce no vinco.
	float up = smoothstep(0.0, 1.6, -d) * (1.0 - smoothstep(1.6, 3.2, -d));
	float down = smoothstep(rim - 2.4, rim - 0.8, -d) * (1.0 - smoothstep(rim - 0.8, rim + 1.2, -d));
	float top = smoothstep(1.6, 2.6, -d) * (1.0 - smoothstep(rim - 2.6, rim - 1.6, -d));
	vec3 color = rubber.rgb;
	color += 0.045 * top;
	color += (up - down) * facing * 0.17;
	color -= 0.03 * smoothstep(rim - 1.0, rim + 0.6, -d) * (1.0 - smoothstep(rim + 0.6, rim + 5.0, -d));
	color += (grain(at * 0.8) - 0.5) * 0.016;
	color += 0.016 * (1.0 - at.y / size.y);
	float worn = texture(skin, at / 620.0).r - 0.5;
	color *= 1.0 + worn * 1.3;
	color += max(worn - 0.06, 0.0) * 0.32;
	if (stitch > 0.0) {
		vec2 seam = half_size - inset;
		float round_seam = max(radius - inset * 0.5, 3.0);
		float off = plate(p, seam, round_seam);
		float t = fract(along(p, seam, round_seam)) - 0.5;
		float dash = 1.0 - smoothstep(0.29, 0.33, abs(t));
		float body = 1.0 - smoothstep(1.05 - soft * 0.5, 1.05 + soft * 0.7, abs(off));
		float shade = 1.0 - smoothstep(1.0, 3.2, abs(off - 0.9));
		float hole = smoothstep(0.30, 0.35, abs(t)) * (1.0 - smoothstep(0.38, 0.45, abs(t)));
		color *= 1.0 - 0.45 * stitch * shade * dash;
		color *= 1.0 - 0.6 * stitch * hole * (1.0 - smoothstep(0.8, 1.8, abs(off)));
		float twist = 0.82 + 0.18 * sin(t * 40.0 + off * 2.0);
		color = mix(color, thread.rgb * twist, body * dash * thread.a * stitch);
	}
	COLOR = vec4(max(color, vec3(0.0)), rubber.a * COLOR.a * (1.0 - smoothstep(-soft, soft * 0.4, d)));
}
