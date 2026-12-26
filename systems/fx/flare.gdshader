shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, depth_test_disabled;

// Clarão de lente: miolo que estoura, halo macio e quatro raios finos. É luz, então soma.
uniform sampler2D noise : repeat_enable, filter_linear;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float cut = 0.0;
instance uniform float seed = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2],
			MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float away = length(at);
	float fall = clamp(1.0 - away, 0.0, 1.0);
	float halo = fall * fall * fall * 0.35;
	float core = smoothstep(0.16, 0.03, away);
	// Raios finos, com um tremor de comprimento por lado.
	float shake = 0.75 + 0.5 * texture(noise, normalize(at + 0.0001) * 0.3 + seed).r;
	float across = pow(clamp(1.0 - abs(at.x) / shake, 0.0, 1.0), 2.0) * exp(-abs(at.y) * 70.0);
	float along = pow(clamp(1.0 - abs(at.y) / shake, 0.0, 1.0), 3.0) * exp(-abs(at.x) * 80.0);
	float light = (halo + across + along * 0.7) * (1.0 - cut);
	ALBEDO = (tint.rgb * light + mix(tint.rgb, vec3(1.0), 0.8) * core * (1.0 - cut)) * tint.a;
}
