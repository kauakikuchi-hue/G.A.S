shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// A parede de água de um mergulho: sobe, abre em gomos largos e se parte em fios ao cair.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(0.42, 0.58, 0.68, 1.0);

void vertex() {
	float high = 1.0 - UV.y;
	float turn = UV.x * 6.2832;
	// Gomos por seno: o ruído na altura vira ponta de gelo.
	float lobe = 0.62 + 0.24 * sin(turn * 3.0 + seed * 19.0) + 0.14 * sin(turn * 7.0 + seed * 41.0);
	float grow = 1.0 - pow(1.0 - clamp(age * 2.6, 0.0, 1.0), 2.0);
	float fall = max(age - 0.38, 0.0);
	VERTEX.y = max(high * grow * lobe - fall * fall * 2.6 * high, 0.0);
	// Abre para fora no alto, como a borda de um copo.
	VERTEX.xz *= 0.5 + 0.45 * age + high * high * (0.35 + 0.9 * age);
}

void fragment() {
	float high = 1.0 - UV.y;
	float strings = texture(noise, vec2(UV.x * 4.0 + seed, UV.y * 0.35 + age * 0.5)).r;
	float beads = texture(noise, vec2(UV.x * 9.0 - seed, UV.y * 2.2 + age * 1.4)).r;
	float body = strings * 0.65 + beads * 0.35 + (1.0 - high) * 0.28 - high * 0.10;
	float cut = 0.30 + 0.62 * smoothstep(0.1, 1.0, age);
	if (body < cut) {
		discard;
	}
	float foam = 1.0 - smoothstep(0.0, 0.07, body - cut);
	vec3 water = mix(tint.rgb * 0.62, tint.rgb, smoothstep(0.35, 0.7, strings));
	ALBEDO = mix(water, vec3(0.80, 0.88, 0.92), foam * 0.85);
	ALPHA = mix(0.62, 0.95, foam);
}
