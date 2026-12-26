class_name CardDetail
extends Control
## O cartão escolhido, de perto: figura, nome, o que muda e o botão de levar.

signal confirmed

const PAD: float = 14.0
## Altura da figura quando o texto deixa.
const ART: float = 172.0
const GAP: float = 6.0
const BUTTON: float = 46.0
const NAME_SIZE: int = 26
const EFFECT_SIZE: int = 20
const GAIN_SIZE: int = 22
const PRICE_SIZE: int = 30

var _row: ShopRow
var _button: CapButton = CapButton.new().setup("", "Enter", "A", 22)
## De cima para baixo; altura zero = este cartão não tem.
var _art: Rect2
var _name: Rect2
var _pips: Rect2
var _effect: Rect2
var _gain: Rect2
var _price: Rect2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_button.is_centered = true
	_button.position = Vector2(PAD, size.y - BUTTON - PAD)
	_button.size = Vector2(size.x - PAD * 2.0, BUTTON)
	_button.pressed.connect(confirmed.emit)
	add_child(_button)


## `buyer` falso esconde o botão: quem só assiste não leva nada.
func put(row: ShopRow, buyer: bool) -> void:
	_row = row
	_button.visible = buyer and not row.is_owned
	_button.caption = row.verb
	_button.is_lit = row.can_buy
	_button.is_faint = not row.can_buy
	_lay()
	queue_redraw()


func button() -> CapButton:
	return _button


## O que está desenhado, na ordem.
func blocks() -> Array[Rect2]:
	return ([_art, _name, _pips, _effect, _gain, _price] as Array[Rect2]).filter(
		func(block: Rect2) -> bool: return block.size.y > 0.0
	)


## O preço fica embaixo, o texto pede o que precisa e a figura fica com o resto.
func _lay() -> void:
	var room: float = size.x - PAD * 2.0
	var foot: float = size.y - PAD - (BUTTON + GAP if _button.visible else 0.0)
	var price: float = MenuStyle.HEAVY.get_height(PRICE_SIZE)
	_price = Rect2(PAD, foot - price, room, price)
	var effect: Vector2 = MenuStyle.TEXT.get_multiline_string_size(
		_row.effect, HORIZONTAL_ALIGNMENT_LEFT, room, EFFECT_SIZE
	)
	var talls: Array[float] = [
		MenuStyle.HEAVY.get_height(NAME_SIZE),
		ShopCard.PIP.y + GAP if _row.levels > 0 else 0.0,
		effect.y,
		MenuStyle.HEAVY.get_height(GAIN_SIZE) if _row.gain else 0.0,
	]
	var text: float = GAP
	for tall: float in talls:
		text += tall + GAP if tall > 0.0 else 0.0
	_art = Rect2(PAD, PAD, room, minf(ART, _price.position.y - text - PAD))
	var top: float = _art.end.y + GAP
	var lines: Array[Rect2] = []
	for tall: float in talls:
		lines.append(Rect2(PAD, top, room, tall))
		top += tall + GAP if tall > 0.0 else 0.0
	_name = lines[0]
	_pips = lines[1]
	_effect = lines[2]
	_gain = lines[3]


func _draw() -> void:
	if _row == null:
		return
	MenuStyle.chip_box(Color(MenuStyle.INK, 0.2), 2, MenuStyle.DARK).draw(
		get_canvas_item(), Rect2(Vector2.ZERO, size)
	)
	ShopCard.paint_picture(self, _row, _art, Color.WHITE)
	_write(_row.title, _name, NAME_SIZE, MenuStyle.INK)
	ShopCard.paint_pips(self, _pips.position, _row, MenuStyle.INK)
	draw_multiline_string(
		MenuStyle.TEXT,
		_effect.position + Vector2.DOWN * MenuStyle.TEXT.get_ascent(EFFECT_SIZE),
		_row.effect,
		HORIZONTAL_ALIGNMENT_LEFT,
		_effect.size.x,
		EFFECT_SIZE,
		-1,
		MenuStyle.INK
	)
	_write(_row.gain, _gain, GAIN_SIZE, MenuStyle.LILAC)
	_write(_row.state, _price, PRICE_SIZE, ShopCard.state_color(_row))


func _write(text: String, box: Rect2, font_size: int, color: Color) -> void:
	draw_string(
		MenuStyle.HEAVY,
		box.position + Vector2.DOWN * MenuStyle.HEAVY.get_ascent(font_size),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		MenuStyle.fit(text, font_size, box.size.x),
		color
	)
