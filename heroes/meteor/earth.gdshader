shader_type spatial;
render_mode unshaded;

// A Terra vista de perto: foto da NASA, nuvens com sombra, mar que brilha, noite com cidades e o
// azul do ar engrossando na borda.
uniform sampler2D ground : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun = vec3(0.6, 0.5, 0.4);
uniform float drift = 0.0;

varying vec3 out_way;
varying vec3 to_eye;

void vertex() {
	out_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	to_eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(out_way);
	vec3 v = normalize(to_eye);
	vec3 s = normalize(sun);
	float lit = dot(n, s);
	float day = smoothstep(-0.12, 0.35, lit);
	vec3 land = texture(ground, UV).rgb;
	land = pow(land, vec3(0.85)) * 1.25;
	float sea = smoothstep(0.02, 0.1, land.b - land.r);
	vec2 sky_uv = UV + vec2(drift, 0.0);
	float cover = texture(clouds, sky_uv).r;
	float under = texture(clouds, sky_uv + vec2(0.0022, 0.0014)).r;
	vec3 c = land * (1.0 - under * 0.45) * day;
	float gleam = pow(max(dot(reflect(-s, n), v), 0.0), 26.0);
	c += vec3(1.0, 0.9, 0.7) * gleam * sea * 0.6 * (1.0 - cover);
	c = mix(c, vec3(0.98, 0.99, 1.0) * (day * 0.95 + 0.03), cover * 0.92);
	// Cidades acesas do lado da noite, em terra firme.
	float grid = step(0.86, fract(sin(dot(floor(UV * vec2(900.0, 450.0)), vec2(12.98, 78.2))) * 43758.5));
	c += vec3(1.0, 0.75, 0.35) * grid * (1.0 - sea) * (1.0 - day) * (1.0 - cover) * 0.5;
	float edge = pow(1.0 - max(dot(n, v), 0.0), 2.6);
	c = mix(c, vec3(0.32, 0.62, 1.0) * (0.12 + day * 1.05), clamp(edge * 1.05, 0.0, 0.92));
	ALBEDO = c;
}
