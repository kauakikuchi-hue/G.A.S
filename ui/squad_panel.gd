class_name SquadPanel
extends Control
## Formação do líder (acesa enquanto vale) e, para o 5, a espera da cura.

const DIM: Color = Color(0.6, 0.6, 0.62)
const ACTIVE: Color = Color(1.0, 0.86, 0.35)
const BAR: Vector2 = Vector2(120.0, 10.0)

@export var squad_path: NodePath
@export var touch_path: NodePath

@onready var _squad: Squad = get_node(squad_path)
@onready var _touch: Control = get_node(touch_path)


func _process(_delta: float) -> void:
	var number: int = _squad.player.number()
	_touch.visible = (
		DisplayServer.is_touchscreen_available()
		and (number == Squad.MEDIC or number == Squad.LEADER)
	)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	var color: Color = ACTIVE if _squad.formation_holds() else DIM
	var text: String = _squad.formation().display_name
	draw_string_outline(font, Vector2(0, 20), text, left, -1, 20, 8, GasPanel.OUTLINE)
	draw_string(font, Vector2(0, 20), text, left, -1, 20, color)
	if _squad.player.number() != Squad.MEDIC:
		return
	var ready: float = (_squad.player.get_node("Ability") as AgentAbility).readiness()
	var origin: Vector2 = Vector2(0, 32)
	draw_rect(Rect2(origin - Vector2.ONE * 3.0, BAR + Vector2.ONE * 6.0), GasPanel.OUTLINE)
	var fill: Color = AgentAbility.HEAL_COLOR if ready >= 1.0 else DIM
	draw_rect(Rect2(origin, Vector2(BAR.x * ready, BAR.y)), Color(fill, 1.0))
