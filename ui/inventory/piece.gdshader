shader_type canvas_item;
// Uma peça em cima da bancada: a figura com a sombra dela, o brilho do gás, apagada, ou só o
// contorno em fita de quem não está ali.

// Quanto a sombra sai do lugar e se espalha, em fração da figura.
uniform vec2 shade_at = vec2(0.05, 0.075);
uniform float shade_soft = 0.03;
uniform vec4 shade : source_color = vec4(0.0, 0.0, 0.0, 0.6);
uniform float light = 1.0;
uniform float gray : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tape_color : source_color = vec4(0.9, 0.885, 0.92, 0.62);
// Largura da fita em fração da figura; zero mostra a figura.
uniform float tape = 0.0;
// Foto tirada na hora: a cor já vem multiplicada pela transparência.
uniform float photo = 0.0;

const int AROUND = 12;

float held(vec2 at) {
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	return inside.x * inside.y;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	if (tape > 0.0) {
		float near = own.a;
		float core = own.a;
		for (int i = 0; i < AROUND; i++) {
			vec2 way = vec2(cos(float(i) * TAU / float(AROUND)), sin(float(i) * TAU / float(AROUND)));
			vec2 outer = UV + way * tape;
			vec2 middle = UV + way * tape * 0.5;
			vec2 inner = UV + way * tape * 0.2;
			near = max(near, texture(TEXTURE, outer).a * held(outer));
			near = max(near, texture(TEXTURE, middle).a * held(middle));
			core = min(core, texture(TEXTURE, inner).a * held(inner));
		}
		COLOR = vec4(tape_color.rgb, tape_color.a * clamp(near - core, 0.0, 1.0));
	} else {
		float dark = 0.0;
		for (int ring = 0; ring < 3; ring++) {
			for (int i = 0; i < AROUND; i++) {
				float turn = (float(i) + float(ring) * 0.33) * TAU / float(AROUND);
				float far = shade_soft * (0.25 + 0.6 * float(ring));
				vec2 from = UV - shade_at + vec2(cos(turn), sin(turn)) * far;
				dark += texture(TEXTURE, from).a * held(from);
			}
		}
		dark = dark / float(AROUND * 3) * shade.a;
		vec3 paint = own.rgb * mix(1.0, 1.0 / max(own.a, 0.001), photo);
		paint = mix(paint, vec3(dot(paint, vec3(0.2126, 0.7152, 0.0722))), gray) * light;
		float all = own.a + dark * (1.0 - own.a);
		COLOR = vec4(mix(shade.rgb, paint, own.a / max(all, 0.001)), all);
	}
}
