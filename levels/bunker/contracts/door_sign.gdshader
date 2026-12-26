shader_type spatial;
render_mode unshaded, shadows_disabled;
// A face da plaquinha da porta: vidro escuro, moldura acesa e o símbolo do que há na sala.
// 0 nada, 1 dinheiro (a letra vem por cima), 2 cruz, 3 cápsula de gás, 4 cadeado.

uniform vec3 back : source_color = vec3(0.05, 0.046, 0.06);
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float kind = 0.0;
instance uniform float power = 0.0;

float box(vec2 at, vec2 half_size) {
	vec2 away = abs(at) - half_size;
	return length(max(away, 0.0)) + min(max(away.x, away.y), 0.0);
}

float drawing(vec2 at) {
	if (kind > 3.5) {
		float body = box(at - vec2(0.0, 0.2), vec2(0.36, 0.27)) - 0.03;
		float bow = abs(length(at - vec2(0.0, -0.12)) - 0.23) - 0.065;
		bow = max(bow, at.y + 0.1);
		float legs = box(vec2(abs(at.x) - 0.23, at.y + 0.04), vec2(0.065, 0.1));
		float hole = min(length(at - vec2(0.0, 0.14)) - 0.075, box(at - vec2(0.0, 0.25), vec2(0.03, 0.1)));
		return max(min(body, min(bow, legs)), -hole);
	}
	if (kind > 2.5) {
		float glass = box(at, vec2(0.2, 0.3)) - 0.02;
		float caps = box(vec2(at.x, abs(at.y) - 0.44), vec2(0.27, 0.07)) - 0.02;
		float shine = box(at - vec2(-0.1, 0.0), vec2(0.03, 0.22));
		return max(min(glass, caps), -shine);
	}
	if (kind > 1.5) {
		return min(box(at, vec2(0.48, 0.16)), box(at, vec2(0.16, 0.48)));
	}
	return 1.0;
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float edge = box(at, vec2(0.93));
	float soft = fwidth(at.x) + fwidth(at.y);
	float frame = smoothstep(-0.11 - soft, -0.11, edge);
	float shape = drawing(at);
	float mark = 1.0 - smoothstep(-soft * 0.5, soft * 0.5, shape);
	// O halo em volta do símbolo é o vidro aceso por trás.
	float halo = exp(-max(shape, 0.0) * 5.0) * 0.28 + 0.07;
	vec3 lit = back + tint * max(max(mark, frame), halo);
	vec3 dead = back * 1.4 + tint * max(mark, frame) * 0.07;
	ALBEDO = mix(dead, lit, power);
}
