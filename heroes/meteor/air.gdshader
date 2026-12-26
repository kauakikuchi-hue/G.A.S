shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;

// O ar em volta da Terra: uma casca maior, vista pelo lado de dentro, que some para o espaço.
uniform vec3 sun = vec3(0.6, 0.5, 0.4);
// Raio da Terra dividido pelo raio desta casca.
uniform float inner = 0.95;

varying vec3 spot;
varying vec3 middle;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec3 ray = normalize(spot - CAMERA_POSITION_WORLD);
	float radius = length(spot - middle);
	// A que altura do chão passa este olhar, de 0 (rente) a 1 (fim do ar).
	vec3 to_middle = middle - CAMERA_POSITION_WORLD;
	float pass = length(to_middle - ray * dot(to_middle, ray)) / radius;
	float height = clamp((pass - inner) / (1.0 - inner), 0.0, 1.0);
	float thick = exp(-height * 5.5) * (1.0 - height);
	vec3 n = normalize(CAMERA_POSITION_WORLD + ray * dot(to_middle, ray) - middle);
	float day = smoothstep(-0.25, 0.4, dot(n, normalize(sun)));
	vec3 c = mix(vec3(0.16, 0.42, 1.0), vec3(0.62, 0.86, 1.0), thick);
	ALBEDO = c * thick * (0.06 + 1.5 * day);
}
