shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Chama como a do RiME: uma gota simples, entortada por ruídos que sobem em ritmos diferentes, em
// três cores chapadas. Perto da ponta o ruído abre buracos e solta línguas de fogo.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform vec3 core : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 body : source_color = vec3(1.0, 0.33, 0.12);
uniform vec3 rim : source_color = vec3(0.72, 0.05, 0.05);

// Cada chama começa noutro ponto do ruído.
instance uniform float seed = 0.0;
// 1 = alta; 0 = apagada.
instance uniform float strength = 1.0;

void vertex() {
	// De frente para a câmera, sem sair do prumo.
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 front = normalize(cross(side, vec3(0.0, 1.0, 0.0)));
	mat4 facing = mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(front, 0.0), MODEL_MATRIX[3]);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	VERTEX *= size;
}

float band(float field, float limit) {
	// Onde a conta dá um salto, a borda não pode virar um risco.
	float soft = clamp(fwidth(field), 0.004, 0.12);
	return smoothstep(limit - soft, limit + soft, field);
}

void fragment() {
	float up = 1.0 - UV.y;
	float slow = texture(noise, vec2(UV.x * 0.45 + seed, UV.y * 0.55 + age * 0.55)).r - 0.5;
	float fast = texture(noise, vec2(UV.x * 0.9 - seed * 1.7, UV.y * 0.95 + age * 1.05)).r - 0.5;
	// A base fica presa no chão; quanto mais alto, mais dança.
	float loose = smoothstep(0.02, 0.9, up);
	float x = (UV.x * 2.0 - 1.0) + (slow * 2.1 + fast * 1.1) * loose;
	float y = up + (fast * 0.6 + slow * 0.35) * loose;
	float tall = y / max(0.92 * strength, 0.02);
	float wide = 0.62 * pow(clamp(tall + 0.05, 0.0, 1.0), 0.32) * pow(clamp(1.0 - tall, 0.0, 1.0), 0.72);
	float field = 1.0 - abs(x) / max(wide, 0.02);
	field = min(field, (1.0 - tall) * 3.0);
	field -= smoothstep(0.32, 0.95, tall) * (0.75 - fast * 2.6 - slow * 1.6) * 0.8;
	// O pé da chama é redondo, sem corte reto.
	field -= smoothstep(0.09, 0.0, up + 0.05 * (1.0 - x * x * 2.0)) * 1.4;
	float shape = band(field, 0.0);
	vec3 paint = mix(rim, body, band(field - tall * 0.22, 0.16));
	paint = mix(paint, core, band(field - tall * 0.85, 0.36));
	ALBEDO = paint;
	ALPHA = shape;
}
