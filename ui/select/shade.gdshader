shader_type canvas_item;
// O canto do retrato escurece; o rosto não.

uniform vec4 dark : source_color = vec4(0.043, 0.039, 0.051, 0.565);

void fragment() {
	float far = length((UV - vec2(0.5, 0.38)) / vec2(0.707, 0.877));
	COLOR = vec4(dark.rgb, dark.a * COLOR.a * clamp((far - 0.42) / 0.58, 0.0, 1.0));
}
