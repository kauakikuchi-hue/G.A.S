shader_type spatial;

// Chão quadriculado de teste: ajuda a ver deslize e velocidade.
uniform vec4 color_a : source_color = vec4(0.42, 0.42, 0.44, 1.0);
uniform vec4 color_b : source_color = vec4(0.36, 0.36, 0.38, 1.0);
uniform float cell_size = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world_pos.xz / cell_size);
	float parity = mod(cell.x + cell.y, 2.0);
	ALBEDO = mix(color_a.rgb, color_b.rgb, parity);
	ROUGHNESS = 0.9;
}
