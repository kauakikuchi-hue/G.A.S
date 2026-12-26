shader_type spatial;
// Piso do clube: pedra preta e cinza em xadrez, gasta de verdade.
uniform vec4 color_a : source_color = vec4(0.24, 0.225, 0.26, 1.0);
uniform vec4 color_b : source_color = vec4(0.095, 0.085, 0.105, 1.0);
uniform vec4 seam_color : source_color = vec4(0.04, 0.035, 0.045, 1.0);
uniform float cell_size = 1.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz / cell_size;
	vec2 cell = floor(at);
	vec2 inside = fract(at);
	float tone = fract(sin(dot(cell, vec2(12.99, 78.23))) * 437.58);
	vec3 base = mix(color_a.rgb, color_b.rgb, mod(cell.x + cell.y, 2.0));
	float worn = texture(skin, world_pos.xz / 3.4 + vec2(tone, fract(tone * 7.0))).r * 2.0;
	base *= mix(1.0, worn, 1.25) * (0.88 + tone * 0.24);
	vec2 edge = min(inside, 1.0 - inside) * cell_size;
	base = mix(seam_color.rgb, base, smoothstep(0.004, 0.016, min(edge.x, edge.y)));
	ALBEDO = max(base, vec3(0.0));
	ROUGHNESS = clamp(0.62 - (worn - 1.0) * 0.8, 0.35, 0.9);
	SPECULAR = 0.45;
}
