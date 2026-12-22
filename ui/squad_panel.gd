class_name SquadPanel
extends Control
## A equipe em cinco quadros (vida de cada um, tocar troca de agente), a formação do líder,
## a ordem em vigor e, para o 5, a espera da cura.

const DIM: Color = Color(0.6, 0.6, 0.62)
const ACTIVE: Color = Color(1.0, 0.86, 0.35)
const BAR: Vector2 = Vector2(120.0, 10.0)
const CHIP: float = 46.0
const GAP: float = 10.0
const CHIPS_TOP: float = 56.0
const LIFE: Color = Color(0.55, 0.9, 0.6)
const DOWN: Color = Color(0.9, 0.3, 0.25)

@export var squad_path: NodePath
@export var touch_path: NodePath

@onready var _squad: Squad = get_node(squad_path)
@onready var _touch: Control = get_node(touch_path)


func _process(_delta: float) -> void:
	var number: int = _squad.party.viewed().number()
	_touch.visible = (
		DisplayServer.is_touchscreen_available()
		and (number == Squad.LEADER or _ability().has_wait())
	)
	queue_redraw()


func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed:
		return
	for number: int in range(1, Squad.SIZE + 1):
		if Rect2(global_position + _chip(number).position, _chip(number).size).has_point(
			touch.position
		):
			if Online.on():
				Online.tap(StringName("member_%d" % number))
			else:
				_squad.control.take_number(number)


func _ability() -> AgentAbility:
	return _squad.party.viewed().get_node("Ability") as AgentAbility


func _chip(number: int) -> Rect2:
	return Rect2((number - 1) * (CHIP + GAP), CHIPS_TOP, CHIP, CHIP)


func _draw_member(agent: AgentCube) -> void:
	var box: Rect2 = _chip(agent.number())
	var own: bool = agent == _squad.party.viewed()
	draw_rect(box, GasPanel.OUTLINE)
	var part: float = agent.damageable.health / agent.damageable.max_health
	var low: float = box.size.y * clampf(part, 0.0, 1.0)
	var fill: Rect2 = Rect2(box.position.x, box.end.y - low, box.size.x, low)
	draw_rect(fill, Color(LIFE, 0.45))
	if agent.is_down():
		var hope: float = 0.25 if _squad.is_lost(agent) else 0.7
		draw_rect(box, Color(DOWN, hope))
	var edge: Color = ACTIVE if own else DIM
	if agent.is_player and agent.pilot.is_guest():
		edge = (agent.get_node("Marker") as AgentMarker).color()
	draw_rect(box, edge, false, 1.5 if edge == DIM else 4.0)
	var font: Font = get_theme_default_font()
	var at: Vector2 = Vector2(box.position.x, box.position.y + 32.0)
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	var text: String = str(agent.number())
	draw_string_outline(font, at, text, middle, CHIP, 24, 8, GasPanel.OUTLINE)
	draw_string(font, at, text, middle, CHIP, 24, ACTIVE if own else GasPanel.INK)


func _draw() -> void:
	for agent: AgentCube in _squad.members:
		_draw_member(agent)
	var order: String = _squad.orders.title()
	var font: Font = get_theme_default_font()
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	var color: Color = ACTIVE if _squad.formation_holds() else DIM
	var text: String = _squad.formation().display_name
	draw_string_outline(font, Vector2(0, 20), text, left, -1, 20, 8, GasPanel.OUTLINE)
	draw_string(font, Vector2(0, 20), text, left, -1, 20, color)
	draw_string_outline(font, Vector2(150, 20), order, left, -1, 20, 8, GasPanel.OUTLINE)
	draw_string(font, Vector2(150, 20), order, left, -1, 20, GasPanel.INK)
	if not _ability().has_wait():
		return
	var ready: float = _ability().readiness()
	var origin: Vector2 = Vector2(0, 32)
	draw_rect(Rect2(origin - Vector2.ONE * 3.0, BAR + Vector2.ONE * 6.0), GasPanel.OUTLINE)
	var fill: Color = AgentAbility.HEAL_COLOR if ready >= 1.0 else DIM
	draw_rect(Rect2(origin, Vector2(BAR.x * ready, BAR.y)), Color(fill, 1.0))
