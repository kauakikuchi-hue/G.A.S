shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Balão de fala desenhado por conta: papel claro, contorno escuro e um desenho no meio.
uniform int icon = 0;
uniform float life = 0.0;
uniform vec3 paper : source_color = vec3(0.93, 0.92, 0.9);
uniform vec3 ink : source_color = vec3(0.07, 0.07, 0.09);

float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - w;
}

float bang(vec2 p) {
	return min(seg(p, vec2(0.0, 0.2), vec2(0.0, -0.03), 0.05), length(p - vec2(0.0, -0.19)) - 0.055);
}

float scribble(vec2 p) {
	p.x += 0.012 * sin(life * 23.0);
	float d = 9.0;
	vec2 a = vec2(-0.25, -0.06);
	for (int i = 1; i <= 8; i++) {
		vec2 b = vec2(-0.25 + 0.0625 * float(i), (i % 2 == 0) ? -0.12 : 0.14);
		d = min(d, seg(p, a, b, 0.026));
		a = b;
	}
	return d;
}

float bolt(vec2 p) {
	float d = seg(p, vec2(0.07, 0.22), vec2(-0.08, 0.0), 0.04);
	d = min(d, seg(p, vec2(-0.08, 0.0), vec2(0.08, 0.02), 0.04));
	return min(d, seg(p, vec2(0.08, 0.02), vec2(-0.05, -0.22), 0.03));
}

float dizzy(vec2 p) {
	float turn = atan(p.y, p.x) + life * 4.0;
	float far = length(p);
	float ring = abs(fract(far / 0.095 - turn / TAU) - 0.5) * 0.095;
	return max(0.026 - ring, far - 0.22) * 1.0;
}

float zed(vec2 p, float s) {
	p /= s;
	float d = seg(p, vec2(-0.1, 0.12), vec2(0.1, 0.12), 0.032);
	d = min(d, seg(p, vec2(0.1, 0.12), vec2(-0.1, -0.12), 0.032));
	return min(d, seg(p, vec2(-0.1, -0.12), vec2(0.1, -0.12), 0.032)) * s;
}

float snooze(vec2 p) {
	p.y -= 0.02 * sin(life * 2.2);
	return min(zed(p - vec2(-0.1, -0.06), 1.0), zed(p - vec2(0.13, 0.1), 0.62));
}

float note(vec2 p) {
	p.y -= 0.02 * abs(sin(life * 6.6));
	float d = length((p - vec2(-0.09, -0.14)) * vec2(0.8, 1.0)) - 0.06;
	d = min(d, length((p - vec2(0.12, -0.1)) * vec2(0.8, 1.0)) - 0.06);
	d = min(d, seg(p, vec2(-0.035, -0.13), vec2(-0.035, 0.15), 0.018));
	d = min(d, seg(p, vec2(0.175, -0.09), vec2(0.175, 0.19), 0.018));
	return min(d, seg(p, vec2(-0.035, 0.15), vec2(0.175, 0.19), 0.036));
}

float mug(vec2 p) {
	vec2 q = abs(p - vec2(-0.04, -0.03)) - vec2(0.09, 0.13);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.03;
	float ear = abs(length(p - vec2(0.12, -0.02)) - 0.075) - 0.022;
	float foam = min(length(p - vec2(-0.12, 0.15)) - 0.06, length(p - vec2(-0.03, 0.17)) - 0.065);
	return min(min(d, max(ear, 0.08 - p.x)), min(foam, length(p - vec2(0.06, 0.15)) - 0.055));
}

float drawn(vec2 p) {
	if (icon == 0) { return bang(p); }
	if (icon == 1) { return scribble(p); }
	if (icon == 2) { return bolt(p); }
	if (icon == 3) { return dizzy(p); }
	if (icon == 4) { return snooze(p); }
	if (icon == 5) { return note(p); }
	return mug(p);
}

void vertex() {
	// Sempre de frente para a câmera, sem perder o tamanho.
	vec3 grow = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	mat4 look = mat4(INV_VIEW_MATRIX[0] * grow.x, INV_VIEW_MATRIX[1] * grow.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * look;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.56 - UV.y);
	vec2 q = abs(p) - vec2(0.2, 0.15);
	float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.19;
	float tail = max(abs(p.x + 0.05) - (p.y + 0.47) * 0.55, abs(p.y + 0.38) - 0.09);
	float shell = min(box, tail);
	float soft = fwidth(p.y) * 0.8;
	float inside = 1.0 - smoothstep(-soft, soft, shell + 0.035);
	float mark = 1.0 - smoothstep(-soft, soft, drawn(p));
	ALBEDO = mix(ink, mix(paper, ink, mark), inside);
	ALPHA = 1.0 - smoothstep(-soft, soft, shell);
}
