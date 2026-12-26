shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// A cópia do velocista: contorno aceso, miolo escuro, comida pelo ruído ao sumir.
uniform vec4 tint : source_color = vec4(0.6, 1.0, 0.1, 1.0);
uniform float cut = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Riscos na horizontal: ele se desmancha em listras de velocidade.
	float bands = texture(noise, vec2(place.x * 0.6 + place.z * 0.6, place.y * 5.0)).r;
	if (bands < cut * 1.15 - 0.08) {
		discard;
	}
	float lit = step(0.42, edge) * 0.55 + step(0.72, edge) * 0.45;
	ALBEDO = mix(tint.rgb * 0.34, mix(tint.rgb, vec3(1.0), 0.25), lit);
	ALPHA = mix(0.85, 0.35, cut);
}
