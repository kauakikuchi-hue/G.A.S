class_name KeyCap
extends RefCounted
## O desenho de uma tecla, ou de um botão do controle, ao lado do que ele faz.


static func width(text: String, tall: float, font_size: int) -> float:
	return maxf(tall, MenuStyle.wide(text, font_size) + tall * 0.44)


## Tecla quadrada, botão de controle redondo; sem nome (toque), só o alvo do dedo.
static func paint(
	on: CanvasItem, box: Rect2, text: String, font_size: int, ink: Color = MenuStyle.INK
) -> void:
	var center: Vector2 = box.get_center()
	if text.is_empty():
		on.draw_arc(center, box.size.y * 0.4, 0.0, TAU, 32, ink, 2.5, true)
		on.draw_circle(center, box.size.y * 0.2, ink, true, -1.0, true)
		return
	if text in KeyBinds.PAD_NAMES.values():
		on.draw_circle(center, box.size.y * 0.5, ink, true, -1.0, true)
	else:
		MenuStyle.chip_box(ink, 0, ink).draw(on.get_canvas_item(), box)
	on.draw_string(
		MenuStyle.HEAVY,
		Vector2(box.position.x, center.y + font_size * 0.36),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		box.size.x,
		font_size,
		MenuStyle.OUTLINE
	)
