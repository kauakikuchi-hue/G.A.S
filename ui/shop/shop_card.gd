class_name ShopCard
extends Button
## Um cartão da grade: a figura grande, o nome e, embaixo, o preço ou o estado. Desenhado à mão,
## para caber igual em qualquer tamanho de grade.

const PICTURE: String = "res://ui/shop/cards/%s.png"
const NAME_SIZE: int = 18
const STATE_SIZE: int = 18
## Faixa de baixo, com o nome e o preço.
const FOOT: float = 52.0
const MARGIN: float = 8.0
const PIP: Vector2 = Vector2(13.0, 5.0)
const BADGE: float = 11.0
const SHAKE: Array[float] = [9.0, -7.0, 4.0, 0.0]
## Quanto cada cópia do desenho se afasta: nível 2, duas peças; nível 3, três.
const FAN: float = 0.17

## A luz roxa atrás da figura: peça preta não some no cartão preto.
const HALO: Color = Color(0.52, 0.34, 0.8, 0.4)

static var _pictures: Dictionary[StringName, Texture2D] = {}
static var _glow: GradientTexture2D

## Nulo desenha só a casa vazia.
var row: ShopRow:
	set(value):
		row = value
		disabled = row == null
		queue_redraw()
var is_chosen: bool = false:
	set(value):
		if value != is_chosen:
			is_chosen = value
			z_index = int(value)
			_lift()
var _grow: float = 0.0:
	set(value):
		_grow = value
		queue_redraw()
var _push: float = 0.0:
	set(value):
		_push = value
		queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


static func picture(id: StringName) -> Texture2D:
	if not _pictures.has(id):
		var file: String = PICTURE % id
		_pictures[id] = load(file) as Texture2D if ResourceLoader.exists(file) else null
	return _pictures[id]


## Levou: o cartão pula.
func pop() -> void:
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 1.08
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)


## Não deu para levar.
func shake() -> void:
	var tween: Tween = create_tween()
	for push: float in SHAKE:
		tween.tween_property(self, "_push", push, 0.04)


## A figura, com uma cópia por nível, dentro de uma caixa. Serve também ao painel do lado.
static func paint_picture(on: CanvasItem, shown: ShopRow, box: Rect2, tint: Color) -> void:
	var art: Texture2D = picture(shown.image)
	if art == null:
		return
	on.draw_texture_rect(_halo(), box.grow(box.size.x * 0.06), false, Color(1, 1, 1, tint.r))
	var copies: int = maxi(shown.level, 1)
	var side: float = minf(box.size.x, box.size.y)
	var each: float = side * (1.0 - 0.09 * (copies - 1))
	var step: float = each * FAN
	for i: int in copies:
		var depth: int = copies - 1 - i
		var at: Vector2 = box.get_center() - Vector2.ONE * each * 0.5
		at += Vector2((i - (copies - 1) * 0.5) * step, -depth * step * 0.35)
		var shade: float = 1.0 - 0.34 * depth
		on.draw_texture_rect(
			art,
			Rect2(at, Vector2.ONE * each),
			false,
			Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a)
		)


static func _halo() -> GradientTexture2D:
	if _glow == null:
		var fade: Gradient = Gradient.new()
		fade.colors = PackedColorArray([HALO, Color(HALO, HALO.a * 0.45), Color(HALO, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(0.5, 0.0)
	return _glow


## Barrinhas do nível: cheias até o que este cartão dá.
static func paint_pips(on: CanvasItem, at: Vector2, shown: ShopRow, color: Color) -> void:
	for i: int in shown.levels:
		var bar: Rect2 = Rect2(at + Vector2(i * (PIP.x + 4.0), 0.0), PIP)
		on.draw_rect(bar, color if i < shown.level else Color(color, 0.22))


static func state_color(shown: ShopRow) -> Color:
	match shown.look():
		ShopRow.Look.DEAR:
			return MenuStyle.RED.lightened(0.16)
		ShopRow.Look.OWNED:
			return MenuStyle.LILAC
		ShopRow.Look.LOCKED:
			return Color(MenuStyle.DIM, 0.75)
	return MenuStyle.INK


func _lift() -> void:
	var tween: Tween = create_tween()
	(
		tween
		. tween_property(self, "_grow", float(is_chosen), 0.12)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2(_push, 0.0), size)
	if row == null:
		_box(Color(MenuStyle.INK, 0.09), 2, Color(MenuStyle.DARK, 0.35)).draw(
			get_canvas_item(), box
		)
		return
	var look: ShopRow.Look = row.look()
	var faint: float = 0.42 if look == ShopRow.Look.LOCKED else 1.0
	var edge: Color = Color(MenuStyle.INK, 0.2)
	if look == ShopRow.Look.OWNED:
		edge = Color(MenuStyle.PURPLE.lightened(0.15), 0.9)
	if is_hovered():
		edge = Color(MenuStyle.LILAC, 0.75)
	if is_chosen:
		edge = MenuStyle.LILAC
	var fill: Color = MenuStyle.DARK.lerp(MenuStyle.PURPLE, 0.34 * _grow)
	_box(edge, 3 if is_chosen else 2, fill).draw(get_canvas_item(), box)
	var art: Rect2 = Rect2(
		box.position + Vector2(MARGIN, MARGIN), size - Vector2(MARGIN * 2.0, FOOT + MARGIN)
	)
	paint_picture(self, row, art.grow(3.0 * _grow), Color(faint, faint, faint, 1.0))
	if _grow > 0.0:
		_stroke(box)
	var line: float = box.end.y - FOOT + 21.0
	var ink: Color = MenuStyle.INK if faint == 1.0 else MenuStyle.DIM
	_center(row.title, line, NAME_SIZE, ink)
	_center(row.state, line + 22.0, STATE_SIZE, state_color(row))
	if row.levels > 0:
		paint_pips(self, box.position + Vector2(9.0, 9.0), row, ink)
	var corner: Vector2 = Vector2(box.end.x - 17.0, box.position.y + 17.0)
	if look == ShopRow.Look.OWNED:
		_check(corner)
	elif look == ShopRow.Look.LOCKED:
		_padlock(corner)


## A pincelada do item escolhido, atrás do nome, como nas listas do jogo.
func _stroke(box: Rect2) -> void:
	var wide: float = (size.x + 18.0) * _grow
	var band: Rect2 = Rect2(box.position.x - 9.0, box.end.y - FOOT + 2.0, wide, 28.0)
	draw_texture_rect(MenuStyle.STROKE, band, false, MenuStyle.PURPLE.lightened(0.06))


## Uma linha no meio; nome comprido encolhe até caber.
func _center(text: String, y: float, font_size: int, color: Color) -> void:
	var room: float = size.x - 10.0
	draw_string(
		MenuStyle.HEAVY,
		Vector2(5.0 + _push, y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		room,
		MenuStyle.fit(text, font_size, room),
		color
	)


func _check(at: Vector2) -> void:
	draw_circle(at, BADGE, MenuStyle.PURPLE.lightened(0.12), true, -1.0, true)
	var mark: PackedVector2Array = [
		at + Vector2(-5.0, 0.5), at + Vector2(-1.4, 4.2), at + Vector2(5.4, -4.0)
	]
	draw_polyline(mark, MenuStyle.INK, 2.6, true)


func _padlock(at: Vector2) -> void:
	var ink: Color = Color(MenuStyle.DIM, 0.9)
	draw_arc(at + Vector2(0.0, -1.5), 4.6, PI, TAU, 14, ink, 2.4, true)
	_box(ink, 0, ink).draw(get_canvas_item(), Rect2(at + Vector2(-7.0, -1.5), Vector2(14.0, 11.0)))


func _box(edge: Color, width: int, fill: Color) -> StyleBoxFlat:
	return MenuStyle.chip_box(edge, width, fill)
