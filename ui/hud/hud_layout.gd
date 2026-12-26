class_name HudLayout
extends RefCounted
## Onde fica cada peça da HUD, em qualquer tela. Os cartões ficam na base; com os controles de
## toque eles sobem, porque a base é dos polegares.

const EDGE: float = 16.0
const GAP: float = 8.0
const OWN: Vector2 = Vector2(322.0, 90.0)
const ALLY: Vector2 = Vector2(118.0, 56.0)
const ALLY_GAP: float = 6.0
const ORDER: Vector2 = Vector2(156.0, 26.0)
## A tecla e o que ela faz, em cima do cartão grande.
const KEYS: Vector2 = Vector2(322.0, 28.0)
const RADIO: Vector2 = RadioPanel.BODY * RadioPanel.SCALE
const PLACE: Vector2 = Vector2(190.0, 26.0)
const MONEY: Vector2 = Vector2(150.0, 26.0)
const NOTICE: Vector2 = Vector2(520.0, 46.0)
## O botão de menu do toque, contado do canto direito do alto.
const MENU: Rect2 = Rect2(-203.0, 16.0, 60.0, 50.0)


## `map` é o tamanho do mapa do andar; zero onde não há mapa.
static func places(screen: Vector2, touch: bool, map: Vector2) -> Dictionary[StringName, Rect2]:
	var row: float = EDGE if touch else screen.y - EDGE
	var spots: Dictionary[StringName, Rect2] = {}
	spots[&"Own"] = _on_row(row, touch, EDGE, OWN)
	var left: float = EDGE + OWN.x + GAP
	for i: int in Squad.SIZE - 1:
		var x: float = left + i * (ALLY.x + ALLY_GAP)
		spots[StringName("Ally%d" % (i + 1))] = _on_row(row, touch, x, ALLY)
	# A ordem fica entre os aliados e a beirada do cartão grande.
	var line: float = row + OWN.y - ORDER.y if touch else row - OWN.y
	spots[&"Order"] = Rect2(Vector2(left, line), ORDER)
	if not touch:
		# No toque não há tecla: a habilidade é o botão na tela.
		spots[&"Keys"] = Rect2(Vector2(EDGE, row - OWN.y - 6.0 - KEYS.y), KEYS)
	# No toque, os cantos da base são dos polegares.
	var across: float = (screen.x - RADIO.x) * 0.5 if touch else screen.x - EDGE - RADIO.x
	spots[&"Radio"] = Rect2(Vector2(across, screen.y - EDGE - RADIO.y), RADIO)
	spots[&"Place"] = Rect2(Vector2(EDGE, EDGE), PLACE)
	if touch:
		spots[&"Place"].position = Vector2(left + ORDER.x + GAP * 2.0, line)
		spots[&"Menu"] = Rect2(Vector2(screen.x, 0.0) + MENU.position, MENU.size)
	var right: float = screen.x - EDGE
	spots[&"Minimap"] = Rect2(Vector2(right - map.x, EDGE), map)
	var under: float = EDGE + (map.y + GAP if map.y > 0.0 else 0.0)
	spots[&"Money"] = Rect2(Vector2(right - MONEY.x, under), MONEY)
	var top: float = EDGE + OWN.y + GAP if touch else EDGE
	spots[&"Notice"] = Rect2(Vector2((screen.x - NOTICE.x) * 0.5, top), NOTICE)
	return spots


## Encostado na linha da base ou, com toque, na do alto.
static func _on_row(row: float, touch: bool, x: float, piece: Vector2) -> Rect2:
	return Rect2(Vector2(x, row if touch else row - piece.y), piece)
