shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Luz vermelha que o feixe joga no chão embaixo dele.
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float power = 0.0;

void fragment() {
	float x = 1.0 - abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALBEDO = tint.rgb * x * x * ends * power;
}
