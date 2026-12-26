class_name HudCard
extends Control
## Uma peça da HUD: só se redesenha quando algo que ela mostra muda.

## O que enche aos poucos muda em degraus deste tamanho, menores que um ponto da tela.
const NOTCH: float = 1.0 / 32.0

var squad: Squad

var _shown: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	var face: Array = _face()
	if face != _shown:
		_shown = face
		queue_redraw()


## Tudo o que aparece na peça agora.
func _face() -> Array:
	return []


## O dedo que acabou de tocar nesta peça, com ela à vista.
func _is_tap(event: InputEvent) -> bool:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed or not is_visible_in_tree():
		return false
	return get_global_rect().has_point(touch.position)
