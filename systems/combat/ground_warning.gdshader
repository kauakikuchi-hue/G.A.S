shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Aviso no chão. A borda clara é o limite exato do golpe: dentro dela, apanha. Por fora, só uma
// sombra fina, que separa a marca de qualquer piso.
uniform vec4 color : source_color = vec4(1.0, 0.1, 0.06, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.72, 0.62, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Área do golpe em metros (largura, comprimento), e quanto a folha passa dela de cada lado.
uniform vec2 size = vec2(3.0);
uniform float margin = 0.25;
uniform float outline = 0.1;
uniform bool lane = false;
// Golpe de alvo único: cantos que fecham em volta dele, para não parecer área.
uniform bool target = false;
uniform sampler2D noise : repeat_enable, filter_linear;

// Um risco de `thick` metros centrado em zero, com a borda lisa.
float band(float away, float thick) {
	float soft = max(fwidth(away), 0.004);
	return 1.0 - smoothstep(thick * 0.5 - soft, thick * 0.5 + soft, abs(away));
}

// O mesmo, com a maciez dada: onde a conta dá um salto, fwidth viraria um pontilhado.
float solid(float away, float soft) {
	return smoothstep(-soft, soft, away);
}

float inside(float away) {
	float soft = max(fwidth(away), 0.004);
	return smoothstep(-soft, soft, away);
}

void fragment() {
	// Metros a partir do meio; na faixa, -y é para onde o golpe vai.
	vec2 at = (UV - 0.5) * (size + 2.0 * margin);
	vec2 half_area = size * 0.5;
	float away = length(at);
	float round_edge = half_area.x - away;
	vec2 box = half_area - abs(at);
	float lane_edge = min(min(box.x, box.y), 1000.0);
	float to_edge = lane ? lane_edge : round_edge;
	// De 0 no começo do golpe a 1 no fim dele.
	float reached = lane ? (half_area.y - at.y) / size.y : away / half_area.x;
	float scale_m = lane ? size.y : half_area.x;
	float hot = smoothstep(0.8, 1.0, progress);
	float struck = step(0.999, progress);

	float grain = texture(noise, at * 0.22).r;
	float area = inside(to_edge);
	// Fundo: escurece o piso, para o vermelho não depender da cor dele.
	vec3 paint = mix(vec3(0.05, 0.0, 0.0), color.rgb * 0.45, 0.45 + 0.25 * grain);
	float cover = 0.46;

	// O tempo: a parte cheia cresce até a borda, com a frente acesa.
	float front = (progress - reached) * scale_m;
	float full = inside(front);
	float glow = exp(-max(front, 0.0) * 2.2) * full;
	paint = mix(paint, color.rgb * (0.62 + 0.3 * grain) + vec3(0.25, 0.08, 0.05) * glow, full);
	cover = mix(cover, 0.66 + 0.16 * glow, full);
	float edge_front = band(front - 0.03, 0.05) * step(0.02, progress) * (1.0 - struck);
	paint = mix(paint, rim_color.rgb, edge_front * 0.7);

	if (lane) {
		// Setas correndo para onde o golpe vai.
		float step_m = 0.95;
		float run = at.y - abs(at.x) * 0.75 + progress * 3.0 * step_m;
		float arrow = solid((0.075 - abs(fract(run / step_m) - 0.5) * step_m), 0.012) * inside(box.x - 0.16);
		paint = mix(paint, mix(color.rgb, rim_color.rgb, 0.35 + 0.65 * full), arrow * 0.8);
		cover = mix(cover, 0.9, arrow);
	} else if (!target) {
		// Aro fino de dentro, em arcos: dá o centro sem pesar.
		float turn = atan(at.y, at.x) / 6.28318;
		float arcs = inside(abs(fract(turn * 4.0 + 0.125) - 0.5) * away - 0.1 * away);
		float ring = band(round_edge - 0.24, 0.04) * arcs;
		paint = mix(paint, color.rgb, ring);
		cover = mix(cover, 0.9, ring);
	}

	// A borda: clara por dentro do limite, e branca quando o golpe vai cair.
	float rim = area * inside(outline - to_edge);
	vec3 bright = mix(color.rgb, rim_color.rgb, inside(outline * 0.55 - to_edge));
	bright = mix(bright, vec3(1.0, 0.95, 0.92), hot);
	paint = mix(paint, bright, rim);
	cover = mix(cover, 1.0, rim);
	paint = mix(paint, vec3(1.0, 0.05, 0.02), struck * 0.7 * (1.0 - rim));
	cover = mix(cover, max(cover, 0.86), struck);

	if (target) {
		// Só os cantos: quatro, fechando até a borda.
		float open = mix(1.9, 1.0, smoothstep(0.0, 0.85, progress));
		vec2 near = abs(at) / open;
		float frame = max(near.x, near.y);
		float limit = half_area.x * 0.82;
		float mark = band(frame - limit, outline * 1.5 / open);
		mark *= inside(min(near.x, near.y) - limit * 0.42);
		float dot_mark = inside(0.09 - away);
		mark = max(mark, dot_mark);
		float shade = max(band(frame - limit, outline * 3.0) * inside(min(near.x, near.y) - limit * 0.36),
				inside(0.15 - away));
		// No fim acende só o miolo do risco: o vermelho em volta continua dizendo de quem é.
		float core = max(band(frame - limit, outline * 0.5 / open) * mark, inside(0.045 - away));
		vec3 stroke = mix(color.rgb, vec3(1.0, 0.95, 0.92), hot * core);
		paint = mix(vec3(0.05, 0.0, 0.0), stroke, mark);
		cover = max(mark, shade * 0.6);
		area = 1.0;
	}

	// Sombra por fora do limite.
	float outer = (1.0 - area) * smoothstep(-margin * 0.8, 0.0, to_edge) * 0.55;
	ALBEDO = mix(vec3(0.0), paint, area);
	ALPHA = target ? cover : max(cover * area, outer);
}
