class_name TouchButton
extends Control
## Botão de toque que segura uma ação do mapa. Só aparece em tela de toque.

@export var action: StringName = &"attack"
## Símbolo desenhado: leque (golpe), mira (tiro) setas (esquiva) ou nuvem (gás), cruz (número).
## "nenhum" = só a área de toque (o contador de balas recarrega).
@export_enum("leque", "mira", "esquiva", "gas", "cruz", "marca", "nenhum")
var icon: String = "leque"
@export var color: Color = Color(0.92, 0.92, 0.95, 1.0)

var _finger: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available()


func _exit_tree() -> void:
	_release()


func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed and _finger == -1 and _contains(touch.position):
		_finger = touch.index
		Input.action_press(action)
		queue_redraw()
	elif not touch.pressed and touch.index == _finger:
		_release()


func _draw() -> void:
	if icon == "nenhum":
		return
	var c: Vector2 = size * 0.5
	var r: float = size.x * 0.5
	var held: bool = _finger != -1
	draw_circle(c, r, Color(color, 0.5 if held else 0.2))
	var ink: Color = Color(color, 0.9)
	if icon == "mira":
		draw_arc(c, r * 0.35, 0.0, TAU, 24, ink, 4.0)
		draw_circle(c, r * 0.09, ink)
	elif icon == "gas":
		for p: Vector2 in [Vector2(-0.28, 0.1), Vector2(0.28, 0.1), Vector2(0.0, -0.15)]:
			draw_circle(c + p * r, r * 0.27, ink)
	elif icon == "cruz":
		draw_line(c - Vector2(r * 0.4, 0), c + Vector2(r * 0.4, 0), ink, 9.0)
		draw_line(c - Vector2(0, r * 0.4), c + Vector2(0, r * 0.4), ink, 9.0)
	elif icon == "marca":
		draw_circle(c + Vector2(0, r * 0.35), r * 0.1, ink)
		draw_line(c - Vector2(0, r * 0.45), c + Vector2(0, r * 0.12), ink, 9.0)
	elif icon == "esquiva":
		for x: float in [-0.25, 0.1]:
			var tip: Vector2 = c + Vector2(r * (x + 0.25), 0.0)
			draw_line(tip + Vector2(-r * 0.25, -r * 0.3), tip, ink, 6.0)
			draw_line(tip + Vector2(-r * 0.25, r * 0.3), tip, ink, 6.0)
	else:
		draw_arc(c + Vector2(0, r * 0.25), r * 0.5, -PI * 0.85, -PI * 0.15, 16, ink, 9.0)


func _contains(pos: Vector2) -> bool:
	return get_global_rect().get_center().distance_to(pos) <= size.x * 0.5


func _release() -> void:
	if _finger == -1:
		return
	_finger = -1
	Input.action_release(action)
	queue_redraw()
