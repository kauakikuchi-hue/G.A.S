class_name GasPanel
extends Control
## Tipo de corpo, usos do gás e poder da run. O poder fica "?" até o primeiro uso.

const PIP: float = 11.0
const INK: Color = Color(0.95, 0.95, 0.92)
const SICK: Color = Color(0.72, 0.8, 0.3)
const OUTLINE: Color = Color(0.08, 0.08, 0.1)

@export var player_path: NodePath

@onready var _gas: AgentGas = get_node(player_path).get_node("Gas")


func bind(agent: AgentCube) -> void:
	_gas = agent.gas


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var state: GasState = _gas.state
	_text(Vector2(0, 18), "Corpo %s" % state.body.display_name, 18, INK)
	if state.disease:
		_text(Vector2(140, 18), state.disease.display_name, 18, SICK)
	for i: int in state.settings.uses_per_mission:
		var c: Vector2 = Vector2(PIP + i * 30.0, 42.0)
		draw_circle(c, PIP, OUTLINE)
		if i < state.uses_left:
			draw_circle(c, PIP - 3.0, Color(GasFx.COLOR, 1.0))
	var label: String = state.power.display_name if state.revealed else "?"
	var x: float = state.settings.uses_per_mission * 30.0 + 6.0
	_text(Vector2(x, 51), label, 26, Color(0.82, 0.55, 1.0) if _gas.is_active() else INK)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, pos, text, left, -1, font_size, 8, OUTLINE)
	draw_string(font, pos, text, left, -1, font_size, color)
