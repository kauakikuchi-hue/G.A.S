class_name CapButton
extends Button
## Um botão que mostra a própria tecla: ela à esquerda, o nome ao lado e, escolhido, a pincelada.

const CAP: float = 26.0
const CAP_SIZE: int = 16
const GAP: float = 9.0

var key_name: String = ""
var pad_name: String = ""
## Escolhido agora.
var is_lit: bool = false:
	set(value):
		is_lit = value
		queue_redraw()
## Apagado, mas ainda responde.
var is_faint: bool = false:
	set(value):
		is_faint = value
		queue_redraw()
var caption: String = "":
	set(value):
		caption = value
		queue_redraw()
var font_height: int = 24
## No meio do botão, em vez de à esquerda.
var is_centered: bool = false

var _drawn_cap: String = ""


func setup(new_caption: String, new_key: String, new_pad: String, new_height: int) -> CapButton:
	caption = new_caption
	key_name = new_key
	pad_name = new_pad
	font_height = new_height
	return self


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## Largura que o texto e a tecla pedem.
func natural_width() -> float:
	var cap: String = _cap()
	var side: float = KeyCap.width(cap, CAP, CAP_SIZE) + GAP if cap else 0.0
	return side + MenuStyle.wide(caption, font_height) + 28.0


## Troca a tecla desenhada quando o jogador passa do teclado para o controle.
func follow_device() -> void:
	if _cap() != _drawn_cap:
		queue_redraw()


func _cap() -> String:
	if KeyBinds.on_touch:
		return ""
	return pad_name if KeyBinds.on_pad else key_name


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	if is_lit:
		draw_texture_rect(
			MenuStyle.STROKE, box.grow_individual(7.0, 0.0, 12.0, 0.0), false, MenuStyle.PURPLE
		)
	elif is_hovered():
		MenuStyle.chip_box(Color.TRANSPARENT, 0, Color(MenuStyle.PURPLE, 0.3)).draw(
			get_canvas_item(), box
		)
	var ink: Color = Color(MenuStyle.DIM, 0.8) if is_faint else MenuStyle.INK
	var cap: String = _cap()
	_drawn_cap = cap
	var side: float = KeyCap.width(cap, CAP, CAP_SIZE) if cap else 0.0
	var left: float = 14.0
	if is_centered:
		left = (size.x - natural_width()) * 0.5 + 14.0
	if cap:
		KeyCap.paint(self, Rect2(left, (size.y - CAP) * 0.5, side, CAP), cap, CAP_SIZE, ink)
		left += side + GAP
	draw_string(
		MenuStyle.HEAVY,
		Vector2(left, size.y * 0.5 + font_height * 0.36),
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_height,
		ink
	)
