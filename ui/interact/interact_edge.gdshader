shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 64;

uniform vec4 color : source_color = vec4(1.0);
uniform vec2 side = vec2(1.0, 0.0);
uniform float width = 3.0;
uniform float beat = 3.6;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	clip.xy += side * width * 2.0 * clip.w / VIEWPORT_SIZE;
	POSITION = clip;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a * (0.8 + 0.2 * sin(TIME * beat));
}
