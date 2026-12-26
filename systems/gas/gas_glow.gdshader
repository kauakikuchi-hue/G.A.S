shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// O gás vaza pela borda do corpo de quem inalou: contorno aceso em dois tons chapados e línguas que
// sobem pela roupa. O meio fica livre, para o agente continuar legível.

uniform vec4 edge : source_color = vec4(0.87, 0.5, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.62, 0.16, 0.95, 1.0);
// Largura do contorno aceso.
uniform float rim = 0.4;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.002;
}

void fragment() {
	float side = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float smoke = cloud(at * 7.0 - vec3(0.0, TIME * 3.2, 0.0));
	float heat = side + (smoke - 0.5) * 0.75;
	float hot = step(rim + 0.22, heat);
	float warm = step(rim, heat);
	ALBEDO = mix(body.rgb, edge.rgb, hot);
	ALPHA = max(warm * 0.72, hot * 0.95);
}
