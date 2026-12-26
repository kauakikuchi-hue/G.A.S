shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 64;

uniform vec4 color : source_color = vec4(1.0);
uniform float base = 0.05;
uniform float rim = 0.3;
uniform float beat = 3.6;

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float pulse = 0.75 + 0.25 * sin(TIME * beat);
	ALBEDO = color.rgb * (base + rim * edge) * pulse;
}
