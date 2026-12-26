class_name MenuRow
extends Button
## Uma linha de menu: o nome à esquerda e, à direita, o preço, a escolha ou os dez pontos do volume.

const PIP: float = 7.0
const PIP_GAP: float = 4.0

## O que aparece à direita.
var value: String = "":
	set(new_value):
		value = new_value
		queue_redraw()
## Pontos cheios e total; total zero não desenha nenhum.
var pips: Vector2i = Vector2i.ZERO:
	set(new_pips):
		pips = new_pips
		queue_redraw()
## Apagada, mas ainda dá para passar por ela e ler.
var faint: bool = false:
	set(on):
		faint = on
		_tint()


func _ready() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_tint)
	focus_exited.connect(_tint)
	_tint()


func ink() -> Color:
	if disabled:
		return Color(MenuStyle.DIM, 0.6)
	if has_focus():
		return Color(MenuStyle.INK, 0.6) if faint else MenuStyle.INK
	return MenuStyle.DIM if faint else MenuStyle.INK


func _tint() -> void:
	add_theme_color_override("font_color", ink())
	add_theme_color_override("font_focus_color", ink())
	queue_redraw()


func _draw() -> void:
	var right: float = size.x - 16.0
	var middle: float = size.y * 0.5
	if pips.y > 0:
		var x: float = right - pips.y * (PIP + PIP_GAP) + PIP_GAP
		for i: int in pips.y:
			var bar: Rect2 = Rect2(x + i * (PIP + PIP_GAP), middle - 10.0, PIP, 20.0)
			draw_rect(bar, ink() if i < pips.x else Color(ink(), 0.22))
		return
	if value.is_empty():
		return
	var font_size: int = 22
	var wide: float = (
		MenuStyle.HEAVY.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	)
	draw_string(
		MenuStyle.HEAVY,
		Vector2(right - wide, middle + font_size * 0.36),
		value,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		ink()
	)
