class_name LifePanel
extends Control
## A vida do agente desta tela: placa com o número e uma barra em gomos. O que o gás tirou da
## vida máxima fica riscado.

const BADGE: float = 46.0
const BAR: Rect2 = Rect2(56.0, 6.0, 220.0, 24.0)
const CHUNKS: int = 10
const LOW: float = 0.3
const LOST: Color = Color(0.45, 0.32, 0.55)
## A parte que acabou de sair fica clara por um instante.
const DRAIN: float = 0.5

@export var squad_path: NodePath

var _ghost: float = 1.0

@onready var _squad: Squad = get_node(squad_path)


func _process(delta: float) -> void:
	var part: float = _part()
	_ghost = maxf(part, _ghost - DRAIN * delta)
	queue_redraw()


## Vida atual contra a vida inteira de quando era recruta.
func _part() -> float:
	var agent: AgentCube = _squad.party.viewed()
	var life: Damageable = agent.damageable
	return clampf(life.health / maxf(life.max_health, 1.0), 0.0, 1.0) * _limit(agent)


func _limit(agent: AgentCube) -> float:
	return clampf(agent.gas.state.max_fraction, 0.0, 1.0)


func _draw() -> void:
	var agent: AgentCube = _squad.party.viewed()
	var part: float = _part()
	var limit: float = _limit(agent)
	draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * BADGE), GasPanel.OUTLINE)
	draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * BADGE), GasPanel.INK, false, 2.0)
	var font: Font = get_theme_default_font()
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string(font, Vector2(0.0, 35.0), agent.tag, middle, BADGE, 28, GasPanel.INK)
	draw_rect(BAR.grow(3.0), GasPanel.OUTLINE)
	var low: bool = part <= limit * LOW
	var beat: float = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 110.0) if low else 1.0
	_fill(0.0, _ghost, Color(1.0, 1.0, 1.0, 0.55))
	_fill(0.0, part, Color(SquadPanel.DOWN if low else SquadPanel.LIFE, beat))
	_fill(limit, 1.0, Color(LOST, 0.4))
	var x: float = BAR.position.x + BAR.size.x * limit
	while x < BAR.end.x - 6.0:
		draw_line(Vector2(x, BAR.end.y), Vector2(x + 10.0, BAR.position.y), LOST, 2.0)
		x += 9.0
	for i: int in range(1, CHUNKS):
		var at: float = BAR.position.x + BAR.size.x * i / CHUNKS
		draw_line(Vector2(at, BAR.position.y), Vector2(at, BAR.end.y), GasPanel.OUTLINE, 2.0)


func _fill(from: float, to: float, color: Color) -> void:
	if to <= from:
		return
	var left: float = BAR.position.x + BAR.size.x * from
	draw_rect(Rect2(left, BAR.position.y, BAR.size.x * (to - from), BAR.size.y), color)
