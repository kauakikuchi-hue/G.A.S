shader_type spatial;
render_mode depth_draw_never;

// Água rasa do alagamento. `shock` clareia tudo quando a corrente vai passar.
uniform vec4 color : source_color = vec4(0.2, 0.34, 0.34, 0.34);
uniform float shock = 0.0;
uniform sampler2D noise : repeat_enable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_pos.xz * 0.16;
	float a = texture(noise, at + vec2(TIME * 0.02, TIME * 0.013)).r;
	float b = texture(noise, at * 1.7 - vec2(TIME * 0.017, TIME * 0.024)).r;
	float ripple = smoothstep(0.05, 0.0, abs(a - b));
	ALBEDO = mix(color.rgb, vec3(0.65, 0.8, 0.82), ripple * 0.18 + shock * 0.4);
	ALPHA = color.a + ripple * 0.1;
	ROUGHNESS = 0.12;
}
