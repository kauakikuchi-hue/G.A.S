shader_type spatial;
render_mode cull_disabled;

// Desenha só a parte do corpo entre dois cortes, para a cabeça sair de cena separada.
uniform sampler2D skin : source_color;
uniform float from_y = -10.0;
uniform float to_y = 10.0;
uniform vec3 burn : source_color = vec3(1.0);
uniform vec2 hole_at = vec2(0.0, -50.0);
uniform float hole = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	if (local.y < from_y || local.y > to_y) {
		discard;
	}
	if (hole > 0.0 && length(local.xy - hole_at) < hole) {
		discard;
	}
	vec3 c = texture(skin, UV).rgb * burn;
	ALBEDO = FRONT_FACING ? c : vec3(0.75, 0.16, 0.18);
	ROUGHNESS = 0.7;
}
