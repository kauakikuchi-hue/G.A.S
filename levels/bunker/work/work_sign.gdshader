shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled;
// Placa redonda em cima do objeto, sempre de frente: fundo escuro e um anel que fecha com o trabalho.
// Sem número, uma engrenagem: qualquer pessoa sabe fazer.

uniform vec3 color : source_color = vec3(0.66, 0.84, 1.0);
uniform vec3 back : source_color = vec3(0.06, 0.06, 0.075);
instance uniform float done = 0.0;
instance uniform float gear = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 from = (UV - 0.5) * 2.0;
	float far = length(from);
	float soft = fwidth(far);
	float disc = 1.0 - smoothstep(1.0 - soft, 1.0, far);
	float ring = smoothstep(0.78 - soft, 0.78, far) * (1.0 - smoothstep(0.93 - soft, 0.93, far));
	// Do alto, no sentido do relógio.
	float turn = fract(atan(from.x, -from.y) / TAU + 1.0);
	float filled = step(turn, done) * step(0.0001, done);
	vec3 paint = mix(back, mix(vec3(0.045, 0.05, 0.06), color, filled), ring);
	float teeth = 0.43 + 0.13 * smoothstep(-0.25, 0.25, cos(atan(from.y, from.x) * 8.0));
	float cog = (1.0 - smoothstep(teeth - soft, teeth, far)) * smoothstep(0.17 - soft, 0.17, far);
	ALBEDO = mix(paint, color, cog * gear);
	ALPHA = disc * mix(0.86, 1.0, max(ring, cog * gear));
}
