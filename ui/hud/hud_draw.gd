class_name HudDraw
extends RefCounted
## As peças dos cartões: placa com a faixa ao lado, emblema do grau, barra em gomos, cápsula de
## gás, cruz e silhueta. Também responde o que todo cartão pergunta sobre um agente.

const RED: Color = Color(0.85, 0.12, 0.2)
const LIFE: Color = Color(0.86, 0.845, 0.89)
## Azul-gelo é cura.
const HEAL: Color = Color(0.56, 0.86, 1.0)
const WOUND: Color = Color(0.25, 0.03, 0.06, 0.94)
const EMPTY: Color = Color(0.2, 0.19, 0.22)
## O que o gás tirou da vida: fundo roxo riscado.
const TAKEN: Color = Color(0.3, 0.16, 0.42)
const SCRATCH: Color = Color(0.62, 0.38, 0.85)
const RUBBER: Color = Color(0.5, 0.49, 0.54)
const STRIPE: float = 5.0
const EDGE: float = 2.0
const PIP: Vector2 = Vector2(10.0, 20.0)
## Fração da vida em que a barra fica vermelha.
const LOW: float = 0.3


## Vida de agora contra a vida inteira de quando era recruta.
static func part(agent: AgentCube) -> float:
	var life: Damageable = agent.damageable
	return clampf(life.health / maxf(life.max_health, 1.0), 0.0, 1.0) * limit(agent)


## Até onde a vida pode encher: o gás leva o resto.
static func limit(agent: AgentCube) -> float:
	return clampf(agent.gas.state.max_fraction, 0.0, 1.0)


static func is_low(agent: AgentCube) -> bool:
	return part(agent) <= limit(agent) * LOW


## A cor da faixa: branca para quem esta tela comanda, a de cada convidado, cinza para a IA.
static func stripe(agent: AgentCube) -> Color:
	return Color((agent.get_node("Marker") as AgentMarker).color(), 1.0)


static func ability(agent: AgentCube) -> AgentAbility:
	return agent.get_node("Ability") as AgentAbility


## Segundos até perder um agente caído; -1 se ele não está à espera.
static func seconds(squad: Squad, agent: AgentCube) -> int:
	var clock: DownClock = squad.clock_of(agent)
	if clock == null or not clock.down:
		return -1
	return ceili(float(clock.left) / Engine.physics_ticks_per_second)


static func plate(on: CanvasItem, box: Rect2, side: Color, fill: Color) -> void:
	on.draw_style_box(MenuStyle.chip_box(MenuStyle.OUTLINE, 2, fill), box)
	var strip: Vector2 = Vector2(STRIPE, box.size.y - EDGE * 2.0)
	on.draw_rect(Rect2(box.position + Vector2(EDGE, EDGE), strip), side)


## Letra sobre a placa, sem contorno.
static func text(on: CanvasItem, at: Vector2, line: String, size: int, color: Color) -> void:
	on.draw_string(MenuStyle.HEAVY, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func patch(on: CanvasItem, box: Rect2, letter: String, color: Color) -> void:
	on.draw_style_box(MenuStyle.chip_box(color, 2, Color(0.0, 0.0, 0.0, 0.35)), box)
	var size: int = roundi(box.size.y * 0.74)
	var at: Vector2 = box.position + Vector2(0.0, box.size.y * 0.78)
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	on.draw_string(MenuStyle.HEAVY, at, letter, middle, box.size.x, size, color)


## Barra em gomos. `ghost` é a parte que acabou de sair, clara por um instante.
static func bar(
	on: CanvasItem,
	box: Rect2,
	now: float,
	top: float,
	chunks: int,
	color: Color,
	ghost: float = 0.0
) -> void:
	on.draw_rect(box.grow(EDGE), MenuStyle.OUTLINE)
	on.draw_rect(box, EMPTY)
	if ghost > now:
		on.draw_rect(_slice(box, 0.0, ghost), Color(1.0, 1.0, 1.0, 0.55))
	var fill: Rect2 = _slice(box, 0.0, now)
	on.draw_rect(fill, color)
	# Luz em cima e sombra embaixo: a barra é um tubo, não uma faixa.
	var shine: Vector2 = Vector2(fill.size.x, box.size.y * 0.28)
	on.draw_rect(Rect2(fill.position, shine), Color(1.0, 1.0, 1.0, 0.25))
	on.draw_rect(Rect2(fill.end - shine, shine), Color(0.0, 0.0, 0.0, 0.2))
	if top < 1.0:
		_scratch(on, _slice(box, top, 1.0))
	for i: int in range(1, chunks):
		var x: float = box.position.x + box.size.x * i / chunks
		var gap: Rect2 = Rect2(x - EDGE * 0.5, box.position.y, EDGE, box.size.y)
		on.draw_rect(gap, MenuStyle.OUTLINE)


static func pip(on: CanvasItem, at: Vector2, full: bool) -> void:
	on.draw_rect(Rect2(at, PIP).grow(1.0), MenuStyle.OUTLINE)
	var glass: Rect2 = Rect2(at + Vector2(1.0, 3.0), PIP - Vector2(2.0, 6.0))
	on.draw_rect(glass, Color(GasFx.COLOR, 1.0) if full else Color(EMPTY, 1.0))
	if full:
		on.draw_rect(Rect2(glass.position, Vector2(2.5, glass.size.y)), Color(1, 1, 1, 0.35))
	for y: float in [0.0, PIP.y - 4.0]:
		on.draw_rect(Rect2(at + Vector2(0.0, y), Vector2(PIP.x, 4.0)), RUBBER)


## Cruz que enche de baixo para cima. Cheia, acende inteira.
static func cross(
	on: CanvasItem, center: Vector2, reach: float, color: Color, filled: float = 1.0
) -> void:
	var arm: float = reach * 0.34
	var beams: Array[Rect2] = [
		Rect2(center - Vector2(reach, arm), Vector2(reach, arm) * 2.0),
		Rect2(center - Vector2(arm, reach), Vector2(arm, reach) * 2.0),
	]
	var high: float = reach * 2.0 * filled
	var lit: Rect2 = Rect2(center + Vector2(-reach, reach - high), Vector2(reach * 2.0, high))
	for beam: Rect2 in beams:
		if filled < 1.0:
			on.draw_rect(beam, EMPTY.lightened(0.15))
	for beam: Rect2 in beams:
		if lit.intersects(beam):
			on.draw_rect(beam.intersection(lit), Color(color, 1.0 if filled >= 1.0 else 0.6))


## Silhueta encostada à esquerda da caixa, do maior tamanho que cabe. Enche como a cruz.
static func picture(
	on: CanvasItem, figure: Texture2D, box: Rect2, color: Color, filled: float = 1.0
) -> void:
	var whole: Vector2 = figure.get_size()
	var share: float = minf(box.size.x / whole.x, box.size.y / whole.y)
	var drawn: Vector2 = whole * share
	var at: Vector2 = box.position + Vector2(0.0, (box.size.y - drawn.y) * 0.5)
	if filled >= 1.0:
		on.draw_texture_rect(figure, Rect2(at, drawn), false, color)
		return
	on.draw_texture_rect(figure, Rect2(at, drawn), false, EMPTY.lightened(0.15))
	var cut: float = 1.0 - filled
	on.draw_texture_rect_region(
		figure,
		Rect2(at + Vector2(0.0, drawn.y * cut), Vector2(drawn.x, drawn.y * filled)),
		Rect2(0.0, whole.y * cut, whole.x, whole.y * filled),
		Color(color, 0.6)
	)


static func _slice(box: Rect2, from: float, to: float) -> Rect2:
	var left: Vector2 = box.position + Vector2(box.size.x * from, 0.0)
	return Rect2(left, Vector2(box.size.x * maxf(to - from, 0.0), box.size.y))


static func _scratch(on: CanvasItem, box: Rect2) -> void:
	on.draw_rect(box, TAKEN)
	var x: float = box.position.x
	while x < box.end.x - 2.0:
		var end: Vector2 = Vector2(minf(x + 5.5, box.end.x), box.position.y)
		on.draw_line(Vector2(x, box.end.y), end, SCRATCH, 1.4)
		x += 5.0
