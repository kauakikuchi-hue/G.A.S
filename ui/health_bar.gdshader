shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform float health = 1.0;
uniform float trail = 1.0;
uniform float cap = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	bool border = UV.x < 0.03 || UV.x > 0.97 || UV.y < 0.18 || UV.y > 0.82;
	float x = (UV.x - 0.03) / 0.94;
	vec3 c = vec3(0.05, 0.05, 0.07);
	if (!border && x < health) {
		c = color.rgb;
	} else if (!border && x > cap) {
		c = vec3(0.24, 0.03, 0.45);
	} else if (!border && x < trail) {
		c = vec3(1.0);
	}
	ALBEDO = c;
	ALPHA = 0.95;
}
