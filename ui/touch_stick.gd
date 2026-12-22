class_name TouchStick
extends Control
## Stick virtual flutuante: aparece onde o polegar toca na metade esquerda da tela
## e aperta as mesmas ações de movimento do teclado e do controle.

@export var radius: float = 90.0
@export_range(0.0, 0.9) var deadzone: float = 0.15
## Fração da largura da tela, a partir da esquerda, onde o toque vira stick.
@export_range(0.1, 1.0) var zone_width: float = 0.5
@export var base_color: Color = Color(0.85, 0.85, 0.88, 0.25)
@export var knob_color: Color = Color(0.92, 0.92, 0.95, 0.6)

var _finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _point: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and _finger == -1 and _in_zone(touch.position):
			_finger = touch.index
			_origin = touch.position
			_point = touch.position
			_apply()
		elif not touch.pressed and touch.index == _finger:
			_release()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _finger:
			_point = drag.position
			_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_release()


func _draw() -> void:
	if _finger == -1:
		return
	var v: Vector2 = StickMath.vector_from_drag(_origin, _point, radius, 0.0)
	draw_circle(_origin, radius, base_color)
	draw_circle(_origin + v * radius, radius * 0.4, knob_color)


## Vetor atual do stick, de 0 a 1 de comprimento.
func get_vector() -> Vector2:
	if _finger == -1:
		return Vector2.ZERO
	return StickMath.vector_from_drag(_origin, _point, radius, deadzone)


func _in_zone(pos: Vector2) -> bool:
	return pos.x <= get_viewport_rect().size.x * zone_width


func _apply() -> void:
	var strengths: Dictionary = StickMath.action_strengths(get_vector())
	for action: String in StickMath.ACTIONS:
		var s: float = strengths[action]
		if s > 0.0:
			Input.action_press(action, s)
		else:
			Input.action_release(action)
	queue_redraw()


func _release() -> void:
	if _finger == -1:
		return
	_finger = -1
	for action: String in StickMath.ACTIONS:
		Input.action_release(action)
	queue_redraw()
