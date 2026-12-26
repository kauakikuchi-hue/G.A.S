shader_type spatial;
render_mode cull_disabled, shadows_disabled;

// Líquido desenhado pela altura: 0,5 é a borda da mancha. Subir `edge` encolhe a mancha até o
// miolo, e descer faz ela se espalhar pelos dedos.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec3 bright : source_color = vec3(0.8, 0.02, 0.05);
uniform vec3 deep : source_color = vec3(0.3, 0.0, 0.015);

instance uniform float cell = 0.0;
instance uniform float edge = 0.5;

const float GRID = 4.0;

varying vec2 corner;

void vertex() {
	corner = vec2(mod(cell, GRID), floor(cell / GRID)) / GRID;
}

float tall(vec2 uv) {
	return texture(sheet, corner + clamp(uv, 0.02, 0.98) / GRID).r;
}

void fragment() {
	float h = tall(UV);
	float soft = max(fwidth(h) * 0.9, 0.012);
	float body = smoothstep(edge - soft, edge + soft, h);
	const float STEP = 0.012;
	vec2 slope = vec2(
		tall(UV + vec2(STEP, 0.0)) - tall(UV - vec2(STEP, 0.0)),
		tall(UV + vec2(0.0, STEP)) - tall(UV - vec2(0.0, STEP))
	);
	float thick = smoothstep(edge, min(edge + 0.42, 1.0), h);
	ALBEDO = mix(bright, deep, thick * 0.75);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	NORMAL_MAP = vec3(0.5 + clamp(slope * vec2(-1.0, 1.0) * 1.6, vec2(-0.42), vec2(0.42)), 1.0);
	EMISSION = bright * 0.12;
	ALPHA = body;
}
