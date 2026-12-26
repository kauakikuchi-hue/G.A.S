class_name MenuStyle
extends RefCounted
## O jeito de toda a interface: preto, cinza, roxo e vermelho. Emblema de borracha costurado,
## letra pesada como o número do capacete e o item escolhido numa pincelada de tinta roxa.
## Vermelho é o que falta, acaba ou fere.

const HEAVY: Font = preload("res://ui/style/gas_heavy.ttf")
const TEXT: Font = preload("res://ui/style/gas_text.ttf")
const RUBBER: Shader = preload("res://ui/style/rubber.gdshader")
const PAINT: Shader = preload("res://ui/style/paint.gdshader")

const SKIN: Texture2D = preload("res://ui/style/aco.jpg")
const STROKE: Texture2D = preload("res://ui/style/tinta.png")

const PAPER: Color = Color(0.056, 0.051, 0.063, 0.97)
const INK: Color = Color(0.9, 0.885, 0.92)
const DIM: Color = Color(0.6, 0.58, 0.63)
const PURPLE: Color = Color(0.4, 0.17, 0.62)
const LILAC: Color = Color(0.74, 0.55, 0.93)
const RED: Color = Color(0.8, 0.11, 0.2)
const DARK: Color = Color(0.09, 0.08, 0.1)
const OUTLINE: Color = Color(0.043, 0.038, 0.05)
const RADIUS: float = 16.0


static func theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = HEAVY
	theme.default_font_size = 26
	theme.set_stylebox("panel", "PanelContainer", _box(PAPER, 38.0, 32.0, 0))
	var flat: StyleBoxFlat = _box(Color(1, 1, 1, 0.0), 16.0, 7.0)
	var lit: StyleBoxTexture = stroke_box(16.0, 7.0)
	for kind: String in ["Button", "LineEdit"]:
		theme.set_stylebox("normal", kind, flat)
		theme.set_stylebox("disabled", kind, flat)
		theme.set_stylebox("pressed", kind, lit)
		theme.set_stylebox("hover", kind, _box(Color(PURPLE, 0.3), 16.0, 7.0))
		theme.set_color("font_color", kind, INK)
	theme.set_stylebox("focus", "Button", lit)
	theme.set_stylebox("normal", "LineEdit", _box(Color(1, 1, 1, 0.07), 16.0, 7.0))
	theme.set_stylebox("focus", "LineEdit", _box(Color(PURPLE, 0.4), 16.0, 7.0))
	for state: String in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	theme.set_color("font_placeholder_color", "LineEdit", Color(DIM, 0.7))
	theme.set_color("font_color", "Label", INK)
	theme.set_font("normal_font", "RichTextLabel", TEXT)
	theme.set_constant("separation", "VBoxContainer", 4)
	var seam: StyleBoxLine = StyleBoxLine.new()
	seam.color = Color(INK, 0.16)
	seam.thickness = 2
	theme.set_stylebox("separator", "HSeparator", seam)
	theme.set_constant("separation", "HSeparator", 20)
	return theme


## Veste um painel de borracha costurada. O tamanho do desenho acompanha o do painel.
static func sew(panel: Control, radius: float = RADIUS, stitch: bool = true) -> void:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = RUBBER
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("stitch", float(stitch))
	mat.set_shader_parameter("skin", SKIN)
	panel.material = mat
	var fit: Callable = func() -> void: mat.set_shader_parameter("size", panel.size)
	panel.resized.connect(fit)
	fit.call()


## Letra de tinta, para títulos: grande, com lascas.
static func painted(text: String, font_size: int, color: Color = INK) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", HEAVY)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PAINT
	mat.set_shader_parameter("scale", 5.0 / font_size)
	label.material = mat
	return label


## A pincelada do item escolhido: passa um pouco das beiradas, como tinta de verdade.
static func stroke_box(side: float, top: float) -> StyleBoxTexture:
	var box: StyleBoxTexture = StyleBoxTexture.new()
	box.texture = STROKE
	box.modulate_color = PURPLE
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	box.set_expand_margin(SIDE_LEFT, 7.0)
	box.set_expand_margin(SIDE_RIGHT, 14.0)
	return box


## Moldura pequena de borracha, para as peças do HUD desenhadas à mão.
static func chip_box(edge: Color, width: int = 2, fill: Color = PAPER) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(fill, 0.0, 0.0, 7)
	box.border_color = edge
	box.set_border_width_all(width)
	return box


## Escreve num controle desenhado à mão, com o contorno do jogo.
static func write(
	on: CanvasItem,
	at: Vector2,
	text: String,
	font_size: int,
	color: Color,
	width: float = -1.0,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	on.draw_string_outline(HEAVY, at, text, align, width, font_size, 7, OUTLINE)
	on.draw_string(HEAVY, at, text, align, width, font_size, color)


## Largura desta linha na letra pesada.
static func wide(text: String, font_size: int) -> float:
	return HEAVY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## O maior tamanho de letra, até `font_size`, em que esta linha cabe em `room`.
static func fit(text: String, font_size: int, room: float) -> int:
	var across: float = wide(text, font_size)
	return font_size if across <= room else maxi(floori(font_size * room / across), 11)


static func _box(color: Color, side: float, top: float, corner: int = 5) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	box.set_corner_radius_all(corner)
	return box
